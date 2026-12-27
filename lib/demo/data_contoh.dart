import 'dart:convert';

import 'package:doit_app/core/data/gudang_data.dart';
import 'package:doit_app/features/akun/domain/pengguna.dart';
import 'package:doit_app/features/lokasi/domain/titik_lokasi.dart';
import 'package:doit_app/features/obrolan/domain/pesan_chat.dart';
import 'package:doit_app/features/penyedia/domain/penyedia.dart';
import 'package:doit_app/features/pesanan/domain/aturan_pesanan.dart';
import 'package:doit_app/features/pesanan/domain/kategori_jasa.dart';
import 'package:doit_app/features/pesanan/domain/pesanan.dart';
import 'package:doit_app/features/ulasan/domain/ulasan.dart';
import 'package:image/image.dart' as img;

/// Akun contoh yang bisa dipilih di mode demo.
enum AkunContoh {
  pelanggan('demo-laras', 'Laras Putri', 'Pelanggan'),
  penyedia('demo-salsa', 'Salsa Maharani', 'Penyedia'),
  admin('demo-admin', 'Admin DoIt', 'Admin');

  new(this.id, this.nama, this.peran);

  final String id;
  final String nama;
  final String peran;

  String get email => '${nama.split(' ').first.toLowerCase()}@demo.doit';
}

/// Titik awal data contoh. Penyedia contoh ikut bergeser kalau pengguna demo
/// memindahkan lokasi kosnya.
const pusatContoh = TitikLokasi(
  lat: -7.7713,
  lng: 110.3775,
  label: 'Kos Melati',
  detail: 'kamar 12, pagar hijau',
);

typedef _Contoh = ({
  String id,
  String nama,
  String kos,
  double dLat,
  double dLng,
  String kampus,
  String bio,
  Map<KategoriJasa, int> harga,
  bool siap,
  int bintang,
  int ulasan,
});

const List<_Contoh> _penyedia = [
  (
    id: 'demo-rafi',
    nama: 'Rafi Pratama',
    kos: 'Kos Teratai',
    dLat: 0.002,
    dLng: 0.0015,
    kampus: 'Teknik Mesin 2024',
    bio: 'Motor siap, hafal jalan sekitar kampus. Ada helm cadangan.',
    harga: {KategoriJasa.antarJemput: 3000},
    siap: true,
    bintang: 157,
    ulasan: 32,
  ),
  (
    id: 'demo-salsa',
    nama: 'Salsa Maharani',
    kos: 'Kos Anggrek',
    dLat: -0.003,
    dLng: 0.001,
    kampus: 'Farmasi 2023',
    bio: 'Cuci, kering, lipat. Putih dan warna dipisah, selesai sehari.',
    harga: {KategoriJasa.laundry: 6000},
    siap: true,
    bintang: 118,
    ulasan: 24,
  ),
  (
    id: 'demo-nadia',
    nama: 'Nadia Kusuma',
    kos: 'Kos Kenanga',
    dLat: 0.004,
    dLng: -0.004,
    kampus: 'Gizi 2024',
    bio: 'Masakan rumahan: ayam, tempe, sayur segar. Bisa minta tanpa pedas.',
    harga: {KategoriJasa.masak: 12000},
    siap: true,
    bintang: 86,
    ulasan: 18,
  ),
  (
    id: 'demo-dimas',
    nama: 'Dimas Aryo',
    kos: 'Kos Mawar',
    dLat: -0.005,
    dLng: -0.005,
    kampus: 'Hukum 2023',
    bio: 'Bisa jemput pagi buta, anti telat kelas.',
    harga: {KategoriJasa.antarJemput: 2500},
    siap: true,
    bintang: 99,
    ulasan: 21,
  ),
  (
    id: 'demo-bagas',
    nama: 'Bagas Wicaksono',
    kos: 'Kos Cempaka',
    dLat: 0.007,
    dLng: 0.005,
    kampus: 'Teknologi Pangan 2022',
    bio: 'Bisa masak, bisa sekalian antar pesanannya.',
    harga: {KategoriJasa.masak: 15000, KategoriJasa.antarJemput: 3500},
    siap: true,
    bintang: 47,
    ulasan: 10,
  ),
  (
    id: 'demo-putri',
    nama: 'Putri Ayu',
    kos: 'Kos Dahlia',
    dLat: -0.009,
    dLng: 0.006,
    kampus: 'Sastra Inggris 2024',
    bio: 'Setrika rapi, wangi tahan lama.',
    harga: {KategoriJasa.laundry: 5000},
    siap: false,
    bintang: 41,
    ulasan: 9,
  ),
];

const List<({int bintang, String komentar, String nama})> _komentar = [
  (nama: 'Fajar Nugroho', bintang: 5, komentar: 'Cepat dan ramah, langganan!'),
  (nama: 'Intan Lestari', bintang: 5, komentar: 'Hasilnya rapi banget.'),
  (
    nama: 'Yoga Saputra',
    bintang: 4,
    komentar: 'Oke, cuma telat sepuluh menit.',
  ),
];

const List<(String, String)> _pelangganLampau = [
  ('contoh-fajar', 'Fajar Nugroho'),
  ('contoh-1', 'Intan Lestari'),
  ('contoh-2', 'Yoga Saputra'),
];

/// Isi awal mode demo, relatif terhadap waktu [kini].
Map<String, Data> isiContoh(DateTime kini) {
  final isi = <String, Data>{};

  void pengguna(AkunContoh a, TitikLokasi kos, String wa) {
    isi['pengguna/${a.id}'] = Pengguna(
      id: a.id,
      nama: a.nama,
      email: a.email,
      wa: wa,
      izinkanWa: a == AkunContoh.penyedia,
      kos: kos,
    ).keMap();
  }

  pengguna(AkunContoh.pelanggan, pusatContoh, '6281234567890');
  pengguna(
    AkunContoh.penyedia,
    _geser(_penyedia[1], pusatContoh),
    '6281298765432',
  );
  pengguna(AkunContoh.admin, pusatContoh, '6281200001111');
  isi['admin/${AkunContoh.admin.id}'] = {'sejak': kini};

  // Pemilik akun lain, supaya daftar pengguna di layar Admin ada isinya.
  void lain(String id, String nama, TitikLokasi kos, {bool lengkap = true}) {
    isi['pengguna/$id'] = Pengguna(
      id: id,
      nama: nama,
      email: '${nama.split(' ').first.toLowerCase()}@contoh.doit',
      wa: lengkap ? '6281200${(nama.hashCode % 900000) + 100000}' : '',
      kos: kos,
    ).keMap();
  }

  lain('contoh-fajar', 'Fajar Nugroho', _titik(0.001, -0.002, 'Kos Flamboyan'));
  lain('contoh-1', 'Intan Lestari', _titik(0.001, 0.002, 'Kos Flamboyan'));
  lain('contoh-2', 'Yoga Saputra', _titik(-0.004, 0.003, 'Kos Bougenville'));
  lain('contoh-gilang', 'Gilang Ramadhan', _titik(-0.002, 0.004, 'Kos Wijaya'));

  for (final p in _penyedia) {
    if (p.id != AkunContoh.penyedia.id) {
      lain(p.id, p.nama, _geser(p, pusatContoh));
    }
    isi['penyedia/${p.id}'] = Penyedia(
      id: p.id,
      nama: p.nama,
      kampus: p.kampus,
      bio: p.bio,
      kos: _geser(p, pusatContoh).disamarkan,
      harga: p.harga,
      siap: p.siap,
      jumlahBintang: p.bintang,
      jumlahUlasan: p.ulasan,
    ).keMap();
    for (final (i, k) in _komentar.indexed) {
      isi['ulasan/contoh-${p.id}-$i'] = Ulasan(
        id: 'contoh-${p.id}-$i',
        penyediaId: p.id,
        pelangganId: 'contoh-$i',
        pelangganNama: k.nama,
        kategori: p.harga.keys.first,
        bintang: k.bintang,
        komentar: k.komentar,
        pada: kini.subtract(Duration(days: 3 + i * 6)),
      ).keMap();
    }
  }

  void simpan(Pesanan p) => isi['pesanan/${p.id}'] = p.keMap();
  final salsa = _penyedia[1];
  final rafi = _penyedia[0];

  // Laundry Laras yang sedang dikerjakan dan siap dibayar.
  final mulai = kini.subtract(const Duration(hours: 3));
  final laundry =
      _pesanan(
            'contoh-laundry',
            'DO-L4UND',
            salsa,
            KategoriJasa.laundry,
            jumlah: 3,
            pada: mulai,
            catatan: 'Ada satu kemeja putih, tolong dipisah ya.',
          )
          .terima(salsa.id, mulai.add(const Duration(minutes: 6)))
          .koreksiJumlah(salsa.id, mulai.add(const Duration(minutes: 40)), 5)
          .setujuiKoreksi(
            AkunContoh.pelanggan.id,
            mulai.add(const Duration(minutes: 44)),
          )
          .mulaiKerjakan(salsa.id, mulai.add(const Duration(minutes: 50)));
  final chat = [
    PesanChat(
      id: 'c1',
      oleh: salsa.id,
      teks: 'Halo Laras, cuciannya sudah aku ambil ya.',
      pada: mulai.add(const Duration(minutes: 30)),
    ),
    PesanChat(
      id: 'c2',
      oleh: salsa.id,
      teks: 'Pas ditimbang ternyata 5 kg, aku ajukan koreksi.',
      pada: mulai.add(const Duration(minutes: 41)),
    ),
    PesanChat(
      id: 'c3',
      oleh: AkunContoh.pelanggan.id,
      teks: 'Oke, sudah aku setujui. Makasih!',
      pada: mulai.add(const Duration(minutes: 45)),
    ),
  ];
  for (final c in chat) {
    isi['pesanan/${laundry.id}/chat/${c.id}'] = c.keMap();
  }
  simpan(
    laundry.salin(
      pesanTerakhir: PesanTerakhir(
        teks: chat.last.teks,
        oleh: chat.last.oleh,
        pada: chat.last.pada,
      ),
    ),
  );

  // Perjalanan kemarin yang belum diulas.
  final kemarin = kini.subtract(const Duration(days: 1, hours: 2));
  simpan(
    _tuntaskan(
      _pesanan(
        'contoh-antar',
        'DO-R4F1K',
        rafi,
        KategoriJasa.antarJemput,
        jumlah: 4,
        pada: kemarin,
        tujuan: const TitikLokasi(
          lat: -7.7891,
          lng: 110.3636,
          label: 'Stasiun Tugu',
        ),
      ),
      MetodeBayar.qris,
    ),
  );

  // Permintaan baru untuk Salsa.
  simpan(
    _pesanan(
      'contoh-masuk',
      'DO-F4J4R',
      salsa,
      KategoriJasa.laundry,
      jumlah: 4,
      pada: kini.subtract(const Duration(minutes: 4)),
      pelanggan: ('contoh-fajar', 'Fajar Nugroho'),
      lokasi: _titik(0.001, -0.002, 'Kos Flamboyan'),
      catatan: 'Kalau bisa diambil sebelum jam 5 sore.',
    ),
  );

  // Pendapatan Salsa beberapa hari terakhir. Yang ketiga belum dibayar.
  const lampau = [(1, 4.0), (2, 6.0), (3, 2.5), (5, 5.0), (6, 3.0), (12, 7.0)];
  for (final (i, (hari, kg)) in lampau.indexed) {
    simpan(
      _tuntaskan(
        _pesanan(
          'contoh-lampau-$i',
          'DO-SLS${i + 2}A',
          salsa,
          KategoriJasa.laundry,
          jumlah: kg,
          pada: kini.subtract(Duration(days: hari, hours: 5)),
          pelanggan: _pelangganLampau[i % 3],
          lokasi: _titik(0.001, 0.002, 'Kos Flamboyan'),
        ),
        i == 2 ? null : (i.isEven ? MetodeBayar.tunai : MetodeBayar.ewallet),
      ),
    );
  }

  // Pendaftaran yang menunggu ditinjau Admin.
  isi['foto/ktm-contoh-gilang'] = {'isi': base64Encode(_ktmContoh())};
  isi['pendaftaran/contoh-gilang'] = PendaftaranPenyedia(
    id: 'contoh-gilang',
    nama: 'Gilang Ramadhan',
    nim: '24/531207/TK',
    kampus: 'Universitas Contoh',
    jurusan: 'Teknik Elektro 2024',
    bio: 'Punya motor matic, kosong tiap sore dan akhir pekan.',
    kos: _titik(-0.002, 0.004, 'Kos Wijaya'),
    harga: const {KategoriJasa.antarJemput: 2500},
    dibuatPada: kini.subtract(const Duration(hours: 7)),
    fotoKtmId: 'ktm-contoh-gilang',
  ).keMap();

  return isi;
}

/// Memindahkan Penyedia contoh ke sekitar [pusat].
Map<String, Data> kosContohDiSekitar(TitikLokasi pusat) => {
  for (final p in _penyedia)
    'penyedia/${p.id}': {'kos': _geser(p, pusat).disamarkan.keMap()},
};

TitikLokasi _geser(_Contoh p, TitikLokasi pusat) =>
    TitikLokasi(lat: pusat.lat + p.dLat, lng: pusat.lng + p.dLng, label: p.kos);

TitikLokasi _titik(double dLat, double dLng, String label) => TitikLokasi(
  lat: pusatContoh.lat + dLat,
  lng: pusatContoh.lng + dLng,
  label: label,
);

Pesanan _pesanan(
  String id,
  String kode,
  _Contoh p,
  KategoriJasa kategori, {
  required double jumlah,
  required DateTime pada,
  (String, String)? pelanggan,
  TitikLokasi lokasi = pusatContoh,
  TitikLokasi? tujuan,
  String catatan = '',
}) {
  final (pid, pnama) =
      pelanggan ?? (AkunContoh.pelanggan.id, AkunContoh.pelanggan.nama);
  return Pesanan(
    id: id,
    kode: kode,
    kategori: kategori,
    pelangganId: pid,
    pelangganNama: pnama,
    penyediaId: p.id,
    penyediaNama: p.nama,
    status: StatusPesanan.menunggu,
    jumlah: jumlah,
    tarifDasar: kategori.tarifDasar,
    hargaSatuan: p.harga[kategori]!,
    lokasi: lokasi,
    tujuan: tujuan,
    catatan: catatan,
    dibuatPada: pada,
    riwayat: [Peristiwa(jenis: JenisPeristiwa.dibuat, pada: pada, oleh: pid)],
  );
}

/// Menjalankan pesanan sampai Selesai. Tanpa [metode] berarti belum lunas.
Pesanan _tuntaskan(Pesanan p, MetodeBayar? metode) {
  DateTime menit(int n) => p.dibuatPada.add(Duration(minutes: n));
  var hasil = p
      .terima(p.penyediaId, menit(5))
      .mulaiKerjakan(p.penyediaId, menit(20))
      .pilihMetode(p.pelangganId, metode ?? MetodeBayar.tunai)
      .serahkan(p.penyediaId, menit(80));
  if (metode == null) return hasil.konfirmasi(p.pelangganId, menit(90));
  hasil = metode.lewatGateway
      ? hasil.lunasLewatGateway(menit(82), metode)
      : hasil.tandaiLunasTunai(p.penyediaId, menit(82));
  return hasil.konfirmasi(p.pelangganId, menit(90));
}

/// Gambar sederhana yang jelas-jelas bukan KTM sungguhan.
List<int> _ktmContoh() {
  final g = img.Image(width: 640, height: 400);
  img.fill(g, color: img.ColorRgb8(253, 240, 230));
  img.fillRect(
    g,
    x1: 0,
    y1: 0,
    x2: 640,
    y2: 84,
    color: img.ColorRgb8(234, 106, 10),
  );
  img.drawString(
    g,
    'KTM CONTOH',
    font: img.arial48,
    x: 28,
    y: 18,
    color: img.ColorRgb8(255, 255, 255),
  );
  img.fillRect(
    g,
    x1: 28,
    y1: 124,
    x2: 188,
    y2: 324,
    color: img.ColorRgb8(233, 214, 200),
  );
  const baris = ['Gilang Ramadhan', '24/531207/TK', 'Teknik Elektro 2024'];
  for (final (i, teks) in baris.indexed) {
    img.drawString(
      g,
      teks,
      font: img.arial24,
      x: 220,
      y: 140 + i * 48,
      color: img.ColorRgb8(23, 24, 26),
    );
  }
  return img.encodeJpg(g, quality: 80);
}
