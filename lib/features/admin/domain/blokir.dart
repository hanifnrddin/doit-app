import 'package:flutter/foundation.dart';

/// Akun yang dihentikan Admin. Pemiliknya tetap bisa masuk, tapi hanya
/// melihat alasannya.
@immutable
class Blokir {
  const new({required this.id, required this.alasan, required this.pada});

  factory dariMap(String id, Map<String, dynamic> m) => Blokir(
    id: id,
    alasan: m['alasan'] as String? ?? '',
    pada: m['pada'] as DateTime,
  );

  /// Sama dengan id pengguna.
  final String id;
  final String alasan;
  final DateTime pada;

  Map<String, dynamic> keMap() => {'alasan': alasan, 'pada': pada};
}
