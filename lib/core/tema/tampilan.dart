import 'package:doit_app/core/data/preferensi.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Pilihan tampilan yang diingat di perangkat.
@immutable
class Tampilan {
  const new({this.mode = ThemeMode.system, this.solid = false});

  final ThemeMode mode;

  /// Mengganti efek kaca dan blur dengan warna solid. Lebih ringan dan lebih
  /// mudah dibaca.
  final bool solid;
}

class TampilanNotifier extends Notifier<Tampilan> {
  static const _mode = 'doit.tema';
  static const _solid = 'doit.solid';

  @override
  Tampilan build() {
    final p = ref.watch(preferensiProvider);
    return Tampilan(
      mode:
          ThemeMode.values.asNameMap()[p.getString(_mode)] ?? ThemeMode.system,
      solid: p.getBool(_solid) ?? false,
    );
  }

  Future<void> aturMode(ThemeMode mode) async {
    state = Tampilan(mode: mode, solid: state.solid);
    await ref.read(preferensiProvider).setString(_mode, mode.name);
  }

  Future<void> aturSolid({required bool solid}) async {
    state = Tampilan(mode: state.mode, solid: solid);
    await ref.read(preferensiProvider).setBool(_solid, solid);
  }
}

final tampilanProvider = NotifierProvider<TampilanNotifier, Tampilan>(
  TampilanNotifier.new,
);
