import 'package:doit_app/core/tema/warna.dart';
import 'package:doit_app/core/util/format.dart';
import 'package:doit_app/core/widget/dasar.dart';
import 'package:doit_app/features/akun/data/akun_repository.dart';
import 'package:doit_app/features/foto/presentation/avatar.dart';
import 'package:doit_app/features/lokasi/domain/titik_lokasi.dart';
import 'package:doit_app/features/penyedia/data/penyedia_repository.dart';
import 'package:doit_app/features/penyedia/domain/penyedia.dart';
import 'package:doit_app/features/pesanan/domain/kategori_jasa.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

typedef PenyediaDekat = ({Penyedia penyedia, double? km});

/// Penyedia lain beserta jaraknya dari kos pengguna, terdekat dulu. Yang
/// sedang siap selalu di atas.
final penyediaDekatProvider = Provider<AsyncValue<List<PenyediaDekat>>>((ref) {
  final saya = ref.watch(penggunaProvider).value;
  return ref.watch(semuaPenyediaProvider).whenData((semua) {
    final kos = saya?.kos;
    return [
      for (final p in semua)
        if (p.id != saya?.id)
          (penyedia: p, km: kos == null ? null : jarakLurusKm(kos, p.kos)),
    ]..sort((a, b) {
      if (a.penyedia.siap != b.penyedia.siap) return a.penyedia.siap ? -1 : 1;
      return (a.km ?? 0).compareTo(b.km ?? 0);
    });
  });
});

class KartuPenyedia extends StatelessWidget {
  const new({
    required this.data,
    required this.asal,
    this.kategori,
    this.ulangDari,
    super.key,
  });

  final PenyediaDekat data;

  /// Nama layar asal. Foto hanya meluncur ke profil, tidak antar daftar.
  final String asal;

  /// Jasa yang sedang dicari, menentukan harga yang ditampilkan.
  final KategoriJasa? kategori;

  /// Id pesanan gagal yang detailnya dipakai ulang.
  final String? ulangDari;

  @override
  Widget build(BuildContext context) {
    final (:penyedia, :km) = data;
    final w = context.warna;
    final jasa = penyedia.harga.containsKey(kategori)
        ? kategori!
        : penyedia.harga.keys.first;
    final kueri = Uri(
      queryParameters: {'jasa': jasa.name, 'asal': asal, 'ulang': ?ulangDari},
    ).query;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: KartuDoIt(
        padding: const EdgeInsets.all(14),
        saatDitekan: () => context.push('/penyedia/${penyedia.id}?$kueri'),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Hero(
              tag: '$asal-${penyedia.id}',
              child: AvatarDoIt(nama: penyedia.nama, fotoId: penyedia.fotoId),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(penyedia.nama, style: context.teks.titleMedium),
                  const SizedBox(height: 1),
                  Text(
                    [
                      penyedia.harga.keys.map((k) => k.nama).join(', '),
                      if (km != null) jarakTeks(km),
                    ].join(' · '),
                    style: context.teks.bodySmall,
                  ),
                  const SizedBox(height: 5),
                  BintangRating(
                    rating: penyedia.rating,
                    jumlah: penyedia.jumlahUlasan,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text.rich(
                  TextSpan(
                    text: rupiah(penyedia.harga[jasa]!),
                    style: context.teks.titleSmall,
                    children: [
                      TextSpan(
                        text: '/${jasa.satuan}',
                        style: context.teks.bodySmall,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                if (penyedia.siap)
                  FilledButton(
                    key: Key('pesan-${penyedia.id}'),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(72, 40),
                      padding: const EdgeInsets.symmetric(horizontal: 18),
                      textStyle: context.teks.labelMedium,
                    ),
                    onPressed: () =>
                        context.push('/pesan/${penyedia.id}?$kueri'),
                    child: const Text('Pesan'),
                  )
                else
                  LencanaDoIt('Tutup', latar: w.garis, warna: w.redup),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
