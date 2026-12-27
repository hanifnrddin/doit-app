import 'dart:convert';
import 'dart:io';

import 'package:doit_app/core/data/gudang_data.dart';
import 'package:doit_app/core/data/gudang_memori.dart';
import 'package:doit_app/features/admin/data/admin_repository.dart';
import 'package:doit_app/features/akun/data/akun_repository.dart';
import 'package:doit_app/features/akun/domain/pengguna.dart';
import 'package:doit_app/features/foto/data/penyimpanan_foto.dart';
import 'package:doit_app/features/lokasi/domain/titik_lokasi.dart';
import 'package:doit_app/features/notifikasi/data/pengabar.dart';
import 'package:doit_app/features/obrolan/data/obrolan_repository.dart';
import 'package:doit_app/features/pengaturan/data/pengaturan_repository.dart';
import 'package:doit_app/features/penyedia/data/penyedia_repository.dart';
import 'package:doit_app/features/penyedia/domain/penyedia.dart';
import 'package:doit_app/features/pesanan/data/pesanan_repository.dart';
import 'package:doit_app/features/pesanan/domain/aturan_pesanan.dart';
import 'package:doit_app/features/pesanan/domain/kategori_jasa.dart';
import 'package:doit_app/features/pesanan/domain/pesanan.dart';
import 'package:doit_app/features/pesanan/domain/tarif.dart';
import 'package:doit_app/features/ulasan/data/ulasan_repository.dart';
import 'package:doit_app/features/ulasan/domain/ulasan.dart';
import 'package:flutter_test/flutter_test.dart';

/// Menjaga kode Dart, Security Rules, dan Worker tetap sepakat.
void main() {
  test('tarif di Worker sama dengan di app', () {
    final tarif =
        jsonDecode(File('worker/src/tarif.json').readAsStringSync()) as Map;
    expect(tarif.keys, KategoriJasa.values.map((k) => k.name));
    for (final k in KategoriJasa.values) {
      expect(tarif[k.name], {
        'nama': k.nama,
        'satuan': k.satuan,
        'tarifDasar': k.tarifDasar,
      });
    }
  });

  test('tarif bawaan di Security Rules sama dengan di app', () {
    final rules = File('firebase/firestore.rules').readAsStringSync();
    for (final k in KategoriJasa.values) {
      expect(
        rules,
        contains(
          "'${k.name}': {'tarifDasar': ${k.tarifDasar}, "
          "'hargaMin': ${k.hargaMin}, 'hargaMaks': ${k.hargaMaks}, "
          "'buka': true}",
        ),
      );
    }
  });

  // Rekamannya diputar ulang oleh firebase/test/rekaman.test.js di emulator
  // Firestore. Perbarui dengan: REKAM=1 flutter test test/data
  test('tulisan ke database sama dengan rekaman', () async {
    final rekaman = await _rekam();
    final berkas = File('firebase/test/rekaman.json');
    final teks = '${const JsonEncoder.withIndent('  ').convert(rekaman)}\n';
    if (Platform.environment['REKAM'] == '1') berkas.writeAsStringSync(teks);
    expect(jsonDecode(teks), jsonDecode(berkas.readAsStringSync()));
  });
}

Future<List<Object?>> _rekam() async {
  final kini = DateTime.utc(2026, 12, 24, 3);
  DateTime jam() => kini;
  final g = _Perekam(kini);
  final profil = ProfilRepository(g);
  final penyedia = PenyediaRepository(g, FotoDemo(g));
  final pesanan = PesananRepository(g, jam, const PengabarDemo());
  final chat = ObrolanRepository(g, jam, const PengabarDemo());
  final ulasan = UlasanRepository(g, jam);
  const kos = TitikLokasi(
    lat: -7.7713,
    lng: 110.3775,
    label: 'Kos Melati',
    detail: 'kamar 12',
  );
  const laras = Pengguna(
    id: 'laras',
    nama: 'Laras',
    email: 'l@x.id',
    wa: '6281234567890',
    kos: kos,
  );
  const salsa = Pengguna(
    id: 'salsa',
    nama: 'Salsa',
    email: 's@x.id',
    wa: '6281234567891',
    izinkanWa: true,
    kos: kos,
  );
  PendaftaranPenyedia pendaftaran(StatusPendaftaran s) => PendaftaranPenyedia(
    id: 'salsa',
    nama: 'Salsa',
    nim: '23/1',
    kampus: 'Universitas Contoh',
    jurusan: 'Farmasi',
    bio: 'Rapi',
    kos: kos,
    harga: const {KategoriJasa.laundry: 6000, KategoriJasa.masak: 12000},
    dibuatPada: kini,
    fotoKtmId: 'ktm-1',
    status: s,
  );

  g.sebagai = 'laras';
  await profil.simpan(laras);
  g.sebagai = 'salsa';
  await profil.simpan(salsa);
  await penyedia.daftar(pendaftaran(StatusPendaftaran.menunggu));
  g.sebagai = 'admin';
  await penyedia.tolak(pendaftaran(StatusPendaftaran.menunggu), 'Foto buram');
  g.sebagai = 'salsa';
  await penyedia.daftar(pendaftaran(StatusPendaftaran.menunggu));
  g.sebagai = 'admin';
  await penyedia.setujui(pendaftaran(StatusPendaftaran.menunggu));
  g.sebagai = 'salsa';
  await penyedia.aturSiap('salsa', siap: true);
  await penyedia.aturJasa(
    'salsa',
    harga: {KategoriJasa.laundry: 6500},
    bio: 'Wangi',
  );
  await profil.simpan(salsa.salin(nama: 'Salsa Maharani'));

  Future<String> pesan() async {
    g.sebagai = 'laras';
    return await pesanan.buat(
      laras,
      DraftPesanan(
        penyedia: Penyedia.dariMap(
          'salsa',
          (await g.baca('penyedia/salsa'))!,
        ).denganTarif(tarifDariMap(await g.baca(jalurTarif))),
        kategori: KategoriJasa.laundry,
        jumlah: 3,
        lokasi: kos,
        catatan: 'Kemeja dipisah',
      ),
      pesananLain: const [],
    );
  }

  Future<void> ubah(
    String uid,
    String id,
    Pesanan Function(Pesanan p, DateTime t) aturan,
  ) {
    g.sebagai = uid;
    return pesanan.ubah(id, aturan);
  }

  // Koreksi naik, tunai, sampai diulas.
  final a = await pesan();
  await ubah('salsa', a, (p, t) => p.terima('salsa', t, waPenyedia: salsa.wa));
  await ubah('salsa', a, (p, t) => p.koreksiJumlah('salsa', t, 4.5));
  await ubah('laras', a, (p, t) => p.setujuiKoreksi('laras', t));
  g.sebagai = 'laras';
  await chat.kirim(a, 'laras', 'Oke');
  await ubah('salsa', a, (p, t) => p.mulaiKerjakan('salsa', t));
  await ubah('laras', a, (p, t) => p.pilihMetode('laras', MetodeBayar.tunai));
  await ubah('salsa', a, (p, t) => p.serahkan('salsa', t));
  await ubah('laras', a, (p, t) => p.konfirmasi('laras', t));
  await ubah('salsa', a, (p, t) => p.tandaiLunasTunai('salsa', t));
  g.sebagai = 'laras';
  await ulasan.kirim(
    Pesanan.dariMap(a, (await g.baca('pesanan/$a'))!),
    5,
    'Rapi',
  );

  // Koreksi turun, lalu Penyedia membatalkan.
  final b = await pesan();
  await ubah('salsa', b, (p, t) => p.terima('salsa', t));
  await ubah('salsa', b, (p, t) => p.koreksiJumlah('salsa', t, 2));
  await ubah('salsa', b, (p, t) => p.batalkan('salsa', t, 'Mesin rusak'));
  // Ditolak, dan dibatalkan Pelanggan.
  await ubah('salsa', await pesan(), (p, t) => p.tolak('salsa', t, 'Penuh'));
  await ubah('laras', await pesan(), (p, t) => p.batalkan('laras', t, ''));

  // Admin mengubah tarif sampai harga Salsa keluar dari rentang.
  final admin = AdminRepository(g, jam);
  g.sebagai = 'admin';
  await admin.simpanTarif({
    ...tarifDariMap(null),
    KategoriJasa.laundry: const Tarif(
      tarifDasar: 3500,
      hargaMin: 7000,
      hargaMaks: 9000,
    ),
  });
  await admin.simpanPengumuman('Libur 1 Januari');
  final c = await pesan();
  await ubah('salsa', c, (p, t) => p.terima('salsa', t));
  await ubah('salsa', c, (p, t) => p.mulaiKerjakan('salsa', t));
  await ubah('admin', c, (p, t) => p.selesaikanOlehAdmin('admin', t));
  await ubah('salsa', c, (p, t) => p.tandaiLunasTunai('salsa', t));
  await ubah(
    'admin',
    await pesan(),
    (p, t) => p.batalkanOlehAdmin('admin', t, 'Penipuan'),
  );
  g.sebagai = 'admin';
  await admin.hapusUlasan(Ulasan.dariMap(a, (await g.baca('ulasan/$a'))!));
  await admin.blokir('salsa', 'Penipuan');
  await admin.bukaBlokir('salsa');
  await admin.cabutPenyedia('salsa', 'Bukan mahasiswa lagi');
  return g.catatan;
}

/// Mencatat setiap tulisan sebagai satu langkah atas nama pengguna tertentu.
class _Perekam extends GudangMemori {
  new(this._kini);

  final DateTime _kini;
  final catatan = <Object?>[];
  String sebagai = '';
  int _id = 0;

  @override
  String idBaru() => 'id${_id++}';

  void _catat(List<Map<String, Object?>> tulisan) {
    final penting = [
      for (final t in tulisan)
        if (!(t['jalur']! as String).startsWith('foto/')) t,
    ];
    if (penting.isNotEmpty) {
      catatan.add({'sebagai': sebagai, 'tulisan': penting});
    }
  }

  Object? _rapi(Object? n) => switch (n) {
    DateTime() => {r'$selisihMs': n.difference(_kini).inMilliseconds},
    Map() => {
      for (final e in n.entries)
        // Kode pesanan acak, jadi disamakan supaya rekamannya stabil.
        '${e.key}': e.key == 'kode' ? 'DO-REKAM' : _rapi(e.value),
    },
    List() => [for (final x in n) _rapi(x)],
    _ => n,
  };

  Map<String, Object?> _tulisan(String aksi, String jalur, [Data? data]) => {
    'aksi': aksi,
    'jalur': jalur,
    if (data != null) 'data': _rapi(data),
  };

  @override
  Future<void> tulis(String jalur, Data data) {
    _catat([_tulisan('tulis', jalur, data)]);
    return super.tulis(jalur, data);
  }

  @override
  Future<void> perbarui(String jalur, Data data) {
    _catat([_tulisan('perbarui', jalur, data)]);
    return super.perbarui(jalur, data);
  }

  @override
  Future<void> hapus(String jalur) {
    _catat([_tulisan('hapus', jalur)]);
    return super.hapus(jalur);
  }

  @override
  Future<T> transaksi<T>(Future<T> Function(Transaksi t) kerja) =>
      super.transaksi((t) async {
        final p = _TransaksiPerekam(t, this);
        final hasil = await kerja(p);
        _catat(p.tulisan);
        return hasil;
      });
}

class _TransaksiPerekam implements Transaksi {
  new(this._t, this._g);

  final Transaksi _t;
  final _Perekam _g;
  final tulisan = <Map<String, Object?>>[];

  @override
  Future<Data?> baca(String jalur) => _t.baca(jalur);

  @override
  void tulis(String jalur, Data data) {
    tulisan.add(_g._tulisan('tulis', jalur, data));
    _t.tulis(jalur, data);
  }

  @override
  void perbarui(String jalur, Data data) {
    tulisan.add(_g._tulisan('perbarui', jalur, data));
    _t.perbarui(jalur, data);
  }

  @override
  void hapus(String jalur) {
    tulisan.add(_g._tulisan('hapus', jalur));
    _t.hapus(jalur);
  }
}
