import 'package:doit_app/demo/data_contoh.dart';
import 'package:doit_app/main.dart' as app;
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

/// Satu pesanan dari awal sampai akhir, dijalankan bergantian sebagai
/// Pelanggan dan Penyedia di app yang sebenarnya.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('laundry dari pemesanan sampai diulas', (tester) async {
    Future<void> tunggu(Finder f) async {
      for (var i = 0; i < 60; i++) {
        await tester.pump(const Duration(milliseconds: 100));
        if (f.evaluate().isNotEmpty) return;
      }
      fail('Tidak muncul: $f');
    }

    Future<void> ketuk(Finder f) async {
      await tunggu(f);
      await tester.ensureVisible(f.first);
      await tester.pumpAndSettle();
      await tester.tap(f.first);
      await tester.pumpAndSettle();
    }

    Future<void> ketukTeks(String t) => ketuk(find.text(t));

    Future<void> kembali() => ketuk(find.byTooltip('Kembali'));

    Future<void> sebagai(AkunContoh akun) async {
      while (find.byTooltip('Kembali').evaluate().isNotEmpty) {
        await kembali();
      }
      await ketukTeks('Profil');
      await ketuk(find.byKey(const Key('ganti-akun')));
      await ketuk(find.byKey(Key('akun-${akun.name}')));
      await ketukTeks('Pesanan');
    }

    await app.main();
    await ketukTeks('Sudah punya akun? Masuk');
    await ketuk(find.byKey(const Key('akun-pelanggan')));

    // Pelanggan memesan laundry 2 kg.
    await ketuk(find.byKey(const Key('kategori-laundry')));
    await ketuk(find.byKey(const Key('pesan-demo-salsa')));
    await tester.enterText(
      find.byKey(const Key('catatan')),
      'Uji ujung ke ujung',
    );
    await ketuk(find.widgetWithText(FilledButton, 'Pesan'));
    await tunggu(find.text('Menunggu jawaban Salsa'));
    final kode = tester.widgetList<Text>(find.textContaining('DO-')).first.data;
    expect(kode, isNotNull);

    // Penyedia menerima dan mengoreksi menjadi 3 kg.
    await sebagai(AkunContoh.penyedia);
    await ketukTeks('Laras Putri');
    await tunggu(find.text(kode!));
    await ketukTeks('Terima pesanan');
    await ketukTeks('Koreksi jumlah');
    await ketuk(find.byKey(const Key('jumlah-tambah')));
    await ketuk(find.byKey(const Key('jumlah-tambah')));
    await ketukTeks('Ajukan koreksi');
    await tunggu(find.text('Menunggu persetujuan Pelanggan'));

    // Pelanggan menyetujui biaya baru dan membuka chat.
    await sebagai(AkunContoh.pelanggan);
    await ketukTeks('Perlu persetujuan');
    await ketukTeks('Setuju, jadi Rp21.000');
    await ketuk(find.byTooltip('Buka chat'));
    await ketukTeks('Tunggu 5 menit ya');
    await tunggu(find.text('Uji ujung ke ujung'));
    await kembali();

    // Penyedia mengerjakan dan menyerahkan.
    await sebagai(AkunContoh.penyedia);
    await ketukTeks('Diterima');
    await ketukTeks('Mulai kerjakan');
    await ketukTeks('Tandai sudah diserahkan');
    await tunggu(find.text('Menunggu konfirmasi Laras'));

    // Pelanggan membayar, mengonfirmasi, lalu mengulas.
    await sebagai(AkunContoh.pelanggan);
    await ketukTeks('Diserahkan');
    await ketukTeks('Bayar Rp21.000');
    await ketuk(find.widgetWithText(FilledButton, 'Bayar Rp21.000'));
    await ketukTeks('Simulasikan pembayaran');
    await tunggu(find.text('Pembayaran lunas'));
    await ketuk(find.widgetWithText(FilledButton, 'Selesai'));
    await ketukTeks('Sudah saya terima');
    await ketukTeks('Beri ulasan');
    await ketuk(find.byKey(const Key('bintang-5')));
    await ketukTeks('Kirim ulasan');
    await tunggu(find.text('Terima kasih sudah pakai DoIt.'));
    expect(find.text('Beri ulasan'), findsNothing);
    await tester.pumpAndSettle();
  });
}
