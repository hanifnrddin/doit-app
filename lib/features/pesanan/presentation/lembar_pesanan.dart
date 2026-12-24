import 'package:doit_app/core/tema/tema.dart';
import 'package:doit_app/core/tema/warna.dart';
import 'package:doit_app/core/util/format.dart';
import 'package:doit_app/core/widget/dasar.dart';
import 'package:doit_app/features/pesanan/domain/pesanan.dart';
import 'package:doit_app/features/pesanan/presentation/pengatur_jumlah.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Meminta alasan sebelum menolak atau membatalkan. `null` kalau ditutup.
Future<String?> mintaAlasan(
  BuildContext context, {
  required String judul,
  required String tombol,
  List<String> pilihan = const [],
  bool wajib = false,
}) => showModalBottomSheet<String>(
  context: context,
  isScrollControlled: true,
  builder: (_) => _LembarAlasan(judul, tombol, pilihan, wajib: wajib),
);

class _LembarAlasan extends StatefulWidget {
  const new(this.judul, this.tombol, this.pilihan, {required this.wajib});

  final String judul;
  final String tombol;
  final List<String> pilihan;
  final bool wajib;

  @override
  State<_LembarAlasan> createState() => _LembarAlasanState();
}

class _LembarAlasanState extends State<_LembarAlasan> {
  final _isi = TextEditingController();

  @override
  void dispose() {
    _isi.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    child: SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        tepi,
        0,
        tepi,
        16 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(widget.judul, style: context.teks.headlineSmall),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final p in widget.pilihan)
                ActionChip(
                  label: Text(p),
                  onPressed: () => setState(() => _isi.text = p),
                ),
            ],
          ),
          const SizedBox(height: 14),
          TextField(
            key: const Key('alasan'),
            controller: _isi,
            maxLength: 160,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              labelText: widget.wajib ? 'Alasan' : 'Alasan (opsional)',
            ),
          ),
          const SizedBox(height: 8),
          TombolUtama(
            label: widget.tombol,
            saatDitekan: widget.wajib && _isi.text.trim().isEmpty
                ? null
                : () => context.pop(_isi.text.trim()),
          ),
        ],
      ),
    ),
  );
}

/// Meminta jumlah sebenarnya untuk Koreksi Jumlah.
Future<double?> mintaKoreksi(BuildContext context, Pesanan p) =>
    showModalBottomSheet<double>(
      context: context,
      builder: (_) => _LembarKoreksi(p),
    );

class _LembarKoreksi extends StatefulWidget {
  const new(this.p);

  final Pesanan p;

  @override
  State<_LembarKoreksi> createState() => _LembarKoreksiState();
}

class _LembarKoreksiState extends State<_LembarKoreksi> {
  late double _jumlah = widget.p.jumlah;

  @override
  Widget build(BuildContext context) {
    final p = widget.p;
    final biaya = p.kategori.hitungBiaya(
      hargaSatuan: p.hargaSatuan,
      jumlah: _jumlah,
    );
    final naik = biaya > p.estimasiBiaya;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(tepi, 0, tepi, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Jumlah sebenarnya', style: context.teks.headlineSmall),
            const SizedBox(height: 4),
            Text(
              'Hanya bisa sekali, jadi pastikan sudah pas.',
              style: context.teks.bodySmall,
            ),
            const SizedBox(height: 16),
            PengaturJumlah(
              kategori: p.kategori,
              jumlah: _jumlah,
              saatBerubah: (v) => setState(() => _jumlah = v),
            ),
            const SizedBox(height: 10),
            BarisRincian('Biaya awal', rupiah(p.estimasiBiaya)),
            BarisRincian('Biaya baru', rupiah(biaya), tebal: true),
            if (_jumlah != p.jumlah) ...[
              const SizedBox(height: 6),
              Text(
                naik
                    ? '${p.pelangganNama} harus menyetujui kenaikan ini.'
                    : 'Biayanya turun, jadi langsung berlaku.',
                style: context.teks.bodySmall,
              ),
            ],
            const SizedBox(height: 16),
            TombolUtama(
              label: 'Ajukan koreksi',
              saatDitekan: _jumlah == p.jumlah
                  ? null
                  : () => context.pop(_jumlah),
            ),
          ],
        ),
      ),
    );
  }
}
