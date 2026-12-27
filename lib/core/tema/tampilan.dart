import 'package:doit_app/core/data/preferensi.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Seberapa banyak blur langsung yang dipakai. Blur dihitung ulang di setiap
/// bingkai saat isi di belakangnya bergerak, jadi ini penentu utama mulus
/// tidaknya gulir.
enum EfekVisual {
  /// Tanpa blur. Isi di belakang navbar memudar, jadi bedanya nyaris tidak
  /// terlihat.
  ringan('Ringan'),

  /// Blur di navbar dan blur bertahap di atasnya.
  penuh('Penuh');

  new(this.label);

  final String label;
}

/// Pilihan tampilan yang diingat di perangkat.
@immutable
class Tampilan {
  const new({this.mode = ThemeMode.system, this.efek = EfekVisual.ringan});

  final ThemeMode mode;
  final EfekVisual efek;
}

class TampilanNotifier extends Notifier<Tampilan> {
  static const _mode = 'doit.tema';
  static const _efek = 'doit.efek';

  @override
  Tampilan build() {
    final p = ref.watch(preferensiProvider);
    return Tampilan(
      mode:
          ThemeMode.values.asNameMap()[p.getString(_mode)] ?? ThemeMode.system,
      efek:
          EfekVisual.values.asNameMap()[p.getString(_efek)] ??
          EfekVisual.ringan,
    );
  }

  Future<void> aturMode(ThemeMode mode) async {
    state = Tampilan(mode: mode, efek: state.efek);
    await ref.read(preferensiProvider).setString(_mode, mode.name);
  }

  Future<void> aturEfek(EfekVisual efek) async {
    state = Tampilan(mode: state.mode, efek: efek);
    await ref.read(preferensiProvider).setString(_efek, efek.name);
  }
}

final tampilanProvider = NotifierProvider<TampilanNotifier, Tampilan>(
  TampilanNotifier.new,
);
