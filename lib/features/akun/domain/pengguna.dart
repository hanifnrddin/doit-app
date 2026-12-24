import 'package:doit_app/features/lokasi/domain/titik_lokasi.dart';
import 'package:flutter/foundation.dart';

/// Sisi app yang sedang dipakai. Satu akun bisa berganti-ganti peran.
enum Peran { pelanggan, penyedia }

/// Data akun yang hanya bisa dibaca pemiliknya.
@immutable
class Pengguna {
  const new({
    required this.id,
    required this.nama,
    required this.email,
    this.wa = '',
    this.izinkanWa = false,
    this.kos,
    this.fotoId,
  });

  factory dariMap(String id, Map<String, dynamic> m) {
    final kos = (m['kos'] as Map?)?.cast<String, dynamic>();
    return Pengguna(
      id: id,
      nama: m['nama'] as String? ?? '',
      email: m['email'] as String? ?? '',
      wa: m['wa'] as String? ?? '',
      izinkanWa: m['izinkanWa'] as bool? ?? false,
      kos: kos == null ? null : TitikLokasi.dariMap(kos),
      fotoId: m['fotoId'] as String?,
    );
  }

  final String id;
  final String nama;
  final String email;
  final String wa;
  final bool izinkanWa;
  final TitikLokasi? kos;
  final String? fotoId;

  /// Nama, nomor, dan lokasi kos wajib ada sebelum bisa memesan.
  bool get lengkap => nama.isNotEmpty && wa.isNotEmpty && kos != null;

  String get namaDepan => nama.split(' ').first;

  Map<String, dynamic> keMap() => {
    'nama': nama,
    'email': email,
    'wa': wa,
    'izinkanWa': izinkanWa,
    'kos': kos?.keMap(),
    'fotoId': fotoId,
  };

  Pengguna salin({
    String? nama,
    String? wa,
    bool? izinkanWa,
    TitikLokasi? kos,
    String? fotoId,
  }) => Pengguna(
    id: id,
    nama: nama ?? this.nama,
    email: email,
    wa: wa ?? this.wa,
    izinkanWa: izinkanWa ?? this.izinkanWa,
    kos: kos ?? this.kos,
    fotoId: fotoId ?? this.fotoId,
  );
}
