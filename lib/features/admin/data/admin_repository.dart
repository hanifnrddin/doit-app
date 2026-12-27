import 'dart:math';

import 'package:doit_app/core/data/gudang_data.dart';
import 'package:doit_app/core/util/galat.dart';
import 'package:doit_app/core/util/waktu.dart';
import 'package:doit_app/features/admin/domain/blokir.dart';
import 'package:doit_app/features/akun/data/akun_repository.dart';
import 'package:doit_app/features/akun/domain/pengguna.dart';
import 'package:doit_app/features/pengaturan/data/pengaturan_repository.dart';
import 'package:doit_app/features/penyedia/domain/penyedia.dart';
import 'package:doit_app/features/pesanan/data/pesanan_repository.dart';
import 'package:doit_app/features/pesanan/domain/aturan_pesanan.dart';
import 'package:doit_app/features/pesanan/domain/pesanan.dart';
import 'package:doit_app/features/pesanan/domain/tarif.dart';
import 'package:doit_app/features/ulasan/domain/ulasan.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';

const panjangPengumumanMaks = 160;

/// Semua yang hanya boleh dilakukan Admin. Hak yang sama dijaga lagi oleh
/// `firestore.rules`.
class AdminRepository {
  const new(this._gudang, this._jam);

  final GudangData _gudang;
  final Jam _jam;

  Stream<List<Pengguna>> pantauPengguna() => _gudang
      .pantauKoleksi('pengguna', batas: 500)
      .map(
        (d) =>
            [for (final x in d) Pengguna.dariMap(x.id, x.data)]
              ..sort((a, b) => a.nama.compareTo(b.nama)),
      );

  Stream<List<Blokir>> pantauBlokir() => _gudang
      .pantauKoleksi('blokir', batas: 500)
      .map((d) => [for (final x in d) Blokir.dariMap(x.id, x.data)]);

  Stream<Set<String>> pantauAdmin() =>
      _gudang.pantauKoleksi('admin').map((d) => {for (final x in d) x.id});

  Future<void> blokir(String uid, String alasan) async {
    if (alasan.trim().isEmpty) {
      throw const GalatDoIt('Tulis alasannya. Pemilik akun akan melihatnya.');
    }
    if (await _gudang.baca('admin/$uid') != null) {
      throw const GalatDoIt('Akun Admin tidak bisa diblokir.');
    }
    await _gudang.transaksi((t) async {
      final penyedia = await t.baca('penyedia/$uid');
      t.tulis(
        'blokir/$uid',
        Blokir(id: uid, alasan: alasan.trim(), pada: _jam()).keMap(),
      );
      if (penyedia != null) t.perbarui('penyedia/$uid', {'siap': false});
    });
  }

  Future<void> bukaBlokir(String uid) => _gudang.hapus('blokir/$uid');

  /// Menghapus profil Penyedia. Orangnya bisa mendaftar lagi, dan pesanan
  /// yang sedang berjalan tetap lanjut.
  Future<void> cabutPenyedia(String uid, String alasan) async {
    if (alasan.trim().isEmpty) {
      throw const GalatDoIt('Tulis alasannya. Pemilik akun akan melihatnya.');
    }
    await _gudang.transaksi((t) async {
      final daftar = await t.baca('pendaftaran/$uid');
      t.hapus('penyedia/$uid');
      if (daftar != null) {
        t.perbarui('pendaftaran/$uid', {
          'status': StatusPendaftaran.ditolak.name,
          'alasan': alasan.trim(),
        });
      }
    });
  }

  /// Menghapus ulasan dan mengeluarkan bintangnya dari rating Penyedia.
  Future<void> hapusUlasan(Ulasan u) => _gudang.transaksi((t) async {
    final ada = await t.baca('ulasan/${u.id}');
    final penyedia = await t.baca('penyedia/${u.penyediaId}');
    if (ada == null) return;
    t.hapus('ulasan/${u.id}');
    if (penyedia != null) {
      t.perbarui('penyedia/${u.penyediaId}', {
        'jumlahBintang': max(
          0,
          (penyedia['jumlahBintang'] as num).toInt() - u.bintang,
        ),
        'jumlahUlasan': max(0, (penyedia['jumlahUlasan'] as num).toInt() - 1),
      });
    }
  });

  Future<void> simpanTarif(DaftarTarif tarif) {
    for (final e in tarif.entries) {
      if (!e.value.sah) throw GalatDoIt('Harga ${e.key.nama} belum benar.');
    }
    return _gudang.tulis(jalurTarif, {
      for (final e in tarif.entries) e.key.name: e.value.keMap(),
    });
  }

  /// Teks kosong menghapus pengumuman.
  Future<void> simpanPengumuman(String teks) {
    if (teks.trim().length > panjangPengumumanMaks) {
      throw const GalatDoIt(
        'Pengumuman maksimal $panjangPengumumanMaks karakter.',
      );
    }
    return _gudang.tulis(jalurPengumuman, {
      'teks': teks.trim(),
      'pada': _jam(),
    });
  }
}

final adminRepositoryProvider = Provider<AdminRepository>(
  (ref) => AdminRepository(ref.watch(gudangProvider), ref.watch(jamProvider)),
);

/// Alasan akun ini diblokir, atau `null` kalau tidak diblokir.
final blokirSayaProvider = StreamProvider<Blokir?>((ref) {
  final uid = ref.watch(uidProvider).value;
  if (uid == null) return Stream.value(null);
  return ref
      .watch(gudangProvider)
      .pantau('blokir/$uid')
      .map((m) => m == null ? null : Blokir.dariMap(uid, m));
});

bool _admin(Ref ref) => ref.watch(adminProvider).value ?? false;

final semuaPenggunaProvider = StreamProvider<List<Pengguna>>((ref) {
  if (!_admin(ref)) return Stream.value(const []);
  return ref.watch(adminRepositoryProvider).pantauPengguna();
});

/// Id semua Admin.
final semuaAdminProvider = StreamProvider<Set<String>>((ref) {
  if (!_admin(ref)) return Stream.value(const {});
  return ref.watch(adminRepositoryProvider).pantauAdmin();
});

final semuaBlokirProvider = StreamProvider<List<Blokir>>((ref) {
  if (!_admin(ref)) return Stream.value(const []);
  return ref.watch(adminRepositoryProvider).pantauBlokir();
});

final _semuaPesananTersimpanProvider = StreamProvider<List<Pesanan>>((ref) {
  if (!_admin(ref)) return Stream.value(const []);
  return ref.watch(pesananRepositoryProvider).pantauSemua();
});

/// Pesanan terbaru dari semua pengguna, dengan status sesuai waktu sekarang.
final semuaPesananProvider = Provider<AsyncValue<List<Pesanan>>>((ref) {
  ref.watch(detakProvider);
  final kini = ref.watch(jamProvider)();
  return ref
      .watch(_semuaPesananTersimpanProvider)
      .whenData((semua) => [for (final p in semua) p.padaWaktu(kini)]);
});

final ProviderFamily<AsyncValue<Pesanan?>, String> pesananAdminProvider =
    Provider.family<AsyncValue<Pesanan?>, String>(
      (ref, id) => ref
          .watch(semuaPesananProvider)
          .whenData((semua) => semua.where((p) => p.id == id).firstOrNull),
    );
