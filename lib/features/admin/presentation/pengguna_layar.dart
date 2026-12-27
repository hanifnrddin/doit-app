import 'package:doit_app/core/tema/tema.dart';
import 'package:doit_app/core/tema/warna.dart';
import 'package:doit_app/core/util/format.dart';
import 'package:doit_app/core/util/waktu.dart';
import 'package:doit_app/core/widget/dasar.dart';
import 'package:doit_app/core/widget/navbar.dart';
import 'package:doit_app/features/admin/data/admin_repository.dart';
import 'package:doit_app/features/admin/domain/blokir.dart';
import 'package:doit_app/features/admin/presentation/pesanan_admin_layar.dart';
import 'package:doit_app/features/akun/domain/pengguna.dart';
import 'package:doit_app/features/foto/presentation/avatar.dart';
import 'package:doit_app/features/penyedia/data/penyedia_repository.dart';
import 'package:doit_app/features/penyedia/domain/penyedia.dart';
import 'package:doit_app/features/pesanan/domain/pesanan.dart';
import 'package:doit_app/features/pesanan/presentation/lembar_pesanan.dart';
import 'package:doit_app/features/ulasan/data/ulasan_repository.dart';
import 'package:doit_app/features/ulasan/domain/ulasan.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

enum SaringPengguna {
  semua('Semua'),
  penyedia('Penyedia'),
  diblokir('Diblokir');

  new(this.label);

  final String label;
}

class PenggunaLayar extends ConsumerStatefulWidget {
  const new({this.awal = SaringPengguna.semua, super.key});

  final SaringPengguna awal;

  @override
  ConsumerState<PenggunaLayar> createState() => _PenggunaLayarState();
}

class _PenggunaLayarState extends ConsumerState<PenggunaLayar> {
  late SaringPengguna _saring = widget.awal;
  String _kata = '';

  @override
  void didUpdateWidget(PenggunaLayar lama) {
    super.didUpdateWidget(lama);
    if (lama.awal != widget.awal) _saring = widget.awal;
  }

  @override
  Widget build(BuildContext context) {
    final penyedia = {
      for (final p
          in ref.watch(penyediaMentahProvider).value ?? const <Penyedia>[])
        p.id: p,
    };
    final blokir = {
      for (final b in ref.watch(semuaBlokirProvider).value ?? const <Blokir>[])
        b.id,
    };
    return SafeArea(
      bottom: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          KepalaDaftar(
            judul: 'Pengguna',
            petunjuk: 'Nama, email, atau kos',
            saatCari: (v) => setState(() => _kata = v.trim().toLowerCase()),
            pilihan: [
              for (final s in SaringPengguna.values)
                ChoiceChip(
                  label: Text(s.label),
                  selected: _saring == s,
                  onSelected: (_) => setState(() => _saring = s),
                ),
            ],
          ),
          Expanded(
            child: TampilkanAsync<List<Pengguna>>(
              nilai: ref.watch(semuaPenggunaProvider),
              data: (semua) {
                final hasil = [
                  for (final p in semua)
                    if (switch (_saring) {
                          SaringPengguna.semua => true,
                          SaringPengguna.penyedia => penyedia.containsKey(p.id),
                          SaringPengguna.diblokir => blokir.contains(p.id),
                        } &&
                        '${p.nama} ${p.email} ${p.kos?.label}'
                            .toLowerCase()
                            .contains(_kata))
                      p,
                ];
                if (hasil.isEmpty) {
                  return KeadaanKosong(
                    ikon: Icons.group_outlined,
                    judul: _saring == SaringPengguna.diblokir
                        ? 'Tidak ada yang diblokir'
                        : 'Tidak ada yang cocok',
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
                  itemBuilder: (_, i) => _KartuPengguna(
                    hasil[i],
                    penyedia: penyedia[hasil[i].id],
                    diblokir: blokir.contains(hasil[i].id),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _KartuPengguna extends StatelessWidget {
  const new(this.p, {required this.penyedia, required this.diblokir});

  final Pengguna p;
  final Penyedia? penyedia;
  final bool diblokir;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: KartuDoIt(
      key: Key('pengguna-${p.id}'),
      padding: const EdgeInsets.all(14),
      saatDitekan: () => context.push('/admin/pengguna/${p.id}'),
      child: Row(
        children: [
          AvatarDoIt(nama: p.nama, fotoId: p.fotoId),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(p.nama, style: context.teks.titleSmall),
                Text(
                  [p.email, if (p.kos != null) p.kos!.label].join(' · '),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.teks.bodySmall,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          LabelPeran(p.id, penyedia: penyedia != null, diblokir: diblokir),
        ],
      ),
    ),
  );
}

class LabelPeran extends ConsumerWidget {
  const new(
    this.id, {
    required this.penyedia,
    required this.diblokir,
    super.key,
  });

  final String id;
  final bool penyedia;
  final bool diblokir;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final w = context.warna;
    if (ref.watch(semuaAdminProvider).value?.contains(id) ?? false) {
      return LencanaDoIt('Admin', latar: w.tinta, warna: w.latar);
    }
    if (diblokir) {
      return LencanaDoIt('Diblokir', latar: w.bahayaLembut, warna: w.bahaya);
    }
    return penyedia
        ? LencanaDoIt('Penyedia', latar: w.aksenLembut, warna: w.aksen)
        : LencanaDoIt('Pelanggan', latar: w.garis, warna: w.redup);
  }
}

class DetailPenggunaLayar extends ConsumerStatefulWidget {
  const new({required this.id, super.key});

  final String id;

  @override
  ConsumerState<DetailPenggunaLayar> createState() =>
      _DetailPenggunaLayarState();
}

class _DetailPenggunaLayarState extends ConsumerState<DetailPenggunaLayar>
    with AksiLayar {
  AdminRepository get _admin => ref.read(adminRepositoryProvider);

  Future<void> _blokir(String nama) async {
    final alasan = await mintaAlasan(
      context,
      judul: 'Blokir $nama?',
      tombol: 'Blokir akun',
      wajib: true,
      pilihan: const ['Penipuan', 'Perilaku tidak sopan', 'Akun palsu'],
    );
    if (alasan == null) return;
    await jalankan(
      () => _admin.blokir(widget.id, alasan),
      berhasil: '$nama tidak bisa memakai DoIt lagi.',
    );
  }

  Future<void> _cabut(String nama) async {
    final alasan = await mintaAlasan(
      context,
      judul: 'Cabut status Penyedia $nama?',
      tombol: 'Cabut status Penyedia',
      wajib: true,
      pilihan: const ['Bukan mahasiswa lagi', 'Sering membatalkan pesanan'],
    );
    if (alasan == null) return;
    await jalankan(
      () => _admin.cabutPenyedia(widget.id, alasan),
      berhasil: '$nama sekarang Pelanggan biasa.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final nilai = ref.watch(semuaPenggunaProvider);
    final p = nilai.value?.where((x) => x.id == widget.id).firstOrNull;
    final penyedia = ref
        .watch(penyediaMentahProvider)
        .value
        ?.where((x) => x.id == widget.id)
        .firstOrNull;
    final blokir = ref
        .watch(semuaBlokirProvider)
        .value
        ?.where((x) => x.id == widget.id)
        .firstOrNull;
    final sesamaAdmin =
        ref.watch(semuaAdminProvider).value?.contains(widget.id) ?? false;
    final pesanan = [
      for (final x
          in ref.watch(semuaPesananProvider).value ?? const <Pesanan>[])
        if (x.pelangganId == widget.id || x.penyediaId == widget.id) x,
    ];
    return LayarDoIt(
      judul: 'Pengguna',
      bawah: p == null || sesamaAdmin
          ? null
          : blokir != null
          ? TombolUtama(
              label: 'Buka blokir',
              sibuk: sibuk,
              saatDitekan: () => jalankan(
                () => _admin.bukaBlokir(widget.id),
                berhasil: '${p.nama} bisa memakai DoIt lagi.',
              ),
            )
          : OutlinedButton(
              onPressed: sibuk ? null : () => _blokir(p.nama),
              child: const Text('Blokir akun'),
            ),
      child: TampilkanAsync(
        nilai: nilai,
        data: (_) => p == null
            ? const KeadaanKosong(
                ikon: Icons.person_off_outlined,
                judul: 'Pengguna tidak ditemukan',
                isi: 'Mungkin akunnya sudah dihapus.',
              )
            : ListView(
                padding: const EdgeInsets.fromLTRB(tepi, 8, tepi, 24),
                children: [
                  KartuDoIt(
                    child: Row(
                      children: [
                        AvatarDoIt(nama: p.nama, fotoId: p.fotoId, ukuran: 60),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(p.nama, style: context.teks.titleLarge),
                              const SizedBox(height: 6),
                              LabelPeran(
                                p.id,
                                penyedia: penyedia != null,
                                diblokir: blokir != null,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (blokir != null) ...[
                    const SizedBox(height: 10),
                    KartuDoIt(
                      warna: context.warna.bahayaLembut,
                      child: Text(
                        'Diblokir ${tanggal(blokir.pada)}: ${blokir.alasan}',
                        style: context.teks.bodyMedium,
                      ),
                    ),
                  ],
                  const JudulBagian('Data akun'),
                  KartuDoIt(
                    child: Column(
                      children: [
                        BarisRincian('Email', p.email),
                        BarisRincian('WhatsApp', p.wa.isEmpty ? '-' : p.wa),
                        BarisRincian('Kos', p.kos?.label ?? '-'),
                        BarisRincian('Pesanan', '${pesanan.length}'),
                      ],
                    ),
                  ),
                  if (penyedia != null)
                    _BagianPenyedia(
                      penyedia,
                      saatCabut: sibuk ? null : () => _cabut(p.nama),
                    ),
                  if (pesanan.isNotEmpty) ...[
                    const JudulBagian('Pesanan terbaru'),
                    for (final x in pesanan.take(5)) KartuPesananAdmin(x),
                  ],
                ],
              ),
      ),
    );
  }
}

class _BagianPenyedia extends ConsumerStatefulWidget {
  const new(this.p, {required this.saatCabut});

  final Penyedia p;
  final VoidCallback? saatCabut;

  @override
  ConsumerState<_BagianPenyedia> createState() => _BagianPenyediaState();
}

class _BagianPenyediaState extends ConsumerState<_BagianPenyedia>
    with AksiLayar {
  Future<void> _hapus(Ulasan u) async {
    final yakin = await bukaLembar<bool>(
      context,
      Builder(
        builder: (context) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Hapus ulasan ini?', style: context.teks.headlineSmall),
            const SizedBox(height: 6),
            Text(
              'Bintangnya ikut keluar dari rating. Tidak bisa dikembalikan.',
              style: context.teks.bodyMedium,
            ),
            const SizedBox(height: 18),
            TombolUtama(
              label: 'Hapus ulasan',
              saatDitekan: () => context.pop(true),
            ),
          ],
        ),
      ),
    );
    if (yakin ?? false) {
      await jalankan(
        () => ref.read(adminRepositoryProvider).hapusUlasan(u),
        berhasil: 'Ulasan dihapus.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.p;
    final ulasan = ref.watch(ulasanProvider(p.id)).value ?? const <Ulasan>[];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const JudulBagian('Sebagai Penyedia'),
        KartuDoIt(
          child: Column(
            children: [
              BarisRincian('Kampus', p.kampus.isEmpty ? '-' : p.kampus),
              BarisRincian('Keadaan', p.siap ? 'Siap' : 'Tutup'),
              for (final e in p.harga.entries)
                BarisRincian(e.key.nama, '${rupiah(e.value)}/${e.key.satuan}'),
              BarisRincian(
                'Rating',
                p.rating == null
                    ? 'Belum ada'
                    : '${angka(p.rating!)} dari ${p.jumlahUlasan} ulasan',
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        OutlinedButton(
          onPressed: widget.saatCabut,
          child: const Text('Cabut status Penyedia'),
        ),
        if (ulasan.isNotEmpty) ...[
          const JudulBagian('Ulasan yang diterima'),
          for (final u in ulasan)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: KartuDoIt(
                padding: const EdgeInsets.fromLTRB(16, 10, 6, 10),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${u.pelangganNama} · ${u.bintang} bintang',
                            style: context.teks.titleSmall,
                          ),
                          Text(
                            u.komentar.isEmpty ? 'Tanpa komentar' : u.komentar,
                            style: context.teks.bodyMedium,
                          ),
                          Text(
                            waktuRelatif(u.pada, ref.read(jamProvider)()),
                            style: context.teks.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      key: Key('hapus-ulasan-${u.id}'),
                      tooltip: 'Hapus ulasan',
                      onPressed: sibuk ? null : () => _hapus(u),
                      icon: const Icon(Icons.delete_outline_rounded),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ],
    );
  }
}
