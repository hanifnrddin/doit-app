import 'dart:convert';
import 'dart:typed_data';

import 'package:doit_app/core/util/galat.dart';
import 'package:doit_app/features/foto/data/penyimpanan_foto.dart';
import 'package:doit_app/firebase/klien_worker.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  final permintaan = <http.Request>[];
  setUp(permintaan.clear);

  KlienWorker klien(http.Response balasan) => KlienWorker(
    alamat: 'https://worker.uji',
    token: () async => 'token-saya',
    klien: MockClient((r) async {
      permintaan.add(r);
      return balasan;
    }),
  );

  test('membawa token dan mengirim foto sebagai JPEG', () async {
    final foto = FotoWorker(klien(http.Response('{"id":"ktm-1"}', 201)));
    final isi = Uint8List.fromList([255, 216, 255]);
    expect(await foto.simpan('u', JenisFoto.ktm, isi), 'ktm-1');
    expect(permintaan.single.url.path, '/foto/ktm');
    expect(permintaan.single.headers['Authorization'], 'Bearer token-saya');
    expect(permintaan.single.headers['Content-Type'], 'image/jpeg');
    expect(permintaan.single.bodyBytes, isi);
  });

  test('pesan kesalahan dari Worker diteruskan ke pengguna', () async {
    final k = klien(
      http.Response(jsonEncode({'galat': 'Pesanan ini sudah lunas.'}), 409),
    );
    await expectLater(
      k.pos('/bayar', {}),
      throwsA(
        isA<GalatDoIt>().having(
          (g) => g.pesan,
          'pesan',
          'Pesanan ini sudah lunas.',
        ),
      ),
    );
  });

  test('balasan yang bukan JSON tetap menjadi pesan yang ramah', () async {
    await expectLater(
      klien(http.Response('<html>502</html>', 502)).pos('/bayar', {}),
      throwsA(isA<GalatDoIt>()),
    );
  });

  test('foto yang sudah dihapus dianggap tidak ada', () async {
    final foto = FotoWorker(klien(http.Response('{}', 404)));
    expect(await foto.muat('ktm-1'), isNull);
  });

  test('notifikasi yang gagal tidak menggagalkan pesanan', () async {
    final pengabar = PengabarWorker(klien(http.Response('', 500)));
    await expectLater(pengabar.kabari('p1'), completes);
  });
}
