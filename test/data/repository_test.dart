import 'dart:typed_data';

import 'package:doit_app/core/data/gudang_memori.dart';
import 'package:doit_app/core/util/galat.dart';
import 'package:doit_app/demo/data_contoh.dart';
import 'package:doit_app/features/akun/domain/pengguna.dart';
import 'package:doit_app/features/foto/data/penyimpanan_foto.dart';
import 'package:doit_app/features/notifikasi/data/pengabar.dart';
import 'package:doit_app/features/obrolan/data/obrolan_repository.dart';
import 'package:doit_app/features/penyedia/data/penyedia_repository.dart';
import 'package:doit_app/features/pesanan/data/pesanan_repository.dart';
import 'package:doit_app/features/pesanan/domain/aturan_pesanan.dart';
import 'package:doit_app/features/pesanan/domain/kategori_jasa.dart';
import 'package:doit_app/features/pesanan/domain/pesanan.dart';
import 'package:doit_app/features/ulasan/data/ulasan_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  var kini = DateTime(2026, 12, 24, 10);
  late GudangMemori gudang;
  late PesananRepository pesanan;
  late PenyediaRepository penyedia;
  late Pengguna laras;
  final larasId = AkunContoh.pelanggan.id;

  setUp(() async {
    kini = DateTime(2026, 12, 24, 10);
    gudang = GudangMemori(isi: isiContoh(kini));
    pesanan = PesananRepository(gudang, () => kini, const PengabarDemo());
    penyedia = PenyediaRepository(gudang, FotoDemo(gudang));
    laras = Pengguna.dariMap(
      larasId,
      (await gudang.baca('pengguna/$larasId'))!,
    );
  });

  Future<Pesanan> ambil(String id) async =>
      Pesanan.dariMap(id, (await gudang.baca('pesanan/$id'))!);

  Future<DraftPesanan> draft(String id, KategoriJasa k) async => DraftPesanan(
    penyedia: (await penyedia.pantau(id).first)!,
    kategori: k,
    jumlah: 2,
    lokasi: laras.kos!,
  );

  test('data demo bertahan setelah disimpan sebagai JSON', () async {
    final ulang = GudangMemori.dariJson(gudang.keJson());
    expect(ulang.keJson(), gudang.keJson());
    final p = await ulang.baca('pesanan/contoh-laundry');
    expect(Pesanan.dariMap('contoh-laundry', p!).biayaAkhir, 33000);
  });

  test('pesanan baru masuk ke kedua pihak', () async {
    final id = await pesanan.buat(
      laras,
      await draft('demo-nadia', KategoriJasa.masak),
      pesananLain: const [],
    );
    expect((await pesanan.pantauMilik('demo-nadia').first).single.id, id);
    expect((await ambil(id)).estimasiBiaya, 28000);
  });

  test('Penyedia yang tidak siap tidak bisa dipesan', () async {
    await expectLater(
      pesanan.buat(
        laras,
        await draft('demo-putri', KategoriJasa.laundry),
        pesananLain: const [],
      ),
      throwsA(isA<GalatDoIt>()),
    );
  });

  test(
    'harga yang berubah sejak layar dibuka tidak dipakai diam-diam',
    () async {
      final d = await draft('demo-nadia', KategoriJasa.masak);
      await penyedia.aturJasa(
        'demo-nadia',
        harga: {KategoriJasa.masak: 14000},
        bio: '',
      );
      await expectLater(
        pesanan.buat(laras, d, pesananLain: const []),
        throwsA(isA<GalatDoIt>()),
      );
    },
  );

  test('tunggakan menahan pesanan baru', () async {
    final d = await draft('demo-nadia', KategoriJasa.masak);
    await pesanan.ubah(
      'contoh-laundry',
      (p, t) => p.pilihMetode(larasId, MetodeBayar.tunai),
    );
    await pesanan.ubah('contoh-laundry', (p, t) => p.serahkan('demo-salsa', t));
    await pesanan.ubah('contoh-laundry', (p, t) => p.konfirmasi(larasId, t));
    final milik = await pesanan.pantauMilik(larasId).first;
    await expectLater(
      pesanan.buat(laras, d, pesananLain: milik),
      throwsA(isA<GalatDoIt>()),
    );
  });

  test('menerima setelah 30 menit gagal dan statusnya tersimpan', () async {
    kini = kini.add(const Duration(minutes: 31));
    await expectLater(
      pesanan.ubah('contoh-masuk', (p, t) => p.terima('demo-salsa', t)),
      throwsA(isA<GalatDoIt>()),
    );
    expect((await ambil('contoh-masuk')).status, StatusPesanan.kedaluwarsa);
  });

  test('persetujuan Admin membuat profil Penyedia dan menghapus KTM', () async {
    final daftar = (await penyedia.pantauMenunggu().first).single;
    expect(await gudang.baca('foto/${daftar.fotoKtmId}'), isNotNull);
    await penyedia.setujui(daftar);
    final baru = (await penyedia.pantau(daftar.id).first)!;
    expect(baru.siap, isFalse);
    expect(baru.kos.detail, isEmpty);
    expect(await gudang.baca('foto/${daftar.fotoKtmId}'), isNull);
    expect(await penyedia.pantauMenunggu().first, isEmpty);
    await expectLater(penyedia.setujui(daftar), throwsA(isA<GalatDoIt>()));
  });

  test('ulasan menambah rating dan hanya bisa sekali', () async {
    final ulasan = UlasanRepository(gudang, () => kini);
    final p = await ambil('contoh-antar');
    final awal = (await penyedia.pantau('demo-rafi').first)!;
    await ulasan.kirim(p, 5, 'Mantap');
    final akhir = (await penyedia.pantau('demo-rafi').first)!;
    expect(akhir.jumlahUlasan, awal.jumlahUlasan + 1);
    expect(akhir.jumlahBintang, awal.jumlahBintang + 5);
    await expectLater(ulasan.kirim(p, 1, ''), throwsA(isA<GalatDoIt>()));
  });

  test('chat ditolak sebelum pesanan diterima', () async {
    final chat = ObrolanRepository(gudang, () => kini, const PengabarDemo());
    await expectLater(
      chat.kirim('contoh-masuk', 'demo-salsa', 'Halo'),
      throwsA(isA<GalatDoIt>()),
    );
    await chat.kirim('contoh-laundry', larasId, '  Sip  ');
    expect((await chat.pantau('contoh-laundry').first).last.teks, 'Sip');
    expect((await ambil('contoh-laundry')).pesanTerakhir?.teks, 'Sip');
  });

  test('foto yang bukan gambar ditolak dengan pesan jelas', () async {
    await expectLater(
      kecilkanFoto(Uint8List.fromList([1, 2, 3]), JenisFoto.profil),
      throwsA(isA<GalatDoIt>()),
    );
  });
}
