import 'dart:convert';

import 'package:doit_app/core/data/preferensi.dart';
import 'package:doit_app/core/util/waktu.dart';
import 'package:doit_app/features/akun/data/akun_repository.dart';
import 'package:doit_app/features/pesanan/data/pesanan_repository.dart';
import 'package:doit_app/features/pesanan/domain/pesanan.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

typedef Kabar = ({Pesanan pesanan, Peristiwa peristiwa});

/// Kapan terakhir kali chat dan notifikasi dibuka, disimpan di perangkat.
class BacaanNotifier extends Notifier<Map<String, DateTime>> {
  static const _kunci = 'doit.bacaan';
  static const _notifikasi = 'notifikasi';

  @override
  Map<String, DateTime> build() {
    final mentah = ref.watch(preferensiProvider).getString(_kunci);
    if (mentah == null) return const {};
    return {
      for (final e in (jsonDecode(mentah) as Map<String, dynamic>).entries)
        e.key: DateTime.fromMillisecondsSinceEpoch(e.value as int),
    };
  }

  DateTime? chat(String uid, String pesananId) => state['$uid/$pesananId'];
  DateTime? notifikasi(String uid) => state['$uid/$_notifikasi'];

  Future<void> tandaiChat(String uid, String pesananId) =>
      _tandai('$uid/$pesananId');
  Future<void> tandaiNotifikasi(String uid) => _tandai('$uid/$_notifikasi');

  Future<void> _tandai(String kunci) async {
    state = {...state, kunci: ref.read(jamProvider)()};
    await ref
        .read(preferensiProvider)
        .setString(
          _kunci,
          jsonEncode({
            for (final e in state.entries)
              e.key: e.value.millisecondsSinceEpoch,
          }),
        );
  }
}

final bacaanProvider = NotifierProvider<BacaanNotifier, Map<String, DateTime>>(
  BacaanNotifier.new,
);

/// Notifikasi di dalam app diturunkan dari riwayat pesanan: semua kejadian
/// yang bukan dilakukan oleh pengguna sendiri.
final kabarProvider = Provider<List<Kabar>>((ref) {
  final uid = ref.watch(uidProvider).value;
  final semua = ref.watch(pesananSayaProvider).value ?? const <Pesanan>[];
  return [
    for (final p in semua)
      for (final r in p.riwayat)
        if (r.oleh != uid) (pesanan: p, peristiwa: r),
  ]..sort((a, b) => b.peristiwa.pada.compareTo(a.peristiwa.pada));
});

final adaKabarBaruProvider = Provider<bool>((ref) {
  final uid = ref.watch(uidProvider).value;
  final kabar = ref.watch(kabarProvider);
  ref.watch(bacaanProvider);
  if (uid == null || kabar.isEmpty) return false;
  final dibaca = ref.read(bacaanProvider.notifier).notifikasi(uid);
  return dibaca == null || kabar.first.peristiwa.pada.isAfter(dibaca);
});

bool chatBelumDibaca(Pesanan p, String uid, DateTime? dibaca) {
  final akhir = p.pesanTerakhir;
  if (akhir == null || akhir.oleh == uid) return false;
  return dibaca == null || akhir.pada.isAfter(dibaca);
}
