import 'package:material_ui/material_ui.dart';

/// Token warna DoIt di luar [ColorScheme] Material.
///
/// Oranye dipakai hemat: kartu pesanan berjalan, tombol tengah, dan logo.
/// Teks putih di atas oranye hanya untuk ukuran besar (kontras 3,5 : 1).
@immutable
class WarnaDoIt extends ThemeExtension<WarnaDoIt> {
  const new({
    required this.latar,
    required this.permukaan,
    required this.tinta,
    required this.redup,
    required this.garis,
    required this.aksen,
    required this.aksenLembut,
    required this.kaca,
    required this.garisKaca,
    required this.navbar,
    required this.garisNavbar,
    required this.cahaya,
    required this.berhasil,
    required this.berhasilLembut,
    required this.bahaya,
    required this.bahayaLembut,
  });

  static const oranye = Color(0xFFEA6A0A);
  static const hitam = Color(0xFF17181A);
  static const gradasiUtama = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFDD5E08), Color(0xFFF0822A)],
  );

  static const terang = WarnaDoIt(
    latar: Color(0xFFF8F5F3),
    permukaan: Color(0xFFFFFFFF),
    tinta: hitam,
    redup: Color(0xFF66625F),
    garis: Color(0xFFEAE4E0),
    aksen: Color(0xFFA84704),
    aksenLembut: Color(0xFFFCE9DC),
    kaca: Color(0xB3FFFFFF),
    garisKaca: Color(0xFFFFFFFF),
    navbar: Color(0xC7FFFFFF),
    garisNavbar: Color(0xFFFFFFFF),
    cahaya: [Color(0xFFFBD9BF), Color(0xFFFCE3D0), Color(0xFFF9DCC6)],
    berhasil: Color(0xFF1B6B3A),
    berhasilLembut: Color(0xFFDDF1E4),
    bahaya: Color(0xFFB3261E),
    bahayaLembut: Color(0xFFFBE3E1),
  );

  static const gelap = WarnaDoIt(
    latar: Color(0xFF111112),
    permukaan: Color(0xFF1D1D1F),
    tinta: Color(0xFFF6F3F1),
    redup: Color(0xFFABA7A4),
    garis: Color(0xFF2E2D2E),
    aksen: Color(0xFFFF9A4D),
    aksenLembut: Color(0xFF3A2414),
    kaca: Color(0x17FFFFFF),
    garisKaca: Color(0x24FFFFFF),
    navbar: Color(0xCC232326),
    garisNavbar: Color(0x24FFFFFF),
    cahaya: [Color(0xFF5A2B0C), Color(0xFF33200F), Color(0xFF3A1F0D)],
    berhasil: Color(0xFF7FD79C),
    berhasilLembut: Color(0xFF1C3325),
    bahaya: Color(0xFFFFB4AB),
    bahayaLembut: Color(0xFF442321),
  );

  final Color latar;
  final Color permukaan;
  final Color tinta;

  /// Teks sekunder.
  final Color redup;
  final Color garis;

  /// Oranye yang cukup gelap (atau terang) untuk dibaca sebagai teks.
  final Color aksen;
  final Color aksenLembut;
  final Color kaca;
  final Color garisKaca;
  final Color navbar;
  final Color garisNavbar;

  /// Tiga sumber cahaya di latar.
  final List<Color> cahaya;
  final Color berhasil;
  final Color berhasilLembut;
  final Color bahaya;
  final Color bahayaLembut;

  @override
  WarnaDoIt copyWith() => this;

  @override
  WarnaDoIt lerp(WarnaDoIt? other, double t) =>
      other == null || t < 0.5 ? this : other;
}

extension AksesTema on BuildContext {
  WarnaDoIt get warna => Theme.of(this).extension<WarnaDoIt>()!;
  TextTheme get teks => Theme.of(this).textTheme;
}
