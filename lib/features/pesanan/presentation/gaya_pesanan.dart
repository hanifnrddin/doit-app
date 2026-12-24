import 'package:doit_app/core/tema/warna.dart';
import 'package:doit_app/core/widget/dasar.dart';
import 'package:doit_app/features/pesanan/domain/kategori_jasa.dart';
import 'package:doit_app/features/pesanan/domain/pesanan.dart';
import 'package:material_ui/material_ui.dart';

extension IkonKategori on KategoriJasa {
  IconData get ikon => switch (this) {
    KategoriJasa.antarJemput => Icons.two_wheeler_rounded,
    KategoriJasa.laundry => Icons.local_laundry_service_outlined,
    KategoriJasa.masak => Icons.soup_kitchen_outlined,
  };
}

/// Lencana status pesanan. Statusnya selalu tertulis, tidak hanya berwarna.
class LencanaStatus extends StatelessWidget {
  const new(this.pesanan, {super.key});

  final Pesanan pesanan;

  @override
  Widget build(BuildContext context) {
    final w = context.warna;
    final s = pesanan.status;
    final (latar, warna) = switch (s) {
      StatusPesanan.selesai => (w.berhasilLembut, w.berhasil),
      _ when s.gagal => (w.bahayaLembut, w.bahaya),
      _ => (w.aksenLembut, w.aksen),
    };
    return LencanaDoIt(
      pesanan.menungguPersetujuan ? 'Perlu persetujuan' : s.label,
      latar: latar,
      warna: warna,
    );
  }
}

/// Lima ruas kemajuan dari Menunggu sampai Selesai.
class KemajuanPesanan extends StatelessWidget {
  const new({
    required this.langkah,
    required this.penuh,
    required this.kosong,
    super.key,
  });

  final int langkah;
  final Color penuh;
  final Color kosong;

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Langkah $langkah dari 5',
    child: Row(
      children: [
        for (var i = 1; i <= 5; i++) ...[
          if (i > 1) const SizedBox(width: 5),
          Expanded(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              height: 5,
              decoration: BoxDecoration(
                color: i <= langkah ? penuh : kosong,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
          ),
        ],
      ],
    ),
  );
}
