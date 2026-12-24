import 'package:doit_app/features/pesanan/domain/kategori_jasa.dart';
import 'package:flutter/foundation.dart';

/// Penilaian Pelanggan untuk satu pesanan yang Selesai. Id-nya sama dengan
/// id pesanan, jadi satu pesanan hanya bisa diulas sekali.
@immutable
class Ulasan {
  const new({
    required this.id,
    required this.penyediaId,
    required this.pelangganId,
    required this.pelangganNama,
    required this.kategori,
    required this.bintang,
    required this.komentar,
    required this.pada,
  });

  factory dariMap(String id, Map<String, dynamic> m) => Ulasan(
    id: id,
    penyediaId: m['penyediaId'] as String,
    pelangganId: m['pelangganId'] as String,
    pelangganNama: m['pelangganNama'] as String,
    kategori: KategoriJasa.values.byName(m['kategori'] as String),
    bintang: (m['bintang'] as num).toInt(),
    komentar: m['komentar'] as String? ?? '',
    pada: m['pada'] as DateTime,
  );

  final String id;
  final String penyediaId;
  final String pelangganId;
  final String pelangganNama;
  final KategoriJasa kategori;
  final int bintang;
  final String komentar;
  final DateTime pada;

  Map<String, dynamic> keMap() => {
    'penyediaId': penyediaId,
    'pelangganId': pelangganId,
    'pelangganNama': pelangganNama,
    'kategori': kategori.name,
    'bintang': bintang,
    'komentar': komentar,
    'pada': pada,
  };
}
