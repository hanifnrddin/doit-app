import 'dart:async';
import 'dart:math';

import 'package:doit_app/core/data/gudang_data.dart';
import 'package:doit_app/core/util/galat.dart';
import 'package:doit_app/core/util/waktu.dart';
import 'package:doit_app/features/akun/data/akun_repository.dart';
import 'package:doit_app/features/akun/domain/pengguna.dart';
import 'package:doit_app/features/lokasi/domain/titik_lokasi.dart';
import 'package:doit_app/features/notifikasi/data/pengabar.dart';
import 'package:doit_app/features/pengaturan/data/pengaturan_repository.dart';
import 'package:doit_app/features/penyedia/domain/penyedia.dart';
import 'package:doit_app/features/pesanan/domain/aturan_pesanan.dart';
import 'package:doit_app/features/pesanan/domain/kategori_jasa.dart';
import 'package:doit_app/features/pesanan/domain/pesanan.dart';
import 'package:doit_app/features/pesanan/domain/tarif.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';

/// Isi form pemesanan sebelum menjadi [Pesanan].
class DraftPesanan {
  const new({
    required this.penyedia,
    required this.kategori,
    required this.jumlah,
    required this.lokasi,
    this.tujuan,
    this.jadwal,
    this.catatan = '',
  });

  final Penyedia penyedia;
  final KategoriJasa kategori;
  final double jumlah;
  final TitikLokasi lokasi;
  final TitikLokasi? tujuan;
  final DateTime? jadwal;
  final String catatan;
}

class PesananRepository {
  const new(this._gudang, this._jam, this._pengabar);

  final GudangData _gudang;
  final Jam _jam;
  final Pengabar _pengabar;

  Stream<List<Pesanan>> pantauMilik(String uid) => _gudang
      .pantauKoleksi('pesanan', saringan: Berisi('pihak', uid))
      .map(
        (d) =>
            [for (final x in d) Pesanan.dariMap(x.id, x.data)]
              ..sort((a, b) => b.dibuatPada.compareTo(a.dibuatPada)),
      );

  /// Pesanan terbaru dari semua pengguna, untuk Admin.
  Stream<List<Pesanan>> pantauSemua() => _gudang
      .pantauKoleksi('pesanan', terbaru: 'dibuatPada', batas: 300)
      .map((d) => [for (final x in d) Pesanan.dariMap(x.id, x.data)]);

  Future<String> buat(
    Pengguna pelanggan,
    DraftPesanan d, {
    required List<Pesanan> pesananLain,
  }) async {
    final kini = _jam();
    if (!pelanggan.lengkap) {
      throw const GalatDoIt('Lengkapi profilmu dulu sebelum memesan.');
    }
    if (d.penyedia.id == pelanggan.id) {
      throw const GalatDoIt('Kamu tidak bisa memesan jasamu sendiri.');
    }
    if (pesananLain.any((p) => punyaTunggakan(p, pelanggan.id))) {
      throw const GalatDoIt(
        'Lunasi dulu pesanan sebelumnya, baru buat pesanan baru.',
      );
    }
    final jadwal = d.jadwal;
    if (jadwal != null && !jadwal.isAfter(kini)) {
      throw const GalatDoIt('Pilih jadwal yang belum lewat.');
    }
    if (d.jumlah <= 0 || d.jumlah > d.kategori.maks) {
      throw GalatDoIt(
        'Jumlah maksimal ${d.kategori.maks.toInt()} ${d.kategori.satuan}.',
      );
    }
    if (d.kategori.butuhTujuan && d.tujuan == null) {
      throw const GalatDoIt('Pilih tujuannya dulu.');
    }

    // Baca ulang: harga atau kesediaan bisa berubah sejak layar dibuka.
    final tarif = tarifDariMap(await _gudang.baca(jalurTarif));
    final mentah = await _gudang.baca('penyedia/${d.penyedia.id}');
    final penyedia = mentah == null
        ? null
        : Penyedia.dariMap(d.penyedia.id, mentah).denganTarif(tarif);
    if (penyedia == null || !penyedia.siap) {
      throw GalatDoIt('${d.penyedia.nama} sedang tidak menerima pesanan.');
    }
    final harga = penyedia.harga[d.kategori];
    if (harga == null) {
      throw GalatDoIt(
        '${penyedia.nama} sudah tidak menawarkan ${d.kategori.nama}.',
      );
    }
    if (harga != d.penyedia.harga[d.kategori]) {
      throw const GalatDoIt(
        'Harganya baru saja berubah. Cek lagi estimasinya, lalu pesan.',
      );
    }

    final id = _gudang.idBaru();
    final pesanan = Pesanan(
      id: id,
      kode: _kodeBaru(),
      kategori: d.kategori,
      pelangganId: pelanggan.id,
      pelangganNama: pelanggan.nama,
      penyediaId: penyedia.id,
      penyediaNama: penyedia.nama,
      status: StatusPesanan.menunggu,
      jumlah: d.jumlah,
      tarifDasar: tarif[d.kategori]!.tarifDasar,
      hargaSatuan: harga,
      lokasi: d.lokasi,
      tujuan: d.kategori.butuhTujuan ? d.tujuan : null,
      jadwal: jadwal,
      catatan: d.catatan.trim(),
      waPelanggan: pelanggan.izinkanWa ? pelanggan.wa : '',
      dibuatPada: kini,
      riwayat: [
        Peristiwa(jenis: JenisPeristiwa.dibuat, pada: kini, oleh: pelanggan.id),
      ],
    );
    await _gudang.tulis('pesanan/$id', pesanan.keMap());
    unawaited(_pengabar.kabari(id));
    return id;
  }

  /// Menjalankan satu aturan dari [AturanPesanan] di dalam transaksi.
  Future<void> ubah(
    String id,
    Pesanan Function(Pesanan p, DateTime kini) aturan,
  ) async {
    await _segarkan(id);
    await _gudang.transaksi((t) async {
      final lama = await _bacaPesanan(t, id);
      final baru = aturan(lama, _jam());
      t.perbarui('pesanan/$id', _selisih(lama.keMap(), baru.keMap()));
    });
    unawaited(_pengabar.kabari(id));
  }

  /// Menyimpan perubahan karena waktu lebih dulu, terpisah dari aksi
  /// pengguna, supaya tiap tulisan cocok dengan satu aturan di server.
  Future<void> _segarkan(String id) => _gudang.transaksi((t) async {
    final lama = await _bacaPesanan(t, id);
    final baru = lama.padaWaktu(_jam());
    if (!identical(lama, baru)) {
      t.perbarui('pesanan/$id', _selisih(lama.keMap(), baru.keMap()));
    }
  });

  Future<Pesanan> _bacaPesanan(Transaksi t, String id) async {
    final m = await t.baca('pesanan/$id');
    if (m == null) throw const GalatDoIt('Pesanan ini tidak ditemukan.');
    return Pesanan.dariMap(id, m);
  }

  static Data _selisih(Data lama, Data baru) => {
    for (final e in baru.entries)
      if ('${lama[e.key]}' != '${e.value}') e.key: e.value,
  };

  static String _kodeBaru() {
    // Tanpa 0/O dan 1/I supaya mudah dibacakan.
    const huruf = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final acak = Random.secure();
    return 'DO-${List.generate(5, (_) => huruf[acak.nextInt(32)]).join()}';
  }
}

/// Pesanan yang sudah Selesai tapi belum dibayar menahan pesanan baru.
bool punyaTunggakan(Pesanan p, String uid) =>
    p.pelangganId == uid && p.status == StatusPesanan.selesai && !p.lunas;

final pesananRepositoryProvider = Provider<PesananRepository>(
  (ref) => PesananRepository(
    ref.watch(gudangProvider),
    ref.watch(jamProvider),
    ref.watch(pengabarProvider),
  ),
);

final _pesananTersimpanProvider = StreamProvider<List<Pesanan>>((ref) {
  final uid = ref.watch(uidProvider).value;
  if (uid == null) return Stream.value(const []);
  return ref.watch(pesananRepositoryProvider).pantauMilik(uid);
});

/// Semua pesanan pengguna, sebagai Pelanggan maupun Penyedia, dengan status
/// yang sudah disesuaikan dengan waktu sekarang.
final pesananSayaProvider = Provider<AsyncValue<List<Pesanan>>>((ref) {
  ref.watch(detakProvider);
  final kini = ref.watch(jamProvider)();
  return ref
      .watch(_pesananTersimpanProvider)
      .whenData((semua) => [for (final p in semua) p.padaWaktu(kini)]);
});

final pesananPeranProvider = Provider<AsyncValue<List<Pesanan>>>((ref) {
  final uid = ref.watch(uidProvider).value;
  final peran = ref.watch(peranProvider);
  return ref
      .watch(pesananSayaProvider)
      .whenData(
        (semua) => [
          for (final p in semua)
            if ((peran == Peran.pelanggan ? p.pelangganId : p.penyediaId) ==
                uid)
              p,
        ],
      );
});

final ProviderFamily<AsyncValue<Pesanan?>, String> pesananProvider =
    Provider.family<AsyncValue<Pesanan?>, String>(
      (ref, id) => ref
          .watch(pesananSayaProvider)
          .whenData((semua) => semua.where((p) => p.id == id).firstOrNull),
    );
