import 'package:doit_app/core/data/gudang_data.dart';
import 'package:doit_app/core/util/galat.dart';
import 'package:doit_app/features/akun/data/akun_repository.dart';
import 'package:doit_app/features/foto/data/penyimpanan_foto.dart';
import 'package:doit_app/features/penyedia/domain/penyedia.dart';
import 'package:doit_app/features/pesanan/domain/kategori_jasa.dart';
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
  }) {
    _periksaHarga(harga);
    return _gudang.perbarui('penyedia/$uid', {
      'harga': hargaKeMap(harga),
      'bio': bio.trim(),
    });
  }

  Future<void> daftar(PendaftaranPenyedia p) async {
    _periksaHarga(p.harga);
    if (p.fotoKtmId == null) throw const GalatDoIt('Foto KTM belum ada.');
    await _gudang.tulis('pendaftaran/${p.id}', p.keMap());
  }

  Future<void> setujui(PendaftaranPenyedia p) async {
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
            harga: p.harga,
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

  void _periksaHarga(Map<KategoriJasa, int> harga) {
    if (harga.isEmpty) {
      throw const GalatDoIt('Pilih minimal satu jasa yang kamu tawarkan.');
    }
    for (final e in harga.entries) {
      if (!e.key.hargaDalamRentang(e.value)) {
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

final semuaPenyediaProvider = StreamProvider<List<Penyedia>>((ref) {
  final uid = ref.watch(uidProvider).value;
  if (uid == null) return Stream.value(const []);
  return ref.watch(penyediaRepositoryProvider).pantauSemua();
});

final StreamProviderFamily<Penyedia?, String> penyediaProvider =
    StreamProvider.family<Penyedia?, String>(
      (ref, id) => ref.watch(penyediaRepositoryProvider).pantau(id),
    );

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
