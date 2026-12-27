import 'package:doit_app/core/tema/warna.dart';
import 'package:doit_app/core/widget/kaca.dart';
import 'package:doit_app/core/widget/navbar.dart';
import 'package:doit_app/features/penyedia/data/penyedia_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Kerangka khusus Admin, terpisah penuh dari Pelanggan dan Penyedia. Tombol
/// tengahnya membuka pendaftaran yang menunggu ditinjau.
class KerangkaAdmin extends ConsumerWidget {
  const new({required this.isi, super.key});

  final StatefulNavigationShell isi;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final menunggu = ref.watch(pendaftaranMenungguProvider).value?.length ?? 0;
    return LatarDoIt(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        extendBody: true,
        body: isi,
        bottomNavigationBar: NavbarDoIt(
          aktif: isi.currentIndex,
          saatPilih: (i) =>
              isi.goBranch(i, initialLocation: i == isi.currentIndex),
          tujuan: const [
            (
              label: 'Ringkasan',
              ikon: Icons.space_dashboard_outlined,
              ikonAktif: Icons.space_dashboard_rounded,
              titik: false,
            ),
            (
              label: 'Pesanan',
              ikon: Icons.receipt_long_outlined,
              ikonAktif: Icons.receipt_long_rounded,
              titik: false,
            ),
            (
              label: 'Pengguna',
              ikon: Icons.group_outlined,
              ikonAktif: Icons.group_rounded,
              titik: false,
            ),
            (
              label: 'Profil',
              ikon: Icons.person_outline_rounded,
              ikonAktif: Icons.person_rounded,
              titik: false,
            ),
          ],
          tombolTengah: Badge(
            isLabelVisible: menunggu > 0,
            label: Text('$menunggu'),
            backgroundColor: context.warna.tinta,
            textColor: context.warna.latar,
            offset: const Offset(-4, 2),
            child: TombolTengah(
              key: const Key('tombol-tinjau'),
              ikon: Icons.fact_check_outlined,
              label: menunggu == 0
                  ? 'Tinjau pendaftaran'
                  : 'Tinjau pendaftaran, $menunggu menunggu',
              saatDitekan: () => context.push('/admin/tinjau'),
            ),
          ),
        ),
      ),
    );
  }
}
