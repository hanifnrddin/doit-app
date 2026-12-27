import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:doit_app/core/data/gudang_data.dart';

class GudangFirestore implements GudangData {
  const new(this._db);

  final FirebaseFirestore _db;

  @override
  String idBaru() => _db.collection('pesanan').doc().id;

  @override
  Future<Data?> baca(String jalur) async => _buka(await _db.doc(jalur).get());

  @override
  Stream<Data?> pantau(String jalur) => _db.doc(jalur).snapshots().map(_buka);

  @override
  Stream<List<Dokumen>> pantauKoleksi(
    String koleksi, {
    Saringan? saringan,
    String? terbaru,
    int batas = 200,
  }) {
    final semua = _db.collection(koleksi);
    final kueri = switch (saringan) {
      null => semua,
      Sama(:final kolom, :final nilai) => semua.where(kolom, isEqualTo: nilai),
      Berisi(:final kolom, :final nilai) => semua.where(
        kolom,
        arrayContains: nilai,
      ),
    };
    final urut = terbaru == null
        ? kueri
        : kueri.orderBy(terbaru, descending: true);
    return urut
        .limit(batas)
        .snapshots()
        .map((s) => [for (final d in s.docs) (id: d.id, data: _buka(d)!)]);
  }

  @override
  Future<void> tulis(String jalur, Data data) => _db.doc(jalur).set(data);

  @override
  Future<void> perbarui(String jalur, Data data) => _db.doc(jalur).update(data);

  @override
  Future<void> hapus(String jalur) => _db.doc(jalur).delete();

  @override
  Future<T> transaksi<T>(Future<T> Function(Transaksi t) kerja) =>
      _db.runTransaction((t) => kerja(_TransaksiFirestore(_db, t)));
}

class _TransaksiFirestore implements Transaksi {
  const new(this._db, this._t);

  final FirebaseFirestore _db;
  final Transaction _t;

  @override
  Future<Data?> baca(String jalur) async => _buka(await _t.get(_db.doc(jalur)));

  @override
  void tulis(String jalur, Data data) => _t.set(_db.doc(jalur), data);

  @override
  void perbarui(String jalur, Data data) => _t.update(_db.doc(jalur), data);

  @override
  void hapus(String jalur) => _t.delete(_db.doc(jalur));
}

Data? _buka(DocumentSnapshot<Map<String, dynamic>> d) {
  final data = d.data();
  return data == null ? null : _tanggal(data)! as Data;
}

/// Firestore mengembalikan [Timestamp], sedangkan app memakai [DateTime].
Object? _tanggal(Object? n) => switch (n) {
  Timestamp() => n.toDate(),
  Map() => <String, dynamic>{
    for (final e in n.entries) e.key as String: _tanggal(e.value),
  },
  List() => [for (final x in n) _tanggal(x)],
  _ => n,
};
