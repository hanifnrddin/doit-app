import 'package:doit_app/core/tema/warna.dart';
import 'package:doit_app/core/util/format.dart';
import 'package:doit_app/core/widget/dasar.dart';
import 'package:doit_app/features/pesanan/domain/kategori_jasa.dart';
import 'package:doit_app/features/pesanan/domain/pesanan.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

/// Detail, biaya, dan riwayat satu pesanan. Dipakai oleh kedua pihak dan
/// Admin.
class RincianPesanan extends StatelessWidget {
  const new(this.p, {super.key});

  final Pesanan p;

  @override
  Widget build(BuildContext context) {
    final satuan = p.kategori.satuan;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const JudulBagian('Detail'),
        KartuDoIt(
          child: Column(
            children: [
              BarisRincian('Jasa', p.kategori.nama),
              BarisRincian(switch (p.kategori) {
                KategoriJasa.antarJemput => 'Dijemput di',
                KategoriJasa.laundry => 'Diambil di',
                KategoriJasa.masak => 'Diantar ke',
              }, p.lokasi.teks),
              if (p.tujuan != null) BarisRincian('Tujuan', p.tujuan!.teks),
              BarisRincian(
                'Jadwal',
                p.jadwal == null ? 'Secepatnya' : tanggalJam(p.jadwal!),
              ),
              if (p.catatan.isNotEmpty) BarisRincian('Catatan', p.catatan),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: () => launchUrl(
                    Uri.parse(
                      'https://www.openstreetmap.org/?mlat=${p.lokasi.lat}'
                      '&mlon=${p.lokasi.lng}#map=18/${p.lokasi.lat}/'
                      '${p.lokasi.lng}',
                    ),
                    mode: LaunchMode.externalApplication,
                  ),
                  icon: const Icon(Icons.map_outlined, size: 18),
                  label: const Text('Lihat di peta'),
                ),
              ),
            ],
          ),
        ),
        const JudulBagian('Biaya'),
        KartuDoIt(
          child: Column(
            children: [
              BarisRincian('Tarif dasar', rupiah(p.tarifDasar)),
              BarisRincian(
                '${angka(p.jumlahAkhir)} $satuan × ${rupiah(p.hargaSatuan)}',
                rupiah(p.biayaAkhir - p.tarifDasar),
              ),
              const Divider(height: 18),
              BarisRincian(
                p.biayaPasti ? 'Biaya akhir' : 'Estimasi biaya',
                rupiah(p.biayaAkhir),
                tebal: true,
              ),
              if (p.biayaPasti)
                BarisRincian(
                  'Pembayaran',
                  [
                    if (p.metode != null) p.metode!.label,
                    if (p.lunas) 'Lunas' else 'Belum lunas',
                  ].join(' · '),
                ),
            ],
          ),
        ),
        const JudulBagian('Riwayat'),
        KartuDoIt(
          child: Column(
            children: [
              for (final (i, r) in p.riwayat.reversed.indexed)
                _BarisRiwayat(
                  r,
                  terbaru: i == 0,
                  terakhir: i == p.riwayat.length - 1,
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _BarisRiwayat extends StatelessWidget {
  const new(this.r, {required this.terbaru, required this.terakhir});

  final Peristiwa r;
  final bool terbaru;
  final bool terakhir;

  @override
  Widget build(BuildContext context) {
    final w = context.warna;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Column(
            children: [
              const SizedBox(height: 5),
              DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: terbaru ? WarnaDoIt.oranye : w.garis,
                ),
                child: const SizedBox.square(dimension: 11),
              ),
              if (!terakhir)
                Expanded(
                  child: ColoredBox(
                    color: w.garis,
                    child: const SizedBox(width: 2),
                  ),
                ),
            ],
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: terakhir ? 0 : 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(r.jenis.label, style: context.teks.titleSmall),
                  Text(
                    [
                      tanggalJam(r.pada),
                      if (r.keterangan.isNotEmpty) r.keterangan,
                    ].join(' · '),
                    style: context.teks.bodySmall,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
