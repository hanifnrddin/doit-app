import 'package:doit_app/core/tema/tema.dart';
import 'package:doit_app/core/tema/warna.dart';
import 'package:doit_app/core/util/format.dart';
import 'package:doit_app/core/widget/dasar.dart';
import 'package:doit_app/features/admin/data/admin_repository.dart';
import 'package:doit_app/features/pengaturan/data/pengaturan_repository.dart';
import 'package:doit_app/features/pesanan/domain/kategori_jasa.dart';
import 'package:doit_app/features/pesanan/domain/tarif.dart';
import 'package:doit_app/features/pesanan/presentation/gaya_pesanan.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Membuka atau menutup jasa, dan mengatur tarif dasar serta rentang harga.
class TarifLayar extends ConsumerStatefulWidget {
  const new({super.key});

  @override
  ConsumerState<TarifLayar> createState() => _TarifLayarState();
}

class _TarifLayarState extends ConsumerState<TarifLayar> with AksiLayar {
  late DaftarTarif _tarif = ref.read(tarifProvider);

  Future<void> _simpan() async {
    final berhasil = await jalankan(
      () => ref.read(adminRepositoryProvider).simpanTarif(_tarif),
      berhasil: 'Tarif baru langsung berlaku untuk pesanan berikutnya.',
    );
    if (berhasil && mounted) context.pop();
  }

  @override
  Widget build(BuildContext context) => LayarDoIt(
    judul: 'Jasa dan tarif',
    bawah: TombolUtama(label: 'Simpan', sibuk: sibuk, saatDitekan: _simpan),
    child: ListView(
      padding: const EdgeInsets.fromLTRB(tepi, 8, tepi, 24),
      children: [
        Text(
          'Pesanan yang sudah dibuat tidak berubah. Harga Penyedia di luar '
          'rentang baru digeser ke batas terdekat.',
          style: context.teks.bodySmall,
        ),
        const SizedBox(height: 14),
        for (final k in KategoriJasa.values)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _KartuTarif(
              k,
              _tarif[k]!,
              saatBerubah: (t) => setState(() => _tarif = {..._tarif, k: t}),
            ),
          ),
      ],
    ),
  );
}

class _KartuTarif extends StatelessWidget {
  const new(this.k, this.t, {required this.saatBerubah});

  final KategoriJasa k;
  final Tarif t;
  final ValueChanged<Tarif> saatBerubah;

  static const int _dasarMaks = 20000;

  @override
  Widget build(BuildContext context) {
    // Penggeser memberi ruang sampai dua kali batas bawaan.
    final batas = (k.hargaMaks * 2).toDouble();
    const langkah = Tarif.langkah;
    int bulat(double v) => (v / langkah).round() * langkah;
    return KartuDoIt(
      potong: true,
      padding: const EdgeInsets.fromLTRB(6, 4, 6, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SwitchListTile(
            key: Key('buka-${k.name}'),
            value: t.buka,
            onChanged: (v) => saatBerubah(t.salin(buka: v)),
            secondary: Icon(k.ikon, color: context.warna.aksen),
            title: Text(k.nama, style: context.teks.titleSmall),
            subtitle: Text(
              t.buka ? 'Bisa dipesan' : 'Ditutup untuk semua orang',
              style: context.teks.bodySmall,
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Tarif dasar',
                        style: context.teks.bodyMedium,
                      ),
                    ),
                    IconButton.outlined(
                      key: Key('dasar-kurang-${k.name}'),
                      tooltip: 'Kurangi tarif dasar',
                      onPressed: t.tarifDasar >= langkah
                          ? () => saatBerubah(
                              t.salin(tarifDasar: t.tarifDasar - langkah),
                            )
                          : null,
                      icon: const Icon(Icons.remove_rounded),
                    ),
                    SizedBox(
                      width: 78,
                      child: Text(
                        rupiah(t.tarifDasar),
                        textAlign: TextAlign.center,
                        style: context.teks.titleSmall,
                      ),
                    ),
                    IconButton.outlined(
                      key: Key('dasar-tambah-${k.name}'),
                      tooltip: 'Tambah tarif dasar',
                      onPressed: t.tarifDasar + langkah <= _dasarMaks
                          ? () => saatBerubah(
                              t.salin(tarifDasar: t.tarifDasar + langkah),
                            )
                          : null,
                      icon: const Icon(Icons.add_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  'Harga ${rupiah(t.hargaMin)} sampai ${rupiah(t.hargaMaks)} '
                  'per ${k.satuan}',
                  style: context.teks.bodyMedium,
                ),
                RangeSlider(
                  values: RangeValues(
                    t.hargaMin.toDouble(),
                    t.hargaMaks.toDouble(),
                  ),
                  min: langkah.toDouble(),
                  max: batas,
                  divisions: (batas - langkah) ~/ langkah,
                  activeColor: WarnaDoIt.oranye,
                  onChanged: (v) => saatBerubah(
                    t.salin(hargaMin: bulat(v.start), hargaMaks: bulat(v.end)),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Satu kalimat yang tampil di beranda semua orang.
class PengumumanLayar extends ConsumerStatefulWidget {
  const new({super.key});

  @override
  ConsumerState<PengumumanLayar> createState() => _PengumumanLayarState();
}

class _PengumumanLayarState extends ConsumerState<PengumumanLayar>
    with AksiLayar {
  late final _teks = TextEditingController(
    text: ref.read(pengumumanProvider).value,
  );

  @override
  void dispose() {
    _teks.dispose();
    super.dispose();
  }

  Future<void> _simpan(String teks, String pesan) async {
    final berhasil = await jalankan(
      () => ref.read(adminRepositoryProvider).simpanPengumuman(teks),
      berhasil: pesan,
    );
    if (berhasil && mounted) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final ada = ref.watch(pengumumanProvider).value != null;
    return LayarDoIt(
      judul: 'Pengumuman',
      bawah: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TombolUtama(
            label: 'Tampilkan',
            sibuk: sibuk,
            saatDitekan: _teks.text.trim().isEmpty
                ? null
                : () => _simpan(_teks.text, 'Pengumuman sudah tampil.'),
          ),
          if (ada)
            TextButton(
              onPressed: sibuk
                  ? null
                  : () => _simpan('', 'Pengumuman diturunkan.'),
              child: const Text('Turunkan pengumuman'),
            ),
        ],
      ),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(tepi, 8, tepi, 24),
        children: [
          Text(
            'Tampil di beranda semua Pelanggan dan Penyedia sampai kamu '
            'turunkan.',
            style: context.teks.bodyMedium?.copyWith(
              color: context.warna.redup,
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            key: const Key('teks-pengumuman'),
            controller: _teks,
            maxLines: 3,
            maxLength: panjangPengumumanMaks,
            onChanged: (_) => setState(() {}),
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              hintText: 'Misalnya: Laundry libur 1 sampai 2 Januari',
            ),
          ),
        ],
      ),
    );
  }
}

/// Pengumuman Admin di beranda. Kosong kalau tidak ada.
class KartuPengumuman extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final teks = ref.watch(pengumumanProvider).value;
    if (teks == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: KartuDoIt(
        warna: context.warna.aksenLembut,
        child: Row(
          children: [
            Icon(Icons.campaign_outlined, color: context.warna.aksen),
            const SizedBox(width: 12),
            Expanded(child: Text(teks, style: context.teks.bodyMedium)),
          ],
        ),
      ),
    );
  }
}
