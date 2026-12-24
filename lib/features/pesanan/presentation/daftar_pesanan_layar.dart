import 'package:doit_app/core/tema/tema.dart';
import 'package:doit_app/core/tema/warna.dart';
import 'package:doit_app/core/widget/dasar.dart';
import 'package:doit_app/core/widget/gerak.dart';
import 'package:doit_app/core/widget/navbar.dart';
import 'package:doit_app/features/akun/data/akun_repository.dart';
import 'package:doit_app/features/akun/domain/pengguna.dart';
import 'package:doit_app/features/pesanan/data/pesanan_repository.dart';
import 'package:doit_app/features/pesanan/domain/pesanan.dart';
import 'package:doit_app/features/pesanan/presentation/kartu_pesanan.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

class DaftarPesananLayar extends ConsumerStatefulWidget {
  const new({super.key});

  @override
  ConsumerState<DaftarPesananLayar> createState() => _DaftarPesananLayarState();
}

class _DaftarPesananLayarState extends ConsumerState<DaftarPesananLayar> {
  bool _riwayat = false;

  @override
  Widget build(BuildContext context) {
    final pelanggan = ref.watch(peranProvider) == Peran.pelanggan;
    return SafeArea(
      bottom: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(tepi, 20, tepi, 14),
            child: Semantics(
              header: true,
              child: JudulPerKata('Pesanan', gaya: context.teks.headlineMedium),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: tepi),
            child: SizedBox(
              width: 250,
              child: PilihanGeser<bool>(
                dipilih: _riwayat,
                saatPilih: (v) => setState(() => _riwayat = v),
                pilihan: const [
                  (nilai: false, label: 'Berjalan', ikon: null, kunci: null),
                  (nilai: true, label: 'Riwayat', ikon: null, kunci: null),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          Expanded(
            child: TampilkanAsync<List<Pesanan>>(
              nilai: ref.watch(pesananPeranProvider),
              data: (semua) {
                final tampil = [
                  for (final p in semua)
                    if (p.status.berakhir == _riwayat) p,
                ];
                if (tampil.isEmpty) {
                  return KeadaanKosong(
                    ikon: Icons.receipt_long_outlined,
                    judul: _riwayat
                        ? 'Riwayatmu masih kosong'
                        : 'Tidak ada pesanan berjalan',
                    isi: pelanggan
                        ? 'Pesanan jasamu akan muncul di sini.'
                        : 'Pesanan dari Pelanggan akan muncul di sini.',
                    aksi: pelanggan && !_riwayat ? 'Cari Penyedia' : null,
                    saatAksi: () => context.push('/cari'),
                    ruangBawah: NavbarDoIt.ruang(context),
                  );
                }
                return ListView.builder(
                  padding: EdgeInsets.fromLTRB(
                    tepi,
                    4,
                    tepi,
                    NavbarDoIt.ruang(context),
                  ),
                  itemCount: tampil.length,
                  addRepaintBoundaries: false,
                  findChildIndexCallback: (k) {
                    final i = tampil.indexWhere((p) => ValueKey(p.id) == k);
                    return i < 0 ? null : i;
                  },
                  itemBuilder: (_, i) => PindahHalus(
                    key: ValueKey(tampil[i].id),
                    versi: Object.hashAll([for (final p in tampil) p.id]),
                    child: KartuPesanan(tampil[i]),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
