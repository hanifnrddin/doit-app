import 'package:doit_app/core/util/galat.dart';
import 'package:doit_app/features/pesanan/domain/pesanan.dart';
import 'package:doit_app/features/pesanan/domain/tarif.dart';

/// Batas waktu Penyedia merespons pesanan baru.
const batasRespons = Duration(minutes: 30);

/// Pesanan dianggap terkonfirmasi setelah selama ini Diserahkan.
const batasKonfirmasi = Duration(hours: 24);

/// Chat menjadi arsip setelah selama ini pesanan berakhir.
const batasChat = Duration(hours: 24);

/// Semua perpindahan status pesanan. Setiap fungsi mengembalikan pesanan
/// baru, atau melempar [GalatDoIt] kalau aturannya dilanggar. Urutan yang
/// sama dijaga lagi oleh `firestore.rules` di server.
extension AturanPesanan on Pesanan {
  DateTime get batasDirespons {
    final batas = dibuatPada.add(batasRespons);
    final j = jadwal;
    return j != null && j.isBefore(batas) ? j : batas;
  }

  /// Menerapkan perubahan yang terjadi karena waktu.
  Pesanan padaWaktu(DateTime sekarang) {
    if (status == StatusPesanan.menunggu &&
        !sekarang.isBefore(batasDirespons)) {
      return _pindah(
        StatusPesanan.kedaluwarsa,
        JenisPeristiwa.kedaluwarsa,
        batasDirespons,
        Peristiwa.sistem,
      );
    }
    final serah = diserahkanPada;
    if (status == StatusPesanan.diserahkan && serah != null) {
      final batas = serah.add(batasKonfirmasi);
      if (!sekarang.isBefore(batas)) {
        return _pindah(
          StatusPesanan.selesai,
          JenisPeristiwa.selesai,
          batas,
          Peristiwa.sistem,
          keterangan: 'Otomatis setelah 24 jam',
        );
      }
    }
    return this;
  }

  Pesanan terima(String uid, DateTime kini, {String waPenyedia = ''}) {
    _sebagaiPenyedia(uid);
    _harus(StatusPesanan.menunggu, 'Pesanan ini sudah tidak menunggu respons.');
    return _pindah(
      StatusPesanan.diterima,
      JenisPeristiwa.diterima,
      kini,
      uid,
    ).salin(waPenyedia: waPenyedia);
  }

  Pesanan tolak(String uid, DateTime kini, String alasan) {
    _sebagaiPenyedia(uid);
    _harus(StatusPesanan.menunggu, 'Pesanan ini sudah tidak menunggu respons.');
    return _pindah(
      StatusPesanan.ditolak,
      JenisPeristiwa.ditolak,
      kini,
      uid,
      keterangan: alasan,
    ).salin(alasan: alasan);
  }

  Pesanan batalkan(String uid, DateTime kini, String alasan) {
    final olehPenyedia = uid == penyediaId;
    if (!olehPenyedia) _sebagaiPelanggan(uid);
    final boleh = olehPenyedia
        ? status == StatusPesanan.diterima
        : status == StatusPesanan.menunggu || status == StatusPesanan.diterima;
    if (!boleh) {
      throw const GalatDoIt(
        'Pesanan yang sudah dikerjakan tidak bisa dibatalkan.',
      );
    }
    if (olehPenyedia && alasan.trim().isEmpty) {
      throw const GalatDoIt('Tulis alasan pembatalan untuk Pelanggan.');
    }
    return _pindah(
      StatusPesanan.dibatalkan,
      JenisPeristiwa.dibatalkan,
      kini,
      uid,
      keterangan: alasan.trim(),
    ).salin(alasan: alasan.trim());
  }

  Pesanan koreksiJumlah(String uid, DateTime kini, double jumlahBaru) {
    _sebagaiPenyedia(uid);
    _harus(
      StatusPesanan.diterima,
      'Jumlah hanya bisa dikoreksi sebelum pekerjaan dimulai.',
    );
    if (!kategori.bisaDikoreksi) {
      throw GalatDoIt('Jumlah ${kategori.nama} tidak bisa dikoreksi.');
    }
    if (koreksi != null) {
      throw const GalatDoIt('Jumlah hanya bisa dikoreksi satu kali.');
    }
    if (jumlahBaru <= 0 || jumlahBaru > kategori.maks) {
      throw GalatDoIt(
        'Jumlah harus di antara 0 dan ${kategori.maks.toInt()} '
        '${kategori.satuan}.',
      );
    }
    if (jumlahBaru == jumlah) {
      throw const GalatDoIt('Jumlahnya sama dengan pesanan awal.');
    }
    final naik =
        hitungBiaya(
          tarifDasar: tarifDasar,
          hargaSatuan: hargaSatuan,
          jumlah: jumlahBaru,
        ) >
        estimasiBiaya;
    return salin(
      koreksi: KoreksiJumlah(
        jumlah: jumlahBaru,
        status: naik ? StatusKoreksi.menunggu : StatusKoreksi.berlaku,
      ),
      riwayat: _tambah(
        JenisPeristiwa.koreksiDiajukan,
        kini,
        uid,
        naik ? 'Menunggu persetujuan Pelanggan' : 'Biaya turun',
      ),
    );
  }

  Pesanan setujuiKoreksi(String uid, DateTime kini) {
    _sebagaiPelanggan(uid);
    if (!menungguPersetujuan) {
      throw const GalatDoIt('Tidak ada koreksi yang perlu disetujui.');
    }
    return salin(
      koreksi: KoreksiJumlah(
        jumlah: koreksi!.jumlah,
        status: StatusKoreksi.berlaku,
      ),
      riwayat: _tambah(JenisPeristiwa.koreksiDisetujui, kini, uid),
    );
  }

  Pesanan mulaiKerjakan(String uid, DateTime kini) {
    _sebagaiPenyedia(uid);
    _harus(StatusPesanan.diterima, 'Pesanan ini belum bisa dikerjakan.');
    if (menungguPersetujuan) {
      throw const GalatDoIt('Tunggu Pelanggan menyetujui koreksi jumlah.');
    }
    return _pindah(
      StatusPesanan.dikerjakan,
      JenisPeristiwa.dikerjakan,
      kini,
      uid,
    );
  }

  Pesanan serahkan(String uid, DateTime kini) {
    _sebagaiPenyedia(uid);
    _harus(StatusPesanan.dikerjakan, 'Pesanan ini belum dikerjakan.');
    return _pindah(
      StatusPesanan.diserahkan,
      JenisPeristiwa.diserahkan,
      kini,
      uid,
    ).salin(diserahkanPada: kini);
  }

  /// Pelanggan memastikan hasilnya sudah diterima.
  Pesanan konfirmasi(String uid, DateTime kini) {
    _sebagaiPelanggan(uid);
    _harus(StatusPesanan.diserahkan, 'Penyedia belum menyerahkan hasilnya.');
    final m = metode;
    if (!lunas && (m == null || m.lewatGateway)) {
      throw const GalatDoIt(
        'Bayar dulu, atau pilih Tunai kalau bayar langsung ke Penyedia.',
      );
    }
    return _pindah(StatusPesanan.selesai, JenisPeristiwa.selesai, kini, uid);
  }

  Pesanan pilihMetode(String uid, MetodeBayar baru) {
    _sebagaiPelanggan(uid);
    _harusBisaDibayar();
    return salin(metode: baru);
  }

  /// Penyedia yang tahu uang tunainya sudah diterima.
  Pesanan tandaiLunasTunai(String uid, DateTime kini) {
    _sebagaiPenyedia(uid);
    _harusBisaDibayar();
    if (metode?.lewatGateway ?? false) {
      throw const GalatDoIt(
        'Pelanggan memilih bayar online. Statusnya berubah otomatis.',
      );
    }
    return salin(
      metode: MetodeBayar.tunai,
      lunasPada: kini,
      riwayat: _tambah(JenisPeristiwa.lunas, kini, uid, 'Tunai'),
    );
  }

  /// Hanya dipanggil oleh payment gateway: simulasi di mode demo, atau
  /// Worker setelah konfirmasi Midtrans.
  Pesanan lunasLewatGateway(DateTime kini, MetodeBayar lewat) {
    _harusBisaDibayar();
    return salin(
      metode: lewat,
      lunasPada: kini,
      riwayat: _tambah(
        JenisPeristiwa.lunas,
        kini,
        Peristiwa.sistem,
        lewat.label,
      ),
    );
  }

  /// Admin menghentikan pesanan bermasalah, di tahap mana pun sebelum
  /// berakhir. Yang sudah dibayar tidak bisa, karena tidak ada pengembalian
  /// dana di dalam app.
  Pesanan batalkanOlehAdmin(String uid, DateTime kini, String alasan) {
    if (status.berakhir) throw const GalatDoIt('Pesanan ini sudah berakhir.');
    if (lunas) {
      throw const GalatDoIt(
        'Pesanan ini sudah lunas. Selesaikan pesanannya, lalu urus '
        'pengembalian uangnya langsung dengan kedua pihak.',
      );
    }
    if (alasan.trim().isEmpty) {
      throw const GalatDoIt('Tulis alasan untuk kedua pihak.');
    }
    return _pindah(
      StatusPesanan.dibatalkan,
      JenisPeristiwa.dibatalkan,
      kini,
      uid,
      keterangan: 'Admin: ${alasan.trim()}',
    ).salin(alasan: alasan.trim());
  }

  /// Admin menutup pesanan yang macet setelah dikerjakan.
  Pesanan selesaikanOlehAdmin(String uid, DateTime kini) {
    if (status != StatusPesanan.dikerjakan &&
        status != StatusPesanan.diserahkan) {
      throw const GalatDoIt(
        'Hanya pesanan yang sudah dikerjakan yang bisa diselesaikan.',
      );
    }
    return _pindah(
      StatusPesanan.selesai,
      JenisPeristiwa.selesai,
      kini,
      uid,
      keterangan: 'Diselesaikan Admin',
    );
  }

  bool chatTerbuka(DateTime kini) {
    if (status == StatusPesanan.menunggu) return false;
    if (!status.berakhir) return true;
    // Pesanan yang gagal sebelum diterima tidak pernah punya chat.
    if (!pernahDiterima) return false;
    return kini.isBefore((berakhirPada ?? dibuatPada).add(batasChat));
  }

  bool get pernahDiterima =>
      riwayat.any((p) => p.jenis == JenisPeristiwa.diterima);

  void _sebagaiPenyedia(String uid) {
    if (uid != penyediaId) {
      throw const GalatDoIt(
        'Hanya Penyedia pesanan ini yang bisa melakukannya.',
      );
    }
  }

  void _sebagaiPelanggan(String uid) {
    if (uid != pelangganId) {
      throw const GalatDoIt(
        'Hanya Pelanggan pesanan ini yang bisa melakukannya.',
      );
    }
  }

  void _harus(StatusPesanan s, String pesan) {
    if (status != s) throw GalatDoIt(pesan);
  }

  void _harusBisaDibayar() {
    if (lunas) throw const GalatDoIt('Pesanan ini sudah lunas.');
    if (!biayaPasti) {
      throw const GalatDoIt('Pembayaran dibuka setelah pesanan dikerjakan.');
    }
  }

  Pesanan _pindah(
    StatusPesanan ke,
    JenisPeristiwa jenis,
    DateTime kini,
    String oleh, {
    String keterangan = '',
  }) => salin(
    status: ke,
    berakhirPada: ke.berakhir ? kini : null,
    riwayat: _tambah(jenis, kini, oleh, keterangan),
  );

  List<Peristiwa> _tambah(
    JenisPeristiwa jenis,
    DateTime kini,
    String oleh, [
    String keterangan = '',
  ]) => [
    ...riwayat,
    Peristiwa(jenis: jenis, pada: kini, oleh: oleh, keterangan: keterangan),
  ];
}
