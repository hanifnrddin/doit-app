import 'package:doit_app/features/pesanan/domain/pesanan.dart';
import 'package:flutter/foundation.dart';

/// Ringkasan uang seorang Penyedia. DoIt tidak mengambil komisi, jadi Biaya
/// Akhir sepenuhnya milik Penyedia.
@immutable
class Pendapatan {
  const new({
    required this.diterima,
    required this.belumLunas,
    required this.mingguan,
    required this.jumlahSelesai,
  });

  factory hitung(List<Pesanan> semua, String uid, DateTime kini) {
    final milik = [
      for (final p in semua)
        if (p.penyediaId == uid && p.status == StatusPesanan.selesai) p,
    ];
    final hariIni = DateTime(kini.year, kini.month, kini.day);
    final hari = [
      for (var i = 6; i >= 0; i--)
        DateTime(hariIni.year, hariIni.month, hariIni.day - i),
    ];
    int jumlah(Iterable<Pesanan> p) => p.fold(0, (n, x) => n + x.biayaAkhir);
    return Pendapatan(
      diterima: jumlah(milik.where((p) => p.lunas)),
      belumLunas: jumlah(milik.where((p) => !p.lunas)),
      jumlahSelesai: milik.length,
      mingguan: [
        for (final h in hari)
          (
            hari: h,
            jumlah: jumlah(
              milik.where((p) {
                final l = p.lunasPada;
                return l != null &&
                    l.year == h.year &&
                    l.month == h.month &&
                    l.day == h.day;
              }),
            ),
          ),
      ],
    );
  }

  final int diterima;
  final int belumLunas;
  final int jumlahSelesai;

  /// Tujuh hari terakhir berdasarkan tanggal lunas, terlama dulu.
  final List<({DateTime hari, int jumlah})> mingguan;

  int get totalMinggu => mingguan.fold(0, (n, h) => n + h.jumlah);
}
