import 'package:flutter_riverpod/flutter_riverpod.dart';

typedef Jam = DateTime Function();

/// Sumber waktu tunggal supaya aturan berbasis waktu bisa diuji.
final jamProvider = Provider<Jam>((ref) => DateTime.now);

/// Berdetak tiap 20 detik supaya hitung mundur dan status ikut bergerak.
final detakProvider = StreamProvider<DateTime>((ref) async* {
  final jam = ref.watch(jamProvider);
  yield jam();
  yield* Stream<DateTime>.periodic(const Duration(seconds: 20), (_) => jam());
});
