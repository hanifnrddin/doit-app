import 'package:flutter/foundation.dart';

@immutable
class PesanChat {
  const new({
    required this.id,
    required this.oleh,
    required this.teks,
    required this.pada,
  });

  factory dariMap(String id, Map<String, dynamic> m) => PesanChat(
    id: id,
    oleh: m['oleh'] as String,
    teks: m['teks'] as String,
    pada: m['pada'] as DateTime,
  );

  final String id;
  final String oleh;
  final String teks;
  final DateTime pada;

  Map<String, dynamic> keMap() => {'oleh': oleh, 'teks': teks, 'pada': pada};
}
