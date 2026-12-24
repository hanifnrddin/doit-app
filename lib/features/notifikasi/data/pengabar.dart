import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Meminta server mengirim notifikasi ke pihak lain setelah pesanan atau
/// chat berubah. Kegagalannya tidak boleh menggagalkan aksi pengguna.
abstract interface class Pengabar {
  Future<void> kabari(String pesananId, {bool chat = false});
}

/// Mode demo tidak punya server, jadi notifikasi hanya muncul di dalam app.
class PengabarDemo implements Pengabar {
  const new();

  @override
  Future<void> kabari(String pesananId, {bool chat = false}) async {}
}

final pengabarProvider = Provider<Pengabar>((ref) => const PengabarDemo());
