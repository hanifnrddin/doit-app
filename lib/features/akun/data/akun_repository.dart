import 'package:doit_app/core/data/gudang_data.dart';
import 'package:doit_app/core/data/preferensi.dart';
import 'package:doit_app/features/akun/domain/pengguna.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Login. Diimplementasikan oleh mode demo dan Firebase Auth.
abstract interface class LayananMasuk {
  /// Uid yang sedang masuk, atau `null`.
  Stream<String?> pantauUid();
  Future<void> masuk(String email, String sandi);
  Future<void> daftar({
    required String nama,
    required String email,
    required String sandi,
  });
  Future<void> masukGoogle();
  Future<void> kirimResetSandi(String email);
  Future<void> keluar();
}

final layananMasukProvider = Provider<LayananMasuk>(
  (ref) => throw UnimplementedError('layananMasukProvider belum diisi'),
);

class ProfilRepository {
  const new(this._gudang);

  final GudangData _gudang;

  Stream<Pengguna?> pantau(String uid) => _gudang
      .pantau('pengguna/$uid')
      .map((m) => m == null ? null : Pengguna.dariMap(uid, m));

  /// Admin ditandai dengan dokumen `admin/{uid}` yang hanya bisa dibuat dari
  /// Firebase Console.
  Stream<bool> pantauAdmin(String uid) =>
      _gudang.pantau('admin/$uid').map((m) => m != null);

  Future<void> simpan(Pengguna p) => _gudang.transaksi((t) async {
    final penyedia = await t.baca('penyedia/${p.id}');
    t.tulis('pengguna/${p.id}', p.keMap());
    // Profil publik ikut diperbarui supaya nama dan jaraknya tetap cocok.
    if (penyedia != null) {
      t.perbarui('penyedia/${p.id}', {
        'nama': p.nama,
        'fotoId': p.fotoId,
        if (p.kos != null) 'kos': p.kos!.disamarkan.keMap(),
      });
    }
  });
}

final profilRepositoryProvider = Provider<ProfilRepository>(
  (ref) => ProfilRepository(ref.watch(gudangProvider)),
);

final uidProvider = StreamProvider<String?>(
  (ref) => ref.watch(layananMasukProvider).pantauUid(),
);

final penggunaProvider = StreamProvider<Pengguna?>((ref) {
  final uid = ref.watch(uidProvider).value;
  if (uid == null) return Stream.value(null);
  return ref.watch(profilRepositoryProvider).pantau(uid);
});

final adminProvider = StreamProvider<bool>((ref) {
  final uid = ref.watch(uidProvider).value;
  if (uid == null) return Stream.value(false);
  return ref.watch(profilRepositoryProvider).pantauAdmin(uid);
});

/// Peran yang sedang dipakai, diingat di perangkat.
class PeranNotifier extends Notifier<Peran> {
  static const _kunci = 'doit.peran';

  @override
  Peran build() {
    final nama = ref.watch(preferensiProvider).getString(_kunci);
    return Peran.values.asNameMap()[nama] ?? Peran.pelanggan;
  }

  Future<void> ganti(Peran peran) async {
    state = peran;
    await ref.read(preferensiProvider).setString(_kunci, peran.name);
  }
}

final peranProvider = NotifierProvider<PeranNotifier, Peran>(PeranNotifier.new);
