import 'package:doit_app/core/tema/font.dart';
import 'package:doit_app/core/tema/warna.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Ukuran sudut yang dipakai di seluruh app.
abstract final class Sudut {
  static const double kecil = 14;
  static const double sedang = 22;
  static const double besar = 28;
}

/// Jarak tepi layar.
const double tepi = 20;

/// Ikon status bar dan navigasi sistem yang terbaca di atas latar app.
SystemUiOverlayStyle gayaSistem(Brightness kecerahan) {
  final ikon = kecerahan == Brightness.light
      ? Brightness.dark
      : Brightness.light;
  return SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: ikon,
    // iOS memakai kebalikannya: kecerahan latar, bukan ikonnya.
    statusBarBrightness: kecerahan,
    systemNavigationBarColor: Colors.transparent,
    systemNavigationBarIconBrightness: ikon,
    systemNavigationBarContrastEnforced: false,
  );
}

ThemeData temaDoIt(Brightness kecerahan) {
  final terang = kecerahan == Brightness.light;
  final w = terang ? WarnaDoIt.terang : WarnaDoIt.gelap;
  final skema =
      ColorScheme.fromSeed(
        seedColor: WarnaDoIt.oranye,
        brightness: kecerahan,
      ).copyWith(
        primary: w.tinta,
        onPrimary: terang ? Colors.white : WarnaDoIt.hitam,
        secondary: w.aksen,
        onSecondary: terang ? Colors.white : WarnaDoIt.hitam,
        surface: w.latar,
        onSurface: w.tinta,
        onSurfaceVariant: w.redup,
        surfaceContainerLowest: w.permukaan,
        surfaceContainerLow: w.permukaan,
        surfaceContainer: w.permukaan,
        surfaceContainerHigh: w.permukaan,
        surfaceContainerHighest: w.permukaan,
        surfaceTint: Colors.transparent,
        outline: w.redup,
        outlineVariant: w.garis,
        error: w.bahaya,
        primaryContainer: w.aksenLembut,
        onPrimaryContainer: w.aksen,
        secondaryContainer: w.aksenLembut,
        onSecondaryContainer: w.aksen,
      );

  TextStyle gaya(double ukuran, FontWeight tebal, {double tinggi = 1.4}) =>
      TextStyle(
        fontSize: ukuran,
        fontWeight: tebal,
        height: tinggi,
        letterSpacing: 0,
        color: w.tinta,
      );
  final teks = TextTheme(
    displaySmall: gaya(36, FontWeight.w700, tinggi: 1.15),
    headlineMedium: gaya(26, FontWeight.w700, tinggi: 1.2),
    headlineSmall: gaya(22, FontWeight.w700, tinggi: 1.25),
    titleLarge: gaya(19, FontWeight.w700, tinggi: 1.3),
    titleMedium: gaya(16, FontWeight.w700, tinggi: 1.35),
    titleSmall: gaya(14, FontWeight.w700),
    bodyLarge: gaya(16, FontWeight.w400, tinggi: 1.5),
    bodyMedium: gaya(15, FontWeight.w400, tinggi: 1.45),
    bodySmall: gaya(13, FontWeight.w400).copyWith(color: w.redup),
    labelLarge: gaya(15, FontWeight.w700),
    labelMedium: gaya(13, FontWeight.w700),
    labelSmall: gaya(12, FontWeight.w500),
  );
  const pil = StadiumBorder();
  const tinggiTombol = Size(64, 52);
  const isiTombol = EdgeInsets.symmetric(horizontal: 22);
  OutlineInputBorder garis(Color c, [double tebal = 1]) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(18),
    borderSide: BorderSide(color: c, width: tebal),
  );

  return ThemeData(
    colorScheme: skema,
    fontFamily: FontDoIt.keluarga,
    fontFamilyFallback: const [FontDoIt.cadangan],
    textTheme: teks,
    scaffoldBackgroundColor: w.latar,
    extensions: [w],
    splashFactory: InkSparkle.splashFactory,
    appBarTheme: AppBarTheme(
      backgroundColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: true,
      foregroundColor: w.tinta,
      systemOverlayStyle: gayaSistem(kecerahan),
      titleTextStyle: teks.titleMedium?.copyWith(fontFamily: FontDoIt.keluarga),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: tinggiTombol,
        padding: isiTombol,
        shape: pil,
        textStyle: teks.labelLarge?.copyWith(fontFamily: FontDoIt.keluarga),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: tinggiTombol,
        padding: isiTombol,
        shape: pil,
        foregroundColor: w.tinta,
        side: BorderSide(color: w.garis, width: 1.5),
        textStyle: teks.labelLarge?.copyWith(fontFamily: FontDoIt.keluarga),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: w.aksen,
        minimumSize: const Size(48, 44),
        textStyle: teks.labelMedium?.copyWith(fontFamily: FontDoIt.keluarga),
      ),
    ),
    inputDecorationTheme: InputDecorationThemeData(
      filled: true,
      fillColor: w.permukaan,
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      hintStyle: teks.bodyMedium?.copyWith(color: w.redup),
      labelStyle: teks.bodyMedium?.copyWith(color: w.redup),
      helperStyle: teks.bodySmall,
      helperMaxLines: 3,
      errorMaxLines: 3,
      border: garis(w.garis),
      enabledBorder: garis(w.garis),
      focusedBorder: garis(w.tinta, 1.6),
      errorBorder: garis(w.bahaya),
      focusedErrorBorder: garis(w.bahaya, 1.6),
    ),
    chipTheme: ChipThemeData(
      // Warna eksplisit per keadaan, supaya sorotan sentuh tidak menumpuk
      // warna abu-abu di chip yang tidak dipilih.
      color: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? w.tinta : w.permukaan,
      ),
      side: BorderSide(color: w.garis),
      shape: pil,
      showCheckmark: false,
      labelStyle: teks.labelMedium?.copyWith(
        fontFamily: FontDoIt.keluarga,
        color: WidgetStateColor.resolveWith(
          (s) => s.contains(WidgetState.selected) ? skema.onPrimary : w.tinta,
        ),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: w.latar,
      showDragHandle: true,
      dragHandleColor: w.garis,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(Sudut.besar)),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: w.permukaan,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Sudut.besar),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: w.tinta,
      contentTextStyle: teks.bodyMedium?.copyWith(
        color: skema.onPrimary,
        fontFamily: FontDoIt.keluarga,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Sudut.kecil),
      ),
    ),
    dividerTheme: DividerThemeData(color: w.garis, space: 1, thickness: 1),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? Colors.white : w.redup,
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (s) =>
            s.contains(WidgetState.selected) ? WarnaDoIt.oranye : w.permukaan,
      ),
    ),
  );
}
