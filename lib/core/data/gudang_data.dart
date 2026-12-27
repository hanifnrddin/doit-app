import 'package:flutter_riverpod/flutter_riverpod.dart';

typedef Data = Map<String, dynamic>;
typedef Dokumen = ({String id, Data data});

/// Penyaring sederhana yang didukung mode demo dan Firestore tanpa indeks
/// gabungan. Pengurutan dilakukan di app.
sealed class Saringan {
  const new(this.kolom, this.nilai);

  final String kolom;
  final Object nilai;
}

class Sama extends Saringan {
  const new(super.kolom, super.nilai);
}

class Berisi extends Saringan {
  const new(super.kolom, super.nilai);
}

abstract interface class Transaksi {
  Future<Data?> baca(String jalur);
  void tulis(String jalur, Data data);
  void perbarui(String jalur, Data data);
  void hapus(String jalur);
}

/// Penyimpanan dokumen di balik semua repository.
///
/// Aturan bisnis ditulis sekali di repository, lalu berjalan di atas memori
/// (mode demo) atau Firestore. Tanggal selalu berupa [DateTime].
abstract interface class GudangData {
  String idBaru();
  Future<Data?> baca(String jalur);
  Stream<Data?> pantau(String jalur);

  /// Dengan [terbaru], hasilnya diurutkan turun menurut kolom tanggal itu.
  Stream<List<Dokumen>> pantauKoleksi(
    String koleksi, {
    Saringan? saringan,
    String? terbaru,
    int batas = 200,
  });
  Future<void> tulis(String jalur, Data data);
  Future<void> perbarui(String jalur, Data data);
  Future<void> hapus(String jalur);
  Future<T> transaksi<T>(Future<T> Function(Transaksi t) kerja);
}

/// Diisi di `main.dart` sesuai mode yang dipakai.
final gudangProvider = Provider<GudangData>(
  (ref) => throw UnimplementedError('gudangProvider belum diisi'),
);
