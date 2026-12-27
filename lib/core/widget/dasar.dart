import 'dart:math';

import 'package:doit_app/core/tema/tema.dart';
import 'package:doit_app/core/tema/warna.dart';
import 'package:doit_app/core/util/galat.dart';
import 'package:doit_app/core/widget/gerak.dart';
import 'package:doit_app/core/widget/kaca.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Kartu putih polos tanpa garis, wadah utama isi layar.
class KartuDoIt extends StatelessWidget {
  const new({
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.saatDitekan,
    this.warna,
    this.potong = false,
    super.key,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? saatDitekan;
  final Color? warna;

  /// Memotong isi di sudut kartu. Hanya untuk isi yang menyentuh tepi, seperti
  /// deretan `ListTile`, karena pemotongan menambah kerja di setiap bingkai.
  final bool potong;

  @override
  Widget build(BuildContext context) {
    final kartu = Material(
      color: warna ?? context.warna.permukaan,
      borderRadius: BorderRadius.circular(Sudut.sedang),
      clipBehavior: potong ? Clip.antiAlias : Clip.none,
      child: InkWell(
        onTap: saatDitekan,
        borderRadius: BorderRadius.circular(Sudut.sedang),
        child: Padding(padding: padding, child: child),
      ),
    );
    return Masuk(child: saatDitekan == null ? kartu : Sentuh(child: kartu));
  }
}

class JudulBagian extends StatelessWidget {
  const new(this.judul, {this.aksi, this.saatAksi, super.key});

  final String judul;
  final String? aksi;
  final VoidCallback? saatAksi;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 24, bottom: 8),
    child: Row(
      children: [
        Expanded(
          child: Semantics(
            header: true,
            child: JudulPerKata(judul, gaya: context.teks.titleLarge),
          ),
        ),
        if (aksi != null)
          Masuk(
            child: TextButton(
              onPressed: saatAksi,
              style: TextButton.styleFrom(
                padding: const EdgeInsets.only(left: 12),
              ),
              child: Text(aksi!),
            ),
          ),
      ],
    ),
  );
}

/// Layar dengan judul dan tombol kembali, di atas [LatarDoIt].
class LayarDoIt extends StatelessWidget {
  const new({
    required this.judul,
    required this.child,
    this.aksi = const [],
    this.bawah,
    super.key,
  });

  final String judul;
  final Widget child;
  final List<Widget> aksi;

  /// Tombol yang menempel di bawah layar.
  final Widget? bawah;

  @override
  Widget build(BuildContext context) => LatarDoIt(
    child: Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        toolbarHeight: 68,
        leadingWidth: 72,
        leading: Center(
          child: TombolKaca(
            ikon: Icons.arrow_back_rounded,
            label: 'Kembali',
            saatDitekan: () =>
                context.canPop() ? context.pop() : context.go('/'),
          ),
        ),
        title: Text(judul),
        actions: [
          ...aksi,
          const SizedBox(width: tepi),
        ],
      ),
      body: SafeArea(
        top: false,
        bottom: bawah == null,
        child: bawah == null ? child : _PudarBawah(child: child),
      ),
      bottomNavigationBar: bawah == null
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(tepi, 10, tepi, 14),
                child: bawah,
              ),
            ),
    ),
  );
}

/// Memudarkan isi yang bergulir tepat sebelum tombol bawah. Digambar sebagai
/// gradasi di atas isi, bukan `ShaderMask` yang menyalin seluruh layar.
class _PudarBawah extends StatelessWidget {
  const new({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final latar = context.warna.latar;
    return Stack(
      fit: StackFit.expand,
      children: [
        child,
        Align(
          alignment: Alignment.bottomCenter,
          child: IgnorePointer(
            child: SizedBox(
              height: 28,
              width: double.infinity,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [latar.withValues(alpha: 0), latar],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Tombol utama selebar layar yang menampilkan proses.
class TombolUtama extends StatelessWidget {
  const new({
    required this.label,
    required this.saatDitekan,
    this.sibuk = false,
    this.ikon,
    super.key,
  });

  final String label;
  final VoidCallback? saatDitekan;
  final bool sibuk;
  final IconData? ikon;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    child: FilledButton(
      onPressed: sibuk ? null : saatDitekan,
      child: sibuk
          ? Semantics(
              label: 'Memproses',
              child: const SizedBox.square(
                dimension: 22,
                child: CircularProgressIndicator(strokeWidth: 2.4),
              ),
            )
          : Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (ikon != null) ...[
                  Icon(ikon, size: 20),
                  const SizedBox(width: 8),
                ],
                Flexible(child: Text(label, textAlign: TextAlign.center)),
              ],
            ),
    ),
  );
}

/// Menjalankan aksi, mencegah ketukan ganda, dan menampilkan kesalahannya.
mixin AksiLayar<T extends ConsumerStatefulWidget> on ConsumerState<T> {
  bool sibuk = false;

  Future<bool> jalankan(
    Future<void> Function() aksi, {
    String? berhasil,
  }) async {
    if (sibuk) return false;
    setState(() => sibuk = true);
    try {
      await aksi();
      if (mounted && berhasil != null) tampilkanPesan(context, berhasil);
      return true;
    } on Object catch (e, jejak) {
      if (e is! GalatDoIt) debugPrint('$e\n$jejak');
      if (mounted) tampilkanPesan(context, pesanGalat(e));
      return false;
    } finally {
      if (mounted) setState(() => sibuk = false);
    }
  }
}

/// Panel bawah yang bisa digulir, jadi isinya tetap terjangkau di layar
/// pendek dan saat papan ketik terbuka.
Future<T?> bukaLembar<T>(BuildContext context, Widget isi) =>
    showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) => SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            tepi,
            0,
            tepi,
            16 + MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: isi,
        ),
      ),
    );

void tampilkanPesan(BuildContext context, String pesan) =>
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(pesan)));

/// Pesan untuk layar tanpa isi, selalu di tengah ruang yang tersedia.
class KeadaanKosong extends StatelessWidget {
  const new({
    required this.ikon,
    required this.judul,
    required this.isi,
    this.aksi,
    this.saatAksi,
    this.ruangBawah = 0,
    super.key,
  });

  final IconData ikon;
  final String judul;
  final String isi;
  final String? aksi;
  final VoidCallback? saatAksi;

  /// Bagian bawah yang tertutup navbar, supaya tetap di tengah area terlihat.
  final double ruangBawah;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, batas) {
      final isi = Center(heightFactor: 1, child: _isi(context));
      // Di dalam daftar tingginya bebas, jadi cukup di tengah mendatar.
      if (!batas.hasBoundedHeight) return isi;
      return SingleChildScrollView(
        padding: EdgeInsets.only(bottom: ruangBawah),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minWidth: batas.maxWidth,
            minHeight: max(0, batas.maxHeight - ruangBawah),
          ),
          child: Center(child: isi),
        ),
      );
    },
  );

  Widget _isi(BuildContext context) {
    final w = context.warna;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 40),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Masuk(
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: w.aksenLembut,
                shape: BoxShape.circle,
              ),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Icon(ikon, size: 32, color: w.aksen),
              ),
            ),
          ),
          const SizedBox(height: 18),
          JudulPerKata(
            judul,
            gaya: context.teks.titleMedium,
            rata: TextAlign.center,
          ),
          const SizedBox(height: 6),
          Masuk(
            child: Text(
              isi,
              textAlign: TextAlign.center,
              style: context.teks.bodyMedium?.copyWith(color: w.redup),
            ),
          ),
          if (aksi != null) ...[
            const SizedBox(height: 18),
            Masuk(
              child: FilledButton(onPressed: saatAksi, child: Text(aksi!)),
            ),
          ],
        ],
      ),
    );
  }
}

/// Menampilkan nilai asinkron dengan keadaan memuat dan gagal yang seragam.
class TampilkanAsync<T> extends StatelessWidget {
  const new({
    required this.nilai,
    required this.data,
    this.cobaLagi,
    super.key,
  });

  final AsyncValue<T> nilai;
  final Widget Function(T data) data;
  final VoidCallback? cobaLagi;

  @override
  Widget build(BuildContext context) => switch (nilai) {
    AsyncValue(:final value, hasValue: true) => data(value as T),
    AsyncError(:final error) => Center(
      child: KeadaanKosong(
        ikon: Icons.cloud_off_rounded,
        judul: 'Belum bisa dimuat',
        isi: pesanGalat(error),
        aksi: cobaLagi == null ? null : 'Coba lagi',
        saatAksi: cobaLagi,
      ),
    ),
    _ => const Padding(
      padding: EdgeInsets.all(40),
      child: Center(child: CircularProgressIndicator()),
    ),
  };
}

class LencanaDoIt extends StatelessWidget {
  const new(
    this.teks, {
    required this.latar,
    required this.warna,
    this.ikon,
    super.key,
  });

  final String teks;
  final Color latar;
  final Color warna;
  final IconData? ikon;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: ShapeDecoration(color: latar, shape: const StadiumBorder()),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (ikon != null) ...[
            Icon(ikon, size: 14, color: warna),
            const SizedBox(width: 5),
          ],
          Flexible(
            child: Text(
              teks,
              overflow: TextOverflow.ellipsis,
              style: context.teks.labelSmall?.copyWith(
                color: warna,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class BintangRating extends StatelessWidget {
  const new({required this.rating, required this.jumlah, super.key});

  final double? rating;
  final int jumlah;

  @override
  Widget build(BuildContext context) {
    final r = rating;
    if (r == null) return Text('Belum diulas', style: context.teks.bodySmall);
    final nilai = r.toStringAsFixed(1).replaceAll('.', ',');
    return Semantics(
      label: 'Rating $nilai dari $jumlah ulasan',
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.star_rounded, size: 17, color: Color(0xFFE8973A)),
          const SizedBox(width: 3),
          Text(nilai, style: context.teks.labelMedium),
          Flexible(
            child: Text(
              ' ($jumlah)',
              overflow: TextOverflow.ellipsis,
              style: context.teks.bodySmall,
            ),
          ),
        ],
      ),
    );
  }
}

/// Baris "label: nilai" untuk rincian biaya dan data.
class BarisRincian extends StatelessWidget {
  const new(this.label, this.nilai, {this.tebal = false, super.key});

  final String label;
  final String nilai;
  final bool tebal;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 5),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Flexible(
          child: Text(
            label,
            style: tebal
                ? context.teks.titleSmall
                : context.teks.bodyMedium?.copyWith(color: context.warna.redup),
          ),
        ),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            nilai,
            textAlign: TextAlign.end,
            style: tebal ? context.teks.titleMedium : context.teks.bodyMedium,
          ),
        ),
      ],
    ),
  );
}

/// Logo DoIt: lingkaran tugas dengan centang yang menembus keluar.
class LogoDoIt extends StatelessWidget {
  const new({this.ukuran = 40, this.warna = WarnaDoIt.oranye, super.key});

  final double ukuran;
  final Color warna;

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Logo DoIt',
    child: CustomPaint(size: Size.square(ukuran), painter: _Logo(warna)),
  );
}

class _Logo extends CustomPainter {
  const new(this.warna);

  final Color warna;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 200;
    final kuas = Paint()
      ..color = warna
      ..style = PaintingStyle.stroke
      ..strokeWidth = 26 * s
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas
      ..drawArc(
        Rect.fromCircle(center: const Offset(100, 104) * s, radius: 66 * s),
        0,
        5.52,
        false,
        kuas,
      )
      ..drawPath(
        Path()
          ..moveTo(72 * s, 98 * s)
          ..lineTo(100 * s, 126 * s)
          ..lineTo(168 * s, 54 * s),
        kuas,
      );
  }

  @override
  bool shouldRepaint(_Logo lama) => lama.warna != warna;
}

/// Baris yang membuka halaman lain, untuk di dalam [KartuDoIt] tanpa padding.
class BarisMenu extends StatelessWidget {
  const new({
    required this.ikon,
    required this.judul,
    required this.saatDitekan,
    this.keterangan,
    super.key,
  });

  final IconData ikon;
  final String judul;
  final String? keterangan;
  final VoidCallback saatDitekan;

  @override
  Widget build(BuildContext context) => ListTile(
    minTileHeight: 58,
    leading: Icon(ikon, color: context.warna.tinta),
    title: Text(judul, style: context.teks.titleSmall),
    subtitle: keterangan == null
        ? null
        : Text(
            keterangan!,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: context.teks.bodySmall,
          ),
    trailing: Icon(Icons.chevron_right_rounded, color: context.warna.redup),
    onTap: saatDitekan,
  );
}
