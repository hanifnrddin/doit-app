import 'dart:async';

import 'package:doit_app/core/data/gudang_data.dart';
import 'package:doit_app/core/util/galat.dart';
import 'package:doit_app/core/util/waktu.dart';
import 'package:doit_app/features/notifikasi/data/pengabar.dart';
import 'package:doit_app/features/obrolan/domain/pesan_chat.dart';
import 'package:doit_app/features/pesanan/domain/aturan_pesanan.dart';
import 'package:doit_app/features/pesanan/domain/pesanan.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';

const panjangPesanMaks = 1000;

class ObrolanRepository {
  const new(this._gudang, this._jam, this._pengabar);

  final GudangData _gudang;
  final Jam _jam;
  final Pengabar _pengabar;

  Stream<List<PesanChat>> pantau(String pesananId) => _gudang
      .pantauKoleksi('pesanan/$pesananId/chat', batas: 500)
      .map(
        (d) =>
            [for (final x in d) PesanChat.dariMap(x.id, x.data)]
              ..sort((a, b) => a.pada.compareTo(b.pada)),
      );

  Future<void> kirim(String pesananId, String uid, String teks) async {
    final isi = teks.trim();
    if (isi.isEmpty) return;
    if (isi.length > panjangPesanMaks) {
      throw const GalatDoIt('Chat maksimal $panjangPesanMaks karakter.');
    }
    final kini = _jam();
    await _gudang.transaksi((t) async {
      final m = await t.baca('pesanan/$pesananId');
      if (m == null) throw const GalatDoIt('Pesanan ini tidak ditemukan.');
      final pesanan = Pesanan.dariMap(pesananId, m).padaWaktu(kini);
      if (!pesanan.chatTerbuka(kini)) {
        throw const GalatDoIt('Chat pesanan ini sudah ditutup.');
      }
      final pesan = PesanChat(
        id: _gudang.idBaru(),
        oleh: uid,
        teks: isi,
        pada: kini,
      );
      t
        ..tulis('pesanan/$pesananId/chat/${pesan.id}', pesan.keMap())
        ..perbarui('pesanan/$pesananId', {
          'pesanTerakhir': PesanTerakhir(
            teks: isi.length > 120 ? '${isi.substring(0, 120)}…' : isi,
            oleh: uid,
            pada: kini,
          ).keMap(),
        });
    });
    unawaited(_pengabar.kabari(pesananId, chat: true));
  }
}

final obrolanRepositoryProvider = Provider<ObrolanRepository>(
  (ref) => ObrolanRepository(
    ref.watch(gudangProvider),
    ref.watch(jamProvider),
    ref.watch(pengabarProvider),
  ),
);

final StreamProviderFamily<List<PesanChat>, String> chatProvider =
    StreamProvider.autoDispose.family<List<PesanChat>, String>(
      (ref, id) => ref.watch(obrolanRepositoryProvider).pantau(id),
    );
