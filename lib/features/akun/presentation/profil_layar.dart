import 'package:doit_app/core/tema/tampilan.dart';
import 'package:doit_app/core/tema/tema.dart';
import 'package:doit_app/core/tema/warna.dart';
import 'package:doit_app/core/widget/dasar.dart';
import 'package:doit_app/core/widget/gerak.dart';
import 'package:doit_app/core/widget/navbar.dart';
import 'package:doit_app/demo/modus_demo.dart';
import 'package:doit_app/features/akun/data/akun_repository.dart';
import 'package:doit_app/features/akun/domain/pengguna.dart';
import 'package:doit_app/features/akun/presentation/masuk_layar.dart';
import 'package:doit_app/features/foto/presentation/avatar.dart';
import 'package:doit_app/features/penyedia/data/penyedia_repository.dart';
import 'package:doit_app/features/penyedia/domain/penyedia.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

class ProfilLayar extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = ref.watch(penggunaProvider).value;
    if (p == null) return const SizedBox.shrink();
    final w = context.warna;
    final penyedia = ref.watch(penyediaSayaProvider).value;
    final admin = ref.watch(adminProvider).value ?? false;
    final menunggu = ref.watch(pendaftaranMenungguProvider).value?.length ?? 0;
    final demo = ref.watch(modusDemoProvider);
    final tampilan = ref.watch(tampilanProvider);

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: EdgeInsets.fromLTRB(tepi, 20, tepi, NavbarDoIt.ruang(context)),
        children: [
          Row(
            children: [
              AvatarDoIt(nama: p.nama, fotoId: p.fotoId, ukuran: 68),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(p.nama, style: context.teks.headlineSmall),
                    Text(p.email, style: context.teks.bodySmall),
                    if (penyedia != null) ...[
                      const SizedBox(height: 6),
                      LencanaDoIt(
                        'Mahasiswa Terverifikasi',
                        ikon: Icons.verified_rounded,
                        latar: w.berhasilLembut,
                        warna: w.berhasil,
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),
          _KartuPeran(penyedia: penyedia),
          const SizedBox(height: 14),
          _Kelompok([
            _Baris(
              ikon: Icons.person_outline_rounded,
              judul: 'Ubah profil',
              saatDitekan: () => context.push('/ubah-profil'),
            ),
            if (penyedia != null)
              _Baris(
                ikon: Icons.sell_outlined,
                judul: 'Jasa dan harga',
                saatDitekan: () => context.push('/kelola-jasa'),
              ),
            if (admin)
              _Baris(
                key: const Key('menu-admin'),
                ikon: Icons.verified_user_outlined,
                judul: 'Tinjau pendaftaran',
                keterangan: menunggu == 0
                    ? 'Tidak ada yang menunggu'
                    : '$menunggu menunggu',
                saatDitekan: () => context.push('/admin'),
              ),
          ]),
          const JudulBagian('Tampilan'),
          Masuk(
            child: PilihanGeser<ThemeMode>(
              dipilih: tampilan.mode,
              saatPilih: (m) => ref.read(tampilanProvider.notifier).aturMode(m),
              pilihan: const [
                (
                  nilai: ThemeMode.system,
                  label: 'Ikut HP',
                  ikon: null,
                  kunci: null,
                ),
                (
                  nilai: ThemeMode.light,
                  label: 'Terang',
                  ikon: null,
                  kunci: null,
                ),
                (
                  nilai: ThemeMode.dark,
                  label: 'Gelap',
                  ikon: null,
                  kunci: null,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Text('Efek visual', style: context.teks.titleSmall),
          const SizedBox(height: 2),
          Text(
            'Penuh menambahkan blur asli di navbar, tapi gulirnya lebih berat.',
            style: context.teks.bodySmall,
          ),
          const SizedBox(height: 10),
          Masuk(
            child: PilihanGeser<EfekVisual>(
              dipilih: tampilan.efek,
              saatPilih: (e) => ref.read(tampilanProvider.notifier).aturEfek(e),
              pilihan: [
                for (final e in EfekVisual.values)
                  (nilai: e, label: e.label, ikon: null, kunci: null),
              ],
            ),
          ),
          if (demo != null) ...[
            const JudulBagian('Mode demo'),
            _Kelompok([
              _Baris(
                key: const Key('ganti-akun'),
                ikon: Icons.switch_account_outlined,
                judul: 'Ganti akun contoh',
                saatDitekan: () => _pilihAkun(context, demo),
              ),
              _Baris(
                ikon: Icons.restart_alt_rounded,
                judul: 'Kembalikan data contoh',
                saatDitekan: () {
                  demo.kembalikanAwal();
                  tampilkanPesan(context, 'Data contoh sudah seperti awal.');
                },
              ),
            ]),
          ],
          const SizedBox(height: 22),
          OutlinedButton(
            onPressed: () => ref.read(layananMasukProvider).keluar(),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );
  }

  void _pilihAkun(BuildContext context, ModusDemo demo) => bukaLembar<void>(
    context,
    Builder(
      builder: (context) =>
          PilihanAkunContoh(demo: demo, sesudah: () => context.pop()),
    ),
  );
}

/// Berganti peran, atau ajakan mendaftar sebagai Penyedia.
class _KartuPeran extends ConsumerWidget {
  const new({required this.penyedia});

  final Penyedia? penyedia;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final w = context.warna;
    if (penyedia != null) {
      return Masuk(
        child: PilihanGeser<Peran>(
          dipilih: ref.watch(peranProvider),
          saatPilih: (p) => ref.read(peranProvider.notifier).ganti(p),
          pilihan: const [
            (
              nilai: Peran.pelanggan,
              label: 'Pelanggan',
              ikon: Icons.shopping_bag_outlined,
              kunci: Key('peran-pelanggan'),
            ),
            (
              nilai: Peran.penyedia,
              label: 'Penyedia',
              ikon: Icons.handyman_outlined,
              kunci: Key('peran-penyedia'),
            ),
          ],
        ),
      );
    }

    final daftar = ref.watch(pendaftaranSayaProvider).value;
    final (judul, isi, tombol) = switch (daftar?.status) {
      StatusPendaftaran.menunggu => (
        'Pendaftaranmu sedang ditinjau',
        'Admin memeriksa data dan KTM-mu. Kamu tetap bisa memesan jasa.',
        null,
      ),
      StatusPendaftaran.ditolak => (
        'Pendaftaranmu belum disetujui',
        daftar!.alasan,
        'Perbaiki pendaftaran',
      ),
      _ => (
        'Punya waktu luang?',
        'Tawarkan jasamu ke teman kos dan atur sendiri kapan kamu siap.',
        'Jadi Penyedia',
      ),
    };
    return KartuDoIt(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(judul, style: context.teks.titleMedium),
          const SizedBox(height: 4),
          Text(isi, style: context.teks.bodyMedium?.copyWith(color: w.redup)),
          if (tombol != null) ...[
            const SizedBox(height: 14),
            FilledButton(
              onPressed: () => context.push('/jadi-penyedia'),
              child: Text(tombol),
            ),
          ],
        ],
      ),
    );
  }
}

class _Kelompok extends StatelessWidget {
  const new(this.baris);

  final List<Widget> baris;

  @override
  Widget build(BuildContext context) => KartuDoIt(
    potong: true,
    padding: EdgeInsets.zero,
    child: Column(
      children: [
        for (final (i, b) in baris.indexed) ...[
          if (i > 0) const Divider(indent: 56),
          b,
        ],
      ],
    ),
  );
}

class _Baris extends StatelessWidget {
  const new({
    required this.ikon,
    required this.judul,
    required this.saatDitekan,
    this.keterangan,
    super.key,
  });

  final IconData ikon;
  final String judul;
  final String? keterangan;
  final VoidCallback saatDitekan;

  @override
  Widget build(BuildContext context) => ListTile(
    minTileHeight: 58,
    leading: Icon(ikon, color: context.warna.tinta),
    title: Text(judul, style: context.teks.titleSmall),
    subtitle: keterangan == null
        ? null
        : Text(keterangan!, style: context.teks.bodySmall),
    trailing: Icon(Icons.chevron_right_rounded, color: context.warna.redup),
    onTap: saatDitekan,
  );
}
