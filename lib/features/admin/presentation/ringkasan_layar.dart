import 'package:doit_app/core/tema/tema.dart';
import 'package:doit_app/core/tema/warna.dart';
import 'package:doit_app/core/util/format.dart';
import 'package:doit_app/core/util/waktu.dart';
import 'package:doit_app/core/widget/dasar.dart';
import 'package:doit_app/core/widget/gerak.dart';
import 'package:doit_app/core/widget/navbar.dart';
import 'package:doit_app/features/admin/data/admin_repository.dart';
import 'package:doit_app/features/admin/domain/ringkasan.dart';
import 'package:doit_app/features/pengaturan/data/pengaturan_repository.dart';
import 'package:doit_app/features/penyedia/data/penyedia_repository.dart';
import 'package:doit_app/features/penyedia/presentation/pendapatan_layar.dart';
import 'package:doit_app/features/pesanan/domain/pesanan.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

final ringkasanProvider = Provider<Ringkasan>(
  (ref) => Ringkasan.hitung(
    ref.watch(semuaPesananProvider).value ?? const <Pesanan>[],
    ref.watch(jamProvider)(),
  ),
);

/// Halaman depan Admin: angka penting, hal yang perlu ditangani, dan semua
/// kendali.
class RingkasanLayar extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final r = ref.watch(ringkasanProvider);
    final pengguna = ref.watch(semuaPenggunaProvider).value?.length ?? 0;
    final penyedia = ref.watch(penyediaMentahProvider).value ?? const [];
    final blokir = ref.watch(semuaBlokirProvider).value?.length ?? 0;
    final menunggu = ref.watch(pendaftaranMenungguProvider).value?.length ?? 0;
    final tutup = ref.watch(tarifProvider).values.where((t) => !t.buka).length;
    final pengumuman = ref.watch(pengumumanProvider).value;
    final buka = penyedia.where((p) => p.siap).length;
    return SafeArea(
      bottom: false,
      child: ListView(
        padding: EdgeInsets.fromLTRB(tepi, 20, tepi, NavbarDoIt.ruang(context)),
        children: [
          Text('Admin DoIt', style: context.teks.bodySmall),
          Semantics(
            header: true,
            child: JudulPerKata(
              'Ringkasan hari ini',
              gaya: context.teks.headlineMedium,
            ),
          ),
          const SizedBox(height: 16),
          _KartuNilai(r),
          const SizedBox(height: 10),
          _Kisi([
            _Statistik(
              ikon: Icons.receipt_long_outlined,
              nilai: '${r.berjalan}',
              label: 'Pesanan berjalan',
              tambahan: '${r.hariIni} baru hari ini',
              saatDitekan: () => context.go('/admin/pesanan'),
            ),
            _Statistik(
              ikon: Icons.group_outlined,
              nilai: '$pengguna',
              label: 'Pengguna',
              tambahan: blokir == 0 ? 'Tidak ada diblokir' : '$blokir diblokir',
              saatDitekan: () => context.go('/admin/pengguna'),
            ),
            _Statistik(
              ikon: Icons.handyman_outlined,
              nilai: '${penyedia.length}',
              label: 'Penyedia',
              tambahan: '$buka siap sekarang',
              saatDitekan: () => context.go('/admin/pengguna?saring=penyedia'),
            ),
            _Statistik(
              ikon: Icons.trending_down_rounded,
              nilai: '${r.persenGagal}%',
              label: 'Pesanan gagal',
              tambahan: 'Ditolak, batal, atau lewat',
              saatDitekan: () => context.go('/admin/pesanan?saring=gagal'),
            ),
          ]),
          const JudulBagian('Perlu ditangani'),
          if (menunggu == 0 && r.belumLunas == 0)
            KartuDoIt(
              child: Text(
                'Semua beres. Tidak ada yang menunggu kamu.',
                style: context.teks.bodyMedium?.copyWith(
                  color: context.warna.redup,
                ),
              ),
            )
          else
            KartuDoIt(
              potong: true,
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  if (menunggu > 0)
                    BarisMenu(
                      key: const Key('menu-tinjau'),
                      ikon: Icons.fact_check_outlined,
                      judul: '$menunggu pendaftaran menunggu ditinjau',
                      saatDitekan: () => context.push('/admin/tinjau'),
                    ),
                  if (menunggu > 0 && r.belumLunas > 0)
                    const Divider(indent: 56),
                  if (r.belumLunas > 0)
                    BarisMenu(
                      ikon: Icons.payments_outlined,
                      judul: '${r.belumLunas} pesanan selesai belum lunas',
                      keterangan: rupiah(r.nilaiBelumLunas),
                      saatDitekan: () =>
                          context.go('/admin/pesanan?saring=belumLunas'),
                    ),
                ],
              ),
            ),
          const JudulBagian('Kendali'),
          KartuDoIt(
            potong: true,
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                BarisMenu(
                  key: const Key('menu-tarif'),
                  ikon: Icons.sell_outlined,
                  judul: 'Jasa dan tarif',
                  keterangan: tutup == 0
                      ? 'Semua jasa dibuka'
                      : '$tutup jasa ditutup',
                  saatDitekan: () => context.push('/admin/tarif'),
                ),
                const Divider(indent: 56),
                BarisMenu(
                  key: const Key('menu-pengumuman'),
                  ikon: Icons.campaign_outlined,
                  judul: 'Pengumuman',
                  keterangan: pengumuman ?? 'Tidak ada yang tampil',
                  saatDitekan: () => context.push('/admin/pengumuman'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _KartuNilai extends StatelessWidget {
  const new(this.r);

  final Ringkasan r;

  @override
  Widget build(BuildContext context) => KartuDoIt(
    padding: const EdgeInsets.all(18),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Nilai pesanan lunas, tujuh hari', style: context.teks.bodySmall),
        Text(rupiah(r.totalMinggu), style: context.teks.displaySmall),
        const SizedBox(height: 14),
        GrafikMingguan(r.mingguan),
      ],
    ),
  );
}

class _Kisi extends StatelessWidget {
  const new(this.isi);

  final List<Widget> isi;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      for (var i = 0; i < isi.length; i += 2) ...[
        if (i > 0) const SizedBox(height: 10),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: isi[i]),
              const SizedBox(width: 10),
              Expanded(child: isi[i + 1]),
            ],
          ),
        ),
      ],
    ],
  );
}

class _Statistik extends StatelessWidget {
  const new({
    required this.ikon,
    required this.nilai,
    required this.label,
    required this.tambahan,
    required this.saatDitekan,
  });

  final IconData ikon;
  final String nilai;
  final String label;
  final String tambahan;
  final VoidCallback saatDitekan;

  @override
  Widget build(BuildContext context) => KartuDoIt(
    saatDitekan: saatDitekan,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(ikon, color: context.warna.aksen, size: 24),
        const SizedBox(height: 10),
        Text(nilai, style: context.teks.headlineMedium),
        Text(label, style: context.teks.titleSmall),
        Text(tambahan, style: context.teks.bodySmall),
      ],
    ),
  );
}
