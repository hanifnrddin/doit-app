import 'dart:async';

import 'package:doit_app/core/data/gudang_memori.dart';
import 'package:doit_app/demo/data_contoh.dart';
import 'package:doit_app/demo/masuk_demo.dart';
import 'package:doit_app/features/akun/domain/pengguna.dart';
import 'package:doit_app/features/lokasi/domain/titik_lokasi.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Semua yang khusus mode demo: data contoh yang tersimpan di perangkat dan
/// perpindahan akun cepat.
class ModusDemo {
  new _(this.gudang, this.masuk);

  factory muat(SharedPreferences prefs, {DateTime Function()? jam}) {
    final waktu = jam ?? DateTime.now;
    Timer? tunda;
    void simpan(GudangMemori g) {
      tunda?.cancel();
      tunda = Timer(
        const Duration(milliseconds: 400),
        () => unawaited(prefs.setString(_kunci, g.keJson())),
      );
    }

    final tersimpan = prefs.getString(_kunci);
    GudangMemori? gudang;
    if (tersimpan != null) {
      try {
        gudang = GudangMemori.dariJson(tersimpan, saatBerubah: simpan);
      } on Object catch (e) {
        debugPrint('Data demo tidak terbaca, dibuat ulang: $e');
      }
    }
    gudang ??= GudangMemori(isi: isiContoh(waktu()), saatBerubah: simpan);
    return ModusDemo._(gudang, MasukDemo(gudang, prefs));
  }

  static const _kunci = 'doit.demo.v1';

  final GudangMemori gudang;
  final MasukDemo masuk;

  void kembalikanAwal() => gudang.gantiSemua(isiContoh(DateTime.now()));

  /// Memastikan selalu ada Penyedia di sekitar kos yang dipilih pengguna.
  Future<void> dekatkanPenyedia(Pengguna p, TitikLokasi kos) async {
    if (p.id == AkunContoh.penyedia.id) return;
    for (final e in kosContohDiSekitar(kos).entries) {
      if (await gudang.baca(e.key) != null) {
        await gudang.perbarui(e.key, e.value);
      }
    }
  }
}

/// `null` kalau app terhubung ke Firebase.
final modusDemoProvider = Provider<ModusDemo?>((ref) => null);
