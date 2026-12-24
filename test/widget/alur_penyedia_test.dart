import 'package:doit_app/demo/data_contoh.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../bantuan/app_uji.dart';

void main() {
  setUpAll(muatFontUji);

  testWidgets('menerima, mengoreksi, dan menunggu persetujuan', (tester) async {
    final app = await AppUji.buka(tester, sebagai: AkunContoh.penyedia);
    expect(find.text('Permintaan baru'), findsOneWidget);
    await app.ketuk(find.byKey(const Key('pesanan-contoh-masuk')));
    await app.ketukTeks('Terima pesanan');
    await app.ketukTeks('Koreksi jumlah');
    await app.ketuk(find.byKey(const Key('jumlah-tambah')));
    expect(
      find.text('Fajar Nugroho harus menyetujui kenaikan ini.'),
      findsOneWidget,
    );
    await app.ketukTeks('Ajukan koreksi');
    final tombol = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, 'Menunggu persetujuan Pelanggan'),
    );
    expect(tombol.onPressed, isNull);
    await app.tutup();
  });

  testWidgets('permintaan yang lewat 30 menit hilang dari beranda', (
    tester,
  ) async {
    final app = await AppUji.buka(tester, sebagai: AkunContoh.penyedia);
    expect(find.text('Sisa 26 menit'), findsOneWidget);
    app.majukan(const Duration(minutes: 27));
    await tester.pump(const Duration(seconds: 21));
    await app.tenang();
    expect(find.byKey(const Key('pesanan-contoh-masuk')), findsNothing);
    await app.tutup();
  });

  testWidgets('tombol tengah membuka dan menutup jasa', (tester) async {
    final app = await AppUji.buka(tester, sebagai: AkunContoh.penyedia);
    expect(find.text('Siap terima pesanan'), findsOneWidget);
    await app.ketuk(find.byKey(const Key('tombol-siap')));
    expect(find.text('Sedang tutup'), findsOneWidget);
    await app.tutup();
  });

  testWidgets('pendapatan memisahkan yang belum lunas', (tester) async {
    final app = await AppUji.buka(tester, sebagai: AkunContoh.penyedia);
    await app.ketuk(find.byKey(const Key('kartu-pendapatan')));
    expect(find.text('Sudah diterima'), findsOneWidget);
    expect(find.text('Rp165.000'), findsOneWidget);
    expect(find.text('Rp18.000'), findsWidgets);
    await app.tutup();
  });

  testWidgets('Admin menyetujui pendaftaran', (tester) async {
    final app = await AppUji.buka(tester, sebagai: AkunContoh.admin);
    await app.ketukTeks('Profil');
    await app.ketuk(find.byKey(const Key('menu-admin')));
    await app.ketuk(find.byKey(const Key('daftar-contoh-gilang')));
    expect(find.text('24/531207/TK'), findsOneWidget);
    await app.ketukTeks('Setujui');
    expect(find.text('Semua sudah ditinjau'), findsOneWidget);
    expect(await app.demo.gudang.baca('penyedia/contoh-gilang'), isNotNull);
    await app.tutup();
  });
}
