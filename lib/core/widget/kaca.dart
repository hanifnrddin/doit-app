import 'package:doit_app/core/tema/tema.dart';
import 'package:doit_app/core/tema/warna.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Permukaan kaca di atas [LatarDoIt].
///
/// Sengaja tanpa `BackdropFilter`: latarnya gradasi halus, dan gradasi halus
/// yang diburamkan hasilnya sama saja. Warna tembus pandang memberi tampilan
/// yang sama tanpa biaya blur di setiap bingkai.
class Kaca extends StatelessWidget {
  const new({
    required this.child,
    this.sudut = Sudut.sedang,
    this.padding = EdgeInsets.zero,
    this.saatDitekan,
    this.labelSemantik,
    this.padat = false,
    super.key,
  });

  final Widget child;
  final double sudut;
  final EdgeInsetsGeometry padding;
  final VoidCallback? saatDitekan;
  final String? labelSemantik;

  /// Untuk latar yang ramai, misalnya peta.
  final bool padat;

  @override
  Widget build(BuildContext context) {
    final w = context.warna;
    final radius = BorderRadius.circular(sudut);
    return Semantics(
      button: saatDitekan != null,
      label: labelSemantik,
      child: Material(
        color: padat ? w.permukaan : w.kaca,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(color: padat ? w.garis : w.garisKaca),
        ),
        child: InkWell(
          onTap: saatDitekan,
          borderRadius: radius,
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}

/// Tombol ikon bulat dari kaca, ukuran sentuh 48.
class TombolKaca extends StatelessWidget {
  const new({
    required this.ikon,
    required this.label,
    required this.saatDitekan,
    this.adaTitik = false,
    this.padat = false,
    super.key,
  });

  final IconData ikon;
  final String label;
  final VoidCallback saatDitekan;

  /// Menampilkan titik oranye untuk hal yang belum dibaca.
  final bool adaTitik;
  final bool padat;

  @override
  Widget build(BuildContext context) => Tooltip(
    message: label,
    child: Kaca(
      sudut: 24,
      padat: padat,
      saatDitekan: saatDitekan,
      labelSemantik: label,
      child: SizedBox.square(
        dimension: 46,
        child: Badge(
          isLabelVisible: adaTitik,
          backgroundColor: WarnaDoIt.oranye,
          smallSize: 9,
          alignment: const Alignment(0.45, -0.5),
          child: Center(
            child: Icon(ikon, size: 22, color: context.warna.tinta),
          ),
        ),
      ),
    ),
  );
}

/// Latar polos dengan gradasi yang hanya ada di bagian atas, sama kuat dari
/// kiri ke kanan.
class LatarDoIt extends StatelessWidget {
  const new({required this.child, super.key});

  final Widget child;

  /// Bagian tinggi layar yang terkena gradasi.
  static const double bagian = 0.34;

  // Turun perlahan di kedua ujung supaya tidak terlihat garis batasnya.
  static const _titik = [0.0, 0.2, 0.4, 0.6, 0.8, 1.0];
  static const _kuat = [1.0, 0.9, 0.65, 0.35, 0.1, 0.0];

  @override
  Widget build(BuildContext context) {
    final w = context.warna;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: gayaSistem(Theme.of(context).brightness),
      child: ColoredBox(
        color: w.latar,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Align(
              alignment: Alignment.topCenter,
              child: FractionallySizedBox(
                heightFactor: bagian,
                widthFactor: 1,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      stops: _titik,
                      colors: [
                        for (final k in _kuat)
                          Color.lerp(w.latar, w.cahaya, k)!,
                      ],
                    ),
                  ),
                ),
              ),
            ),
            child,
          ],
        ),
      ),
    );
  }
}
