import 'dart:typed_data';

import 'package:doit_app/core/widget/dasar.dart';
import 'package:doit_app/features/foto/data/penyimpanan_foto.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

/// Menawarkan kamera atau galeri, lalu mengembalikan foto yang sudah
/// dikecilkan. `null` kalau dibatalkan.
Future<Uint8List?> ambilFoto(BuildContext context, JenisFoto jenis) async {
  final sumber = await bukaLembar<ImageSource>(
    context,
    Builder(
      builder: (context) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: const Icon(Icons.photo_camera_outlined),
            title: const Text('Ambil foto'),
            onTap: () => context.pop(ImageSource.camera),
          ),
          ListTile(
            leading: const Icon(Icons.photo_library_outlined),
            title: const Text('Pilih dari galeri'),
            onTap: () => context.pop(ImageSource.gallery),
          ),
          const SizedBox(height: 8),
        ],
      ),
    ),
  );
  if (sumber == null) return null;
  final berkas = await ImagePicker().pickImage(source: sumber);
  if (berkas == null) return null;
  return await kecilkanFoto(await berkas.readAsBytes(), jenis);
}
