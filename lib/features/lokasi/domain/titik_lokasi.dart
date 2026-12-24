import 'dart:math';

import 'package:flutter/foundation.dart';

/// Posisi di peta beserta detail alamat yang ditulis pengguna.
@immutable
class TitikLokasi {
  const new({
    required this.lat,
    required this.lng,
    required this.label,
    this.detail = '',
  });

  factory dariMap(Map<String, dynamic> m) => TitikLokasi(
    lat: (m['lat'] as num).toDouble(),
    lng: (m['lng'] as num).toDouble(),
    label: m['label'] as String? ?? '',
    detail: m['detail'] as String? ?? '',
  );

  final double lat;
  final double lng;

  /// Nama singkat, misalnya "Kos Melati".
  final String label;

  /// Petunjuk tambahan, misalnya "kamar 12, pagar hijau".
  final String detail;

  String get teks => detail.isEmpty ? label : '$label, $detail';

  /// Dibulatkan ke sekitar 100 meter supaya posisi kos tidak bocor saat
  /// dibaca umum.
  TitikLokasi get disamarkan => TitikLokasi(
    lat: (lat * 1000).round() / 1000,
    lng: (lng * 1000).round() / 1000,
    label: label,
  );

  Map<String, dynamic> keMap() => {
    'lat': lat,
    'lng': lng,
    'label': label,
    'detail': detail,
  };

  TitikLokasi salin({String? label, String? detail}) => TitikLokasi(
    lat: lat,
    lng: lng,
    label: label ?? this.label,
    detail: detail ?? this.detail,
  );

  @override
  bool operator ==(Object other) =>
      other is TitikLokasi &&
      other.lat == lat &&
      other.lng == lng &&
      other.label == label &&
      other.detail == detail;

  @override
  int get hashCode => Object.hash(lat, lng, label, detail);
}

/// Jarak garis lurus (haversine) dalam kilometer.
double jarakLurusKm(TitikLokasi a, TitikLokasi b) {
  double rad(double derajat) => derajat * pi / 180;
  final dLat = rad(b.lat - a.lat);
  final dLng = rad(b.lng - a.lng);
  final h =
      pow(sin(dLat / 2), 2) +
      cos(rad(a.lat)) * cos(rad(b.lat)) * pow(sin(dLng / 2), 2);
  return 2 * 6371 * asin(min(1, sqrt(h)));
}

/// Jalan hampir selalu lebih panjang dari garis lurus.
const faktorJalan = 1.3;

/// Perkiraan km perjalanan, dibulatkan ke atas per 0,5 km, minimal 1 km.
double perkiraanKmPerjalanan(TitikLokasi a, TitikLokasi b) =>
    max(1, (jarakLurusKm(a, b) * faktorJalan * 2).ceil() / 2);
