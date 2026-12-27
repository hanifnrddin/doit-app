import 'package:doit_app/core/tema/tema.dart';
import 'package:doit_app/core/tema/warna.dart';
import 'package:doit_app/core/util/format.dart';
import 'package:doit_app/core/util/waktu.dart';
import 'package:doit_app/core/widget/dasar.dart';
import 'package:doit_app/features/akun/data/akun_repository.dart';
import 'package:doit_app/features/foto/presentation/avatar.dart';
import 'package:doit_app/features/lokasi/domain/titik_lokasi.dart';
import 'package:doit_app/features/pengaturan/data/pengaturan_repository.dart';
import 'package:doit_app/features/penyedia/data/penyedia_repository.dart';
import 'package:doit_app/features/penyedia/domain/penyedia.dart';
import 'package:doit_app/features/pesanan/domain/kategori_jasa.dart';
import 'package:doit_app/features/pesanan/presentation/gaya_pesanan.dart';
import 'package:doit_app/features/ulasan/data/ulasan_repository.dart';
import 'package:doit_app/features/ulasan/domain/ulasan.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

class DetailPenyediaLayar extends ConsumerWidget {
  const new({
    required this.id,
    this.kategori,
    this.ulangDari,
    this.asal = '',
    super.key,
  });

  final String id;
  final KategoriJasa? kategori;
  final String? ulangDari;

  /// Layar tempat kartunya diketuk, supaya fotonya meluncur ke sini.
  final String asal;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final nilai = ref.watch(penyediaProvider(id));
    final p = nilai.value;
    return LayarDoIt(
      judul: 'Profil Penyedia',
      bawah: p == null
          ? null
          : TombolUtama(
              label: p.siap
                  ? 'Pesan ${p.nama.split(' ').first}'
                  : 'Sedang tutup',
              saatDitekan: p.siap
                  ? () => context.push(
                      Uri(
                        path: '/pesan/$id',
                        queryParameters: {
                          'jasa':
                              (p.harga.containsKey(kategori)
                                      ? kategori!
                                      : p.harga.keys.first)
                                  .name,
                          'ulang': ?ulangDari,
                        },
                      ).toString(),
                    )
                  : null,
            ),
      child: TampilkanAsync(
        nilai: nilai,
        data: (p) => p == null
            ? const KeadaanKosong(
                ikon: Icons.person_off_outlined,
                judul: 'Penyedia tidak ditemukan',
                isi: 'Mungkin akunnya sudah tidak aktif.',
              )
            : _Isi(p, asal),
      ),
    );
  }
}

class _Isi extends ConsumerWidget {
  const new(this.p, this.asal);

  final Penyedia p;
  final String asal;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final w = context.warna;
    final tarif = ref.watch(tarifProvider);
    final kos = ref.watch(penggunaProvider).value?.kos;
    final ulasan = ref.watch(ulasanProvider(p.id));
    return ListView(
      padding: const EdgeInsets.fromLTRB(tepi, 8, tepi, 24),
      children: [
        KartuDoIt(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              Hero(
                tag: '$asal-${p.id}',
                child: AvatarDoIt(nama: p.nama, fotoId: p.fotoId, ukuran: 84),
              ),
              const SizedBox(height: 14),
              Text(p.nama, style: context.teks.headlineSmall),
              if (p.kampus.isNotEmpty)
                Text(p.kampus, style: context.teks.bodySmall),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                alignment: WrapAlignment.center,
                children: [
                  LencanaDoIt(
                    'Mahasiswa Terverifikasi',
                    ikon: Icons.verified_rounded,
                    latar: w.berhasilLembut,
                    warna: w.berhasil,
                  ),
                  if (p.siap)
                    LencanaDoIt(
                      'Siap terima pesanan',
                      latar: w.aksenLembut,
                      warna: w.aksen,
                    )
                  else
                    LencanaDoIt('Sedang tutup', latar: w.garis, warna: w.redup),
                ],
              ),
              const SizedBox(height: 16),
              const Divider(),
              const SizedBox(height: 14),
              Wrap(
                spacing: 22,
                runSpacing: 8,
                alignment: WrapAlignment.center,
                children: [
                  BintangRating(rating: p.rating, jumlah: p.jumlahUlasan),
                  Text(
                    [
                      p.kos.label,
                      if (kos != null) jarakTeks(jarakLurusKm(kos, p.kos)),
                    ].join(' · '),
                    style: context.teks.bodySmall,
                  ),
                ],
              ),
            ],
          ),
        ),
        if (p.bio.isNotEmpty) ...[
          const JudulBagian('Tentang'),
          Text(p.bio, style: context.teks.bodyLarge),
        ],
        const JudulBagian('Jasa dan harga'),
        for (final e in p.harga.entries)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: KartuDoIt(
              child: Row(
                children: [
                  Icon(e.key.ikon, color: w.aksen, size: 26),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(e.key.nama, style: context.teks.titleSmall),
                        Text(
                          'Tarif dasar ${rupiah(tarif[e.key]!.tarifDasar)}',
                          style: context.teks.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  Text(
                    '${rupiah(e.value)}/${e.key.satuan}',
                    style: context.teks.titleSmall,
                  ),
                ],
              ),
            ),
          ),
        const JudulBagian('Ulasan'),
        TampilkanAsync(
          nilai: ulasan,
          data: (semua) => semua.isEmpty
              ? Text(
                  'Belum ada ulasan. Kamu bisa jadi yang pertama.',
                  style: context.teks.bodyMedium?.copyWith(color: w.redup),
                )
              : Column(children: [for (final u in semua) _KartuUlasan(u)]),
        ),
      ],
    );
  }
}

class _KartuUlasan extends ConsumerWidget {
  const new(this.u);

  final Ulasan u;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: KartuDoIt(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(u.pelangganNama, style: context.teks.titleSmall),
              ),
              Text(
                waktuRelatif(u.pada, ref.read(jamProvider)()),
                style: context.teks.bodySmall,
              ),
            ],
          ),
          const SizedBox(height: 4),
          Semantics(
            label: '${u.bintang} dari 5 bintang',
            child: Row(
              children: [
                for (var i = 1; i <= 5; i++)
                  Icon(
                    i <= u.bintang
                        ? Icons.star_rounded
                        : Icons.star_outline_rounded,
                    size: 17,
                    color: const Color(0xFFE8973A),
                  ),
              ],
            ),
          ),
          if (u.komentar.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(u.komentar, style: context.teks.bodyMedium),
          ],
        ],
      ),
    ),
  );
}
