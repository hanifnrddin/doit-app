import 'package:doit_app/features/lokasi/domain/titik_lokasi.dart';
import 'package:doit_app/features/pesanan/domain/kategori_jasa.dart';
import 'package:doit_app/features/pesanan/domain/tarif.dart';
import 'package:flutter/foundation.dart';

enum StatusPesanan {
  menunggu('Menunggu'),
  diterima('Diterima'),
  dikerjakan('Dikerjakan'),
  diserahkan('Diserahkan'),
  selesai('Selesai'),
  ditolak('Ditolak'),
  dibatalkan('Dibatalkan'),
  kedaluwarsa('Kedaluwarsa');

  new(this.label);

  final String label;

  bool get berakhir => index >= StatusPesanan.selesai.index;
  bool get gagal => index > StatusPesanan.selesai.index;

  /// Urutan langkah di jalur normal, 1 sampai 5.
  int get langkah => gagal ? 0 : index + 1;
}

enum MetodeBayar {
  qris('QRIS'),
  ewallet('E-wallet'),
  transfer('Transfer bank'),
  tunai('Tunai');

  new(this.label);

  final String label;

  bool get lewatGateway => this != MetodeBayar.tunai;
}

enum StatusKoreksi { menunggu, berlaku }

/// Perubahan jumlah oleh Penyedia setelah jumlah sebenarnya diketahui.
@immutable
class KoreksiJumlah {
  const new({required this.jumlah, required this.status});

  factory dariMap(Map<String, dynamic> m) => KoreksiJumlah(
    jumlah: (m['jumlah'] as num).toDouble(),
    status: StatusKoreksi.values.byName(m['status'] as String),
  );

  final double jumlah;
  final StatusKoreksi status;

  Map<String, dynamic> keMap() => {'jumlah': jumlah, 'status': status.name};
}

/// Satu kejadian di riwayat pesanan. Riwayat juga menjadi sumber notifikasi
/// di dalam app, jadi tidak ada koleksi notifikasi terpisah.
@immutable
class Peristiwa {
  const new({
    required this.jenis,
    required this.pada,
    required this.oleh,
    this.keterangan = '',
  });

  factory dariMap(Map<String, dynamic> m) => Peristiwa(
    jenis: JenisPeristiwa.values.byName(m['jenis'] as String),
    pada: m['pada'] as DateTime,
    oleh: m['oleh'] as String,
    keterangan: m['keterangan'] as String? ?? '',
  );

  /// Dipakai saat perubahan terjadi karena waktu, bukan karena seseorang.
  static const sistem = 'sistem';

  final JenisPeristiwa jenis;
  final DateTime pada;
  final String oleh;
  final String keterangan;

  Map<String, dynamic> keMap() => {
    'jenis': jenis.name,
    'pada': pada,
    'oleh': oleh,
    'keterangan': keterangan,
  };
}

enum JenisPeristiwa {
  dibuat('Pesanan dibuat'),
  diterima('Pesanan diterima'),
  koreksiDiajukan('Jumlah dikoreksi'),
  koreksiDisetujui('Koreksi disetujui'),
  dikerjakan('Mulai dikerjakan'),
  diserahkan('Hasil diserahkan'),
  lunas('Pembayaran lunas'),
  selesai('Pesanan selesai'),
  ditolak('Pesanan ditolak'),
  dibatalkan('Pesanan dibatalkan'),
  kedaluwarsa('Pesanan kedaluwarsa');

  new(this.label);

  final String label;
}

@immutable
class PesanTerakhir {
  const new({required this.teks, required this.oleh, required this.pada});

  factory dariMap(Map<String, dynamic> m) => PesanTerakhir(
    teks: m['teks'] as String,
    oleh: m['oleh'] as String,
    pada: m['pada'] as DateTime,
  );

  final String teks;
  final String oleh;
  final DateTime pada;

  Map<String, dynamic> keMap() => {'teks': teks, 'oleh': oleh, 'pada': pada};
}

@immutable
class Pesanan {
  const new({
    required this.id,
    required this.kode,
    required this.kategori,
    required this.pelangganId,
    required this.pelangganNama,
    required this.penyediaId,
    required this.penyediaNama,
    required this.status,
    required this.jumlah,
    required this.tarifDasar,
    required this.hargaSatuan,
    required this.lokasi,
    required this.dibuatPada,
    this.tujuan,
    this.jadwal,
    this.catatan = '',
    this.waPelanggan = '',
    this.waPenyedia = '',
    this.koreksi,
    this.metode,
    this.lunasPada,
    this.diserahkanPada,
    this.berakhirPada,
    this.alasan = '',
    this.diulas = false,
    this.riwayat = const [],
    this.pesanTerakhir,
  });

  factory dariMap(String id, Map<String, dynamic> m) {
    Map<String, dynamic>? peta(String kunci) =>
        (m[kunci] as Map?)?.cast<String, dynamic>();
    final tujuan = peta('tujuan');
    final koreksi = peta('koreksi');
    final pesanTerakhir = peta('pesanTerakhir');
    final metode = m['metode'] as String?;
    return Pesanan(
      id: id,
      kode: m['kode'] as String,
      kategori: KategoriJasa.values.byName(m['kategori'] as String),
      pelangganId: m['pelangganId'] as String,
      pelangganNama: m['pelangganNama'] as String,
      penyediaId: m['penyediaId'] as String,
      penyediaNama: m['penyediaNama'] as String,
      status: StatusPesanan.values.byName(m['status'] as String),
      jumlah: (m['jumlah'] as num).toDouble(),
      tarifDasar:
          (m['tarifDasar'] as num?)?.toInt() ??
          KategoriJasa.values.byName(m['kategori'] as String).tarifDasar,
      hargaSatuan: (m['hargaSatuan'] as num).toInt(),
      lokasi: TitikLokasi.dariMap(peta('lokasi')!),
      tujuan: tujuan == null ? null : TitikLokasi.dariMap(tujuan),
      jadwal: m['jadwal'] as DateTime?,
      catatan: m['catatan'] as String? ?? '',
      waPelanggan: m['waPelanggan'] as String? ?? '',
      waPenyedia: m['waPenyedia'] as String? ?? '',
      koreksi: koreksi == null ? null : KoreksiJumlah.dariMap(koreksi),
      metode: metode == null ? null : MetodeBayar.values.byName(metode),
      lunasPada: m['lunasPada'] as DateTime?,
      dibuatPada: m['dibuatPada'] as DateTime,
      diserahkanPada: m['diserahkanPada'] as DateTime?,
      berakhirPada: m['berakhirPada'] as DateTime?,
      alasan: m['alasan'] as String? ?? '',
      diulas: m['diulas'] as bool? ?? false,
      riwayat: [
        for (final p in (m['riwayat'] as List? ?? const []))
          Peristiwa.dariMap((p as Map).cast<String, dynamic>()),
      ],
      pesanTerakhir: pesanTerakhir == null
          ? null
          : PesanTerakhir.dariMap(pesanTerakhir),
    );
  }

  final String id;
  final String kode;
  final KategoriJasa kategori;
  final String pelangganId;
  final String pelangganNama;
  final String penyediaId;
  final String penyediaNama;
  final StatusPesanan status;

  /// Jumlah perkiraan Pelanggan saat memesan. Tidak pernah berubah.
  final double jumlah;

  /// Keduanya terkunci sejak pesanan dibuat.
  final int tarifDasar;
  final int hargaSatuan;

  /// Tempat jemput, ambil cucian, atau antar masakan.
  final TitikLokasi lokasi;
  final TitikLokasi? tujuan;

  /// `null` berarti secepatnya.
  final DateTime? jadwal;
  final String catatan;

  /// Kosong kalau pemilik nomor tidak mengizinkan WhatsApp.
  final String waPelanggan;
  final String waPenyedia;
  final KoreksiJumlah? koreksi;
  final MetodeBayar? metode;
  final DateTime? lunasPada;
  final DateTime dibuatPada;
  final DateTime? diserahkanPada;
  final DateTime? berakhirPada;
  final String alasan;
  final bool diulas;
  final List<Peristiwa> riwayat;
  final PesanTerakhir? pesanTerakhir;

  bool get lunas => lunasPada != null;

  bool get menungguPersetujuan =>
      status == StatusPesanan.diterima &&
      koreksi?.status == StatusKoreksi.menunggu;

  /// Jumlah yang menjadi dasar Biaya Akhir.
  double get jumlahAkhir =>
      koreksi?.status == StatusKoreksi.berlaku ? koreksi!.jumlah : jumlah;

  int _biaya(double jumlah) => hitungBiaya(
    tarifDasar: tarifDasar,
    hargaSatuan: hargaSatuan,
    jumlah: jumlah,
  );

  int get estimasiBiaya => _biaya(jumlah);

  int get biayaAkhir => _biaya(jumlahAkhir);

  int? get biayaKoreksi => koreksi == null ? null : _biaya(koreksi!.jumlah);

  /// Biaya sudah pasti begitu pekerjaan dimulai.
  bool get biayaPasti => status.langkah >= StatusPesanan.dikerjakan.langkah;

  bool get bisaDibayar => biayaPasti && !lunas;

  String lawan(String uid) => uid == pelangganId ? penyediaId : pelangganId;

  String namaLawan(String uid) =>
      uid == pelangganId ? penyediaNama : pelangganNama;

  Map<String, dynamic> keMap() => {
    'kode': kode,
    'kategori': kategori.name,
    'pelangganId': pelangganId,
    'pelangganNama': pelangganNama,
    'penyediaId': penyediaId,
    'penyediaNama': penyediaNama,
    'pihak': [pelangganId, penyediaId],
    'status': status.name,
    'jumlah': jumlah,
    'tarifDasar': tarifDasar,
    'hargaSatuan': hargaSatuan,
    'lokasi': lokasi.keMap(),
    'tujuan': tujuan?.keMap(),
    'jadwal': jadwal,
    'catatan': catatan,
    'waPelanggan': waPelanggan,
    'waPenyedia': waPenyedia,
    'koreksi': koreksi?.keMap(),
    'metode': metode?.name,
    'lunasPada': lunasPada,
    'dibuatPada': dibuatPada,
    'diserahkanPada': diserahkanPada,
    'berakhirPada': berakhirPada,
    'alasan': alasan,
    'diulas': diulas,
    'riwayat': [for (final p in riwayat) p.keMap()],
    'pesanTerakhir': pesanTerakhir?.keMap(),
  };

  Pesanan salin({
    StatusPesanan? status,
    String? waPenyedia,
    KoreksiJumlah? koreksi,
    MetodeBayar? metode,
    DateTime? lunasPada,
    DateTime? diserahkanPada,
    DateTime? berakhirPada,
    String? alasan,
    bool? diulas,
    List<Peristiwa>? riwayat,
    PesanTerakhir? pesanTerakhir,
  }) => Pesanan(
    id: id,
    kode: kode,
    kategori: kategori,
    pelangganId: pelangganId,
    pelangganNama: pelangganNama,
    penyediaId: penyediaId,
    penyediaNama: penyediaNama,
    status: status ?? this.status,
    jumlah: jumlah,
    tarifDasar: tarifDasar,
    hargaSatuan: hargaSatuan,
    lokasi: lokasi,
    tujuan: tujuan,
    jadwal: jadwal,
    catatan: catatan,
    waPelanggan: waPelanggan,
    waPenyedia: waPenyedia ?? this.waPenyedia,
    koreksi: koreksi ?? this.koreksi,
    metode: metode ?? this.metode,
    lunasPada: lunasPada ?? this.lunasPada,
    dibuatPada: dibuatPada,
    diserahkanPada: diserahkanPada ?? this.diserahkanPada,
    berakhirPada: berakhirPada ?? this.berakhirPada,
    alasan: alasan ?? this.alasan,
    diulas: diulas ?? this.diulas,
    riwayat: riwayat ?? this.riwayat,
    pesanTerakhir: pesanTerakhir ?? this.pesanTerakhir,
  );
}
