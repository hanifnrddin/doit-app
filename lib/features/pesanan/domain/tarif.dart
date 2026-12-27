import 'package:doit_app/features/pesanan/domain/kategori_jasa.dart';
import 'package:flutter/foundation.dart';

/// Tarif Dasar + Harga Satuan × jumlah, dibulatkan ke ratusan terdekat.
/// Rumusnya harus sama dengan `biayaAkhir` di Worker.
int hitungBiaya({
  required int tarifDasar,
  required int hargaSatuan,
  required double jumlah,
}) => ((tarifDasar + hargaSatuan * jumlah) / 100).round() * 100;

/// Aturan harga satu Kategori Jasa yang ditentukan Admin.
@immutable
class Tarif {
  const new({
    required this.tarifDasar,
    required this.hargaMin,
    required this.hargaMaks,
    this.buka = true,
  });

  /// Berlaku selama Admin belum mengubahnya.
  factory bawaan(KategoriJasa k) => Tarif(
    tarifDasar: k.tarifDasar,
    hargaMin: k.hargaMin,
    hargaMaks: k.hargaMaks,
  );

  /// Kelipatan harga di semua pengatur harga.
  static const langkah = 500;

  final int tarifDasar;
  final int hargaMin;
  final int hargaMaks;

  /// Jasa yang ditutup Admin tidak bisa dipesan maupun ditawarkan.
  final bool buka;

  bool dalamRentang(int harga) => harga >= hargaMin && harga <= hargaMaks;

  /// Harga lama yang keluar dari rentang baru digeser ke batas terdekat.
  int sesuaikan(int harga) => harga.clamp(hargaMin, hargaMaks);

  /// Harga awal yang disarankan untuk Penyedia baru.
  int saran(KategoriJasa k) => dalamRentang(k.hargaTengah)
      ? k.hargaTengah
      : ((hargaMin + hargaMaks) / 2 / langkah).round() * langkah;

  bool get sah => tarifDasar >= 0 && hargaMin > 0 && hargaMaks >= hargaMin;

  Map<String, dynamic> keMap() => {
    'tarifDasar': tarifDasar,
    'hargaMin': hargaMin,
    'hargaMaks': hargaMaks,
    'buka': buka,
  };

  Tarif salin({int? tarifDasar, int? hargaMin, int? hargaMaks, bool? buka}) =>
      Tarif(
        tarifDasar: tarifDasar ?? this.tarifDasar,
        hargaMin: hargaMin ?? this.hargaMin,
        hargaMaks: hargaMaks ?? this.hargaMaks,
        buka: buka ?? this.buka,
      );
}

typedef DaftarTarif = Map<KategoriJasa, Tarif>;

DaftarTarif tarifDariMap(Map<String, dynamic>? m) => {
  for (final k in KategoriJasa.values)
    k: switch (m?[k.name]) {
      final Map<dynamic, dynamic> t => Tarif(
        tarifDasar: (t['tarifDasar'] as num).toInt(),
        hargaMin: (t['hargaMin'] as num).toInt(),
        hargaMaks: (t['hargaMaks'] as num).toInt(),
        buka: t['buka'] as bool? ?? true,
      ),
      _ => Tarif.bawaan(k),
    },
};
