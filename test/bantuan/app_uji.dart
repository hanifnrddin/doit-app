import 'package:doit_app/app/app.dart';
import 'package:doit_app/core/data/gudang_data.dart';
import 'package:doit_app/core/data/preferensi.dart';
import 'package:doit_app/core/util/waktu.dart';
import 'package:doit_app/demo/data_contoh.dart';
import 'package:doit_app/demo/modus_demo.dart';
import 'package:doit_app/features/akun/data/akun_repository.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Menjalankan app demo utuh dengan jam yang bisa dimajukan.
class AppUji {
  new _(this.tester, this.demo, this._waktu);

  final WidgetTester tester;
  final ModusDemo demo;
  final List<DateTime> _waktu;

  static Future<AppUji> buka(
    WidgetTester tester, {
    AkunContoh? sebagai,
    bool gelap = false,
    double skalaTeks = 1,
    Size ukuran = const Size(400, 868),
  }) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = ukuran;
    tester.platformDispatcher
      ..textScaleFactorTestValue = skalaTeks
      ..platformBrightnessTestValue = gelap
          ? Brightness.dark
          : Brightness.light;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    await initializeDateFormatting('id_ID');
    SharedPreferences.setMockInitialValues({
      if (sebagai != null) 'doit.demo.uid': sebagai.id,
      if (sebagai == AkunContoh.penyedia) 'doit.peran': 'penyedia',
    });
    final prefs = await SharedPreferences.getInstance();
    final waktu = [DateTime(2026, 12, 24, 10)];
    final demo = ModusDemo.muat(prefs, jam: () => waktu.last);
    await tester.pumpWidget(
      ProviderScope(
        retry: (_, _) => null,
        overrides: [
          preferensiProvider.overrideWithValue(prefs),
          gudangProvider.overrideWithValue(demo.gudang),
          layananMasukProvider.overrideWithValue(demo.masuk),
          modusDemoProvider.overrideWithValue(demo),
          jamProvider.overrideWithValue(() => waktu.last),
        ],
        child: const DoItApp(),
      ),
    );
    final uji = AppUji._(tester, demo, waktu);
    await uji.tenang();
    return uji;
  }

  void majukan(Duration d) => _waktu.add(_waktu.last.add(d));

  /// `pumpAndSettle` tanpa menunggu detak 20 detik.
  Future<void> tenang() async {
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 120));
    }
  }

  Future<void> ketuk(Finder target) async {
    await tester.ensureVisible(target.first);
    await tenang();
    await tester.tap(target.first);
    await tenang();
  }

  Future<void> ketukTeks(String teks) => ketuk(find.text(teks));

  Future<void> tulis(Key kolom, String teks) async {
    await tester.ensureVisible(find.byKey(kolom));
    await tester.enterText(find.byKey(kolom), teks);
    await tester.pump();
  }

  Future<void> gantiAkun(AkunContoh akun) async {
    await ketukTeks('Profil');
    await ketuk(find.byKey(const Key('ganti-akun')));
    await ketuk(find.byKey(Key('akun-${akun.name}')));
    await ketukTeks(akun == AkunContoh.admin ? 'Ringkasan' : 'Beranda');
  }

  /// Menutup app dan menunggu penyimpanan tertunda selesai.
  Future<void> tutup() async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 25));
  }
}

/// Memuat Poppins supaya ukuran teks di pengujian mendekati aslinya.
Future<void> muatFontUji() async {
  final pemuat = FontLoader('Poppins');
  for (final n in ['Regular', 'Medium', 'Bold', 'Black']) {
    pemuat.addFont(rootBundle.load('assets/fonts/poppins/Poppins-$n.ttf'));
  }
  await pemuat.load();
}
