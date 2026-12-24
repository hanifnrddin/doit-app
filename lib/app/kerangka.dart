import 'dart:async';

import 'package:doit_app/core/tema/tema.dart';
import 'package:doit_app/core/tema/warna.dart';
import 'package:doit_app/core/widget/dasar.dart';
import 'package:doit_app/core/widget/kaca.dart';
import 'package:doit_app/core/widget/navbar.dart';
import 'package:doit_app/features/akun/data/akun_repository.dart';
import 'package:doit_app/features/akun/domain/pengguna.dart';
import 'package:doit_app/features/notifikasi/data/bacaan.dart';
import 'package:doit_app/features/penyedia/data/penyedia_repository.dart';
import 'package:doit_app/features/pesanan/data/pesanan_repository.dart';
import 'package:doit_app/features/pesanan/domain/kategori_jasa.dart';
import 'package:doit_app/features/pesanan/domain/pesanan.dart';
import 'package:doit_app/features/pesanan/presentation/gaya_pesanan.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Kerangka empat tab dengan Center FAB. Tombol tengahnya membuat pesanan
/// untuk Pelanggan, dan membuka atau menutup jasa untuk Penyedia.
class Kerangka extends ConsumerWidget {
  const new({required this.isi, super.key});

  final StatefulNavigationShell isi;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Peran Penyedia yang tersimpan bisa milik akun sebelumnya.
    ref.listen(penyediaSayaProvider, (_, baru) {
      if (baru case AsyncData(value: null)
          when ref.read(peranProvider) == Peran.penyedia) {
        unawaited(ref.read(peranProvider.notifier).ganti(Peran.pelanggan));
      }
    });
    final uid = ref.watch(uidProvider).value ?? '';
    final bacaan = ref.watch(bacaanProvider);
    final pesanan = ref.watch(pesananPeranProvider).value ?? const <Pesanan>[];
    final penyedia = ref.watch(peranProvider) == Peran.penyedia;
    final chatBaru = pesanan.any(
      (p) => chatBelumDibaca(p, uid, bacaan['$uid/${p.id}']),
    );
    final permintaanBaru =
        penyedia && pesanan.any((p) => p.status == StatusPesanan.menunggu);
    return LatarDoIt(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        extendBody: true,
        body: isi,
        bottomNavigationBar: NavbarDoIt(
          aktif: isi.currentIndex,
          saatPilih: (i) =>
              isi.goBranch(i, initialLocation: i == isi.currentIndex),
          tujuan: [
            (
              label: 'Beranda',
              ikon: Icons.home_outlined,
              ikonAktif: Icons.home_rounded,
              titik: false,
            ),
            (
              label: 'Pesanan',
              ikon: Icons.receipt_long_outlined,
              ikonAktif: Icons.receipt_long_rounded,
              titik: permintaanBaru,
            ),
            (
              label: 'Chat',
              ikon: Icons.chat_bubble_outline_rounded,
              ikonAktif: Icons.chat_bubble_rounded,
              titik: chatBaru,
            ),
            (
              label: 'Profil',
              ikon: Icons.person_outline_rounded,
              ikonAktif: Icons.person_rounded,
              titik: false,
            ),
          ],
          tombolTengah: penyedia
              ? const _TombolSiap()
              : TombolTengah(
                  key: const Key('tombol-pesan'),
                  ikon: Icons.add_rounded,
                  label: 'Buat pesanan',
                  saatDitekan: () => _pilihJasa(context),
                ),
        ),
      ),
    );
  }

  Future<void> _pilihJasa(BuildContext context) async {
    final k = await showModalBottomSheet<KategoriJasa>(
      context: context,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(tepi, 0, tepi, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Butuh bantuan apa?', style: context.teks.headlineSmall),
              const SizedBox(height: 14),
              for (final k in KategoriJasa.values)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: KartuDoIt(
                    key: Key('pilih-${k.name}'),
                    saatDitekan: () => context.pop(k),
                    child: Row(
                      children: [
                        Icon(k.ikon, color: context.warna.aksen, size: 28),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(k.nama, style: context.teks.titleSmall),
                              Text(k.ringkas, style: context.teks.bodySmall),
                            ],
                          ),
                        ),
                        const Icon(Icons.chevron_right_rounded),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
    if (k != null && context.mounted) {
      unawaited(context.push('/cari?jasa=${k.name}'));
    }
  }
}

class _TombolSiap extends ConsumerStatefulWidget {
  const new();

  @override
  ConsumerState<_TombolSiap> createState() => _TombolSiapState();
}

class _TombolSiapState extends ConsumerState<_TombolSiap> with AksiLayar {
  @override
  Widget build(BuildContext context) {
    final p = ref.watch(penyediaSayaProvider).value;
    final siap = p?.siap ?? false;
    return TombolTengah(
      key: const Key('tombol-siap'),
      ikon: Icons.power_settings_new_rounded,
      label: siap ? 'Berhenti terima pesanan' : 'Mulai terima pesanan',
      redup: !siap,
      saatDitekan: p == null || sibuk
          ? null
          : () => jalankan(
              () => ref
                  .read(penyediaRepositoryProvider)
                  .aturSiap(p.id, siap: !siap),
              berhasil: siap
                  ? 'Kamu tutup. Pesanan yang berjalan tetap lanjut.'
                  : 'Kamu buka. Pelanggan sudah bisa memesan.',
            ),
    );
  }
}
