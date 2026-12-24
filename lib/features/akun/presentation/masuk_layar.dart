import 'package:doit_app/core/tema/tema.dart';
import 'package:doit_app/core/tema/warna.dart';
import 'package:doit_app/core/util/validasi.dart';
import 'package:doit_app/core/widget/dasar.dart';
import 'package:doit_app/core/widget/gerak.dart';
import 'package:doit_app/core/widget/kaca.dart';
import 'package:doit_app/demo/data_contoh.dart';
import 'package:doit_app/demo/modus_demo.dart';
import 'package:doit_app/features/akun/data/akun_repository.dart';
import 'package:doit_app/features/akun/domain/pengguna.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

class PembukaLayar extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) => LatarDoIt(
    child: Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, batas) => SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: batas.maxHeight),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 48, 24, 16),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const SizedBox(height: 8),
                    Column(
                      children: [
                        const Masuk(child: LogoDoIt(ukuran: 176)),
                        const SizedBox(height: 56),
                        JudulPerKata(
                          'Butuh bantuan?\nTeman kos siap',
                          rata: TextAlign.center,
                          gaya: context.teks.displaySmall,
                        ),
                        const SizedBox(height: 14),
                        Text(
                          'Antar jemput, laundry, dan masak dari mahasiswa '
                          'terverifikasi di sekitar kosmu.',
                          textAlign: TextAlign.center,
                          style: context.teks.bodyLarge?.copyWith(
                            color: context.warna.redup,
                          ),
                        ),
                      ],
                    ),
                    Padding(
                      padding: const EdgeInsets.only(top: 40),
                      child: Column(
                        children: [
                          TombolUtama(
                            label: 'Mulai sekarang',
                            saatDitekan: () => context.push('/daftar'),
                          ),
                          const SizedBox(height: 6),
                          TextButton(
                            onPressed: () => context.push('/masuk'),
                            child: const Text('Sudah punya akun? Masuk'),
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
      ),
    ),
  );
}

class MasukLayar extends ConsumerStatefulWidget {
  const new({this.daftar = false, super.key});

  /// `true` untuk membuat akun baru.
  final bool daftar;

  @override
  ConsumerState<MasukLayar> createState() => _MasukLayarState();
}

class _MasukLayarState extends ConsumerState<MasukLayar> with AksiLayar {
  final _form = GlobalKey<FormState>();
  final _nama = TextEditingController();
  final _email = TextEditingController();
  final _sandi = TextEditingController();
  bool _tutup = true;

  @override
  void dispose() {
    _nama.dispose();
    _email.dispose();
    _sandi.dispose();
    super.dispose();
  }

  Future<void> _kirim() async {
    if (!_form.currentState!.validate()) return;
    final layanan = ref.read(layananMasukProvider);
    await jalankan(
      () => widget.daftar
          ? layanan.daftar(
              nama: _nama.text,
              email: _email.text,
              sandi: _sandi.text,
            )
          : layanan.masuk(_email.text, _sandi.text),
    );
  }

  Future<void> _lupaSandi() async {
    final galat = validasiEmail(_email.text);
    if (galat != null) {
      tampilkanPesan(context, 'Isi emailmu dulu, lalu ketuk lagi.');
      return;
    }
    await jalankan(
      () => ref.read(layananMasukProvider).kirimResetSandi(_email.text.trim()),
      berhasil: 'Kalau email ini terdaftar, tautan reset sudah dikirim.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final demo = ref.watch(modusDemoProvider);
    final daftar = widget.daftar;
    return LayarDoIt(
      judul: daftar ? 'Buat akun' : 'Masuk',
      child: Form(
        key: _form,
        child: AutofillGroup(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(tepi, 12, tepi, 32),
            children: [
              if (demo != null) ...[
                _PilihanDemo(demo),
                const SizedBox(height: 24),
              ],
              if (daftar) ...[
                TextFormField(
                  key: const Key('nama'),
                  controller: _nama,
                  textInputAction: TextInputAction.next,
                  textCapitalization: TextCapitalization.words,
                  autofillHints: const [AutofillHints.name],
                  decoration: const InputDecoration(labelText: 'Nama lengkap'),
                  validator: (v) => wajibIsi(v, 'Nama'),
                ),
                const SizedBox(height: 14),
              ],
              TextFormField(
                key: const Key('email'),
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.email],
                decoration: const InputDecoration(labelText: 'Email'),
                validator: validasiEmail,
              ),
              const SizedBox(height: 14),
              TextFormField(
                key: const Key('sandi'),
                controller: _sandi,
                obscureText: _tutup,
                autofillHints: [
                  if (daftar)
                    AutofillHints.newPassword
                  else
                    AutofillHints.password,
                ],
                onFieldSubmitted: (_) => _kirim(),
                decoration: InputDecoration(
                  labelText: 'Kata sandi',
                  helperText: daftar ? 'Minimal 8 karakter' : null,
                  suffixIcon: IconButton(
                    tooltip: _tutup ? 'Tampilkan' : 'Sembunyikan',
                    onPressed: () => setState(() => _tutup = !_tutup),
                    icon: Icon(
                      _tutup
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                    ),
                  ),
                ),
                validator: daftar
                    ? validasiSandi
                    : (v) => wajibIsi(v, 'Kata sandi'),
              ),
              if (!daftar)
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: _lupaSandi,
                    child: const Text('Lupa kata sandi?'),
                  ),
                )
              else
                const SizedBox(height: 20),
              TombolUtama(
                label: daftar ? 'Buat akun' : 'Masuk',
                sibuk: sibuk,
                saatDitekan: _kirim,
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: sibuk
                    ? null
                    : () =>
                          jalankan(ref.read(layananMasukProvider).masukGoogle),
                icon: const Icon(Icons.g_mobiledata_rounded, size: 28),
                label: const Text('Lanjut dengan Google'),
              ),
              const SizedBox(height: 10),
              TextButton(
                onPressed: () =>
                    context.pushReplacement(daftar ? '/masuk' : '/daftar'),
                child: Text(
                  daftar
                      ? 'Sudah punya akun? Masuk'
                      : 'Belum punya akun? Buat akun',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PilihanDemo extends ConsumerWidget {
  const new(this.demo);

  final ModusDemo demo;

  @override
  Widget build(BuildContext context, WidgetRef ref) => KartuDoIt(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Mode demo', style: context.teks.titleMedium),
        const SizedBox(height: 2),
        Text(
          'Pilih akun contoh. Datanya hanya tersimpan di perangkat ini.',
          style: context.teks.bodySmall,
        ),
        const SizedBox(height: 12),
        PilihanAkunContoh(demo: demo),
      ],
    ),
  );
}

/// Daftar akun contoh, dipakai di layar masuk dan di Profil.
class PilihanAkunContoh extends ConsumerWidget {
  const new({required this.demo, this.sesudah, super.key});

  final ModusDemo demo;
  final VoidCallback? sesudah;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final uid = ref.watch(uidProvider).value;
    return Column(
      children: [
        for (final a in AkunContoh.values)
          ListTile(
            key: Key('akun-${a.name}'),
            contentPadding: EdgeInsets.zero,
            leading: CircleAvatar(
              backgroundColor: context.warna.aksenLembut,
              foregroundColor: context.warna.aksen,
              child: Icon(switch (a) {
                AkunContoh.pelanggan => Icons.person_outline_rounded,
                AkunContoh.penyedia => Icons.handyman_outlined,
                AkunContoh.admin => Icons.verified_user_outlined,
              }),
            ),
            title: Text(a.nama, style: context.teks.titleSmall),
            subtitle: Text(a.peran, style: context.teks.bodySmall),
            trailing: a.id == uid
                ? const Icon(Icons.check_rounded)
                : const Icon(Icons.chevron_right_rounded),
            onTap: () async {
              sesudah?.call();
              await ref
                  .read(peranProvider.notifier)
                  .ganti(
                    a == AkunContoh.penyedia ? Peran.penyedia : Peran.pelanggan,
                  );
              await demo.masuk.masukSebagai(a);
            },
          ),
      ],
    );
  }
}
