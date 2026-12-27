import 'package:doit_app/features/lokasi/domain/titik_lokasi.dart';
import 'package:doit_app/features/pesanan/domain/kategori_jasa.dart';
import 'package:doit_app/features/pesanan/domain/tarif.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('hitungBiaya', () {
    test('laundry 3 kg menjadi Rp21.000 dan 5 kg menjadi Rp33.000', () {
      int biaya(double kg) =>
          hitungBiaya(tarifDasar: 3000, hargaSatuan: 6000, jumlah: kg);
      expect(biaya(3), 21000);
      expect(biaya(5), 33000);
    });

    test('dibulatkan ke ratusan terdekat', () {
      expect(
        hitungBiaya(tarifDasar: 3000, hargaSatuan: 6500, jumlah: 4.3),
        31000,
      );
    });
  });

  test('harga di luar rentang DoIt ditolak', () {
    expect(Tarif.bawaan(KategoriJasa.antarJemput).dalamRentang(1999), isFalse);
    expect(Tarif.bawaan(KategoriJasa.antarJemput).dalamRentang(2000), isTrue);
    expect(Tarif.bawaan(KategoriJasa.antarJemput).dalamRentang(4000), isTrue);
    expect(Tarif.bawaan(KategoriJasa.antarJemput).dalamRentang(4001), isFalse);
  });

  group('jarak', () {
    const kos = TitikLokasi(lat: -7.7713, lng: 110.3775, label: 'Kos');
    const stasiun = TitikLokasi(lat: -7.7891, lng: 110.3636, label: 'Stasiun');

    test('haversine sekitar 2,5 km', () {
      expect(jarakLurusKm(kos, stasiun), closeTo(2.5, 0.05));
      expect(jarakLurusKm(kos, kos), 0);
    });

    test('perkiraan perjalanan memakai kelipatan 0,5 dan minimal 1 km', () {
      expect(perkiraanKmPerjalanan(kos, stasiun), 3.5);
      expect(perkiraanKmPerjalanan(kos, kos), 1);
    });

    test('lokasi publik disamarkan dan tanpa detail alamat', () {
      const asli = TitikLokasi(
        lat: -7.771349,
        lng: 110.377512,
        label: 'Kos Melati',
        detail: 'kamar 12',
      );
      final publik = asli.disamarkan;
      expect(publik.lat, -7.771);
      expect(publik.lng, 110.378);
      expect(publik.detail, isEmpty);
    });
  });
}
