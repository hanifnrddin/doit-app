import 'package:doit_app/demo/data_contoh.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../bantuan/app_uji.dart';

void main() {
  setUpAll(muatFontUji);

  testWidgets('pengunjung baru melihat layar pembuka lalu masuk demo', (
    tester,
  ) async {
    final app = await AppUji.buka(tester);
    expect(find.text('Mulai sekarang'), findsOneWidget);
    await app.ketukTeks('Sudah punya akun? Masuk');
    await app.ketuk(find.byKey(const Key('akun-pelanggan')));
    expect(find.text('Penyedia terdekat'), findsOneWidget);
    expect(find.text('Cucianmu lagi\ndikerjakan Salsa'), findsOneWidget);
    await app.tutup();
  });

  testWidgets('memesan masak: estimasi dihitung ulang lalu pesanan terkirim', (
    tester,
  ) async {
    final app = await AppUji.buka(tester, sebagai: AkunContoh.pelanggan);
    await app.ketuk(find.byKey(const Key('tombol-pesan')));
    await app.ketuk(find.byKey(const Key('pilih-masak')));
    await app.ketuk(find.byKey(const Key('pesan-demo-nadia')));

    Text estimasi() => tester.widget(find.byKey(const Key('estimasi')));
    expect(estimasi().data, contains('16.000'));
    await app.ketuk(find.byKey(const Key('jumlah-tambah')));
    expect(estimasi().data, contains('28.000'));

    await app.tulis(const Key('catatan'), 'Tanpa pedas ya');
    await app.ketuk(find.widgetWithText(FilledButton, 'Pesan'));
    expect(find.text('Menunggu jawaban Nadia'), findsOneWidget);
    expect(find.text('Tanpa pedas ya'), findsOneWidget);
    await app.tutup();
  });

  testWidgets('antar jemput tidak bisa dipesan tanpa tujuan', (tester) async {
    final app = await AppUji.buka(tester, sebagai: AkunContoh.pelanggan);
    await app.ketuk(find.byKey(const Key('kategori-antarJemput')));
    await app.ketuk(find.byKey(const Key('pesan-demo-rafi')));
    await app.ketuk(find.widgetWithText(FilledButton, 'Pesan'));
    expect(find.text('Pilih tujuannya dulu'), findsOneWidget);
    expect(find.text('Buat pesanan'), findsOneWidget);
    await app.tutup();
  });

  testWidgets('membayar QRIS lewat simulasi sampai lunas', (tester) async {
    final app = await AppUji.buka(tester, sebagai: AkunContoh.pelanggan);
    await app.ketuk(find.byKey(const Key('aksi-utama')));
    expect(find.text('Pilih cara bayar'), findsOneWidget);
    await app.ketuk(find.byKey(const Key('metode-qris')));
    await app.ketuk(find.widgetWithText(FilledButton, 'Bayar Rp33.000'));
    expect(find.text('CONTOH'), findsOneWidget);
    await app.ketukTeks('Simulasikan pembayaran');
    expect(find.text('Pembayaran lunas'), findsOneWidget);
    await app.tutup();
  });

  testWidgets('mengulas pesanan yang selesai', (tester) async {
    final app = await AppUji.buka(tester, sebagai: AkunContoh.pelanggan);
    await app.ketukTeks('Pesanan');
    await app.ketukTeks('Riwayat');
    await app.ketuk(find.byKey(const Key('pesanan-contoh-antar')));
    await app.ketukTeks('Beri ulasan');
    await app.ketuk(find.byKey(const Key('bintang-5')));
    expect(find.text('Luar biasa'), findsOneWidget);
    await app.ketukTeks('Kirim ulasan');
    expect(find.text('Beri ulasan'), findsNothing);
    await app.tutup();
  });

  testWidgets('pencarian menyaring nama dan jasa', (tester) async {
    final app = await AppUji.buka(tester, sebagai: AkunContoh.pelanggan);
    await app.ketuk(find.byKey(const Key('kategori-laundry')));
    expect(find.text('Salsa Maharani'), findsOneWidget);
    expect(find.text('Rafi Pratama'), findsNothing);
    expect(find.text('Tutup'), findsOneWidget);
    await app.tulis(const Key('cari'), 'tidak ada');
    await app.tenang();
    expect(find.text('Belum ada yang cocok'), findsOneWidget);
    await app.tutup();
  });
}
