import 'dart:typed_data';

import 'package:doit_app/core/tema/tema.dart';
import 'package:doit_app/core/tema/warna.dart';
import 'package:doit_app/core/util/galat.dart';
import 'package:doit_app/core/util/validasi.dart';
import 'package:doit_app/core/util/waktu.dart';
import 'package:doit_app/core/widget/dasar.dart';
import 'package:doit_app/features/akun/data/akun_repository.dart';
import 'package:doit_app/features/foto/data/penyimpanan_foto.dart';
import 'package:doit_app/features/foto/presentation/ambil_foto.dart';
import 'package:doit_app/features/penyedia/data/penyedia_repository.dart';
import 'package:doit_app/features/penyedia/domain/penyedia.dart';
import 'package:doit_app/features/penyedia/presentation/form_jasa.dart';
import 'package:doit_app/features/pesanan/domain/kategori_jasa.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

class JadiPenyediaLayar extends ConsumerStatefulWidget {
  const new({super.key});

  @override
  ConsumerState<JadiPenyediaLayar> createState() => _JadiPenyediaLayarState();
}

class _JadiPenyediaLayarState extends ConsumerState<JadiPenyediaLayar>
    with AksiLayar {
  final _form = GlobalKey<FormState>();

  /// Pendaftaran yang ditolak, supaya tidak perlu mengisi dari awal.
  late final PendaftaranPenyedia? _lama = ref
      .read(pendaftaranSayaProvider)
      .value;
  late final _nim = TextEditingController(text: _lama?.nim);
  late final _kampus = TextEditingController(text: _lama?.kampus);
  late final _jurusan = TextEditingController(text: _lama?.jurusan);
  late final _bio = TextEditingController(text: _lama?.bio);
  late Map<KategoriJasa, int> _harga = _lama?.harga ?? const {};
  Uint8List? _ktm;

  @override
  void dispose() {
    _nim.dispose();
    _kampus.dispose();
    _jurusan.dispose();
    _bio.dispose();
    super.dispose();
  }

  Future<void> _ambilKtm() => jalankan(() async {
    final foto = await ambilFoto(context, JenisFoto.ktm);
    if (foto != null) setState(() => _ktm = foto);
  });

  Future<void> _kirim() async {
    if (!_form.currentState!.validate()) return;
    final berhasil = await jalankan(() async {
      final ktm = _ktm;
      if (_harga.isEmpty) {
        throw const GalatDoIt('Pilih minimal satu jasa yang kamu tawarkan.');
      }
      if (ktm == null) throw const GalatDoIt('Tambahkan foto KTM dulu.');
      final p = ref.read(penggunaProvider).value!;
      final fotoId = await ref
          .read(penyimpananFotoProvider)
          .simpan(p.id, JenisFoto.ktm, ktm);
      await ref
          .read(penyediaRepositoryProvider)
          .daftar(
            PendaftaranPenyedia(
              id: p.id,
              nama: p.nama,
              nim: _nim.text.trim(),
              kampus: _kampus.text.trim(),
              jurusan: _jurusan.text.trim(),
              bio: _bio.text.trim(),
              kos: p.kos!,
              harga: _harga,
              dibuatPada: ref.read(jamProvider)(),
              fotoKtmId: fotoId,
              fotoId: p.fotoId,
            ),
          );
    }, berhasil: 'Pendaftaran terkirim. Admin akan meninjaunya.');
    if (berhasil && mounted) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final ktm = _ktm;
    return LayarDoIt(
      judul: 'Jadi Penyedia',
      bawah: TombolUtama(
        label: 'Kirim pendaftaran',
        sibuk: sibuk,
        saatDitekan: _kirim,
      ),
      child: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(tepi, 8, tepi, 24),
          children: [
            Text(
              'Data ini dipakai Admin untuk memastikan kamu mahasiswa. NIM '
              'dan KTM tidak ditampilkan ke Pelanggan.',
              style: context.teks.bodyMedium?.copyWith(
                color: context.warna.redup,
              ),
            ),
            const JudulBagian('Data mahasiswa'),
            TextFormField(
              key: const Key('kampus'),
              controller: _kampus,
              textInputAction: TextInputAction.next,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Kampus'),
              validator: (v) => wajibIsi(v, 'Kampus'),
            ),
            const SizedBox(height: 14),
            TextFormField(
              key: const Key('jurusan'),
              controller: _jurusan,
              textInputAction: TextInputAction.next,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Jurusan dan angkatan',
                hintText: 'Farmasi 2024',
              ),
              validator: (v) => wajibIsi(v, 'Jurusan'),
            ),
            const SizedBox(height: 14),
            TextFormField(
              key: const Key('nim'),
              controller: _nim,
              decoration: const InputDecoration(labelText: 'NIM'),
              validator: validasiNim,
            ),
            const SizedBox(height: 14),
            KartuDoIt(
              saatDitekan: sibuk ? null : _ambilKtm,
              child: ktm == null
                  ? Row(
                      children: [
                        Icon(
                          Icons.badge_outlined,
                          color: context.warna.aksen,
                          size: 30,
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Tambah foto KTM',
                                style: context.teks.titleSmall,
                              ),
                              Text(
                                'Pastikan nama dan NIM terbaca. Fotonya '
                                'dihapus setelah ditinjau.',
                                style: context.teks.bodySmall,
                              ),
                            ],
                          ),
                        ),
                      ],
                    )
                  : Column(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(Sudut.kecil),
                          child: Image.memory(
                            ktm,
                            height: 180,
                            fit: BoxFit.contain,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Ketuk untuk ganti foto',
                          style: context.teks.bodySmall,
                        ),
                      ],
                    ),
            ),
            const JudulBagian('Jasa yang kamu tawarkan'),
            FormJasa(
              harga: _harga,
              saatBerubah: (h) => setState(() => _harga = h),
            ),
            const JudulBagian('Tentang kamu'),
            TextFormField(
              key: const Key('bio'),
              controller: _bio,
              maxLines: 3,
              maxLength: 200,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                hintText: 'Misalnya kosong tiap sore, ada helm cadangan',
              ),
              validator: (v) => wajibIsi(v, 'Cerita singkat'),
            ),
          ],
        ),
      ),
    );
  }
}

/// Mengubah jasa, harga, dan bio setelah disetujui.
class KelolaJasaLayar extends ConsumerStatefulWidget {
  const new({super.key});

  @override
  ConsumerState<KelolaJasaLayar> createState() => _KelolaJasaLayarState();
}

class _KelolaJasaLayarState extends ConsumerState<KelolaJasaLayar>
    with AksiLayar {
  late final Penyedia? _awal = ref.read(penyediaSayaProvider).value;
  late Map<KategoriJasa, int> _harga = _awal?.harga ?? const {};
  late final _bio = TextEditingController(text: _awal?.bio);

  @override
  void dispose() {
    _bio.dispose();
    super.dispose();
  }

  Future<void> _simpan() async {
    final uid = ref.read(uidProvider).value!;
    final berhasil = await jalankan(
      () => ref
          .read(penyediaRepositoryProvider)
          .aturJasa(uid, harga: _harga, bio: _bio.text),
      berhasil: 'Jasa dan harga tersimpan.',
    );
    if (berhasil && mounted) context.pop();
  }

  @override
  Widget build(BuildContext context) => LayarDoIt(
    judul: 'Jasa dan harga',
    bawah: TombolUtama(label: 'Simpan', sibuk: sibuk, saatDitekan: _simpan),
    child: ListView(
      padding: const EdgeInsets.fromLTRB(tepi, 8, tepi, 24),
      children: [
        Text(
          'Harga baru hanya berlaku untuk pesanan berikutnya.',
          style: context.teks.bodySmall,
        ),
        const SizedBox(height: 14),
        FormJasa(harga: _harga, saatBerubah: (h) => setState(() => _harga = h)),
        const JudulBagian('Tentang kamu'),
        TextField(
          controller: _bio,
          maxLines: 3,
          maxLength: 200,
          textCapitalization: TextCapitalization.sentences,
        ),
      ],
    ),
  );
}
