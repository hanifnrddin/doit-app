import 'dart:async';

import 'package:doit_app/core/data/gudang_data.dart';
import 'package:doit_app/core/util/galat.dart';
import 'package:doit_app/demo/data_contoh.dart';
import 'package:doit_app/features/akun/data/akun_repository.dart';
import 'package:doit_app/features/akun/domain/pengguna.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Login tiruan untuk mode demo. Kata sandi tidak diperiksa dan tidak
/// disimpan.
class MasukDemo implements LayananMasuk {
  new(this._gudang, this._prefs) : _uid = _prefs.getString(_kunci);

  static const _kunci = 'doit.demo.uid';

  final GudangData _gudang;
  final SharedPreferences _prefs;
  final _berubah = StreamController<String?>.broadcast();
  String? _uid;

  @override
  Stream<String?> pantauUid() => Stream.multi((k) {
    k.add(_uid);
    final langganan = _berubah.stream.listen(k.add);
    k.onCancel = langganan.cancel;
  });

  Future<void> masukSebagai(AkunContoh akun) => _atur(akun.id);

  @override
  Future<void> masuk(String email, String sandi) async {
    final rapi = email.trim().toLowerCase();
    final cocok = await _gudang
        .pantauKoleksi('pengguna', saringan: Sama('email', rapi))
        .first;
    if (cocok.isEmpty) {
      throw const GalatDoIt(
        'Email ini belum terdaftar. Buat akun baru atau pilih akun contoh.',
      );
    }
    await _atur(cocok.first.id);
  }

  @override
  Future<void> daftar({
    required String nama,
    required String email,
    required String sandi,
  }) async {
    final rapi = email.trim().toLowerCase();
    final ada = await _gudang
        .pantauKoleksi('pengguna', saringan: Sama('email', rapi))
        .first;
    if (ada.isNotEmpty) {
      throw const GalatDoIt('Email ini sudah terdaftar. Coba masuk.');
    }
    final id = _gudang.idBaru();
    await _gudang.tulis(
      'pengguna/$id',
      Pengguna(id: id, nama: nama.trim(), email: rapi).keMap(),
    );
    await _atur(id);
  }

  @override
  Future<void> masukGoogle() => _atur(AkunContoh.pelanggan.id);

  @override
  Future<void> kirimResetSandi(String email) async {}

  @override
  Future<void> keluar() => _atur(null);

  Future<void> _atur(String? uid) async {
    _uid = uid;
    _berubah.add(uid);
    if (uid == null) {
      await _prefs.remove(_kunci);
    } else {
      await _prefs.setString(_kunci, uid);
    }
  }
}
