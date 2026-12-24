import 'package:doit_app/core/data/gudang_data.dart';
import 'package:doit_app/core/util/galat.dart';
import 'package:doit_app/core/util/waktu.dart';
import 'package:doit_app/features/pesanan/domain/pesanan.dart';
import 'package:doit_app/features/ulasan/domain/ulasan.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';

class UlasanRepository {
  const new(this._gudang, this._jam);

  final GudangData _gudang;
  final Jam _jam;

  Stream<List<Ulasan>> pantau(String penyediaId) => _gudang
      .pantauKoleksi(
        'ulasan',
        saringan: Sama('penyediaId', penyediaId),
        batas: 50,
      )
      .map(
        (d) =>
            [for (final x in d) Ulasan.dariMap(x.id, x.data)]
              ..sort((a, b) => b.pada.compareTo(a.pada)),
      );

  Future<void> kirim(Pesanan p, int bintang, String komentar) async {
    if (bintang < 1 || bintang > 5) {
      throw const GalatDoIt('Pilih 1 sampai 5 bintang.');
    }
    await _gudang.transaksi((t) async {
      final pesanan = await t.baca('pesanan/${p.id}');
      final penyedia = await t.baca('penyedia/${p.penyediaId}');
      if (pesanan?['status'] != StatusPesanan.selesai.name) {
        throw const GalatDoIt('Ulasan dibuka setelah pesanan selesai.');
      }
      if (pesanan?['diulas'] == true) {
        throw const GalatDoIt('Pesanan ini sudah kamu ulas.');
      }
      final ulasan = Ulasan(
        id: p.id,
        penyediaId: p.penyediaId,
        pelangganId: p.pelangganId,
        pelangganNama: p.pelangganNama,
        kategori: p.kategori,
        bintang: bintang,
        komentar: komentar.trim(),
        pada: _jam(),
      );
      t
        ..tulis('ulasan/${p.id}', ulasan.keMap())
        ..perbarui('pesanan/${p.id}', {'diulas': true});
      if (penyedia != null) {
        t.perbarui('penyedia/${p.penyediaId}', {
          'jumlahBintang': (penyedia['jumlahBintang'] as num) + bintang,
          'jumlahUlasan': (penyedia['jumlahUlasan'] as num) + 1,
          // Dipakai firestore.rules untuk mencocokkan rating dengan ulasannya.
          'ulasanTerakhir': p.id,
        });
      }
    });
  }
}

final ulasanRepositoryProvider = Provider<UlasanRepository>(
  (ref) => UlasanRepository(ref.watch(gudangProvider), ref.watch(jamProvider)),
);

final StreamProviderFamily<List<Ulasan>, String> ulasanProvider = StreamProvider
    .autoDispose
    .family<List<Ulasan>, String>(
      (ref, id) => ref.watch(ulasanRepositoryProvider).pantau(id),
    );
