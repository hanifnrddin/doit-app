import 'package:doit_app/core/tema/tema.dart';
import 'package:doit_app/core/tema/warna.dart';
import 'package:doit_app/core/util/format.dart';
import 'package:doit_app/core/util/waktu.dart';
import 'package:doit_app/core/widget/dasar.dart';
import 'package:doit_app/core/widget/gerak.dart';
import 'package:doit_app/core/widget/navbar.dart';
import 'package:doit_app/features/admin/data/admin_repository.dart';
import 'package:doit_app/features/akun/data/akun_repository.dart';
import 'package:doit_app/features/foto/presentation/avatar.dart';
import 'package:doit_app/features/pesanan/data/pesanan_repository.dart';
import 'package:doit_app/features/pesanan/domain/aturan_pesanan.dart';
import 'package:doit_app/features/pesanan/domain/pesanan.dart';
import 'package:doit_app/features/pesanan/presentation/gaya_pesanan.dart';
import 'package:doit_app/features/pesanan/presentation/kartu_pesanan.dart';
import 'package:doit_app/features/pesanan/presentation/lembar_pesanan.dart';
import 'package:doit_app/features/pesanan/presentation/rincian_pesanan.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

enum SaringPesanan {
  semua('Semua'),
  berjalan('Berjalan'),
  belumLunas('Belum lunas'),
  selesai('Selesai'),
  gagal('Gagal');

  new(this.label);

  final String label;

  bool cocok(Pesanan p) => switch (this) {
    semua => true,
    berjalan => !p.status.berakhir,
    belumLunas => p.status == StatusPesanan.selesai && !p.lunas,
    selesai => p.status == StatusPesanan.selesai,
    gagal => p.status.gagal,
  };
}

/// Semua pesanan di DoIt, bisa dicari menurut kode atau nama.
class PesananAdminLayar extends ConsumerStatefulWidget {
  const new({this.awal = SaringPesanan.semua, super.key});

  final SaringPesanan awal;

  @override
  ConsumerState<PesananAdminLayar> createState() => _PesananAdminLayarState();
}

class _PesananAdminLayarState extends ConsumerState<PesananAdminLayar> {
  late SaringPesanan _saring = widget.awal;
  String _kata = '';

  @override
  void didUpdateWidget(PesananAdminLayar lama) {
    super.didUpdateWidget(lama);
    if (lama.awal != widget.awal) _saring = widget.awal;
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    bottom: false,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        KepalaDaftar(
          judul: 'Semua pesanan',
          petunjuk: 'Kode, Pelanggan, atau Penyedia',
          saatCari: (v) => setState(() => _kata = v.trim().toLowerCase()),
          pilihan: [
            for (final s in SaringPesanan.values)
              ChoiceChip(
                label: Text(s.label),
                selected: _saring == s,
                onSelected: (_) => setState(() => _saring = s),
              ),
          ],
        ),
        Expanded(
          child: TampilkanAsync<List<Pesanan>>(
            nilai: ref.watch(semuaPesananProvider),
            data: (semua) {
              final hasil = [
                for (final p in semua)
                  if (_saring.cocok(p) &&
                      '${p.kode} ${p.pelangganNama} ${p.penyediaNama}'
                          .toLowerCase()
                          .contains(_kata))
                    p,
              ];
              if (hasil.isEmpty) {
                return KeadaanKosong(
                  ikon: Icons.receipt_long_outlined,
                  judul: 'Tidak ada pesanan yang cocok',
                  isi: 'Coba saringan atau kata kunci lain.',
                  ruangBawah: NavbarDoIt.ruang(context),
                );
              }
              return ListView.builder(
                padding: EdgeInsets.fromLTRB(
                  tepi,
                  4,
                  tepi,
                  NavbarDoIt.ruang(context),
                ),
                itemCount: hasil.length,
                addRepaintBoundaries: false,
                findChildIndexCallback: (k) {
                  final i = hasil.indexWhere((p) => ValueKey(p.id) == k);
                  return i < 0 ? null : i;
                },
                itemBuilder: (_, i) => PindahHalus(
                  key: ValueKey(hasil[i].id),
                  versi: Object.hashAll([for (final p in hasil) p.id]),
                  child: KartuPesananAdmin(hasil[i]),
                ),
              );
            },
          ),
        ),
      ],
    ),
  );
}

/// Judul, kolom cari, dan deretan saringan di atas daftar milik Admin.
class KepalaDaftar extends StatelessWidget {
  const new({
    required this.judul,
    required this.petunjuk,
    required this.saatCari,
    required this.pilihan,
    super.key,
  });

  final String judul;
  final String petunjuk;
  final ValueChanged<String> saatCari;
  final List<Widget> pilihan;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(tepi, 20, tepi, 14),
        child: Semantics(
          header: true,
          child: JudulPerKata(judul, gaya: context.teks.headlineMedium),
        ),
      ),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: tepi),
        child: TextField(
          key: const Key('cari-admin'),
          onChanged: saatCari,
          textInputAction: TextInputAction.search,
          decoration: InputDecoration(
            hintText: petunjuk,
            prefixIcon: const Icon(Icons.search_rounded),
          ),
        ),
      ),
      const SizedBox(height: 10),
      SizedBox(
        height: 48,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: tepi),
          itemCount: pilihan.length,
          separatorBuilder: (_, _) => const SizedBox(width: 8),
          itemBuilder: (_, i) => pilihan[i],
        ),
      ),
      const SizedBox(height: 8),
    ],
  );
}

class KartuPesananAdmin extends ConsumerWidget {
  const new(this.p, {super.key});

  final Pesanan p;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final w = context.warna;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: KartuDoIt(
        key: Key('admin-pesanan-${p.id}'),
        saatDitekan: () => context.push('/admin/pesanan/${p.id}'),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(p.kategori.ikon, color: w.aksen, size: 22),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    '${p.pelangganNama} → ${p.penyediaNama}',
                    style: context.teks.titleSmall,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              '${p.kode} · ${rincianSingkat(p)} · '
              '${waktuRelatif(p.dibuatPada, ref.read(jamProvider)())}',
              style: context.teks.bodySmall,
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      LencanaStatus(p),
                      if (SaringPesanan.belumLunas.cocok(p))
                        LencanaDoIt(
                          'Belum lunas',
                          latar: w.bahayaLembut,
                          warna: w.bahaya,
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Text(rupiah(p.biayaAkhir), style: context.teks.titleSmall),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class DetailPesananAdminLayar extends ConsumerStatefulWidget {
  const new({required this.id, super.key});

  final String id;

  @override
  ConsumerState<DetailPesananAdminLayar> createState() =>
      _DetailPesananAdminLayarState();
}

class _DetailPesananAdminLayarState
    extends ConsumerState<DetailPesananAdminLayar>
    with AksiLayar {
  Future<void> _batalkan() async {
    final uid = ref.read(uidProvider).value!;
    final alasan = await mintaAlasan(
      context,
      judul: 'Batalkan pesanan ini?',
      tombol: 'Batalkan sebagai Admin',
      wajib: true,
      pilihan: const ['Melanggar aturan DoIt', 'Diminta kedua pihak'],
    );
    if (alasan == null) return;
    await jalankan(
      () => ref
          .read(pesananRepositoryProvider)
          .ubah(widget.id, (p, t) => p.batalkanOlehAdmin(uid, t, alasan)),
      berhasil: 'Pesanan dibatalkan. Kedua pihak akan melihat alasannya.',
    );
  }

  Future<void> _selesaikan() async {
    final uid = ref.read(uidProvider).value!;
    await jalankan(
      () => ref
          .read(pesananRepositoryProvider)
          .ubah(widget.id, (p, t) => p.selesaikanOlehAdmin(uid, t)),
      berhasil: 'Pesanan ditandai selesai.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final nilai = ref.watch(pesananAdminProvider(widget.id));
    final p = nilai.value;
    final bisaSelesai =
        p?.status == StatusPesanan.dikerjakan ||
        p?.status == StatusPesanan.diserahkan;
    final bisaBatal = p != null && !p.status.berakhir && !p.lunas;
    return LayarDoIt(
      judul: p?.kode ?? 'Pesanan',
      bawah: !bisaSelesai && !bisaBatal
          ? null
          : Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (bisaSelesai)
                  TombolUtama(
                    label: 'Tandai selesai',
                    sibuk: sibuk,
                    saatDitekan: _selesaikan,
                  ),
                if (bisaSelesai && bisaBatal) const SizedBox(height: 8),
                if (bisaBatal)
                  OutlinedButton(
                    onPressed: sibuk ? null : _batalkan,
                    child: const Text('Batalkan pesanan'),
                  ),
              ],
            ),
      child: TampilkanAsync(
        nilai: nilai,
        data: (p) => p == null
            ? const KeadaanKosong(
                ikon: Icons.receipt_long_outlined,
                judul: 'Pesanan tidak ditemukan',
                isi: 'Mungkin pesanannya sudah lama.',
              )
            : ListView(
                padding: const EdgeInsets.fromLTRB(tepi, 8, tepi, 24),
                children: [
                  KartuDoIt(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        LencanaStatus(p),
                        const SizedBox(height: 10),
                        Text(
                          rincianSingkat(p),
                          style: context.teks.headlineSmall,
                        ),
                        if (p.alasan.isNotEmpty)
                          Text(
                            'Alasan: ${p.alasan}',
                            style: context.teks.bodyMedium?.copyWith(
                              color: context.warna.redup,
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  KartuDoIt(
                    potong: true,
                    padding: EdgeInsets.zero,
                    child: Column(
                      children: [
                        _Pihak('Pelanggan', p.pelangganId, p.pelangganNama),
                        const Divider(indent: 72),
                        _Pihak('Penyedia', p.penyediaId, p.penyediaNama),
                      ],
                    ),
                  ),
                  RincianPesanan(p),
                  const SizedBox(height: 14),
                  Text(
                    'Chat kedua pihak tidak bisa dibaca Admin.',
                    textAlign: TextAlign.center,
                    style: context.teks.bodySmall,
                  ),
                ],
              ),
      ),
    );
  }
}

class _Pihak extends StatelessWidget {
  const new(this.peran, this.id, this.nama);

  final String peran;
  final String id;
  final String nama;

  @override
  Widget build(BuildContext context) => ListTile(
    leading: AvatarDoIt(nama: nama, ukuran: 42),
    title: Text(nama, style: context.teks.titleSmall),
    subtitle: Text(peran, style: context.teks.bodySmall),
    trailing: Icon(Icons.chevron_right_rounded, color: context.warna.redup),
    onTap: () => context.push('/admin/pengguna/$id'),
  );
}
