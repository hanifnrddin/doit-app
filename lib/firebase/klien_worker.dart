import 'dart:convert';

import 'package:doit_app/core/util/galat.dart';
import 'package:doit_app/features/foto/data/penyimpanan_foto.dart';
import 'package:doit_app/features/notifikasi/data/pengabar.dart';
import 'package:doit_app/features/pembayaran/data/gerbang_pembayaran.dart';
import 'package:doit_app/features/pesanan/domain/pesanan.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

/// Memanggil Cloudflare Worker atas nama pengguna yang sedang masuk.
class KlienWorker {
  new({required String alamat, required this.token, http.Client? klien})
    : _alamat = Uri.parse(alamat),
      _klien = klien ?? http.Client();

  final Uri _alamat;
  final Future<String?> Function() token;
  final http.Client _klien;

  static const _batas = Duration(seconds: 20);

  Future<http.Response> _kirim(
    String metode,
    String jalur, {
    Uint8List? isi,
    String? jenis,
  }) async {
    final permintaan = http.Request(metode, _alamat.resolve(jalur))
      ..headers['Authorization'] = 'Bearer ${await token() ?? ''}';
    if (jenis != null) permintaan.headers['Content-Type'] = jenis;
    if (isi != null) permintaan.bodyBytes = isi;
    return await http.Response.fromStream(
      await _klien.send(permintaan).timeout(_batas),
    );
  }

  Future<Map<String, dynamic>> pos(
    String jalur,
    Map<String, dynamic> isi,
  ) async => _json(
    await _kirim(
      'POST',
      jalur,
      isi: utf8.encode(jsonEncode(isi)),
      jenis: 'application/json',
    ),
  );

  Future<Map<String, dynamic>> unggah(String jalur, Uint8List isi) async =>
      _json(await _kirim('POST', jalur, isi: isi, jenis: 'image/jpeg'));

  Future<Uint8List?> unduh(String jalur) async {
    final r = await _kirim('GET', jalur);
    if (r.statusCode == 404) return null;
    if (r.statusCode != 200) _json(r);
    return r.bodyBytes;
  }

  Future<void> hapus(String jalur) async {
    final r = await _kirim('DELETE', jalur);
    if (r.statusCode != 204) _json(r);
  }

  static Map<String, dynamic> _json(http.Response r) {
    Object? isi;
    try {
      isi = jsonDecode(r.body);
    } on FormatException {
      isi = null;
    }
    if (r.statusCode < 300 && isi is Map<String, dynamic>) return isi;
    final galat = isi is Map ? isi['galat'] : null;
    throw GalatDoIt(
      galat is String ? galat : 'Server sedang bermasalah. Coba lagi sebentar.',
    );
  }
}

class FotoWorker implements PenyimpananFoto {
  const new(this._klien);

  final KlienWorker _klien;

  @override
  Future<String> simpan(String uid, JenisFoto jenis, Uint8List isi) async =>
      (await _klien.unggah('/foto/${jenis.name}', isi))['id'] as String;

  @override
  Future<Uint8List?> muat(String id) => _klien.unduh('/foto/$id');

  @override
  Future<void> hapus(String id) => _klien.hapus('/foto/$id');
}

class GerbangMidtrans implements GerbangPembayaran {
  const new(this._klien);

  final KlienWorker _klien;

  @override
  bool get simulasi => false;

  @override
  Future<Uri?> mulai(Pesanan pesanan, MetodeBayar metode) async {
    final balasan = await _klien.pos('/bayar', {
      'pesananId': pesanan.id,
      'metode': metode.name,
    });
    return Uri.parse(balasan['alamat'] as String);
  }

  @override
  Future<void> periksa(Pesanan pesanan, MetodeBayar metode) async {
    final balasan = await _klien.pos('/bayar/periksa', {
      'pesananId': pesanan.id,
    });
    if (balasan['lunas'] != true) {
      throw const GalatDoIt(
        'Pembayarannya belum masuk. Tunggu sebentar, lalu cek lagi.',
      );
    }
  }
}

class PengabarWorker implements Pengabar {
  const new(this._klien);

  final KlienWorker _klien;

  @override
  Future<void> kabari(String pesananId, {bool chat = false}) async {
    try {
      await _klien.pos('/kabar', {'pesananId': pesananId, 'chat': chat});
    } on Object catch (e) {
      // Pesanannya sudah tersimpan; lawannya tetap melihatnya di dalam app.
      debugPrint('Notifikasi tidak terkirim: $e');
    }
  }
}
