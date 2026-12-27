import 'package:doit_app/features/pesanan/domain/pesanan.dart';
import 'package:flutter/foundation.dart';

typedef NilaiHarian = ({DateTime hari, int jumlah});

/// Keadaan DoIt secara keseluruhan untuk halaman depan Admin.
@immutable
class Ringkasan {
  const new({
    required this.berjalan,
    required this.hariIni,
    required this.belumLunas,
    required this.nilaiBelumLunas,
    required this.persenGagal,
    required this.mingguan,
  });

  factory hitung(List<Pesanan> semua, DateTime kini) {
    final awalHari = DateTime(kini.year, kini.month, kini.day);
    bool pada(DateTime? t, DateTime hari) =>
        t != null &&
        t.year == hari.year &&
        t.month == hari.month &&
        t.day == hari.day;
    final belumLunas = [
      for (final p in semua)
        if (p.status == StatusPesanan.selesai && !p.lunas) p,
    ];
    final berakhir = semua.where((p) => p.status.berakhir).length;
    final gagal = semua.where((p) => p.status.gagal).length;
    return Ringkasan(
      berjalan: semua.where((p) => !p.status.berakhir).length,
      hariIni: semua.where((p) => pada(p.dibuatPada, awalHari)).length,
      belumLunas: belumLunas.length,
      nilaiBelumLunas: belumLunas.fold(0, (n, p) => n + p.biayaAkhir),
      persenGagal: berakhir == 0 ? 0 : (gagal * 100 / berakhir).round(),
      mingguan: [
        for (var i = 6; i >= 0; i--)
          () {
            final hari = DateTime(
              awalHari.year,
              awalHari.month,
              awalHari.day - i,
            );
            return (
              hari: hari,
              jumlah: semua
                  .where((p) => pada(p.lunasPada, hari))
                  .fold(0, (n, p) => n + p.biayaAkhir),
            );
          }(),
      ],
    );
  }

  final int berjalan;

  /// Pesanan yang dibuat hari ini.
  final int hariIni;
  final int belumLunas;
  final int nilaiBelumLunas;

  /// Ditolak, dibatalkan, dan kedaluwarsa dibanding semua yang berakhir.
  final int persenGagal;

  /// Pembayaran lunas tujuh hari terakhir, terlama dulu.
  final List<NilaiHarian> mingguan;

  int get totalMinggu => mingguan.fold(0, (n, h) => n + h.jumlah);
}
