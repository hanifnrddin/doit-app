import 'package:doit_app/core/tema/tema.dart';
import 'package:doit_app/core/tema/warna.dart';
import 'package:doit_app/core/util/format.dart';
import 'package:doit_app/core/util/waktu.dart';
import 'package:doit_app/core/widget/dasar.dart';
import 'package:doit_app/features/foto/data/penyimpanan_foto.dart';
import 'package:doit_app/features/foto/presentation/avatar.dart';
import 'package:doit_app/features/penyedia/data/penyedia_repository.dart';
import 'package:doit_app/features/penyedia/domain/penyedia.dart';
import 'package:doit_app/features/pesanan/presentation/lembar_pesanan.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

class TinjauLayar extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final kini = ref.read(jamProvider)();
    return LayarDoIt(
      judul: 'Tinjau pendaftaran',
      child: TampilkanAsync(
        nilai: ref.watch(pendaftaranMenungguProvider),
        data: (semua) => semua.isEmpty
            ? const KeadaanKosong(
                ikon: Icons.task_alt_rounded,
                judul: 'Semua sudah ditinjau',
                isi: 'Pendaftaran baru akan muncul di sini.',
              )
            : ListView(
                padding: const EdgeInsets.fromLTRB(tepi, 8, tepi, 24),
                children: [
                  for (final p in semua)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: KartuDoIt(
                        key: Key('daftar-${p.id}'),
                        padding: const EdgeInsets.all(14),
                        saatDitekan: () =>
                            context.push('/admin/tinjau/${p.id}'),
                        child: Row(
                          children: [
                            AvatarDoIt(nama: p.nama),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(p.nama, style: context.teks.titleSmall),
                                  Text(
                                    p.harga.keys.map((k) => k.nama).join(', '),
                                    style: context.teks.bodySmall,
                                  ),
                                ],
                              ),
                            ),
                            Text(
                              waktuRelatif(p.dibuatPada, kini),
                              style: context.teks.bodySmall,
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
      ),
    );
  }
}

class TinjauDetailLayar extends ConsumerStatefulWidget {
  const new({required this.id, super.key});

  final String id;

  @override
  ConsumerState<TinjauDetailLayar> createState() => _TinjauDetailLayarState();
}

class _TinjauDetailLayarState extends ConsumerState<TinjauDetailLayar>
    with AksiLayar {
  Future<void> _putuskan(Future<void> Function() aksi, String berhasil) async {
    if (await jalankan(aksi, berhasil: berhasil) && mounted) context.pop();
  }

  Future<void> _tolak(PendaftaranPenyedia p) async {
    final alasan = await mintaAlasan(
      context,
      judul: 'Tolak pendaftaran ini?',
      tombol: 'Tolak pendaftaran',
      wajib: true,
      pilihan: const ['Foto KTM tidak terbaca', 'Nama tidak cocok dengan KTM'],
    );
    if (alasan == null) return;
    await _putuskan(
      () => ref.read(penyediaRepositoryProvider).tolak(p, alasan),
      'Pendaftaran ditolak.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final semua = ref.watch(pendaftaranMenungguProvider);
    final p = semua.value?.where((x) => x.id == widget.id).firstOrNull;
    return LayarDoIt(
      judul: 'Pendaftaran',
      bawah: p == null
          ? null
          : Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TombolUtama(
                  label: 'Setujui',
                  sibuk: sibuk,
                  saatDitekan: () => _putuskan(
                    () => ref.read(penyediaRepositoryProvider).setujui(p),
                    '${p.nama} sekarang Penyedia DoIt.',
                  ),
                ),
                const SizedBox(height: 8),
                OutlinedButton(
                  onPressed: sibuk ? null : () => _tolak(p),
                  child: const Text('Tolak'),
                ),
              ],
            ),
      child: p == null
          ? const SizedBox.shrink()
          : ListView(
              padding: const EdgeInsets.fromLTRB(tepi, 8, tepi, 24),
              children: [
                _FotoKtm(p.fotoKtmId),
                const SizedBox(height: 10),
                Text(
                  'Cocokkan nama dan NIM dengan foto. Foto KTM langsung '
                  'dihapus setelah kamu memutuskan.',
                  style: context.teks.bodySmall,
                ),
                const JudulBagian('Data'),
                KartuDoIt(
                  child: Column(
                    children: [
                      BarisRincian('Nama', p.nama),
                      BarisRincian('NIM', p.nim),
                      BarisRincian('Kampus', p.kampus),
                      BarisRincian('Jurusan', p.jurusan),
                      BarisRincian('Kos', p.kos.label),
                    ],
                  ),
                ),
                const JudulBagian('Jasa'),
                KartuDoIt(
                  child: Column(
                    children: [
                      for (final e in p.harga.entries)
                        BarisRincian(
                          e.key.nama,
                          '${rupiah(e.value)}/${e.key.satuan}',
                        ),
                    ],
                  ),
                ),
                const JudulBagian('Tentang'),
                Text(p.bio, style: context.teks.bodyLarge),
              ],
            ),
    );
  }
}

class _FotoKtm extends ConsumerWidget {
  const new(this.id);

  final String? id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final kunci = id;
    const kosong = KartuDoIt(
      child: SizedBox(
        height: 160,
        child: Center(child: Text('Foto KTM tidak tersedia')),
      ),
    );
    if (kunci == null) return kosong;
    return TampilkanAsync(
      nilai: ref.watch(fotoProvider(kunci)),
      cobaLagi: () => ref.invalidate(fotoProvider(kunci)),
      data: (isi) => isi == null
          ? kosong
          : ClipRRect(
              borderRadius: BorderRadius.circular(Sudut.sedang),
              child: InteractiveViewer(
                child: Image.memory(isi, semanticLabel: 'Foto KTM'),
              ),
            ),
    );
  }
}
