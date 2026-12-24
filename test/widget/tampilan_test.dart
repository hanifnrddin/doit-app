import 'package:doit_app/core/tema/tema.dart';
import 'package:doit_app/core/widget/dasar.dart';
import 'package:doit_app/demo/data_contoh.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../bantuan/app_uji.dart';

const Map<AkunContoh, List<String>> _rute = {
  AkunContoh.pelanggan: [
    '/beranda',
    '/pesanan',
    '/chat',
    '/profil',
    '/cari',
    '/penyedia/demo-bagas',
    '/pesan/demo-bagas',
    '/detail/contoh-laundry',
    '/detail/contoh-antar',
    '/bayar/contoh-laundry',
    '/obrolan/contoh-laundry',
    '/notifikasi',
    '/ubah-profil',
    '/jadi-penyedia',
    '/lokasi',
  ],
  AkunContoh.penyedia: [
    '/beranda',
    '/detail/contoh-masuk',
    '/kelola-jasa',
    '/pendapatan',
  ],
  AkunContoh.admin: ['/admin', '/admin/contoh-gilang'],
};

void main() {
  setUpAll(muatFontUji);

  // Layar kecil dengan teks 1,3 kali: teks yang meluap membuat tes gagal.
  for (final MapEntry(key: akun, value: rute) in _rute.entries) {
    for (final gelap in [false, true]) {
      testWidgets('semua layar ${akun.peran} muat di HP kecil, '
          '${gelap ? 'gelap' : 'terang'}', (tester) async {
        final app = await AppUji.buka(
          tester,
          sebagai: akun,
          gelap: gelap,
          skalaTeks: 1.3,
          ukuran: const Size(340, 640),
        );
        for (final r in rute) {
          GoRouter.of(tester.element(find.byType(Scaffold).first)).go(r);
          await app.tenang();
          expect(tester.takeException(), isNull, reason: r);
        }
        await app.tutup();
      });
    }
  }

  testWidgets('panel bawah tidak meluap saat HP miring', (tester) async {
    final app = await AppUji.buka(
      tester,
      sebagai: AkunContoh.pelanggan,
      ukuran: const Size(700, 340),
    );
    await app.ketuk(find.byKey(const Key('tombol-pesan')));
    expect(find.text('Butuh bantuan apa?'), findsOneWidget);
    await app.ketuk(find.byKey(const Key('pilih-masak')));
    await app.ketuk(find.byTooltip('Saring dan urutkan'));
    await app.ketukTeks('Terapkan');
    await app.ketuk(find.byTooltip('Kembali'));
    await app.ketukTeks('Profil');
    await tester.scrollUntilVisible(
      find.byKey(const Key('ganti-akun')),
      120,
      scrollable: find.byType(Scrollable).last,
    );
    await app.ketuk(find.byKey(const Key('ganti-akun')));
    await app.ketuk(find.byKey(const Key('akun-admin')));
    expect(tester.takeException(), isNull);
    await app.tutup();
  });

  testWidgets('nilai rincian rata kanan', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: temaDoIt(Brightness.light),
        home: const Scaffold(body: BarisRincian('Tarif dasar', 'Rp3.000')),
      ),
    );
    expect(
      tester.getTopRight(find.text('Rp3.000')).dx,
      tester.getTopRight(find.byType(BarisRincian)).dx,
    );
  });

  testWidgets('teks dan ukuran sentuh memenuhi pedoman aksesibilitas', (
    tester,
  ) async {
    final semantik = tester.ensureSemantics();
    final app = await AppUji.buka(tester, sebagai: AkunContoh.pelanggan);
    for (final r in ['/pesanan', '/profil', '/cari', '/pesan/demo-rafi']) {
      GoRouter.of(tester.element(find.byType(Scaffold).first)).go(r);
      await app.tenang();
      await expectLater(
        tester,
        meetsGuideline(labeledTapTargetGuideline),
        reason: r,
      );
    }
    semantik.dispose();
    await app.tutup();
  });
}
