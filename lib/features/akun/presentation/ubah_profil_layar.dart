import 'package:doit_app/core/tema/tema.dart';
import 'package:doit_app/core/tema/warna.dart';
import 'package:doit_app/core/util/validasi.dart';
import 'package:doit_app/core/widget/dasar.dart';
import 'package:doit_app/demo/modus_demo.dart';
import 'package:doit_app/features/akun/data/akun_repository.dart';
import 'package:doit_app/features/akun/domain/pengguna.dart';
import 'package:doit_app/features/foto/data/penyimpanan_foto.dart';
import 'package:doit_app/features/foto/presentation/ambil_foto.dart';
import 'package:doit_app/features/foto/presentation/avatar.dart';
import 'package:doit_app/features/lokasi/domain/titik_lokasi.dart';
import 'package:doit_app/features/lokasi/presentation/pilih_lokasi_layar.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Mengisi profil pertama kali, atau mengubahnya nanti dari Profil.
class UbahProfilLayar extends ConsumerWidget {
  const new({this.pertama = false, super.key});

  final bool pertama;

  @override
  Widget build(BuildContext context, WidgetRef ref) => TampilkanAsync(
    nilai: ref.watch(penggunaProvider),
    data: (p) => p == null
        ? const SizedBox.shrink()
        : _FormProfil(pengguna: p, pertama: pertama),
  );
}

class _FormProfil extends ConsumerStatefulWidget {
  const new({required this.pengguna, required this.pertama});

  final Pengguna pengguna;
  final bool pertama;

  @override
  ConsumerState<_FormProfil> createState() => _FormProfilState();
}

class _FormProfilState extends ConsumerState<_FormProfil> with AksiLayar {
  final _form = GlobalKey<FormState>();
  late final _nama = TextEditingController(text: widget.pengguna.nama);
  late final _wa = TextEditingController(text: widget.pengguna.wa);
  late TitikLokasi? _kos = widget.pengguna.kos;
  late bool _izinkanWa = widget.pengguna.izinkanWa;
  Uint8List? _foto;
  bool _dicoba = false;

  @override
  void dispose() {
    _nama.dispose();
    _wa.dispose();
    super.dispose();
  }

  Future<void> _gantiFoto() => jalankan(() async {
    final foto = await ambilFoto(context, JenisFoto.profil);
    if (foto != null) setState(() => _foto = foto);
  });

  Future<void> _simpan() async {
    setState(() => _dicoba = true);
    final sah = _form.currentState!.validate();
    final kos = _kos;
    if (!sah || kos == null) return;
    final lama = widget.pengguna;
    final berhasil = await jalankan(() async {
      final penyimpanan = ref.read(penyimpananFotoProvider);
      final fotoBaru = _foto == null
          ? null
          : await penyimpanan.simpan(lama.id, JenisFoto.profil, _foto!);
      final baru = lama.salin(
        nama: _nama.text.trim(),
        wa: rapikanWa(_wa.text),
        izinkanWa: _izinkanWa,
        kos: kos,
        fotoId: fotoBaru,
      );
      await ref.read(profilRepositoryProvider).simpan(baru);
      if (fotoBaru != null && lama.fotoId != null) {
        await penyimpanan.hapus(lama.fotoId!);
      }
      if (kos != lama.kos) {
        await ref.read(modusDemoProvider)?.dekatkanPenyedia(baru, kos);
      }
    }, berhasil: widget.pertama ? null : 'Profil tersimpan.');
    if (berhasil && mounted && !widget.pertama) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.pengguna;
    return LayarDoIt(
      judul: widget.pertama ? 'Lengkapi profil' : 'Ubah profil',
      bawah: TombolUtama(
        label: widget.pertama ? 'Simpan dan mulai' : 'Simpan',
        sibuk: sibuk,
        saatDitekan: _simpan,
      ),
      child: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(tepi, 12, tepi, 24),
          children: [
            if (widget.pertama) ...[
              Text(
                'Dipakai untuk mencari Penyedia terdekat dan mengisi '
                'pesananmu otomatis.',
                style: context.teks.bodyMedium?.copyWith(
                  color: context.warna.redup,
                ),
              ),
              const SizedBox(height: 20),
            ],
            Row(
              children: [
                if (_foto != null)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(24),
                    child: Image.memory(
                      _foto!,
                      width: 76,
                      height: 76,
                      fit: BoxFit.cover,
                    ),
                  )
                else
                  AvatarDoIt(nama: p.nama, fotoId: p.fotoId, ukuran: 76),
                const SizedBox(width: 14),
                TextButton(
                  onPressed: sibuk ? null : _gantiFoto,
                  child: Text(p.fotoId == null ? 'Tambah foto' : 'Ganti foto'),
                ),
              ],
            ),
            const SizedBox(height: 20),
            TextFormField(
              key: const Key('nama'),
              controller: _nama,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(labelText: 'Nama lengkap'),
              validator: (v) => wajibIsi(v, 'Nama'),
            ),
            const SizedBox(height: 14),
            TextFormField(
              key: const Key('wa'),
              controller: _wa,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                labelText: 'Nomor WhatsApp',
                hintText: '0812 3456 7890',
              ),
              validator: validasiWa,
            ),
            const SizedBox(height: 14),
            KolomLokasi(
              label: 'Lokasi kos',
              nilai: _kos,
              galat: _dicoba && _kos == null
                  ? 'Lokasi kos belum dipilih'
                  : null,
              saatBerubah: (t) => setState(() => _kos = t),
            ),
            const SizedBox(height: 14),
            KartuDoIt(
              potong: true,
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
              child: SwitchListTile(
                value: _izinkanWa,
                onChanged: (v) => setState(() => _izinkanWa = v),
                title: Text(
                  'Izinkan dihubungi lewat WhatsApp',
                  style: context.teks.titleSmall,
                ),
                subtitle: Text(
                  'Nomormu terlihat oleh lawan pesanan setelah pesanan '
                  'diterima.',
                  style: context.teks.bodySmall,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
