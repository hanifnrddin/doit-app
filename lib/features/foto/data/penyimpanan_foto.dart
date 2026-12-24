import 'dart:convert';

import 'package:doit_app/core/data/gudang_data.dart';
import 'package:doit_app/core/util/galat.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:image/image.dart' as img;

enum JenisFoto {
  /// Bisa dilihat semua pengguna.
  profil(sisiMaks: 480),

  /// Hanya bisa dilihat pemiliknya dan Admin.
  ktm(sisiMaks: 1100);

  new({required this.sisiMaks});

  final int sisiMaks;
}

/// Tempat menyimpan foto. Lihat ADR 0001: di produksi memakai Workers KV,
/// dan bisa dipindah tanpa mengubah layar.
abstract interface class PenyimpananFoto {
  /// Mengembalikan id foto, yang diawali nama jenisnya.
  Future<String> simpan(String uid, JenisFoto jenis, Uint8List isi);
  Future<Uint8List?> muat(String id);
  Future<void> hapus(String id);
}

class FotoDemo implements PenyimpananFoto {
  const new(this._gudang);

  final GudangData _gudang;

  @override
  Future<String> simpan(String uid, JenisFoto jenis, Uint8List isi) async {
    final id = '${jenis.name}-$uid-${_gudang.idBaru()}';
    await _gudang.tulis('foto/$id', {'isi': base64Encode(isi)});
    return id;
  }

  @override
  Future<Uint8List?> muat(String id) async {
    final data = await _gudang.baca('foto/$id');
    return data == null ? null : base64Decode(data['isi'] as String);
  }

  @override
  Future<void> hapus(String id) => _gudang.hapus('foto/$id');
}

final penyimpananFotoProvider = Provider<PenyimpananFoto>(
  (ref) => FotoDemo(ref.watch(gudangProvider)),
);

final FutureProviderFamily<Uint8List?, String> fotoProvider =
    FutureProvider.family<Uint8List?, String>(
      (ref, id) => ref.watch(penyimpananFotoProvider).muat(id),
    );

/// Mengecilkan foto sebelum diunggah. Data lokasi di dalam foto ikut hilang.
Future<Uint8List> kecilkanFoto(Uint8List asli, JenisFoto jenis) =>
    compute(_kecilkan, (asli, jenis.sisiMaks));

Uint8List _kecilkan((Uint8List, int) masukan) {
  final (asli, sisi) = masukan;
  final terbaca = img.decodeImage(asli);
  if (terbaca == null) {
    throw const GalatDoIt('Foto tidak terbaca. Coba pilih foto lain.');
  }
  final tegak = img.bakeOrientation(terbaca);
  final kecil = tegak.width >= tegak.height
      ? img.copyResize(tegak, width: tegak.width > sisi ? sisi : tegak.width)
      : img.copyResize(
          tegak,
          height: tegak.height > sisi ? sisi : tegak.height,
        );
  return img.encodeJpg(kecil..exif = img.ExifData(), quality: 78);
}
