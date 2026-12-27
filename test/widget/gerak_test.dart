import 'package:doit_app/core/tema/tema.dart';
import 'package:doit_app/core/widget/dasar.dart';
import 'package:doit_app/core/widget/gerak.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../bantuan/app_uji.dart';

Widget _app(Widget isi, {bool tanpaAnimasi = false}) => MaterialApp(
  theme: temaDoIt(Brightness.light),
  scrollBehavior: const GulirHalus(),
  home: MediaQuery(
    data: MediaQueryData(
      size: const Size(400, 600),
      disableAnimations: tanpaAnimasi,
    ),
    child: Scaffold(body: isi),
  ),
);

double _tampak(WidgetTester tester, Finder f) =>
    tester.allRenderObjects.whereType<RenderNaik>().firstWhere((r) {
      var cocok = false;
      final tujuan = tester.renderObject(f);
      void cari(RenderObject o) {
        if (o == tujuan) cocok = true;
        if (!cocok) o.visitChildren(cari);
      }

      cari(r);
      return cocok;
    }).tampak;

void main() {
  setUpAll(muatFontUji);
  setUp(() {
    final v = TestWidgetsFlutterBinding.instance.platformDispatcher.views.first
      ..physicalSize = const Size(400, 600)
      ..devicePixelRatio = 1;
    addTearDown(v.reset);
  });

  testWidgets('elemen masuk satu per satu dari atas ke bawah', (tester) async {
    await tester.pumpWidget(
      _app(
        const Column(
          children: [
            KartuDoIt(child: Text('Satu')),
            KartuDoIt(child: Text('Dua')),
            KartuDoIt(child: Text('Tiga')),
          ],
        ),
      ),
    );
    expect(_tampak(tester, find.text('Satu')), 0);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    final [a, b, c] = [
      for (final t in ['Satu', 'Dua', 'Tiga']) _tampak(tester, find.text(t)),
    ];
    expect(a, greaterThan(b));
    expect(b, greaterThan(c));
    await tester.pumpAndSettle();
    expect(_tampak(tester, find.text('Tiga')), 1);
  });

  testWidgets('elemen di bawah layar menunggu sampai digulir', (tester) async {
    await tester.pumpWidget(
      _app(
        const SingleChildScrollView(
          child: Column(
            children: [
              SizedBox(height: 900),
              KartuDoIt(child: Text('Jauh')),
              SizedBox(height: 600),
            ],
          ),
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 2));
    expect(_tampak(tester, find.text('Jauh')), 0);
    await tester.drag(
      find.byType(SingleChildScrollView),
      const Offset(0, -500),
    );
    await tester.pumpAndSettle();
    expect(_tampak(tester, find.text('Jauh')), 1);
  });

  testWidgets('judul muncul per kata tapi tetap satu teks', (tester) async {
    await tester.pumpWidget(
      _app(const Align(child: JudulPerKata('Cucianmu lagi dikerjakan'))),
    );
    // Sebelum mulai tidak ada kata yang digambar.
    expect(find.text('Cucianmu lagi dikerjakan'), findsOneWidget);
    final judul = find.byType(JudulPerKata);
    expect(judul, paintsNothing);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 40));
    expect(judul, paintsExactlyCountTimes(#clipRect, 2));
    await tester.pump(const Duration(milliseconds: 50));
    expect(judul, paintsExactlyCountTimes(#clipRect, 4));
    await tester.pumpAndSettle();
    expect(judul, paintsExactlyCountTimes(#clipRect, 0));
  });

  testWidgets('item meluncur saat urutannya berubah', (tester) async {
    Widget daftar(List<String> isi) => _app(
      ListView.builder(
        itemCount: isi.length,
        addRepaintBoundaries: false,
        findChildIndexCallback: (k) => isi.indexWhere((x) => ValueKey(x) == k),
        itemBuilder: (_, i) => PindahHalus(
          key: ValueKey(isi[i]),
          versi: Object.hashAll(isi),
          child: SizedBox(
            height: 80,
            child: ColoredBox(color: Color(0xFF000000 + isi[i].codeUnitAt(0))),
          ),
        ),
      ),
    );
    PaintPattern diY(String x, double y) =>
        paints..something((metode, argumen) {
          if (metode != #drawRect) return false;
          final r = argumen[0] as Rect;
          final kuas = argumen[1] as Paint;
          return kuas.color.toARGB32() == 0xFF000000 + x.codeUnitAt(0) &&
              (r.top - y).abs() < 1;
        });
    final a = find.byKey(const ValueKey('a'));

    await tester.pumpWidget(daftar(['a', 'b', 'c']));
    await tester.pumpWidget(daftar(['b', 'c', 'a']));
    // Posisinya sudah baris ketiga, tapi bingkai pertama masih digambar 160
    // piksel di atasnya, di tempat lama. Jadi tidak ada lompatan.
    expect(a, diY('a', -160));
    await tester.pumpAndSettle();
    expect(a, diY('a', 0));
    expect(tester.getTopLeft(a).dy, 160);
  });

  testWidgets('kartu mengecil saat ditekan dan batal saat digulir', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(KartuDoIt(saatDitekan: () {}, child: const Text('Tekan'))),
    );
    await tester.pumpAndSettle();
    double skala() =>
        tester.widget<AnimatedScale>(find.byType(AnimatedScale)).scale;
    final jari = await tester.startGesture(
      tester.getCenter(find.text('Tekan')),
    );
    await tester.pump();
    expect(skala(), lessThan(1));
    await jari.moveBy(const Offset(0, -40));
    await tester.pump();
    expect(skala(), 1);
    await jari.up();
    await tester.pumpAndSettle();
  });

  testWidgets('tanpa animasi semuanya langsung tampil', (tester) async {
    await tester.pumpWidget(
      _app(
        const Column(
          children: [
            JudulPerKata('Dua kata'),
            KartuDoIt(child: Text('Isi')),
          ],
        ),
        tanpaAnimasi: true,
      ),
    );
    expect(_tampak(tester, find.text('Isi')), 1);
    expect(find.byType(JudulPerKata), paintsExactlyCountTimes(#clipRect, 0));
    expect(tester.binding.transientCallbackCount, 0);
  });
}
