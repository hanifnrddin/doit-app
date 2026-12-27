import 'package:doit_app/core/tema/tema.dart';
import 'package:doit_app/core/widget/dasar.dart';
import 'package:doit_app/core/widget/kaca.dart';
import 'package:doit_app/features/admin/data/admin_repository.dart';
import 'package:doit_app/features/akun/data/akun_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Satu-satunya layar yang bisa dibuka akun yang diblokir.
class DiblokirLayar extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final alasan = ref.watch(blokirSayaProvider).value?.alasan ?? '';
    return LatarDoIt(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(tepi),
            child: Column(
              children: [
                Expanded(
                  child: KeadaanKosong(
                    ikon: Icons.lock_outline_rounded,
                    judul: 'Akunmu diblokir',
                    isi:
                        'Alasannya: $alasan. Hubungi Admin DoIt kalau '
                        'menurutmu ini keliru.',
                  ),
                ),
                OutlinedButton(
                  onPressed: () => ref.read(layananMasukProvider).keluar(),
                  child: const Text('Keluar'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
