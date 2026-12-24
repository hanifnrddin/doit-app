import 'dart:math';

import 'package:doit_app/core/tema/tema.dart';
import 'package:doit_app/core/tema/warna.dart';
import 'package:doit_app/core/util/format.dart';
import 'package:doit_app/core/util/waktu.dart';
import 'package:doit_app/core/widget/dasar.dart';
import 'package:doit_app/features/akun/data/akun_repository.dart';
import 'package:doit_app/features/penyedia/domain/pendapatan.dart';
import 'package:doit_app/features/pesanan/data/pesanan_repository.dart';
import 'package:doit_app/features/pesanan/domain/pesanan.dart';
import 'package:doit_app/features/pesanan/presentation/kartu_pesanan.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

final pendapatanProvider = Provider<AsyncValue<Pendapatan>>((ref) {
  final uid = ref.watch(uidProvider).value ?? '';
  final kini = ref.watch(jamProvider)();
  return ref
      .watch(pesananSayaProvider)
      .whenData((semua) => Pendapatan.hitung(semua, uid, kini));
});

class PendapatanLayar extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final uid = ref.watch(uidProvider).value ?? '';
    final semua = ref.watch(pesananSayaProvider).value ?? const <Pesanan>[];
    final selesai = [
      for (final p in semua)
        if (p.penyediaId == uid && p.status == StatusPesanan.selesai) p,
    ];
    return LayarDoIt(
      judul: 'Pendapatan',
      child: TampilkanAsync(
        nilai: ref.watch(pendapatanProvider),
        data: (d) => ListView(
          padding: const EdgeInsets.fromLTRB(tepi, 8, tepi, 24),
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: _Angka('Sudah diterima', d.diterima)),
                const SizedBox(width: 10),
                Expanded(child: _Angka('Belum lunas', d.belumLunas)),
              ],
            ),
            const SizedBox(height: 10),
            KartuDoIt(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Tujuh hari terakhir', style: context.teks.bodySmall),
                  Text(
                    rupiah(d.totalMinggu),
                    style: context.teks.headlineSmall,
                  ),
                  const SizedBox(height: 16),
                  GrafikMingguan(d.mingguan),
                ],
              ),
            ),
            JudulBagian('${d.jumlahSelesai} pesanan selesai'),
            if (selesai.isEmpty)
              Text(
                'Pendapatanmu muncul di sini setelah pesanan pertama selesai.',
                style: context.teks.bodyMedium?.copyWith(
                  color: context.warna.redup,
                ),
              ),
            for (final p in selesai) KartuPesanan(p),
          ],
        ),
      ),
    );
  }
}

class _Angka extends StatelessWidget {
  const new(this.label, this.nilai);

  final String label;
  final int nilai;

  @override
  Widget build(BuildContext context) => KartuDoIt(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(label, style: context.teks.bodySmall),
        const SizedBox(height: 2),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(rupiah(nilai), style: context.teks.headlineSmall),
        ),
      ],
    ),
  );
}

/// Batang per hari. Ketuk satu hari untuk melihat angkanya.
class GrafikMingguan extends StatefulWidget {
  const new(this.data, {super.key});

  final List<({DateTime hari, int jumlah})> data;

  @override
  State<GrafikMingguan> createState() => _GrafikMingguanState();
}

class _GrafikMingguanState extends State<GrafikMingguan> {
  /// Awalnya hari dengan pendapatan tertinggi.
  late int _dipilih = () {
    var terbaik = 0;
    for (final (i, h) in widget.data.indexed) {
      if (h.jumlah >= widget.data[terbaik].jumlah) terbaik = i;
    }
    return terbaik;
  }();

  static const double _tinggi = 120;

  @override
  Widget build(BuildContext context) {
    final w = context.warna;
    final maks = widget.data.map((h) => h.jumlah).reduce(max);
    final hari = widget.data[_dipilih];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '${DateFormat('EEEE, d MMM', 'id_ID').format(hari.hari)}: '
          '${rupiah(hari.jumlah)}',
          style: context.teks.labelMedium,
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            for (final (i, h) in widget.data.indexed)
              Expanded(
                child: Semantics(
                  button: true,
                  selected: i == _dipilih,
                  label:
                      '${DateFormat('EEEE', 'id_ID').format(h.hari)}, '
                      '${rupiah(h.jumlah)}',
                  excludeSemantics: true,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => setState(() => _dipilih = i),
                    child: Column(
                      children: [
                        SizedBox(
                          height: _tinggi,
                          child: Align(
                            alignment: Alignment.bottomCenter,
                            child: Container(
                              width: 22,
                              height: maks == 0
                                  ? 2
                                  : max(2, _tinggi * h.jumlah / maks),
                              decoration: BoxDecoration(
                                color: h.jumlah == 0
                                    ? w.garis
                                    : WarnaDoIt.oranye.withValues(
                                        alpha: i == _dipilih ? 1 : 0.5,
                                      ),
                                borderRadius: const BorderRadius.vertical(
                                  top: Radius.circular(4),
                                ),
                              ),
                            ),
                          ),
                        ),
                        Divider(color: w.garis),
                        const SizedBox(height: 6),
                        Text(
                          DateFormat('EEE', 'id_ID').format(h.hari),
                          style: context.teks.labelSmall?.copyWith(
                            color: i == _dipilih ? w.tinta : w.redup,
                            fontWeight: i == _dipilih ? FontWeight.w700 : null,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}
