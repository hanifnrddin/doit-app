import 'package:doit_app/features/pesanan/data/pesanan_repository.dart';
import 'package:doit_app/features/pesanan/domain/aturan_pesanan.dart';
import 'package:doit_app/features/pesanan/domain/pesanan.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Payment gateway di balik layar pembayaran.
abstract interface class GerbangPembayaran {
  /// `true` kalau pembayarannya ditiru di dalam app.
  bool get simulasi;

  /// Membuat transaksi dan mengembalikan halaman pembayarannya, atau `null`
  /// kalau [simulasi].
  Future<Uri?> mulai(Pesanan pesanan, MetodeBayar metode);

  /// Memastikan status terbaru setelah pengguna kembali dari halaman bayar.
  Future<void> periksa(Pesanan pesanan, MetodeBayar metode);
}

class GerbangSimulasi implements GerbangPembayaran {
  const new(this._pesanan);

  final PesananRepository _pesanan;

  @override
  bool get simulasi => true;

  @override
  Future<Uri?> mulai(Pesanan pesanan, MetodeBayar metode) async => null;

  @override
  Future<void> periksa(Pesanan pesanan, MetodeBayar metode) =>
      _pesanan.ubah(pesanan.id, (p, kini) => p.lunasLewatGateway(kini, metode));
}

final gerbangPembayaranProvider = Provider<GerbangPembayaran>(
  (ref) => GerbangSimulasi(ref.watch(pesananRepositoryProvider)),
);
