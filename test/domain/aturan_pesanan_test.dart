import 'package:doit_app/core/util/galat.dart';
import 'package:doit_app/features/lokasi/domain/titik_lokasi.dart';
import 'package:doit_app/features/pesanan/domain/aturan_pesanan.dart';
import 'package:doit_app/features/pesanan/domain/kategori_jasa.dart';
import 'package:doit_app/features/pesanan/domain/pesanan.dart';
import 'package:flutter_test/flutter_test.dart';

const _pelanggan = 'laras';
const _penyedia = 'salsa';
final _t0 = DateTime(2026, 12, 24, 10);
DateTime _menit(int n) => _t0.add(Duration(minutes: n));

Pesanan _baru({
  KategoriJasa kategori = KategoriJasa.laundry,
  double jumlah = 3,
  DateTime? jadwal,
}) => Pesanan(
  id: 'p1',
  kode: 'DO-TEST1',
  kategori: kategori,
  pelangganId: _pelanggan,
  pelangganNama: 'Laras',
  penyediaId: _penyedia,
  penyediaNama: 'Salsa',
  status: StatusPesanan.menunggu,
  jumlah: jumlah,
  tarifDasar: kategori.tarifDasar,
  hargaSatuan: kategori.hargaTengah,
  lokasi: const TitikLokasi(lat: 0, lng: 0, label: 'Kos'),
  jadwal: jadwal,
  dibuatPada: _t0,
  riwayat: [
    Peristiwa(jenis: JenisPeristiwa.dibuat, pada: _t0, oleh: _pelanggan),
  ],
);

Matcher get _dilarang => throwsA(isA<GalatDoIt>());

void main() {
  final diterima = _baru().terima(_penyedia, _menit(5));
  final dikerjakan = diterima.mulaiKerjakan(_penyedia, _menit(10));
  final diserahkan = dikerjakan.serahkan(_penyedia, _menit(60));

  group('Kedaluwarsa', () {
    test('tepat setelah 30 menit tanpa respons', () {
      final p = _baru();
      expect(p.padaWaktu(_menit(29)).status, StatusPesanan.menunggu);
      final lewat = p.padaWaktu(_menit(30));
      expect(lewat.status, StatusPesanan.kedaluwarsa);
      expect(lewat.berakhirPada, _menit(30));
      expect(lewat.riwayat.last.oleh, Peristiwa.sistem);
    });

    test('lebih cepat kalau jadwalnya lebih dulu tiba', () {
      final p = _baru(jadwal: _menit(12));
      expect(p.padaWaktu(_menit(11)).status, StatusPesanan.menunggu);
      expect(p.padaWaktu(_menit(12)).status, StatusPesanan.kedaluwarsa);
    });

    test('tidak bisa lagi diterima', () {
      expect(
        () => _baru().padaWaktu(_menit(31)).terima(_penyedia, _menit(31)),
        _dilarang,
      );
    });
  });

  group('Peran', () {
    test('Pelanggan tidak bisa menerima pesanannya sendiri', () {
      expect(() => _baru().terima(_pelanggan, _menit(1)), _dilarang);
    });

    test('Penyedia tidak bisa mengonfirmasi Selesai', () {
      expect(() => diserahkan.konfirmasi(_penyedia, _menit(61)), _dilarang);
    });

    test('orang lain tidak bisa membatalkan', () {
      expect(() => _baru().batalkan('orang', _menit(1), ''), _dilarang);
    });
  });

  group('Koreksi Jumlah', () {
    test('yang menaikkan biaya menunggu persetujuan dan menahan pekerjaan', () {
      final p = diterima.koreksiJumlah(_penyedia, _menit(6), 5);
      expect(p.menungguPersetujuan, isTrue);
      expect(p.biayaAkhir, 21000);
      expect(p.biayaKoreksi, 33000);
      expect(() => p.mulaiKerjakan(_penyedia, _menit(7)), _dilarang);

      final setuju = p.setujuiKoreksi(_pelanggan, _menit(8));
      expect(setuju.biayaAkhir, 33000);
      expect(setuju.estimasiBiaya, 21000);
      expect(
        setuju.mulaiKerjakan(_penyedia, _menit(9)).status,
        StatusPesanan.dikerjakan,
      );
    });

    test('yang menurunkan biaya langsung berlaku', () {
      final p = diterima.koreksiJumlah(_penyedia, _menit(6), 2);
      expect(p.menungguPersetujuan, isFalse);
      expect(p.biayaAkhir, 15000);
    });

    test('hanya sekali', () {
      final p = diterima.koreksiJumlah(_penyedia, _menit(6), 2);
      expect(() => p.koreksiJumlah(_penyedia, _menit(7), 4), _dilarang);
    });

    test('tidak ada untuk Jasa Masak', () {
      final masak = _baru(kategori: KategoriJasa.masak)
          .terima(_penyedia, _menit(1));
      expect(() => masak.koreksiJumlah(_penyedia, _menit(2), 5), _dilarang);
    });

    test('tidak bisa setelah dikerjakan', () {
      expect(
        () => dikerjakan.koreksiJumlah(_penyedia, _menit(11), 5),
        _dilarang,
      );
    });
  });

  group('Pembatalan', () {
    test('Pelanggan bebas membatalkan sebelum dikerjakan', () {
      expect(
        diterima.batalkan(_pelanggan, _menit(6), '').status,
        StatusPesanan.dibatalkan,
      );
    });

    test('Penyedia wajib memberi alasan', () {
      expect(() => diterima.batalkan(_penyedia, _menit(6), ' '), _dilarang);
      expect(
        diterima.batalkan(_penyedia, _menit(6), 'Motor mogok').alasan,
        'Motor mogok',
      );
    });

    test('tidak bisa setelah dikerjakan', () {
      expect(() => dikerjakan.batalkan(_pelanggan, _menit(11), ''), _dilarang);
    });
  });

  group('Pembayaran', () {
    test('baru dibuka setelah dikerjakan', () {
      expect(
        () => diterima.pilihMetode(_pelanggan, MetodeBayar.qris),
        _dilarang,
      );
      expect(dikerjakan.bisaDibayar, isTrue);
    });

    test('online harus Lunas sebelum dikonfirmasi', () {
      final p = diserahkan.pilihMetode(_pelanggan, MetodeBayar.qris);
      expect(() => p.konfirmasi(_pelanggan, _menit(70)), _dilarang);
      final lunas = p.lunasLewatGateway(_menit(65), MetodeBayar.qris);
      expect(
        lunas.konfirmasi(_pelanggan, _menit(70)).status,
        StatusPesanan.selesai,
      );
    });

    test('Tunai bisa Selesai tanpa Lunas, lalu dilunasi belakangan', () {
      final p = diserahkan
          .pilihMetode(_pelanggan, MetodeBayar.tunai)
          .konfirmasi(_pelanggan, _menit(70));
      expect(p.status, StatusPesanan.selesai);
      expect(p.lunas, isFalse);
      expect(p.tandaiLunasTunai(_penyedia, _menit(90)).lunas, isTrue);
    });

    test('Penyedia tidak bisa menandai lunas pembayaran online', () {
      final p = dikerjakan.pilihMetode(_pelanggan, MetodeBayar.ewallet);
      expect(() => p.tandaiLunasTunai(_penyedia, _menit(20)), _dilarang);
    });

    test('tidak bisa dibayar dua kali', () {
      final p = dikerjakan.lunasLewatGateway(_menit(20), MetodeBayar.qris);
      expect(
        () => p.lunasLewatGateway(_menit(21), MetodeBayar.qris),
        _dilarang,
      );
    });
  });

  test('otomatis Selesai 24 jam setelah Diserahkan tanpa menjadi Lunas', () {
    final batas = _menit(60).add(batasKonfirmasi);
    expect(
      diserahkan.padaWaktu(batas.subtract(const Duration(seconds: 1))).status,
      StatusPesanan.diserahkan,
    );
    final p = diserahkan.padaWaktu(batas);
    expect(p.status, StatusPesanan.selesai);
    expect(p.lunas, isFalse);
  });

  group('Chat', () {
    test('terbuka sejak Diterima sampai 24 jam setelah berakhir', () {
      expect(_baru().chatTerbuka(_menit(1)), isFalse);
      expect(diterima.chatTerbuka(_menit(6)), isTrue);
      final batal = diterima.batalkan(_pelanggan, _menit(6), '');
      expect(batal.chatTerbuka(_menit(7)), isTrue);
      expect(batal.chatTerbuka(_menit(6).add(batasChat)), isFalse);
    });

    test('tidak pernah terbuka kalau pesanan ditolak', () {
      final p = _baru().tolak(_penyedia, _menit(2), 'Penuh');
      expect(p.chatTerbuka(_menit(3)), isFalse);
    });
  });

  test('bolak-balik ke Map tidak mengubah pesanan', () {
    final p = diserahkan.lunasLewatGateway(_menit(65), MetodeBayar.qris);
    final ulang = Pesanan.dariMap(p.id, p.keMap());
    expect('${ulang.keMap()}', '${p.keMap()}');
  });
}
