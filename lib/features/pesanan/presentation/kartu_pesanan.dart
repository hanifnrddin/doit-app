import 'package:doit_app/core/tema/tema.dart';
import 'package:doit_app/core/tema/warna.dart';
import 'package:doit_app/core/util/format.dart';
import 'package:doit_app/core/util/waktu.dart';
import 'package:doit_app/core/widget/dasar.dart';
import 'package:doit_app/core/widget/gerak.dart';
import 'package:doit_app/features/akun/data/akun_repository.dart';
import 'package:doit_app/features/pesanan/domain/aturan_pesanan.dart';
import 'package:doit_app/features/pesanan/domain/kategori_jasa.dart';
import 'package:doit_app/features/pesanan/domain/pesanan.dart';
import 'package:doit_app/features/pesanan/presentation/gaya_pesanan.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

String rincianSingkat(Pesanan p) =>
    '${p.kategori.nama}, ${angka(p.jumlahAkhir)} ${p.kategori.satuan}';

String _labelBiaya(Pesanan p) =>
    '${p.biayaPasti ? 'Biaya akhir' : 'Estimasi'}, '
    '${angka(p.jumlahAkhir)} ${p.kategori.satuan}';

/// Kalimat besar di kartu utama, misalnya "Cucianmu lagi dikerjakan Salsa".
String judulBerjalan(Pesanan p) {
  final nama = p.penyediaNama.split(' ').first;
  final benda = switch (p.kategori) {
    KategoriJasa.antarJemput => 'Perjalananmu',
    KategoriJasa.laundry => 'Cucianmu',
    KategoriJasa.masak => 'Masakanmu',
  };
  return switch (p.status) {
    StatusPesanan.menunggu => 'Menunggu\njawaban $nama',
    StatusPesanan.diterima when p.menungguPersetujuan =>
      '$nama mengoreksi\njumlahnya',
    StatusPesanan.diterima => 'Pesananmu\nditerima $nama',
    StatusPesanan.dikerjakan when p.kategori == KategoriJasa.antarJemput =>
      'Kamu lagi\ndiantar $nama',
    StatusPesanan.dikerjakan => '$benda lagi\ndikerjakan $nama',
    StatusPesanan.diserahkan => '$benda sudah\ndiserahkan',
    _ => '$benda\n${p.status.label.toLowerCase()}',
  };
}

/// Kartu oranye untuk pesanan yang sedang berjalan.
class KartuUtama extends StatelessWidget {
  const new(this.p, {super.key});

  final Pesanan p;

  @override
  Widget build(BuildContext context) {
    final bayar = p.bisaDibayar && !(p.metode == MetodeBayar.tunai);
    final (tombol, tujuan) = switch (p.status) {
      _ when bayar => ('Bayar sekarang', '/bayar/${p.id}'),
      _ when p.menungguPersetujuan => ('Tinjau', '/detail/${p.id}'),
      StatusPesanan.diserahkan => ('Konfirmasi', '/detail/${p.id}'),
      _ => ('Lihat', '/detail/${p.id}'),
    };
    return Masuk(
      child: Sentuh(
        sudut: Sudut.besar,
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: WarnaDoIt.gradasiUtama,
            borderRadius: BorderRadius.circular(Sudut.besar),
          ),
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              key: const Key('kartu-utama'),
              borderRadius: BorderRadius.circular(Sudut.besar),
              onTap: () => context.push('/detail/${p.id}'),
              child: Stack(
                children: [
                  Positioned(
                    right: 18,
                    top: 20,
                    child: Icon(
                      p.kategori.ikon,
                      size: 92,
                      color: Colors.white.withValues(alpha: 0.38),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        LencanaDoIt(
                          p.status.label,
                          ikon: p.kategori.ikon,
                          latar: Colors.white,
                          warna: WarnaDoIt.hitam,
                        ),
                        const SizedBox(height: 14),
                        Padding(
                          padding: const EdgeInsets.only(right: 96),
                          child: JudulPerKata(
                            judulBerjalan(p),
                            gaya: context.teks.headlineMedium?.copyWith(
                              color: Colors.white,
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        KemajuanPesanan(
                          langkah: p.status.langkah,
                          penuh: Colors.white,
                          kosong: Colors.white.withValues(alpha: 0.35),
                        ),
                        const SizedBox(height: 16),
                        DecoratedBox(
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(26),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(18, 6, 6, 6),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        _labelBiaya(p),
                                        style: context.teks.labelSmall
                                            ?.copyWith(
                                              color: WarnaDoIt.terang.redup,
                                            ),
                                      ),
                                      Text(
                                        rupiah(p.biayaAkhir),
                                        style: context.teks.titleMedium
                                            ?.copyWith(color: WarnaDoIt.hitam),
                                      ),
                                    ],
                                  ),
                                ),
                                FilledButton(
                                  key: const Key('aksi-utama'),
                                  style: FilledButton.styleFrom(
                                    backgroundColor: WarnaDoIt.hitam,
                                    foregroundColor: Colors.white,
                                    minimumSize: const Size(72, 46),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 18,
                                    ),
                                  ),
                                  onPressed: () => context.push(tujuan),
                                  child: Text(tombol),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Baris pesanan di daftar dan riwayat.
class KartuPesanan extends ConsumerWidget {
  const new(this.p, {super.key});

  final Pesanan p;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final w = context.warna;
    final uid = ref.watch(uidProvider).value ?? '';
    final kini = ref.read(jamProvider)();
    final belumLunas =
        !p.lunas &&
        (p.status == StatusPesanan.diserahkan ||
            p.status == StatusPesanan.selesai);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: KartuDoIt(
        key: Key('pesanan-${p.id}'),
        saatDitekan: () => context.push('/detail/${p.id}'),
        child: Column(
          children: [
            Row(
              children: [
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: w.aksenLembut,
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(11),
                    child: Icon(p.kategori.ikon, color: w.aksen, size: 24),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(p.namaLawan(uid), style: context.teks.titleSmall),
                      Text(rincianSingkat(p), style: context.teks.bodySmall),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(rupiah(p.biayaAkhir), style: context.teks.titleSmall),
                    Text(
                      waktuRelatif(p.dibuatPada, kini),
                      style: context.teks.bodySmall,
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                LencanaStatus(p),
                if (belumLunas) ...[
                  const SizedBox(width: 6),
                  LencanaDoIt(
                    'Belum lunas',
                    latar: w.bahayaLembut,
                    warna: w.bahaya,
                  ),
                ],
                const Spacer(),
                if (p.status == StatusPesanan.menunggu)
                  Text(
                    'Sisa ${sisaWaktu(p.batasDirespons, kini)}',
                    style: context.teks.bodySmall,
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

String sisaWaktu(DateTime batas, DateTime kini) {
  final menit = (batas.difference(kini).inSeconds / 60).ceil();
  return menit <= 1 ? '1 menit' : '$menit menit';
}
