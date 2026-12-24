import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Diisi di `main.dart` setelah dibaca dari perangkat.
final preferensiProvider = Provider<SharedPreferences>(
  (ref) => throw UnimplementedError('preferensiProvider belum diisi'),
);
