import 'package:flutter/services.dart';

/// Satoshi tidak disimpan di repo karena lisensinya. Jalankan
/// `tool/unduh_font.sh` untuk mengambilnya dari Fontshare; tanpa itu app
/// memakai Poppins.
abstract final class FontDoIt {
  static const cadangan = 'Poppins';
  static const _satoshi = 'Satoshi';
  static const _folder = 'assets/fonts/satoshi/';

  static String keluarga = cadangan;

  static Future<void> siapkan() async {
    final manifes = await AssetManifest.loadFromAssetBundle(rootBundle);
    final berkas = manifes
        .listAssets()
        .where((a) => a.startsWith(_folder) && a.endsWith('.ttf'))
        .toList();
    if (berkas.length < 4) return;
    final pemuat = FontLoader(_satoshi);
    for (final b in berkas) {
      pemuat.addFont(rootBundle.load(b));
    }
    await pemuat.load();
    keluarga = _satoshi;
  }
}
