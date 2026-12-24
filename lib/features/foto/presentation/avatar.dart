import 'package:doit_app/core/tema/warna.dart';
import 'package:doit_app/features/foto/data/penyimpanan_foto.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Foto profil, atau huruf pertama nama kalau belum ada foto.
class AvatarDoIt extends ConsumerWidget {
  const new({required this.nama, this.fotoId, this.ukuran = 48, super.key});

  final String nama;
  final String? fotoId;
  final double ukuran;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final w = context.warna;
    final id = fotoId;
    final isi = id == null ? null : ref.watch(fotoProvider(id)).value;
    return ExcludeSemantics(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(ukuran * 0.32),
        child: SizedBox.square(
          dimension: ukuran,
          child: isi != null
              ? Image.memory(isi, fit: BoxFit.cover, gaplessPlayback: true)
              : ColoredBox(
                  color: w.aksenLembut,
                  child: Center(
                    child: Text(
                      nama.isEmpty ? '?' : nama.characters.first.toUpperCase(),
                      textScaler: TextScaler.noScaling,
                      style: context.teks.titleLarge?.copyWith(
                        color: w.aksen,
                        fontSize: ukuran * 0.4,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ),
        ),
      ),
    );
  }
}
