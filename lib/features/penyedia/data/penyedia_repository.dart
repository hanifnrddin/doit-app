import 'package:doit_app/core/data/gudang_data.dart';
import 'package:doit_app/core/util/galat.dart';
import 'package:doit_app/features/akun/data/akun_repository.dart';
import 'package:doit_app/features/foto/data/penyimpanan_foto.dart';
import 'package:doit_app/features/pengaturan/data/pengaturan_repository.dart';
import 'package:doit_app/features/penyedia/domain/penyedia.dart';
import 'package:doit_app/features/pesanan/domain/kategori_jasa.dart';
import 'package:doit_app/features/pesanan/domain/tarif.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';

class PenyediaRepository {
  const new(this._gudang, this._foto);

  final GudangData _gudang;
  final PenyimpananFoto _foto;

  Stream<List<Penyedia>> pantauSemua() => _gudang
      .pantauKoleksi('penyedia')
      .map((d) => [for (final x in d) Penyedia.dariMap(x.id, x.data)]);

  Stream<Penyedia?> pantau(String id) => _gudang
      .pantau('penyedia/$id')
      .map((m) => m == null ? null : Penyedia.dariMap(id, m));

  Stream<PendaftaranPenyedia?> pantauPendaftaran(String uid) => _gudang
      .pantau('pendaftaran/$uid')
      .map((m) => m == null ? null : PendaftaranPenyedia.dariMap(uid, m));

  Stream<List<PendaftaranPenyedia>> pantauMenunggu() => _gudang
      .pantauKoleksi(
        'pendaftaran',
        saringan: Sama('status', StatusPendaftaran.menunggu.name),
      )
      .map(
        (d) =>
            [for (final x in d) PendaftaranPenyedia.dariMap(x.id, x.data)]
              ..sort((a, b) => a.dibuatPada.compareTo(b.dibuatPada)),
      );

  Future<void> aturSiap(String uid, {required bool siap}) =>
      _gudang.perbarui('penyedia/$uid', {'siap': siap});

  Future<void> aturJasa(
    String uid, {
    required Map<KategoriJasa, int> harga,
    required String bio,
  }) async {
    await _periksaHarga(harga);
    await _gudang.perbarui('penyedia/$uid', {
      'harga': hargaKeMap(harga),
      'bio': bio.trim(),
    });
  }

  Future<void> daftar(PendaftaranPenyedia p) async {
    await _periksaHarga(p.harga);
    if (p.fotoKtmId == null) throw const GalatDoIt('Foto KTM belum ada.');
    await _gudang.tulis('pendaftaran/${p.id}', p.keMap());
  }

  Future<void> setujui(PendaftaranPenyedia p) async {
    // Rentang harga bisa berubah selama pendaftaran menunggu.
    final tarif = tarifDariMap(await _gudang.baca(jalurTarif));
    await _gudang.transaksi((t) async {
      await _harusMenunggu(t, p.id);
      t
        ..tulis(
          'penyedia/${p.id}',
          Penyedia(
            id: p.id,
            nama: p.nama,
            kampus: p.kampus,
            bio: p.bio,
            kos: p.kos.disamarkan,
            harga: {
              for (final e in p.harga.entries)
                e.key: tarif[e.key]!.sesuaikan(e.value),
            },
            fotoId: p.fotoId,
          ).keMap(),
        )
        ..perbarui('pendaftaran/${p.id}', {
          'status': StatusPendaftaran.disetujui.name,
          'fotoKtmId': null,
        });
    });
    await _hapusKtm(p);
  }

  Future<void> tolak(PendaftaranPenyedia p, String alasan) async {
    if (alasan.trim().isEmpty) {
      throw const GalatDoIt('Tulis alasan supaya pendaftar bisa memperbaiki.');
    }
    await _gudang.transaksi((t) async {
      await _harusMenunggu(t, p.id);
      t.perbarui('pendaftaran/${p.id}', {
        'status': StatusPendaftaran.ditolak.name,
        'alasan': alasan.trim(),
        'fotoKtmId': null,
      });
    });
    await _hapusKtm(p);
  }

  Future<void> _harusMenunggu(Transaksi t, String id) async {
    final kini = await t.baca('pendaftaran/$id');
    if (kini?['status'] != StatusPendaftaran.menunggu.name) {
      throw const GalatDoIt('Pendaftaran ini sudah ditinjau.');
    }
  }

  /// KTM adalah data pribadi, jadi dihapus begitu peninjauan selesai.
  Future<void> _hapusKtm(PendaftaranPenyedia p) async {
    final id = p.fotoKtmId;
    if (id != null) await _foto.hapus(id);
  }

  Future<void> _periksaHarga(Map<KategoriJasa, int> harga) async {
    if (harga.isEmpty) {
      throw const GalatDoIt('Pilih minimal satu jasa yang kamu tawarkan.');
    }
    final tarif = tarifDariMap(await _gudang.baca(jalurTarif));
    for (final e in harga.entries) {
      if (!tarif[e.key]!.dalamRentang(e.value)) {
        throw GalatDoIt('Harga ${e.key.nama} di luar rentang DoIt.');
      }
    }
  }
}

final penyediaRepositoryProvider = Provider<PenyediaRepository>(
  (ref) => PenyediaRepository(
    ref.watch(gudangProvider),
    ref.watch(penyimpananFotoProvider),
  ),
);

final _penyediaTersimpanProvider = StreamProvider<List<Penyedia>>((ref) {
  final uid = ref.watch(uidProvider).value;
  if (uid == null) return Stream.value(const []);
  return ref.watch(penyediaRepositoryProvider).pantauSemua();
});

/// Semua Penyedia apa adanya, untuk Admin.
final penyediaMentahProvider = Provider<AsyncValue<List<Penyedia>>>(
  (ref) => ref.watch(_penyediaTersimpanProvider),
);

/// Penyedia yang punya minimal satu jasa terbuka, dengan harga yang berlaku.
final semuaPenyediaProvider = Provider<AsyncValue<List<Penyedia>>>((ref) {
  final tarif = ref.watch(tarifProvider);
  return ref
      .watch(_penyediaTersimpanProvider)
      .whenData(
        (semua) => [
          for (final p in semua.map((p) => p.denganTarif(tarif)))
            if (p.harga.isNotEmpty) p,
        ],
      );
});

final ProviderFamily<AsyncValue<Penyedia?>, String> penyediaProvider =
    Provider.family<AsyncValue<Penyedia?>, String>(
      (ref, id) => ref
          .watch(semuaPenyediaProvider)
          .whenData((semua) => semua.where((p) => p.id == id).firstOrNull),
    );

void muatUlangPenyedia(WidgetRef ref) =>
    ref.invalidate(_penyediaTersimpanProvider);

/// Profil Penyedia milik pengguna yang sedang masuk.
final penyediaSayaProvider = StreamProvider<Penyedia?>((ref) {
  final uid = ref.watch(uidProvider).value;
  if (uid == null) return Stream.value(null);
  return ref.watch(penyediaRepositoryProvider).pantau(uid);
});

final pendaftaranSayaProvider = StreamProvider<PendaftaranPenyedia?>((ref) {
  final uid = ref.watch(uidProvider).value;
  if (uid == null) return Stream.value(null);
  return ref.watch(penyediaRepositoryProvider).pantauPendaftaran(uid);
});

final pendaftaranMenungguProvider = StreamProvider<List<PendaftaranPenyedia>>((
  ref,
) {
  final admin = ref.watch(adminProvider).value ?? false;
  if (!admin) return Stream.value(const []);
  return ref.watch(penyediaRepositoryProvider).pantauMenunggu();
});
