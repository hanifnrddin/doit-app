import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:doit_app/core/data/gudang_data.dart';

/// Penyimpanan di memori untuk mode demo dan pengujian. Isinya bisa disimpan
/// sebagai teks JSON lewat [saatBerubah].
class GudangMemori implements GudangData {
  new({Map<String, Data>? isi, this.saatBerubah}) : _isi = {...?isi};

  factory dariJson(String json, {void Function(GudangMemori)? saatBerubah}) {
    final mentah = jsonDecode(json) as Map<String, dynamic>;
    return GudangMemori(
      isi: {for (final e in mentah.entries) e.key: _buka(e.value)! as Data},
      saatBerubah: saatBerubah,
    );
  }

  final Map<String, Data> _isi;
  final void Function(GudangMemori)? saatBerubah;
  final _berubah = StreamController<void>.broadcast();
  final _acak = Random();

  String keJson() =>
      jsonEncode({for (final e in _isi.entries) e.key: _bungkus(e.value)});

  /// Mengganti seluruh isi, dipakai saat data demo dikembalikan ke awal.
  void gantiSemua(Map<String, Data> isi) {
    _isi
      ..clear()
      ..addAll(isi);
    _siarkan();
  }

  @override
  String idBaru() {
    const huruf = 'abcdefghijklmnopqrstuvwxyz0123456789';
    return List.generate(20, (_) => huruf[_acak.nextInt(36)]).join();
  }

  @override
  Future<Data?> baca(String jalur) async => _salinan(_isi[jalur]);

  @override
  Stream<Data?> pantau(String jalur) => _pantau(() => _salinan(_isi[jalur]));

  @override
  Stream<List<Dokumen>> pantauKoleksi(
    String koleksi, {
    Saringan? saringan,
    String? terbaru,
    int batas = 200,
  }) => _pantau(() {
    final awalan = '$koleksi/';
    final cocok = [
      for (final e in _isi.entries)
        if (e.key.startsWith(awalan) &&
            !e.key.substring(awalan.length).contains('/') &&
            _cocok(e.value, saringan))
          (id: e.key.substring(awalan.length), data: _salinan(e.value)!),
    ];
    if (terbaru != null) {
      cocok.sort(
        (a, b) => (b.data[terbaru] as DateTime).compareTo(
          a.data[terbaru] as DateTime,
        ),
      );
    }
    return cocok.take(batas).toList();
  });

  @override
  Future<void> tulis(String jalur, Data data) async {
    _isi[jalur] = _salinan(data)!;
    _siarkan();
  }

  @override
  Future<void> perbarui(String jalur, Data data) async {
    final lama = _isi[jalur];
    if (lama == null) throw StateError('Dokumen $jalur tidak ada');
    _isi[jalur] = {...lama, ..._salinan(data)!};
    _siarkan();
  }

  @override
  Future<void> hapus(String jalur) async {
    _isi.remove(jalur);
    _siarkan();
  }

  @override
  Future<T> transaksi<T>(Future<T> Function(Transaksi t) kerja) async {
    final t = _TransaksiMemori(this);
    final hasil = await kerja(t);
    t.terapkan();
    _siarkan();
    return hasil;
  }

  Stream<T> _pantau<T>(T Function() ambil) => Stream.multi((k) {
    k.add(ambil());
    final langganan = _berubah.stream.listen((_) => k.add(ambil()));
    k.onCancel = langganan.cancel;
  });

  void _siarkan() {
    _berubah.add(null);
    saatBerubah?.call(this);
  }

  static bool _cocok(Data data, Saringan? s) => switch (s) {
    null => true,
    Sama(:final kolom, :final nilai) => data[kolom] == nilai,
    Berisi(:final kolom, :final nilai) =>
      (data[kolom] as List?)?.contains(nilai) ?? false,
  };

  static Data? _salinan(Data? data) =>
      data == null ? null : _salin(data)! as Data;

  static Object? _salin(Object? n) => switch (n) {
    Map() => <String, dynamic>{
      for (final e in n.entries) e.key as String: _salin(e.value),
    },
    List() => [for (final x in n) _salin(x)],
    _ => n,
  };

  static Object? _bungkus(Object? n) => switch (n) {
    DateTime() => {r'$waktu': n.millisecondsSinceEpoch},
    Map() => {for (final e in n.entries) e.key as String: _bungkus(e.value)},
    List() => [for (final x in n) _bungkus(x)],
    _ => n,
  };

  static Object? _buka(Object? n) => switch (n) {
    {r'$waktu': final int ms} => DateTime.fromMillisecondsSinceEpoch(ms),
    Map() => <String, dynamic>{
      for (final e in n.entries) e.key as String: _buka(e.value),
    },
    List() => [for (final x in n) _buka(x)],
    _ => n,
  };
}

class _TransaksiMemori implements Transaksi {
  new(this._gudang);

  final GudangMemori _gudang;
  final _tunda = <void Function()>[];

  void terapkan() {
    for (final f in _tunda) {
      f();
    }
  }

  @override
  Future<Data?> baca(String jalur) => _gudang.baca(jalur);

  @override
  void tulis(String jalur, Data data) =>
      _tunda.add(() => _gudang._isi[jalur] = GudangMemori._salinan(data)!);

  @override
  void perbarui(String jalur, Data data) => _tunda.add(() {
    final lama = _gudang._isi[jalur];
    if (lama == null) throw StateError('Dokumen $jalur tidak ada');
    _gudang._isi[jalur] = {...lama, ...GudangMemori._salinan(data)!};
  });

  @override
  void hapus(String jalur) => _tunda.add(() => _gudang._isi.remove(jalur));
}
