import 'dart:math';

import 'package:doit_app/core/tema/tema.dart';
import 'package:doit_app/core/tema/warna.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

/// Semua gerak di DoIt memakai tempo dan lengkung yang sama.
///
/// Gerak mengikuti pengaturan "Hapus animasi" di HP: kalau aktif, semuanya
/// langsung tampil di posisi akhir.
abstract final class Gerak {
  static const masuk = Duration(milliseconds: 420);
  static const pindah = Duration(milliseconds: 420);
  static const sentuh = Duration(milliseconds: 160);

  /// Jeda antar elemen yang muncul bersamaan.
  static const jeda = Duration(milliseconds: 45);
  static const _jedaMaks = Duration(milliseconds: 270);

  /// Cepat di awal lalu melambat panjang.
  static const Curve lengkung = Cubic(0.16, 1, 0.3, 1);

  static bool mati(BuildContext context) =>
      MediaQuery.disableAnimationsOf(context);

  static Duration _berikut = Duration.zero;

  /// Memberi giliran, supaya elemen yang terlihat bersamaan muncul satu per
  /// satu dari atas ke bawah.
  static Duration _ambilGiliran() {
    final kini = SchedulerBinding.instance.currentSystemFrameTimeStamp;
    var tunggu = _berikut - kini;
    if (tunggu < Duration.zero || tunggu > const Duration(seconds: 1)) {
      tunggu = Duration.zero;
    }
    if (tunggu > _jedaMaks) tunggu = _jedaMaks;
    _berikut = kini + tunggu + jeda;
    return tunggu;
  }
}

/// Memulai animasi sekali, saat widget pertama kali terlihat di area gulir.
mixin _PemicuGulir<T extends StatefulWidget>
    on State<T>, SingleTickerProviderStateMixin<T> {
  late final gerak = AnimationController(vsync: this);
  ScrollPosition? _posisi;
  double _awal = 0;
  bool _mulai = false;

  Duration get durasi;

  /// 0 sampai 1, sudah dipotong jeda gilirannya.
  double get kemajuan =>
      _awal >= 1 ? 1 : ((gerak.value - _awal) / (1 - _awal)).clamp(0, 1);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_mulai) return;
    if (Gerak.mati(context)) {
      _selesaikan();
      return;
    }
    final posisi = Scrollable.maybeOf(context)?.position;
    if (posisi != _posisi) {
      _posisi?.removeListener(_periksa);
      _posisi = posisi?..addListener(_periksa);
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _periksa());
  }

  @override
  void dispose() {
    _posisi?.removeListener(_periksa);
    gerak.dispose();
    super.dispose();
  }

  void _periksa() {
    if (!mounted || _mulai) return;
    final kotak = context.findRenderObject() as RenderBox?;
    if (kotak == null || !kotak.attached || !kotak.hasSize) return;
    final tinggi = MediaQuery.sizeOf(context).height;
    final atas = kotak.localToGlobal(Offset.zero).dy;
    if (atas > tinggi * 0.94) return;
    // Muncul lagi dari atas saat menggulir balik: sudah pernah dilihat.
    // Saat digulir cepat, animasi hanya membuat isinya terasa terlambat.
    if (Scrollable.recommendDeferredLoadingForContext(context) ||
        (_posisi?.userScrollDirection == ScrollDirection.forward &&
            atas < tinggi / 2)) {
      _selesaikan();
      return;
    }
    _mulai = true;
    _posisi?.removeListener(_periksa);
    final tunggu = Gerak._ambilGiliran();
    final total = tunggu + durasi;
    _awal = tunggu.inMicroseconds / total.inMicroseconds;
    gerak
      ..duration = total
      ..forward();
  }

  void _selesaikan() {
    _mulai = true;
    _posisi?.removeListener(_periksa);
    gerak.value = 1;
  }
}

/// Elemen yang naik dan muncul saat terlihat, bergiliran dengan tetangganya.
class Masuk extends StatefulWidget {
  const new({required this.child, super.key});

  final Widget child;

  @override
  State<Masuk> createState() => _MasukState();
}

class _MasukState extends State<Masuk>
    with SingleTickerProviderStateMixin, _PemicuGulir {
  @override
  Duration get durasi => Gerak.masuk;

  // Isinya punya lapisan sendiri, jadi selama animasi hanya posisi dan
  // transparansinya yang berubah: tidak ada build, layout, atau gambar ulang.
  @override
  Widget build(BuildContext context) => _Naik(
    gerak: gerak,
    maju: () => Gerak.lengkung.transform(kemajuan),
    child: RepaintBoundary(child: widget.child),
  );
}

class _Naik extends SingleChildRenderObjectWidget {
  const new({required this.gerak, required this.maju, super.child});

  final Listenable gerak;
  final ValueGetter<double> maju;

  @override
  RenderNaik createRenderObject(BuildContext context) =>
      RenderNaik(gerak, maju);
}

class RenderNaik extends RenderProxyBox {
  new(this._gerak, this._maju);

  static const double _jarak = 22;

  // Keduanya milik State yang sama seumur hidupnya, jadi tidak perlu diganti.
  final Listenable _gerak;
  final ValueGetter<double> _maju;

  /// 0 belum terlihat, 1 sudah di tempatnya.
  double get tampak => _maju();

  bool get _bergerak => tampak > 0 && tampak < 1;

  @override
  bool get alwaysNeedsCompositing => child != null && _bergerak;

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _gerak.addListener(_berubah);
  }

  @override
  void detach() {
    _gerak.removeListener(_berubah);
    super.detach();
  }

  void _berubah() {
    markNeedsCompositingBitsUpdate();
    markNeedsPaint();
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    final anak = child;
    final t = tampak;
    if (anak == null || t == 0) {
      layer = null;
      return;
    }
    if (t == 1) {
      layer = null;
      context.paintChild(anak, offset);
      return;
    }
    layer = context.pushOpacity(
      offset + Offset(0, _jarak * (1 - t)),
      (t * 255).round(),
      (c, o) => c.paintChild(anak, o),
      oldLayer: layer as OpacityLayer?,
    );
  }
}

/// Judul yang muncul kata demi kata: tiap kata naik dari balik garisnya.
///
/// Teksnya tetap satu widget [Text], jadi pembaca layar dan pemotongan baris
/// bekerja seperti biasa.
class JudulPerKata extends StatefulWidget {
  const new(this.teks, {this.gaya, this.rata, super.key});

  final String teks;
  final TextStyle? gaya;
  final TextAlign? rata;

  @override
  State<JudulPerKata> createState() => _JudulPerKataState();
}

class _JudulPerKataState extends State<JudulPerKata>
    with SingleTickerProviderStateMixin, _PemicuGulir {
  static const int _perKata = 60;
  static const int _satuKata = 440;

  @override
  Duration get durasi =>
      Duration(milliseconds: _satuKata + _perKata * (_jumlah - 1));

  int get _jumlah => max(1, _kata.allMatches(widget.teks).length);

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: gerak,
    child: Text(widget.teks, style: widget.gaya, textAlign: widget.rata),
    builder: (context, anak) {
      final ms = kemajuan * durasi.inMilliseconds;
      return _PerKata(
        selesai: kemajuan >= 1,
        waktu: ms,
        perKata: _perKata.toDouble(),
        satuKata: _satuKata.toDouble(),
        child: anak,
      );
    },
  );
}

final _kata = RegExp(r'\S+');

class _PerKata extends SingleChildRenderObjectWidget {
  const new({
    required this.selesai,
    required this.waktu,
    required this.perKata,
    required this.satuKata,
    super.child,
  });

  final bool selesai;
  final double waktu;
  final double perKata;
  final double satuKata;

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderPerKata(this);

  @override
  void updateRenderObject(BuildContext context, _RenderPerKata objek) =>
      objek.atur(this);
}

class _RenderPerKata extends RenderProxyBox {
  new(this._data);

  _PerKata _data;

  void atur(_PerKata data) {
    final berubah = data.waktu != _data.waktu || data.selesai != _data.selesai;
    _data = data;
    if (berubah) markNeedsPaint();
  }

  RenderParagraph? _paragraf(RenderObject? n) {
    if (n == null || n is RenderParagraph) return n as RenderParagraph?;
    RenderParagraph? hasil;
    n.visitChildren((c) => hasil ??= _paragraf(c));
    return hasil;
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    final p = _paragraf(child);
    if (_data.selesai || p == null) {
      super.paint(context, offset);
      return;
    }
    final geser = offset + p.localToGlobal(Offset.zero, ancestor: this);
    final teks = p.text.toPlainText();
    for (final (i, m) in _kata.allMatches(teks).indexed) {
      final t = ((_data.waktu - i * _data.perKata) / _data.satuKata).clamp(
        0.0,
        1.0,
      );
      if (t == 0) return;
      final maju = Gerak.lengkung.transform(t);
      final kotak = p.getBoxesForSelection(
        TextSelection(baseOffset: m.start, extentOffset: m.end),
      );
      for (final k in kotak) {
        final r = k.toRect().shift(geser).inflate(1);
        context.canvas
          ..save()
          ..clipRect(r)
          ..translate(0, r.height * (1 - maju))
          // Dipotong lagi setelah digeser, supaya baris di atasnya tidak ikut
          // terlihat.
          ..clipRect(r);
        context.paintChild(child!, offset);
        context.canvas.restore();
      }
    }
  }
}

/// Kartu mengecil sedikit saat ditekan, dan membesar saat disorot mouse.
class Sentuh extends StatefulWidget {
  const new({required this.child, super.key});

  final Widget child;

  @override
  State<Sentuh> createState() => _SentuhState();
}

class _SentuhState extends State<Sentuh> {
  Offset? _tekan;
  bool _sorot = false;

  void _lepas() {
    if (_tekan != null) setState(() => _tekan = null);
  }

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _sorot = true),
      onExit: (_) => setState(() => _sorot = false),
      child: Listener(
        onPointerDown: (e) => setState(() => _tekan = e.position),
        onPointerUp: (_) => _lepas(),
        onPointerCancel: (_) => _lepas(),
        onPointerMove: (e) {
          // Ternyata menggulir, bukan menekan.
          final awal = _tekan;
          if (awal != null && (e.position - awal).distance > kTouchSlop) {
            _lepas();
          }
        },
        child: AnimatedScale(
          scale: _tekan != null ? 0.97 : (_sorot ? 1.012 : 1),
          duration: Gerak.mati(context) ? Duration.zero : Gerak.sentuh,
          curve: Curves.easeOut,
          child: widget.child,
        ),
      ),
    );
  }
}

/// Item daftar yang meluncur ke posisi barunya saat urutan berubah.
///
/// Dipakai sebagai widget teratas di `ListView.builder` dengan `ValueKey` dan
/// `addRepaintBoundaries: false`. Isi [versi] dengan sesuatu yang berubah
/// setiap kali susunan daftarnya berubah.
class PindahHalus extends StatefulWidget {
  const new({required this.versi, required this.child, super.key});

  final Object versi;
  final Widget child;

  @override
  State<PindahHalus> createState() => _PindahHalusState();
}

class _PindahHalusState extends State<PindahHalus>
    with SingleTickerProviderStateMixin {
  late final _gerak = AnimationController(
    vsync: this,
    duration: Gerak.pindah,
    value: 1,
  );

  @override
  void dispose() {
    _gerak.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _Pindah(
    versi: widget.versi,
    gerak: _gerak,
    gulir: Scrollable.of(context),
    mati: Gerak.mati(context),
    // Isinya tidak ikut digambar ulang saat daftar digulir.
    child: RepaintBoundary(child: widget.child),
  );
}

class _Pindah extends SingleChildRenderObjectWidget {
  const new({
    required this.versi,
    required this.gerak,
    required this.gulir,
    required this.mati,
    super.child,
  });

  final Object versi;
  final AnimationController gerak;
  final ScrollableState gulir;
  final bool mati;

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderPindah(this);

  @override
  void updateRenderObject(BuildContext context, _RenderPindah objek) =>
      objek.atur(this);
}

class _RenderPindah extends RenderProxyBox {
  new(this._data);

  _Pindah _data;
  Offset? _terakhir;
  Offset _selisih = Offset.zero;

  /// Hanya perubahan susunan yang dianimasikan, bukan gulir atau ukuran.
  bool _boleh = false;

  void atur(_Pindah data) {
    if (data.versi != _data.versi) {
      _boleh = !data.mati;
      markNeedsPaint();
    }
    _data = data;
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _data.gerak.addListener(markNeedsPaint);
  }

  @override
  void detach() {
    _data.gerak.removeListener(markNeedsPaint);
    super.detach();
  }

  Offset get _sisa =>
      _selisih * (1 - Gerak.lengkung.transform(_data.gerak.value));

  @override
  void paint(PaintingContext context, Offset offset) {
    final gulir = _data.gulir;
    final area = gulir.context.findRenderObject();
    var geser = _sisa;
    if (area != null) {
      final kini =
          localToGlobal(Offset.zero, ancestor: area) +
          Offset(0, gulir.position.pixels);
      final lama = _terakhir;
      if (_boleh && lama != null && (kini - lama).distance > 1) {
        // Bingkai ini tetap digambar di posisi lama, lalu mulai meluncur.
        geser = _selisih = geser + (lama - kini);
        SchedulerBinding.instance.addPostFrameCallback((_) {
          if (attached) _data.gerak.forward(from: 0);
        });
      }
      _boleh = false;
      _terakhir = kini;
    }
    super.paint(context, offset + geser);
  }
}

typedef PilihanItem<T> = ({T nilai, String label, IconData? ikon, Key? kunci});

/// Pilihan berdampingan dengan penanda yang meluncur ke pilihan aktif.
class PilihanGeser<T> extends StatelessWidget {
  const new({
    required this.pilihan,
    required this.dipilih,
    required this.saatPilih,
    super.key,
  });

  final List<PilihanItem<T>> pilihan;
  final T dipilih;
  final ValueChanged<T> saatPilih;

  @override
  Widget build(BuildContext context) {
    final w = context.warna;
    final aktif = pilihan.indexWhere((p) => p.nilai == dipilih);
    final durasi = Gerak.mati(context) ? Duration.zero : Gerak.pindah;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: w.permukaan,
        borderRadius: BorderRadius.circular(Sudut.besar),
      ),
      child: Padding(
        padding: const EdgeInsets.all(5),
        child: Stack(
          children: [
            Positioned.fill(
              child: AnimatedAlign(
                duration: durasi,
                curve: Gerak.lengkung,
                alignment: Alignment(
                  pilihan.length == 1
                      ? 0
                      : -1 + 2 * aktif / (pilihan.length - 1),
                  0,
                ),
                child: FractionallySizedBox(
                  widthFactor: 1 / pilihan.length,
                  heightFactor: 1,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: w.tinta,
                      borderRadius: BorderRadius.circular(Sudut.besar - 5),
                    ),
                  ),
                ),
              ),
            ),
            Row(
              children: [
                for (final (i, p) in pilihan.indexed)
                  Expanded(child: _butir(context, p, i == aktif, durasi)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _butir(
    BuildContext context,
    PilihanItem<T> p,
    // Argumen posisional menjaga pemanggilan di dalam daftar tetap ringkas.
    bool aktif,
    Duration durasi,
  ) {
    final w = context.warna;
    return Semantics(
      button: true,
      selected: aktif,
      child: InkWell(
        key: p.kunci,
        borderRadius: BorderRadius.circular(Sudut.besar - 5),
        onTap: () => saatPilih(p.nilai),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 46),
          child: TweenAnimationBuilder<Color?>(
            tween: ColorTween(end: aktif ? w.latar : w.redup),
            duration: durasi,
            curve: Gerak.lengkung,
            builder: (context, warna, _) => Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (p.ikon != null) ...[
                  Icon(p.ikon, size: 20, color: warna),
                  const SizedBox(width: 8),
                ],
                Flexible(
                  child: Text(
                    p.label,
                    overflow: TextOverflow.ellipsis,
                    style: context.teks.titleSmall?.copyWith(color: warna),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Gulir yang meluncur panjang dan memantul lembut di ujung, di semua layar.
class GulirHalus extends MaterialScrollBehavior {
  const new();

  @override
  Set<PointerDeviceKind> get dragDevices => PointerDeviceKind.values.toSet();

  @override
  ScrollPhysics getScrollPhysics(BuildContext context) => Gerak.mati(context)
      ? super.getScrollPhysics(context)
      : const BouncingScrollPhysics();

  @override
  Widget buildOverscrollIndicator(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) => child;
}
