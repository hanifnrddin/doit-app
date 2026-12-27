import 'dart:math';

import 'package:doit_app/core/tema/tema.dart';
import 'package:doit_app/core/tema/warna.dart';
import 'package:doit_app/core/util/format.dart';
import 'package:doit_app/core/util/galat.dart';
import 'package:doit_app/core/widget/dasar.dart';
import 'package:doit_app/features/akun/data/akun_repository.dart';
import 'package:doit_app/features/pembayaran/data/gerbang_pembayaran.dart';
import 'package:doit_app/features/pesanan/data/pesanan_repository.dart';
import 'package:doit_app/features/pesanan/domain/aturan_pesanan.dart';
import 'package:doit_app/features/pesanan/domain/pesanan.dart';
import 'package:doit_app/features/pesanan/presentation/kartu_pesanan.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

extension on MetodeBayar {
  IconData get ikon => switch (this) {
    MetodeBayar.qris => Icons.qr_code_2_rounded,
    MetodeBayar.ewallet => Icons.account_balance_wallet_outlined,
    MetodeBayar.transfer => Icons.account_balance_outlined,
    MetodeBayar.tunai => Icons.payments_outlined,
  };

  String get penjelasan => switch (this) {
    MetodeBayar.qris => 'Pindai dari aplikasi bank atau e-wallet apa pun',
    MetodeBayar.ewallet => 'GoPay, ShopeePay, dan lainnya',
    MetodeBayar.transfer => 'Lewat nomor virtual account',
    MetodeBayar.tunai => 'Bayar langsung ke Penyedia',
  };
}

class BayarLayar extends ConsumerStatefulWidget {
  const new({required this.id, super.key});

  final String id;

  @override
  ConsumerState<BayarLayar> createState() => _BayarLayarState();
}

class _BayarLayarState extends ConsumerState<BayarLayar> with AksiLayar {
  MetodeBayar _metode = MetodeBayar.qris;

  /// Sudah membuka halaman bayar atau simulasi, tinggal menunggu lunas.
  bool _menunggu = false;

  Future<void> _lanjut(Pesanan p) async {
    final uid = ref.read(uidProvider).value!;
    final gerbang = ref.read(gerbangPembayaranProvider);
    final berhasil = await jalankan(() async {
      await ref
          .read(pesananRepositoryProvider)
          .ubah(p.id, (x, _) => x.pilihMetode(uid, _metode));
      if (!_metode.lewatGateway) return;
      final alamat = await gerbang.mulai(p, _metode);
      if (alamat != null &&
          !await launchUrl(alamat, mode: LaunchMode.inAppBrowserView)) {
        throw const GalatDoIt('Halaman pembayaran tidak bisa dibuka.');
      }
    });
    if (!berhasil || !mounted) return;
    if (_metode.lewatGateway) {
      setState(() => _menunggu = true);
    } else {
      context.pop();
    }
  }

  Future<void> _periksa(Pesanan p) =>
      jalankan(() => ref.read(gerbangPembayaranProvider).periksa(p, _metode));

  @override
  Widget build(BuildContext context) {
    final nilai = ref.watch(pesananProvider(widget.id));
    final p = nilai.value;
    final simulasi = ref.watch(gerbangPembayaranProvider).simulasi;
    Widget? bawah;
    if (p != null && p.lunas) {
      bawah = TombolUtama(label: 'Selesai', saatDitekan: () => context.pop());
    } else if (p != null && _menunggu) {
      bawah = Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TombolUtama(
            label: simulasi ? 'Simulasikan pembayaran' : 'Cek status bayar',
            sibuk: sibuk,
            saatDitekan: () => _periksa(p),
          ),
          TextButton(
            onPressed: sibuk ? null : () => setState(() => _menunggu = false),
            child: const Text('Ganti metode'),
          ),
        ],
      );
    } else if (p != null && p.bisaDibayar) {
      bawah = TombolUtama(
        label: _metode.lewatGateway
            ? 'Bayar ${rupiah(p.biayaAkhir)}'
            : 'Bayar tunai ke ${p.penyediaNama.split(' ').first}',
        sibuk: sibuk,
        saatDitekan: () => _lanjut(p),
      );
    }
    return LayarDoIt(
      judul: 'Pembayaran',
      bawah: bawah,
      child: TampilkanAsync(
        nilai: nilai,
        data: (p) {
          if (p == null) {
            return const KeadaanKosong(
              ikon: Icons.receipt_long_outlined,
              judul: 'Pesanan tidak ditemukan',
              isi: 'Buka lagi dari daftar pesananmu.',
            );
          }
          if (p.lunas) return _Lunas(p);
          if (!p.bisaDibayar) {
            return const KeadaanKosong(
              ikon: Icons.hourglass_empty_rounded,
              judul: 'Belum bisa dibayar',
              isi: 'Pembayaran dibuka setelah pesanan mulai dikerjakan.',
            );
          }
          return ListView(
            padding: const EdgeInsets.fromLTRB(tepi, 8, tepi, 24),
            children: [
              KartuDoIt(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(rincianSingkat(p), style: context.teks.bodySmall),
                    Text(
                      rupiah(p.biayaAkhir),
                      style: context.teks.displaySmall,
                    ),
                    Text(
                      'untuk ${p.penyediaNama}',
                      style: context.teks.bodySmall,
                    ),
                  ],
                ),
              ),
              if (simulasi) ...[
                const SizedBox(height: 10),
                const Align(
                  alignment: Alignment.centerLeft,
                  child: _LabelSimulasi(),
                ),
              ],
              if (_menunggu)
                _Instruksi(p: p, metode: _metode, simulasi: simulasi)
              else ...[
                const JudulBagian('Pilih cara bayar'),
                RadioGroup<MetodeBayar>(
                  groupValue: _metode,
                  onChanged: (m) => setState(() => _metode = m ?? _metode),
                  child: Column(
                    children: [
                      for (final m in MetodeBayar.values)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: KartuDoIt(
                            potong: true,
                            padding: EdgeInsets.zero,
                            child: RadioListTile<MetodeBayar>(
                              key: Key('metode-${m.name}'),
                              value: m,
                              controlAffinity: ListTileControlAffinity.trailing,
                              secondary: Icon(
                                m.ikon,
                                color: context.warna.aksen,
                              ),
                              title: Text(
                                m.label,
                                style: context.teks.titleSmall,
                              ),
                              subtitle: Text(
                                m.penjelasan,
                                style: context.teks.bodySmall,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _LabelSimulasi extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) => LencanaDoIt(
    'Mode simulasi, tidak ada uang sungguhan',
    ikon: Icons.science_outlined,
    latar: context.warna.aksenLembut,
    warna: context.warna.aksen,
  );
}

class _Instruksi extends StatelessWidget {
  const new({required this.p, required this.metode, required this.simulasi});

  final Pesanan p;
  final MetodeBayar metode;
  final bool simulasi;

  @override
  Widget build(BuildContext context) {
    if (!simulasi) {
      return const KeadaanKosong(
        ikon: Icons.open_in_new_rounded,
        judul: 'Selesaikan di halaman pembayaran',
        isi:
            'Setelah membayar, kembali ke sini. Statusnya berubah otomatis, '
            'biasanya dalam beberapa detik.',
      );
    }
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: KartuDoIt(
        padding: const EdgeInsets.all(22),
        child: Column(
          children: [
            Text(metode.label, style: context.teks.titleMedium),
            const SizedBox(height: 16),
            if (metode == MetodeBayar.qris)
              Semantics(
                label: 'Kode QR contoh',
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    ColoredBox(
                      color: Colors.white,
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: CustomPaint(
                          size: const Size.square(190),
                          painter: _QrContoh(p.kode.hashCode),
                        ),
                      ),
                    ),
                    const LencanaDoIt(
                      'CONTOH',
                      latar: WarnaDoIt.oranye,
                      warna: Colors.white,
                    ),
                  ],
                ),
              )
            else ...[
              Icon(metode.ikon, size: 54, color: context.warna.aksen),
              const SizedBox(height: 12),
              Text(
                metode == MetodeBayar.transfer
                    ? 'Nomor virtual account contoh'
                    : 'Tagihan e-wallet contoh',
                style: context.teks.bodySmall,
              ),
              const SizedBox(height: 4),
              Text('0000 1234 5678 9000', style: context.teks.headlineSmall),
            ],
            const SizedBox(height: 18),
            Text(
              'Di sini nanti muncul tagihan asli dari Midtrans. Ketuk tombol '
              'di bawah untuk meniru pembayaran yang berhasil.',
              textAlign: TextAlign.center,
              style: context.teks.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

class _Lunas extends StatelessWidget {
  const new(this.p);

  final Pesanan p;

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.fromLTRB(tepi, 48, tepi, 24),
    children: [
      const Center(child: LogoDoIt(ukuran: 120)),
      const SizedBox(height: 28),
      Text(
        'Pembayaran lunas',
        textAlign: TextAlign.center,
        style: context.teks.headlineMedium,
      ),
      const SizedBox(height: 22),
      KartuDoIt(
        child: Column(
          children: [
            BarisRincian('Pesanan', p.kode),
            BarisRincian('Untuk', p.penyediaNama),
            BarisRincian('Metode', p.metode?.label ?? '-'),
            BarisRincian('Waktu', tanggalJam(p.lunasPada!)),
            const Divider(height: 18),
            BarisRincian('Total', rupiah(p.biayaAkhir), tebal: true),
          ],
        ),
      ),
    ],
  );
}

/// Pola acak menyerupai kode QR. Sengaja tidak bisa dipindai.
class _QrContoh extends CustomPainter {
  const new(this.benih);

  final int benih;

  @override
  void paint(Canvas canvas, Size size) {
    const n = 25;
    final u = size.width / n;
    final acak = Random(benih);
    final kuas = Paint()..color = WarnaDoIt.hitam;
    bool sudut(int x, int y) =>
        (x < 8 && y < 8) || (x > n - 9 && y < 8) || (x < 8 && y > n - 9);
    for (var x = 0; x < n; x++) {
      for (var y = 0; y < n; y++) {
        if (!sudut(x, y) && acak.nextBool()) {
          canvas.drawRect(Rect.fromLTWH(x * u, y * u, u + .3, u + .3), kuas);
        }
      }
    }
    for (final (x, y) in const [(0, 0), (n - 7, 0), (0, n - 7)]) {
      canvas
        ..drawRect(
          Rect.fromLTWH((x + .5) * u, (y + .5) * u, 6 * u, 6 * u),
          Paint()
            ..color = WarnaDoIt.hitam
            ..style = PaintingStyle.stroke
            ..strokeWidth = u,
        )
        ..drawRect(Rect.fromLTWH((x + 2) * u, (y + 2) * u, 3 * u, 3 * u), kuas);
    }
  }

  @override
  bool shouldRepaint(_QrContoh lama) => lama.benih != benih;
}
