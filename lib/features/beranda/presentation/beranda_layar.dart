import 'package:doit_app/core/tema/tema.dart';
import 'package:doit_app/core/tema/warna.dart';
import 'package:doit_app/core/util/format.dart';
import 'package:doit_app/core/widget/dasar.dart';
import 'package:doit_app/core/widget/gerak.dart';
import 'package:doit_app/core/widget/kaca.dart';
import 'package:doit_app/core/widget/navbar.dart';
import 'package:doit_app/features/admin/presentation/kendali_layar.dart';
import 'package:doit_app/features/akun/data/akun_repository.dart';
import 'package:doit_app/features/akun/domain/pengguna.dart';
import 'package:doit_app/features/foto/presentation/avatar.dart';
import 'package:doit_app/features/notifikasi/data/bacaan.dart';
import 'package:doit_app/features/penyedia/data/penyedia_repository.dart';
import 'package:doit_app/features/penyedia/presentation/kartu_penyedia.dart';
import 'package:doit_app/features/penyedia/presentation/pendapatan_layar.dart';
import 'package:doit_app/features/pesanan/data/pesanan_repository.dart';
import 'package:doit_app/features/pesanan/domain/kategori_jasa.dart';
import 'package:doit_app/features/pesanan/domain/pesanan.dart';
import 'package:doit_app/features/pesanan/presentation/gaya_pesanan.dart';
import 'package:doit_app/features/pesanan/presentation/kartu_pesanan.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

class BerandaLayar extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      ref.watch(peranProvider) == Peran.pelanggan
      ? const _BerandaPelanggan()
      : const _BerandaPenyedia();
}

class _Kepala extends ConsumerWidget {
  const new({required this.atas, required this.judul, this.saatDitekan});

  final String atas;
  final String judul;
  final VoidCallback? saatDitekan;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = ref.watch(penggunaProvider).value;
    return Row(
      children: [
        Tooltip(
          message: 'Profil',
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () => context.go('/profil'),
            child: AvatarDoIt(nama: p?.nama ?? '', fotoId: p?.fotoId),
          ),
        ),
        Expanded(
          child: Semantics(
            button: saatDitekan != null,
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: saatDitekan,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                child: Column(
                  children: [
                    Text(atas, style: context.teks.bodySmall),
                    Text(
                      judul,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.teks.titleSmall,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        TombolKaca(
          ikon: Icons.notifications_none_rounded,
          label: 'Notifikasi',
          adaTitik: ref.watch(adaKabarBaruProvider),
          saatDitekan: () => context.push('/notifikasi'),
        ),
      ],
    );
  }
}

class _BerandaPelanggan extends ConsumerWidget {
  const new();

  /// Pesanan yang paling butuh perhatian didahulukan.
  static int _penting(Pesanan p) {
    if (p.menungguPersetujuan) return 0;
    if (p.status == StatusPesanan.diserahkan) return 1;
    if (p.bisaDibayar && p.metode != MetodeBayar.tunai) return 2;
    return 3;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pengguna = ref.watch(penggunaProvider).value;
    final pesanan = ref.watch(pesananPeranProvider).value ?? const <Pesanan>[];
    final berjalan = [
      for (final p in pesanan)
        if (!p.status.berakhir) p,
    ]..sort((a, b) => _penting(a).compareTo(_penting(b)));
    final tunggakan = pesanan
        .where((p) => punyaTunggakan(p, pengguna?.id ?? ''))
        .firstOrNull;
    return SafeArea(
      bottom: false,
      child: ListView(
        padding: EdgeInsets.fromLTRB(tepi, 12, tepi, NavbarDoIt.ruang(context)),
        children: [
          _Kepala(
            atas: 'Lokasi kos',
            judul: pengguna?.kos?.teks ?? 'Belum diatur',
            saatDitekan: () => context.push('/ubah-profil'),
          ),
          const KartuPengumuman(),
          const SizedBox(height: 16),
          Masuk(
            child: Kaca(
              sudut: 30,
              padding: const EdgeInsets.fromLTRB(18, 6, 6, 6),
              labelSemantik: 'Cari penyedia atau jasa',
              saatDitekan: () => context.push('/cari'),
              child: Row(
                children: [
                  Icon(Icons.search_rounded, color: context.warna.tinta),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Cari penyedia atau jasa',
                      style: context.teks.bodyMedium?.copyWith(
                        color: context.warna.redup,
                      ),
                    ),
                  ),
                  IconButton.filled(
                    tooltip: 'Saring',
                    onPressed: () => context.push('/cari?saring=1'),
                    icon: const Icon(Icons.tune_rounded, size: 20),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          const _PilihanKategori(),
          if (tunggakan != null) ...[
            const SizedBox(height: 18),
            KartuDoIt(
              warna: context.warna.bahayaLembut,
              saatDitekan: () => context.push('/bayar/${tunggakan.id}'),
              child: Row(
                children: [
                  Icon(
                    Icons.error_outline_rounded,
                    color: context.warna.bahaya,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Lunasi ${rupiah(tunggakan.biayaAkhir)} ke '
                      '${tunggakan.penyediaNama} sebelum memesan lagi.',
                      style: context.teks.bodyMedium,
                    ),
                  ),
                  const Icon(Icons.chevron_right_rounded),
                ],
              ),
            ),
          ],
          if (berjalan.isNotEmpty) ...[
            JudulBagian(
              'Pesanan berjalan',
              aksi: 'Lihat semua',
              saatAksi: () => context.go('/pesanan'),
            ),
            KartuUtama(berjalan.first),
          ],
          JudulBagian(
            'Penyedia terdekat',
            aksi: 'Lihat semua',
            saatAksi: () => context.push('/cari'),
          ),
          TampilkanAsync(
            nilai: ref.watch(penyediaDekatProvider),
            cobaLagi: () => muatUlangPenyedia(ref),
            data: (semua) => semua.isEmpty
                ? const KeadaanKosong(
                    ikon: Icons.groups_outlined,
                    judul: 'Belum ada Penyedia di sini',
                    isi: 'Ajak teman kosmu, atau jadi yang pertama.',
                  )
                : Column(
                    children: [
                      for (final d in semua.take(4))
                        KartuPenyedia(data: d, asal: 'beranda'),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

class _PilihanKategori extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      for (final k in KategoriJasa.values) ...[
        if (k.index > 0) const SizedBox(width: 10),
        Expanded(
          child: Column(
            children: [
              Masuk(
                child: Sentuh(
                  child: Kaca(
                    key: Key('kategori-${k.name}'),
                    sudut: 20,
                    labelSemantik: k.nama,
                    saatDitekan: () => context.push('/cari?jasa=${k.name}'),
                    child: SizedBox(
                      height: 66,
                      child: Center(
                        child: Icon(
                          k.ikon,
                          size: 30,
                          color: context.warna.aksen,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 7),
              Masuk(
                child: ExcludeSemantics(
                  child: Text(
                    k.nama,
                    textAlign: TextAlign.center,
                    style: context.teks.labelSmall,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    ],
  );
}

class _BerandaPenyedia extends ConsumerWidget {
  const new();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final w = context.warna;
    final penyedia = ref.watch(penyediaSayaProvider).value;
    final pesanan = ref.watch(pesananPeranProvider).value ?? const <Pesanan>[];
    final masuk = [
      for (final p in pesanan)
        if (p.status == StatusPesanan.menunggu) p,
    ];
    final aktif = [
      for (final p in pesanan)
        if (!p.status.berakhir && p.status != StatusPesanan.menunggu) p,
    ];
    final siap = penyedia?.siap ?? false;
    final uang = ref.watch(pendapatanProvider).value;
    return SafeArea(
      bottom: false,
      child: ListView(
        padding: EdgeInsets.fromLTRB(tepi, 12, tepi, NavbarDoIt.ruang(context)),
        children: [
          _Kepala(
            atas: 'Mode Penyedia',
            judul: siap ? 'Siap terima pesanan' : 'Sedang tutup',
          ),
          const KartuPengumuman(),
          const SizedBox(height: 16),
          Masuk(
            child: Sentuh(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: WarnaDoIt.gradasiUtama,
                  borderRadius: BorderRadius.circular(Sudut.besar),
                ),
                child: Material(
                  type: MaterialType.transparency,
                  child: InkWell(
                    key: const Key('kartu-pendapatan'),
                    borderRadius: BorderRadius.circular(Sudut.besar),
                    onTap: () => context.push('/pendapatan'),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const LencanaDoIt(
                            'Tujuh hari terakhir',
                            ikon: Icons.insights_rounded,
                            latar: Colors.white,
                            warna: WarnaDoIt.hitam,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            rupiah(uang?.totalMinggu ?? 0),
                            style: context.teks.displaySmall?.copyWith(
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 14),
                          DecoratedBox(
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(22),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 18,
                                vertical: 13,
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      'Belum lunas '
                                      '${rupiah(uang?.belumLunas ?? 0)}',
                                      style: context.teks.labelMedium?.copyWith(
                                        color: WarnaDoIt.hitam,
                                      ),
                                    ),
                                  ),
                                  const Icon(
                                    Icons.arrow_forward_rounded,
                                    size: 20,
                                    color: WarnaDoIt.hitam,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const JudulBagian('Permintaan baru'),
          if (masuk.isEmpty)
            KartuDoIt(
              child: Text(
                siap
                    ? 'Belum ada permintaan. Kamu akan melihatnya di sini.'
                    : 'Kamu sedang tutup. Ketuk tombol tengah di bawah untuk '
                          'mulai menerima pesanan.',
                style: context.teks.bodyMedium?.copyWith(color: w.redup),
              ),
            ),
          for (final p in masuk) KartuPesanan(p),
          if (aktif.isNotEmpty) ...[
            JudulBagian(
              'Sedang berjalan',
              aksi: 'Lihat semua',
              saatAksi: () => context.go('/pesanan'),
            ),
            for (final p in aktif) KartuPesanan(p),
          ],
        ],
      ),
    );
  }
}
