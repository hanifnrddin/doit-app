import 'package:doit_app/features/lokasi/domain/titik_lokasi.dart';
import 'package:doit_app/features/pesanan/domain/kategori_jasa.dart';
import 'package:doit_app/features/pesanan/domain/tarif.dart';
import 'package:flutter/foundation.dart';

Map<String, int> hargaKeMap(Map<KategoriJasa, int> harga) => {
  for (final e in harga.entries) e.key.name: e.value,
};

Map<KategoriJasa, int> hargaDariMap(Object? mentah) => {
  for (final e in ((mentah as Map?) ?? const {}).entries)
    KategoriJasa.values.byName(e.key as String): (e.value as num).toInt(),
};

/// Profil Penyedia yang bisa dibaca semua pengguna.
@immutable
class Penyedia {
  const new({
    required this.id,
    required this.nama,
    required this.kampus,
    required this.bio,
    required this.kos,
    required this.harga,
    this.siap = false,
    this.jumlahBintang = 0,
    this.jumlahUlasan = 0,
    this.fotoId,
  });

  factory dariMap(String id, Map<String, dynamic> m) => Penyedia(
    id: id,
    nama: m['nama'] as String,
    kampus: m['kampus'] as String? ?? '',
    bio: m['bio'] as String? ?? '',
    kos: TitikLokasi.dariMap((m['kos'] as Map).cast<String, dynamic>()),
    harga: hargaDariMap(m['harga']),
    siap: m['siap'] as bool? ?? false,
    jumlahBintang: (m['jumlahBintang'] as num? ?? 0).toInt(),
    jumlahUlasan: (m['jumlahUlasan'] as num? ?? 0).toInt(),
    fotoId: m['fotoId'] as String?,
  );

  final String id;
  final String nama;
  final String kampus;
  final String bio;

  /// Sudah disamarkan, lihat [TitikLokasi.disamarkan].
  final TitikLokasi kos;

  /// Harga Satuan untuk tiap jasa yang ditawarkan.
  final Map<KategoriJasa, int> harga;
  final bool siap;
  final int jumlahBintang;
  final int jumlahUlasan;
  final String? fotoId;

  /// Yang dilihat Pelanggan: tanpa jasa yang ditutup Admin, dan harga di luar
  /// rentang digeser ke batasnya.
  Penyedia denganTarif(DaftarTarif tarif) => Penyedia(
    id: id,
    nama: nama,
    kampus: kampus,
    bio: bio,
    kos: kos,
    harga: {
      for (final e in harga.entries)
        if (tarif[e.key]!.buka) e.key: tarif[e.key]!.sesuaikan(e.value),
    },
    siap: siap,
    jumlahBintang: jumlahBintang,
    jumlahUlasan: jumlahUlasan,
    fotoId: fotoId,
  );

  double? get rating => jumlahUlasan == 0 ? null : jumlahBintang / jumlahUlasan;

  Map<String, dynamic> keMap() => {
    'nama': nama,
    'kampus': kampus,
    'bio': bio,
    'kos': kos.keMap(),
    'harga': hargaKeMap(harga),
    'siap': siap,
    'jumlahBintang': jumlahBintang,
    'jumlahUlasan': jumlahUlasan,
    'fotoId': fotoId,
  };
}

enum StatusPendaftaran { menunggu, disetujui, ditolak }

@immutable
class PendaftaranPenyedia {
  const new({
    required this.id,
    required this.nama,
    required this.nim,
    required this.kampus,
    required this.jurusan,
    required this.bio,
    required this.kos,
    required this.harga,
    required this.dibuatPada,
    this.fotoKtmId,
    this.fotoId,
    this.status = StatusPendaftaran.menunggu,
    this.alasan = '',
  });

  factory dariMap(String id, Map<String, dynamic> m) => PendaftaranPenyedia(
    id: id,
    nama: m['nama'] as String,
    nim: m['nim'] as String,
    kampus: m['kampus'] as String,
    jurusan: m['jurusan'] as String? ?? '',
    bio: m['bio'] as String? ?? '',
    kos: TitikLokasi.dariMap((m['kos'] as Map).cast<String, dynamic>()),
    harga: hargaDariMap(m['harga']),
    dibuatPada: m['dibuatPada'] as DateTime,
    fotoKtmId: m['fotoKtmId'] as String?,
    fotoId: m['fotoId'] as String?,
    status: StatusPendaftaran.values.byName(m['status'] as String),
    alasan: m['alasan'] as String? ?? '',
  );

  /// Sama dengan id pengguna yang mendaftar.
  final String id;
  final String nama;
  final String nim;
  final String kampus;
  final String jurusan;
  final String bio;
  final TitikLokasi kos;
  final Map<KategoriJasa, int> harga;
  final DateTime dibuatPada;
  final String? fotoKtmId;
  final String? fotoId;
  final StatusPendaftaran status;
  final String alasan;

  Map<String, dynamic> keMap() => {
    'nama': nama,
    'nim': nim,
    'kampus': kampus,
    'jurusan': jurusan,
    'bio': bio,
    'kos': kos.keMap(),
    'harga': hargaKeMap(harga),
    'dibuatPada': dibuatPada,
    'fotoKtmId': fotoKtmId,
    'fotoId': fotoId,
    'status': status.name,
    'alasan': alasan,
  };
}
