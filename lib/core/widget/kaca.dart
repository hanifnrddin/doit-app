import 'dart:ui';

import 'package:doit_app/core/tema/tampilan.dart';
import 'package:doit_app/core/tema/tema.dart';
import 'package:doit_app/core/tema/warna.dart';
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

/// Latar bergradasi persik yang membuat efek kaca terlihat.
class LatarDoIt extends StatelessWidget {
  const new({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final w = context.warna;
    return BackdropGroup(
      child: Stack(
        fit: StackFit.expand,
        children: [
          Positioned.fill(
            child: RepaintBoundary(
              child: CustomPaint(painter: _Cahaya(w.latar, w.cahaya)),
            ),
          ),
          child,
        ],
      ),
    );
  }
}

class _Cahaya extends CustomPainter {
  const new(this.latar, this.warna);

  final Color latar;
  final List<Color> warna;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = latar);
    final titik = [
      (Offset(size.width * 0.28, 0), size.width * 0.75),
      (Offset(size.width * 1.02, size.height * 0.42), size.width * 0.62),
      (Offset(0, size.height * 0.86), size.width * 0.6),
    ];
    for (final (i, (pusat, r)) in titik.indexed) {
      final rect = Rect.fromCircle(center: pusat, radius: r);
      canvas.drawRect(
        rect,
        Paint()
          ..shader = RadialGradient(
            colors: [
              warna[i],
              warna[i].withValues(alpha: 0.55),
              warna[i].withValues(alpha: 0),
            ],
            stops: const [0, 0.45, 1],
          ).createShader(rect),
      );
    }
  }

  @override
  bool shouldRepaint(_Cahaya lama) =>
      lama.latar != latar || lama.warna != warna;
}
