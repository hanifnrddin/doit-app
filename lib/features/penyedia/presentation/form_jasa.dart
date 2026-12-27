import 'package:doit_app/core/tema/warna.dart';
import 'package:doit_app/core/util/format.dart';
import 'package:doit_app/core/widget/dasar.dart';
import 'package:doit_app/core/widget/gerak.dart';
import 'package:doit_app/features/pesanan/domain/kategori_jasa.dart';
import 'package:doit_app/features/pesanan/presentation/gaya_pesanan.dart';
import 'package:material_ui/material_ui.dart';

/// Memilih jasa yang ditawarkan beserta Harga Satuan di dalam Rentang Harga.
class FormJasa extends StatelessWidget {
  const new({required this.harga, required this.saatBerubah, super.key});

  final Map<KategoriJasa, int> harga;
  final ValueChanged<Map<KategoriJasa, int>> saatBerubah;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      for (final k in KategoriJasa.values)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: _KartuJasa(
            kategori: k,
            harga: harga[k],
            saatBerubah: (h) => saatBerubah({
              for (final x in KategoriJasa.values)
                if (x == k)
                  if (h != null) x: h else ...{}
                else if (harga[x] != null)
                  x: harga[x]!,
            }),
          ),
        ),
    ],
  );
}

class _KartuJasa extends StatelessWidget {
  const new({
    required this.kategori,
    required this.harga,
    required this.saatBerubah,
  });

  final KategoriJasa kategori;
  final int? harga;
  final ValueChanged<int?> saatBerubah;

  @override
  Widget build(BuildContext context) {
    final k = kategori;
    final h = harga;
    final contoh = k == KategoriJasa.masak ? 2.0 : 3.0;
    final biaya = rupiah(k.hitungBiaya(hargaSatuan: h ?? 0, jumlah: contoh));
    return KartuDoIt(
      potong: true,
      padding: const EdgeInsets.fromLTRB(6, 4, 6, 8),
      child: AnimatedSize(
        duration: Gerak.mati(context) ? Duration.zero : Gerak.pindah,
        curve: Gerak.lengkung,
        alignment: Alignment.topCenter,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SwitchListTile(
              key: Key('jasa-${k.name}'),
              value: h != null,
              onChanged: (v) => saatBerubah(v ? k.hargaTengah : null),
              secondary: Icon(k.ikon, color: context.warna.aksen),
              title: Text(k.nama, style: context.teks.titleSmall),
              subtitle: Text(k.ringkas, style: context.teks.bodySmall),
            ),
            if (h != null)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${rupiah(h)}/${k.satuan}',
                      style: context.teks.headlineSmall,
                    ),
                    Slider(
                      value: h.toDouble(),
                      min: k.hargaMin.toDouble(),
                      max: k.hargaMaks.toDouble(),
                      divisions: (k.hargaMaks - k.hargaMin) ~/ 500,
                      activeColor: WarnaDoIt.oranye,
                      semanticFormatterCallback: (v) =>
                          '${rupiah(v)} per ${k.satuan}',
                      onChanged: (v) => saatBerubah((v / 500).round() * 500),
                    ),
                    Text(
                      'Pelanggan bayar '
                      '$biaya '
                      'untuk ${angka(contoh)} ${k.satuan}, '
                      'termasuk tarif dasar '
                      '${rupiah(k.tarifDasar)}.',
                      style: context.teks.bodySmall,
                    ),
                    const SizedBox(height: 6),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
