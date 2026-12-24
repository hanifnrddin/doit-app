import 'package:doit_app/core/tema/tema.dart';
import 'package:doit_app/core/tema/warna.dart';
import 'package:doit_app/core/util/format.dart';
import 'package:doit_app/core/util/waktu.dart';
import 'package:doit_app/core/widget/dasar.dart';
import 'package:doit_app/core/widget/kaca.dart';
import 'package:doit_app/features/akun/data/akun_repository.dart';
import 'package:doit_app/features/foto/presentation/avatar.dart';
import 'package:doit_app/features/pesanan/data/pesanan_repository.dart';
import 'package:doit_app/features/pesanan/domain/aturan_pesanan.dart';
import 'package:doit_app/features/pesanan/domain/kategori_jasa.dart';
import 'package:doit_app/features/pesanan/domain/pesanan.dart';
import 'package:doit_app/features/pesanan/presentation/gaya_pesanan.dart';
import 'package:doit_app/features/pesanan/presentation/kartu_pesanan.dart';
import 'package:doit_app/features/pesanan/presentation/lembar_pesanan.dart';
import 'package:doit_app/features/ulasan/presentation/lembar_ulasan.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

class DetailPesananLayar extends ConsumerStatefulWidget {
  const new({required this.id, super.key});

  final String id;

  @override
  ConsumerState<DetailPesananLayar> createState() => _DetailPesananLayarState();
}

class _DetailPesananLayarState extends ConsumerState<DetailPesananLayar>
    with AksiLayar {
  Future<bool> _ubah(
    Pesanan Function(Pesanan p, DateTime kini) aturan, {
    String? berhasil,
  }) => jalankan(
    () => ref.read(pesananRepositoryProvider).ubah(widget.id, aturan),
    berhasil: berhasil,
  );

  Future<void> _terima(String uid) async {
    final saya = ref.read(penggunaProvider).value;
    final wa = (saya?.izinkanWa ?? false) ? saya!.wa : '';
    await _ubah(
      (p, kini) => p.terima(uid, kini, waPenyedia: wa),
      berhasil: 'Pesanan diterima. Chat sudah terbuka.',
    );
  }

  Future<void> _tolak(String uid) async {
    final alasan = await mintaAlasan(
      context,
      judul: 'Tolak pesanan ini?',
      tombol: 'Tolak pesanan',
      pilihan: const ['Jadwalku penuh', 'Terlalu jauh', 'Lagi tidak bisa'],
    );
    if (alasan != null) await _ubah((p, kini) => p.tolak(uid, kini, alasan));
  }

  Future<void> _batalkan(String uid, {required bool penyedia}) async {
    final alasan = await mintaAlasan(
      context,
      judul: 'Batalkan pesanan ini?',
      tombol: 'Batalkan pesanan',
      wajib: penyedia,
      pilihan: penyedia
          ? const ['Ada keperluan mendadak', 'Kendaraan bermasalah']
          : const ['Tidak jadi butuh', 'Salah isi pesanan'],
    );
    if (alasan != null) {
      await _ubah((p, kini) => p.batalkan(uid, kini, alasan));
    }
  }

  Future<void> _koreksi(Pesanan p, String uid) async {
    final jumlah = await mintaKoreksi(context, p);
    if (jumlah != null) {
      await _ubah((p, kini) => p.koreksiJumlah(uid, kini, jumlah));
    }
  }

  Future<void> _ulas(Pesanan p) async {
    final terkirim = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (_) => LembarUlasan(p),
    );
    if ((terkirim ?? false) && mounted) {
      tampilkanPesan(context, 'Makasih! Ulasanmu sudah tampil.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final uid = ref.watch(uidProvider).value ?? '';
    final nilai = ref.watch(pesananProvider(widget.id));
    final p = nilai.value;
    final kini = ref.read(jamProvider)();
    final aksi = p == null ? const <Widget>[] : _aksi(p, uid);
    return LayarDoIt(
      judul: p?.kode ?? 'Pesanan',
      aksi: [
        if (p != null && p.chatTerbuka(kini))
          TombolKaca(
            ikon: Icons.chat_bubble_outline_rounded,
            label: 'Buka chat',
            saatDitekan: () => context.push('/obrolan/${p.id}'),
          ),
      ],
      bawah: aksi.isEmpty
          ? null
          : Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (i, a) in aksi.indexed) ...[
                  if (i > 0) const SizedBox(height: 8),
                  a,
                ],
              ],
            ),
      child: TampilkanAsync(
        nilai: nilai,
        data: (p) => p == null
            ? const KeadaanKosong(
                ikon: Icons.receipt_long_outlined,
                judul: 'Pesanan tidak ditemukan',
                isi: 'Mungkin pesanan ini milik akun lain.',
              )
            : _Isi(p: p, uid: uid, kini: kini),
      ),
    );
  }

  /// Tombol yang masuk akal untuk peran dan status sekarang.
  List<Widget> _aksi(Pesanan p, String uid) {
    TombolUtama utama(String label, VoidCallback? aksi) =>
        TombolUtama(label: label, sibuk: sibuk, saatDitekan: aksi);
    Widget kedua(String label, VoidCallback aksi) => OutlinedButton(
      onPressed: sibuk ? null : aksi,
      child: Text(label, textAlign: TextAlign.center),
    );

    if (uid == p.penyediaId) {
      final tunaiBelumLunas =
          p.bisaDibayar && !(p.metode?.lewatGateway ?? false);
      return switch (p.status) {
        StatusPesanan.menunggu => [
          utama('Terima pesanan', () => _terima(uid)),
          kedua('Tolak', () => _tolak(uid)),
        ],
        StatusPesanan.diterima => [
          utama(
            p.menungguPersetujuan
                ? 'Menunggu persetujuan Pelanggan'
                : 'Mulai kerjakan',
            p.menungguPersetujuan
                ? null
                : () => _ubah((p, kini) => p.mulaiKerjakan(uid, kini)),
          ),
          if (p.kategori.bisaDikoreksi && p.koreksi == null)
            kedua('Koreksi jumlah', () => _koreksi(p, uid)),
          kedua('Batalkan', () => _batalkan(uid, penyedia: true)),
        ],
        StatusPesanan.dikerjakan => [
          utama(
            'Tandai sudah diserahkan',
            () => _ubah((p, kini) => p.serahkan(uid, kini)),
          ),
          if (tunaiBelumLunas)
            kedua(
              'Uang tunai sudah diterima',
              () => _ubah(
                (p, kini) => p.tandaiLunasTunai(uid, kini),
                berhasil: 'Pesanan ditandai lunas.',
              ),
            ),
        ],
        _ when tunaiBelumLunas => [
          utama(
            'Uang tunai sudah diterima',
            () => _ubah(
              (p, kini) => p.tandaiLunasTunai(uid, kini),
              berhasil: 'Pesanan ditandai lunas.',
            ),
          ),
        ],
        _ => const [],
      };
    }

    final perluBayar =
        p.bisaDibayar && (p.metode == null || p.metode!.lewatGateway);
    return switch (p.status) {
      StatusPesanan.menunggu => [
        kedua('Batalkan pesanan', () => _batalkan(uid, penyedia: false)),
      ],
      StatusPesanan.diterima => [
        if (p.menungguPersetujuan)
          utama(
            'Setuju, jadi ${rupiah(p.biayaKoreksi!)}',
            () => _ubah((p, kini) => p.setujuiKoreksi(uid, kini)),
          ),
        kedua('Batalkan pesanan', () => _batalkan(uid, penyedia: false)),
      ],
      StatusPesanan.dikerjakan || StatusPesanan.diserahkan => [
        if (perluBayar)
          utama(
            'Bayar ${rupiah(p.biayaAkhir)}',
            () => context.push('/bayar/${p.id}'),
          )
        else if (p.status == StatusPesanan.diserahkan)
          utama(
            'Sudah saya terima',
            () => _ubah((p, kini) => p.konfirmasi(uid, kini)),
          ),
        if (!perluBayar && !p.lunas)
          kedua('Ganti metode bayar', () => context.push('/bayar/${p.id}')),
      ],
      StatusPesanan.selesai => [
        if (!p.lunas)
          utama(
            'Lunasi ${rupiah(p.biayaAkhir)}',
            () => context.push('/bayar/${p.id}'),
          ),
        if (!p.diulas) kedua('Beri ulasan', () => _ulas(p)),
      ],
      _ => [
        utama(
          'Pesan ke Penyedia lain',
          () => context.push(
            Uri(
              path: '/cari',
              queryParameters: {'jasa': p.kategori.name, 'ulang': p.id},
            ).toString(),
          ),
        ),
      ],
    };
  }
}

class _Isi extends StatelessWidget {
  const new({required this.p, required this.uid, required this.kini});

  final Pesanan p;
  final String uid;
  final DateTime kini;

  @override
  Widget build(BuildContext context) {
    final w = context.warna;
    final wa = uid == p.pelangganId ? p.waPenyedia : p.waPelanggan;
    final satuan = p.kategori.satuan;
    return ListView(
      padding: const EdgeInsets.fromLTRB(tepi, 8, tepi, 24),
      children: [
        KartuDoIt(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              LencanaStatus(p),
              const SizedBox(height: 12),
              Text(_judul(), style: context.teks.headlineSmall),
              const SizedBox(height: 4),
              Text(
                _penjelasan(),
                style: context.teks.bodyMedium?.copyWith(color: w.redup),
              ),
              if (!p.status.gagal) ...[
                const SizedBox(height: 16),
                KemajuanPesanan(
                  langkah: p.status.langkah,
                  penuh: WarnaDoIt.oranye,
                  kosong: w.garis,
                ),
              ],
            ],
          ),
        ),
        if (p.koreksi != null) ...[
          const SizedBox(height: 10),
          KartuDoIt(
            warna: w.aksenLembut,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Koreksi jumlah', style: context.teks.titleSmall),
                const SizedBox(height: 4),
                BarisRincian(
                  '${angka(p.jumlah)} $satuan menjadi '
                      '${angka(p.koreksi!.jumlah)} $satuan',
                  '${rupiah(p.estimasiBiaya)} → ${rupiah(p.biayaKoreksi!)}',
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 10),
        KartuDoIt(
          child: Row(
            children: [
              AvatarDoIt(nama: p.namaLawan(uid)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(p.namaLawan(uid), style: context.teks.titleSmall),
                    Text(
                      uid == p.pelangganId ? 'Penyedia' : 'Pelanggan',
                      style: context.teks.bodySmall,
                    ),
                  ],
                ),
              ),
              if (wa.isNotEmpty && p.chatTerbuka(kini))
                TextButton(
                  onPressed: () => launchUrl(
                    Uri.parse('https://wa.me/$wa'),
                    mode: LaunchMode.externalApplication,
                  ),
                  child: const Text('WhatsApp'),
                ),
              if (p.chatTerbuka(kini))
                IconButton.filledTonal(
                  tooltip: 'Buka chat',
                  onPressed: () => context.push('/obrolan/${p.id}'),
                  icon: const Icon(Icons.chat_bubble_outline_rounded),
                ),
            ],
          ),
        ),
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
              BarisRincian('Tarif dasar', rupiah(p.kategori.tarifDasar)),
              BarisRincian(
                '${angka(p.jumlahAkhir)} $satuan × ${rupiah(p.hargaSatuan)}',
                rupiah(p.biayaAkhir - p.kategori.tarifDasar),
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

  String _judul() {
    if (uid == p.pelangganId) return judulBerjalan(p).replaceAll('\n', ' ');
    final nama = p.pelangganNama.split(' ').first;
    return switch (p.status) {
      StatusPesanan.menunggu => '$nama butuh ${p.kategori.nama}',
      StatusPesanan.diterima => 'Siap dikerjakan untuk $nama',
      StatusPesanan.dikerjakan => 'Lagi kamu kerjakan',
      StatusPesanan.diserahkan => 'Menunggu konfirmasi $nama',
      _ => 'Pesanan $nama ${p.status.label.toLowerCase()}',
    };
  }

  String _penjelasan() {
    final pelanggan = uid == p.pelangganId;
    final alasan = p.alasan.isEmpty ? '' : ' Alasannya: ${p.alasan}.';
    return switch (p.status) {
      StatusPesanan.menunggu =>
        'Kedaluwarsa dalam ${sisaWaktu(p.batasDirespons, kini)} '
            'kalau tidak dijawab.',
      StatusPesanan.diterima when p.menungguPersetujuan =>
        pelanggan
            ? 'Jumlah sebenarnya lebih banyak dari perkiraanmu. Setujui untuk '
                  'lanjut, atau batalkan tanpa biaya.'
            : 'Kamu bisa mulai setelah biaya barunya disetujui.',
      StatusPesanan.diterima =>
        pelanggan
            ? 'Kalian sudah bisa chat. Pembayaran dibuka setelah mulai '
                  'dikerjakan.'
            : p.kategori.bisaDikoreksi
            ? 'Cek jumlahnya dulu. Setelah mulai dikerjakan, biayanya terkunci.'
            : 'Setelah mulai dikerjakan, pesanan tidak bisa dibatalkan.',
      StatusPesanan.dikerjakan =>
        p.lunas ? 'Pembayarannya sudah lunas.' : 'Biayanya sudah pasti.',
      StatusPesanan.diserahkan =>
        pelanggan
            ? 'Cek hasilnya, lalu konfirmasi. Otomatis selesai dalam 24 jam.'
            : 'Otomatis selesai dalam 24 jam kalau tidak dikonfirmasi.',
      StatusPesanan.selesai =>
        p.lunas
            ? 'Terima kasih sudah pakai DoIt.'
            : 'Tinggal pembayarannya yang belum lunas.',
      StatusPesanan.ditolak => 'Pesanan tidak diterima.$alasan',
      StatusPesanan.dibatalkan => 'Tidak ada biaya.$alasan',
      StatusPesanan.kedaluwarsa =>
        pelanggan
            ? 'Belum sempat dijawab. Detailnya bisa dikirim ke Penyedia lain.'
            : 'Pesanan ini tidak sempat kamu jawab.',
    };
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
