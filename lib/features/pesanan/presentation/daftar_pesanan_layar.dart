import 'package:doit_app/core/tema/tema.dart';
import 'package:doit_app/core/tema/warna.dart';
import 'package:doit_app/core/widget/dasar.dart';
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
              child: Text('Pesanan', style: context.teks.headlineMedium),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: tepi),
            child: Wrap(
              spacing: 8,
              children: [
                ChoiceChip(
                  label: const Text('Berjalan'),
                  selected: !_riwayat,
                  onSelected: (_) => setState(() => _riwayat = false),
                ),
                ChoiceChip(
                  label: const Text('Riwayat'),
                  selected: _riwayat,
                  onSelected: (_) => setState(() => _riwayat = true),
                ),
              ],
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
                  return SingleChildScrollView(
                    child: KeadaanKosong(
                      ikon: Icons.receipt_long_outlined,
                      judul: _riwayat
                          ? 'Riwayatmu masih kosong'
                          : 'Tidak ada pesanan berjalan',
                      isi: pelanggan
                          ? 'Pesanan jasamu akan muncul di sini.'
                          : 'Pesanan dari Pelanggan akan muncul di sini.',
                      aksi: pelanggan && !_riwayat ? 'Cari Penyedia' : null,
                      saatAksi: () => context.push('/cari'),
                    ),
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
                  itemBuilder: (_, i) => KartuPesanan(tampil[i]),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
