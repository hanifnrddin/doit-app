import 'package:doit_app/core/tema/warna.dart';
import 'package:doit_app/core/util/format.dart';
import 'package:doit_app/features/pesanan/domain/kategori_jasa.dart';
import 'package:material_ui/material_ui.dart';

/// Tombol kurang dan tambah untuk jumlah km, kg, atau porsi.
class PengaturJumlah extends StatelessWidget {
  const new({
    required this.kategori,
    required this.jumlah,
    required this.saatBerubah,
    this.keterangan,
    super.key,
  });

  final KategoriJasa kategori;
  final double jumlah;
  final ValueChanged<double> saatBerubah;
  final String? keterangan;

  @override
  Widget build(BuildContext context) {
    final langkah = kategori.langkah;
    final kurang = jumlah - langkah;
    final tambah = jumlah + langkah;
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(kategori.labelJumlah, style: context.teks.titleSmall),
              if (keterangan != null)
                Text(keterangan!, style: context.teks.bodySmall),
            ],
          ),
        ),
        const SizedBox(width: 10),
        IconButton.outlined(
          key: const Key('jumlah-kurang'),
          tooltip: 'Kurangi',
          onPressed: kurang >= langkah ? () => saatBerubah(kurang) : null,
          icon: const Icon(Icons.remove_rounded),
        ),
        SizedBox(
          width: 74,
          child: Text(
            '${angka(jumlah)} ${kategori.satuan}',
            key: const Key('jumlah'),
            textAlign: TextAlign.center,
            style: context.teks.titleSmall,
          ),
        ),
        IconButton.outlined(
          key: const Key('jumlah-tambah'),
          tooltip: 'Tambah',
          onPressed: tambah <= kategori.maks ? () => saatBerubah(tambah) : null,
          icon: const Icon(Icons.add_rounded),
        ),
      ],
    );
  }
}
