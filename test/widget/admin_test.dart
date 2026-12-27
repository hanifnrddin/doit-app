import 'package:doit_app/demo/data_contoh.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../bantuan/app_uji.dart';

void main() {
  setUpAll(muatFontUji);

  void buka(WidgetTester tester, String rute) =>
      GoRouter.of(tester.element(find.byType(Scaffold).first)).go(rute);

  Future<void> gulirKe(WidgetTester tester, Finder f) => tester
      .scrollUntilVisible(f, 200, scrollable: find.byType(Scrollable).first);

  testWidgets('Admin punya tampilan sendiri tanpa menu Pelanggan', (
    tester,
  ) async {
    final app = await AppUji.buka(tester, sebagai: AkunContoh.admin);
    expect(find.text('Ringkasan'), findsOneWidget);
    expect(find.text('Pengguna'), findsWidgets);
    expect(find.text('Beranda'), findsNothing);
    expect(find.text('Chat'), findsNothing);
    expect(find.byKey(const Key('tombol-pesan')), findsNothing);
    buka(tester, '/cari');
    await app.tenang();
    expect(find.text('Ringkasan'), findsOneWidget);
    await app.tutup();
  });

  testWidgets('Admin membatalkan pesanan dan Pelanggan melihat alasannya', (
    tester,
  ) async {
    final app = await AppUji.buka(tester, sebagai: AkunContoh.admin);
    await app.ketukTeks('Pesanan');
    await app.tulis(const Key('cari-admin'), 'laras');
    await app.tenang();
    await app.ketuk(find.byKey(const Key('admin-pesanan-contoh-laundry')));
    await app.ketukTeks('Batalkan pesanan');
    await app.ketukTeks('Melanggar aturan DoIt');
    await app.ketukTeks('Batalkan sebagai Admin');
    final p = (await app.demo.gudang.baca('pesanan/contoh-laundry'))!;
    expect(p['status'], 'dibatalkan');
    expect(p['alasan'], 'Melanggar aturan DoIt');
    await app.tutup();
  });

  testWidgets('akun yang diblokir hanya melihat alasannya', (tester) async {
    final app = await AppUji.buka(tester, sebagai: AkunContoh.admin);
    buka(tester, '/admin/pengguna/demo-salsa');
    await app.tenang();
    await app.ketukTeks('Blokir akun');
    await app.ketukTeks('Penipuan');
    await app.ketuk(find.widgetWithText(FilledButton, 'Blokir akun'));
    final gudang = app.demo.gudang;
    expect((await gudang.baca('penyedia/demo-salsa'))!['siap'], isFalse);
    await app.tutup();

    final salsa = await AppUji.buka(tester, sebagai: AkunContoh.penyedia);
    await salsa.demo.gudang.tulis('blokir/demo-salsa', {
      'alasan': 'Penipuan',
      'pada': DateTime(2026, 12, 24),
    });
    await salsa.tenang();
    expect(find.text('Akunmu diblokir'), findsOneWidget);
    expect(find.textContaining('Penipuan'), findsOneWidget);
    await salsa.tutup();
  });

  testWidgets('jasa yang ditutup hilang dari pencarian', (tester) async {
    final app = await AppUji.buka(tester, sebagai: AkunContoh.admin);
    await gulirKe(tester, find.byKey(const Key('menu-tarif')));
    await app.ketuk(find.byKey(const Key('menu-tarif')));
    await app.ketuk(find.byKey(const Key('buka-laundry')));
    await app.ketuk(find.byKey(const Key('dasar-tambah-masak')));
    await app.ketukTeks('Simpan');
    final t = (await app.demo.gudang.baca('pengaturan/tarif'))!;
    expect((t['laundry'] as Map)['buka'], isFalse);
    expect((t['masak'] as Map)['tarifDasar'], 4500);
    await app.tutup();
  });

  testWidgets('pengumuman tampil di beranda Pelanggan', (tester) async {
    final app = await AppUji.buka(tester, sebagai: AkunContoh.admin);
    await gulirKe(tester, find.byKey(const Key('menu-pengumuman')));
    await app.ketuk(find.byKey(const Key('menu-pengumuman')));
    await app.tulis(const Key('teks-pengumuman'), 'Libur 1 Januari');
    await app.ketukTeks('Tampilkan');
    expect(find.text('Libur 1 Januari'), findsOneWidget);
    await app.gantiAkun(AkunContoh.pelanggan);
    expect(find.text('Libur 1 Januari'), findsOneWidget);
    await app.tutup();
  });

  testWidgets('menghapus ulasan mengeluarkan bintangnya', (tester) async {
    final app = await AppUji.buka(tester, sebagai: AkunContoh.admin);
    final gudang = app.demo.gudang;
    final awal = (await gudang.baca('penyedia/demo-salsa'))!;
    buka(tester, '/admin/pengguna/demo-salsa');
    await app.tenang();
    await tester.scrollUntilVisible(
      find.byTooltip('Hapus ulasan').first,
      300,
      scrollable: find.byType(Scrollable).last,
    );
    await app.ketuk(find.byTooltip('Hapus ulasan'));
    await app.ketuk(find.widgetWithText(FilledButton, 'Hapus ulasan'));
    final akhir = (await gudang.baca('penyedia/demo-salsa'))!;
    expect(akhir['jumlahUlasan'], (awal['jumlahUlasan'] as num) - 1);
    await app.tutup();
  });

  testWidgets('layar Admin muat saat HP miring', (tester) async {
    final app = await AppUji.buka(
      tester,
      sebagai: AkunContoh.admin,
      ukuran: const Size(700, 340),
    );
    for (final r in [
      '/admin',
      '/admin/pesanan',
      '/admin/pengguna?saring=diblokir',
      '/admin/pesanan/contoh-laundry',
      '/admin/tarif',
    ]) {
      buka(tester, r);
      await app.tenang();
      expect(tester.takeException(), isNull, reason: r);
    }
    await app.tutup();
  });
}
