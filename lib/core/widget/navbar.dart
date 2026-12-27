import 'dart:ui';

import 'package:doit_app/core/tema/tampilan.dart';
import 'package:doit_app/core/tema/warna.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

typedef TujuanNav = ({
  String label,
  IconData ikon,
  IconData ikonAktif,
  bool titik,
});

/// Navbar bawah bergaya Center FAB: lekukan di tengah mengikuti tombol bulat,
/// dan isi layar makin kabur saat mendekatinya.
class NavbarDoIt extends ConsumerWidget {
  const new({
    required this.tujuan,
    required this.aktif,
    required this.saatPilih,
    required this.tombolTengah,
    super.key,
  }) : assert(tujuan.length == 4, 'Dua tujuan di tiap sisi tombol tengah');

  static const double tinggi = 74;
  static const double _tonjolan = 30;

  /// Ruang kosong yang dibutuhkan isi layar di atas navbar.
  static double ruang(BuildContext context) =>
      tinggi + _tonjolan + 24 + MediaQuery.viewPaddingOf(context).bottom;

  final List<TujuanNav> tujuan;
  final int aktif;
  final ValueChanged<int> saatPilih;
  final Widget tombolTengah;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final w = context.warna;
    final blur = ref.watch(
      tampilanProvider.select((t) => t.efek == EfekVisual.penuh),
    );
    final aman = MediaQuery.viewPaddingOf(context).bottom;
    final tinggiBar = tinggi + aman;
    Widget dasar = ColoredBox(
      // Tanpa blur, isi di belakangnya harus nyaris tidak tembus.
      color: blur ? w.navbar : w.navbar.withValues(alpha: 0.97),
      child: const SizedBox.expand(),
    );
    if (blur) {
      dasar = BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: dasar,
      );
    }

    Widget butir(int i) => Expanded(
      child: _ButirNav(
        tujuan: tujuan[i],
        aktif: i == aktif,
        saatDitekan: () => saatPilih(i),
      ),
    );

    return SizedBox(
      height: tinggiBar + _tonjolan + 34,
      child: Stack(
        children: [
          Positioned.fill(
            child: IgnorePointer(child: PudarNavbar(blur: blur)),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: tinggiBar,
            child: ClipPath(clipper: const _BentukNavbar(), child: dasar),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: tinggiBar,
            child: IgnorePointer(
              child: CustomPaint(painter: _GarisNavbar(w.garisNavbar)),
            ),
          ),
          Positioned(
            left: 8,
            right: 8,
            bottom: aman,
            height: tinggi,
            child: Row(
              children: [
                butir(0),
                butir(1),
                const SizedBox(width: 92),
                butir(2),
                butir(3),
              ],
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: tinggiBar - 31,
            child: Center(child: tombolTengah),
          ),
        ],
      ),
    );
  }
}

class _ButirNav extends StatelessWidget {
  const new({
    required this.tujuan,
    required this.aktif,
    required this.saatDitekan,
  });

  final TujuanNav tujuan;
  final bool aktif;
  final VoidCallback saatDitekan;

  @override
  Widget build(BuildContext context) {
    final w = context.warna;
    final warna = aktif ? w.tinta : w.redup;
    return Semantics(
      selected: aktif,
      button: true,
      child: InkResponse(
        onTap: saatDitekan,
        radius: 40,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Badge(
              isLabelVisible: tujuan.titik,
              backgroundColor: WarnaDoIt.oranye,
              smallSize: 8,
              child: Icon(
                aktif ? tujuan.ikonAktif : tujuan.ikon,
                size: 24,
                color: warna,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              tujuan.label,
              maxLines: 1,
              textScaler: MediaQuery.textScalerOf(context)
                  .clamp(maxScaleFactor: 1.2),
              style: context.teks.labelSmall?.copyWith(
                color: warna,
                fontWeight: aktif ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Tombol bulat di lekukan navbar.
class TombolTengah extends StatelessWidget {
  const new({
    required this.ikon,
    required this.label,
    required this.saatDitekan,
    this.redup = false,
    super.key,
  });

  final IconData ikon;
  final String label;
  final VoidCallback? saatDitekan;

  /// Tampilan nonaktif untuk Penyedia yang sedang tidak menerima pesanan.
  final bool redup;

  @override
  Widget build(BuildContext context) {
    final w = context.warna;
    return Tooltip(
      message: label,
      child: Semantics(
        button: true,
        label: label,
        child: DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: redup
                    ? const Color(0x33000000)
                    : WarnaDoIt.oranye.withValues(alpha: 0.35),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Material(
            color: redup ? w.redup : WarnaDoIt.oranye,
            shape: const CircleBorder(),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: saatDitekan,
              child: SizedBox.square(
                dimension: 62,
                child: Icon(
                  ikon,
                  size: 30,
                  color: redup ? w.latar : Colors.white,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Isi layar memudar ke warna latar saat mendekati navbar. Dengan [blur],
/// ditambah blur yang makin kuat ke bawah; enam lapis, jadi hanya untuk
/// [EfekVisual.penuh].
class PudarNavbar extends StatelessWidget {
  const new({required this.blur, super.key});

  final bool blur;

  static const _kekuatan = <double>[0.6, 1.4, 2.6, 4.4, 7, 10];

  @override
  Widget build(BuildContext context) {
    final latar = context.warna.latar;
    return Stack(
      fit: StackFit.expand,
      children: [
        if (blur)
          Column(
            children: [
              for (final s in _kekuatan)
                Expanded(
                  child: ClipRect(
                    child: BackdropFilter(
                      filter: ImageFilter.blur(
                        sigmaX: s,
                        sigmaY: s,
                        tileMode: TileMode.clamp,
                      ),
                      child: const SizedBox.expand(),
                    ),
                  ),
                ),
            ],
          ),
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              stops: const [0, 0.35, 0.75],
              colors: [
                latar.withValues(alpha: 0),
                latar.withValues(alpha: 0.6),
                latar.withValues(alpha: 0.92),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

Path _jalurNavbar(Size s) {
  final c = s.width / 2;
  const r = 28.0;
  return Path()
    ..moveTo(0, r)
    ..quadraticBezierTo(0, 0, r, 0)
    ..lineTo(c - 74, 0)
    ..cubicTo(c - 53, 0, c - 50, 9, c - 45, 21)
    ..cubicTo(c - 37, 41, c - 20, 50, c, 50)
    ..cubicTo(c + 20, 50, c + 37, 41, c + 45, 21)
    ..cubicTo(c + 50, 9, c + 53, 0, c + 74, 0)
    ..lineTo(s.width - r, 0)
    ..quadraticBezierTo(s.width, 0, s.width, r)
    ..lineTo(s.width, s.height)
    ..lineTo(0, s.height)
    ..close();
}

class _BentukNavbar extends CustomClipper<Path> {
  const new();

  @override
  Path getClip(Size size) => _jalurNavbar(size);

  @override
  bool shouldReclip(_BentukNavbar lama) => false;
}

class _GarisNavbar extends CustomPainter {
  const new(this.warna);

  final Color warna;

  @override
  void paint(Canvas canvas, Size size) => canvas.drawPath(
    _jalurNavbar(size),
    Paint()
      ..color = warna
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2,
  );

  @override
  bool shouldRepaint(_GarisNavbar lama) => lama.warna != warna;
}
