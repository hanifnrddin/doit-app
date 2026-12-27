import 'package:doit_app/features/admin/domain/ringkasan.dart';
import 'package:doit_app/features/lokasi/domain/titik_lokasi.dart';
import 'package:doit_app/features/pesanan/domain/aturan_pesanan.dart';
import 'package:doit_app/features/pesanan/domain/kategori_jasa.dart';
import 'package:doit_app/features/pesanan/domain/pesanan.dart';
import 'package:doit_app/features/pesanan/domain/tarif.dart';
import 'package:flutter_test/flutter_test.dart';

final _kini = DateTime(2026, 12, 24, 10);

Pesanan _pesanan(StatusPesanan status, {DateTime? lunas, DateTime? dibuat}) =>
    Pesanan(
      id: 'x',
      kode: 'DO-1',
      kategori: KategoriJasa.laundry,
      pelangganId: 'laras',
      pelangganNama: 'Laras',
      penyediaId: 'salsa',
      penyediaNama: 'Salsa',
      status: status,
      jumlah: 5,
      tarifDasar: 3000,
      hargaSatuan: 6000,
      lokasi: const TitikLokasi(lat: 0, lng: 0, label: 'Kos'),
      dibuatPada: dibuat ?? _kini,
      lunasPada: lunas,
    );

void main() {
  test('ringkasan memisahkan yang berjalan, gagal, dan belum lunas', () {
    final r = Ringkasan.hitung([
      _pesanan(StatusPesanan.dikerjakan),
      _pesanan(StatusPesanan.selesai),
      _pesanan(StatusPesanan.selesai, lunas: _kini),
      _pesanan(
        StatusPesanan.selesai,
        lunas: _kini.subtract(const Duration(days: 8)),
        dibuat: _kini.subtract(const Duration(days: 8)),
      ),
      _pesanan(StatusPesanan.ditolak),
    ], _kini);
    expect(r.berjalan, 1);
    expect(r.hariIni, 4);
    expect((r.belumLunas, r.nilaiBelumLunas), (1, 33000));
    expect(r.persenGagal, 25);
    expect(r.totalMinggu, 33000);
    expect(r.mingguan, hasLength(7));
    expect(r.mingguan.last.jumlah, 33000);
  });

  test('tarif baru tidak mengubah pesanan lama', () {
    expect(_pesanan(StatusPesanan.menunggu).biayaAkhir, 33000);
  });

  test('harga di luar rentang digeser ke batas terdekat', () {
    const t = Tarif(tarifDasar: 0, hargaMin: 5000, hargaMaks: 7000);
    expect([4000, 6000, 9000].map(t.sesuaikan), [5000, 6000, 7000]);
    expect(t.salin(hargaMin: 8000).sah, isFalse);
  });

  test('Admin wajib memberi alasan dan tidak membatalkan yang lunas', () {
    final p = _pesanan(StatusPesanan.dikerjakan);
    expect(() => p.batalkanOlehAdmin('bos', _kini, ' '), throwsException);
    final batal = p.batalkanOlehAdmin('bos', _kini, 'Penipuan');
    expect(batal.status, StatusPesanan.dibatalkan);
    expect(batal.riwayat.last.oleh, 'bos');
    final lunas = p.salin(lunasPada: _kini);
    expect(
      () => lunas.batalkanOlehAdmin('bos', _kini, 'Penipuan'),
      throwsException,
    );
    expect(
      lunas.selesaikanOlehAdmin('bos', _kini).status,
      StatusPesanan.selesai,
    );
  });
}
