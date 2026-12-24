import 'dart:async';

import 'package:doit_app/core/data/gudang_data.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

/// Mendaftarkan perangkat ke FCM dan membuka halaman yang tepat saat
/// notifikasi diketuk.
class NotifikasiDorong {
  new(this._fcm, this._gudang);

  final FirebaseMessaging _fcm;
  final GudangData _gudang;
  StreamSubscription<String>? _terdaftar;

  /// Firebase Installation ID perangkat ini, alamat tujuan notifikasi.
  String? _fid;

  /// Web hanya untuk pratinjau, jadi tidak menerima notifikasi.
  static bool get didukung => !kIsWeb;

  Future<void> daftarkan(String uid) async {
    if (!didukung) return;
    try {
      final izin = await _fcm.requestPermission();
      if (izin.authorizationStatus == AuthorizationStatus.denied) return;
      await _terdaftar?.cancel();
      _terdaftar = _fcm.onRegistered.listen((fid) => _simpan(uid, fid));
      await _fcm.register();
    } on Object catch (e) {
      debugPrint('Notifikasi tidak aktif: $e');
    }
  }

  Future<void> lepaskan(String uid) async {
    if (!didukung) return;
    await _terdaftar?.cancel();
    final fid = _fid;
    if (fid != null) await _gudang.hapus('pengguna/$uid/perangkat/$fid');
    _fid = null;
    await _fcm.unregister();
  }

  /// Rute dari notifikasi yang diketuk, termasuk yang membuka app.
  Stream<String> get rute async* {
    if (!didukung) return;
    final awal = _rute(await _fcm.getInitialMessage());
    if (awal != null) yield awal;
    await for (final m in FirebaseMessaging.onMessageOpenedApp) {
      final r = _rute(m);
      if (r != null) yield r;
    }
  }

  static String? _rute(RemoteMessage? m) {
    final r = m?.data['rute'];
    return r is String && RegExp(r'^/(detail|obrolan)/[\w-]+$').hasMatch(r)
        ? r
        : null;
  }

  Future<void> _simpan(String uid, String fid) async {
    _fid = fid;
    await _gudang.tulis('pengguna/$uid/perangkat/$fid', {
      'fid': fid,
      'pada': DateTime.now(),
    });
  }
}
