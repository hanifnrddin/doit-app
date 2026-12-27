import 'package:doit_app/core/data/gudang_data.dart';
import 'package:doit_app/features/akun/data/akun_repository.dart';
import 'package:doit_app/features/pesanan/domain/tarif.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

const jalurTarif = 'pengaturan/tarif';
const jalurPengumuman = 'pengaturan/pengumuman';

final _tarifProvider = StreamProvider<DaftarTarif>((ref) {
  if (ref.watch(uidProvider).value == null) {
    return Stream.value(tarifDariMap(null));
  }
  return ref.watch(gudangProvider).pantau(jalurTarif).map(tarifDariMap);
});

/// Tarif yang berlaku sekarang. Memakai nilai bawaan selama dimuat.
final tarifProvider = Provider<DaftarTarif>(
  (ref) => ref.watch(_tarifProvider).value ?? tarifDariMap(null),
);

/// Teks pengumuman dari Admin, atau `null` kalau tidak ada.
final pengumumanProvider = StreamProvider<String?>((ref) {
  if (ref.watch(uidProvider).value == null) return Stream.value(null);
  return ref.watch(gudangProvider).pantau(jalurPengumuman).map((m) {
    final teks = (m?['teks'] as String? ?? '').trim();
    return teks.isEmpty ? null : teks;
  });
});
