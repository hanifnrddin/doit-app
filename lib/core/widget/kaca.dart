import 'dart:ui';

import 'package:doit_app/core/tema/tampilan.dart';
import 'package:doit_app/core/tema/tema.dart';
import 'package:doit_app/core/tema/warna.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Permukaan kaca buram. Semua [Kaca] di bawah satu [LatarDoIt] berbagi satu
/// lapisan blur supaya tetap ringan.
class Kaca extends ConsumerWidget {
  const new({
    required this.child,
    this.sudut = Sudut.sedang,
    this.padding = EdgeInsets.zero,
    this.saatDitekan,
    this.labelSemantik,
    super.key,
  });

  final Widget child;
  final double sudut;
  final EdgeInsetsGeometry padding;
  final VoidCallback? saatDitekan;
  final String? labelSemantik;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final w = context.warna;
    final solid = ref.watch(tampilanProvider.select((t) => t.solid));
    final radius = BorderRadius.circular(sudut);
    Widget isi = Material(
      type: MaterialType.transparency,
      child: InkWell(
        onTap: saatDitekan,
        borderRadius: radius,
        child: Padding(padding: padding, child: child),
      ),
    );
    isi = DecoratedBox(
      decoration: BoxDecoration(
        color: solid ? w.permukaan : w.kaca,
        borderRadius: radius,
        border: Border.all(color: solid ? w.garis : w.garisKaca),
      ),
      child: isi,
    );
    if (!solid) {
      isi = ClipRRect(
        borderRadius: radius,
        child: BackdropFilter.grouped(
          filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
          child: isi,
        ),
      );
    }
    return Semantics(
      button: saatDitekan != null,
      label: labelSemantik,
      child: isi,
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
    super.key,
  });

  final IconData ikon;
  final String label;
  final VoidCallback saatDitekan;

  /// Menampilkan titik oranye untuk hal yang belum dibaca.
  final bool adaTitik;

  @override
  Widget build(BuildContext context) => Tooltip(
    message: label,
    child: Kaca(
      sudut: 24,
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
      child: BackdropGroup(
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
      ),
    );
  }
}
