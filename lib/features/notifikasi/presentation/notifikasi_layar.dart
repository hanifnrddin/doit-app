import 'dart:async';

import 'package:doit_app/core/tema/tema.dart';
import 'package:doit_app/core/tema/warna.dart';
import 'package:doit_app/core/util/format.dart';
import 'package:doit_app/core/util/waktu.dart';
import 'package:doit_app/core/widget/dasar.dart';
import 'package:doit_app/features/akun/data/akun_repository.dart';
import 'package:doit_app/features/notifikasi/data/bacaan.dart';
import 'package:doit_app/features/pesanan/domain/pesanan.dart';
import 'package:doit_app/features/pesanan/presentation/gaya_pesanan.dart';
import 'package:doit_app/features/pesanan/presentation/kartu_pesanan.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

class NotifikasiLayar extends ConsumerStatefulWidget {
  const new({super.key});

  @override
  ConsumerState<NotifikasiLayar> createState() => _NotifikasiLayarState();
}

class _NotifikasiLayarState extends ConsumerState<NotifikasiLayar> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final uid = ref.read(uidProvider).value;
      if (mounted && uid != null) {
        unawaited(ref.read(bacaanProvider.notifier).tandaiNotifikasi(uid));
      }
    });
  }

  /// Yang bukan salah satu pihak dan bukan sistem pasti Admin.
  String _pelaku(Pesanan p, Peristiwa e, String uid) =>
      e.oleh == 'sistem' || e.oleh == p.pelangganId || e.oleh == p.penyediaId
      ? p.namaLawan(uid)
      : 'Admin DoIt';

  @override
  Widget build(BuildContext context) {
    final kabar = ref.watch(kabarProvider);
    final uid = ref.watch(uidProvider).value ?? '';
    final kini = ref.read(jamProvider)();
    return LayarDoIt(
      judul: 'Notifikasi',
      child: kabar.isEmpty
          ? const KeadaanKosong(
              ikon: Icons.notifications_none_rounded,
              judul: 'Belum ada notifikasi',
              isi: 'Kabar tentang pesananmu akan muncul di sini.',
            )
          : ListView.builder(
              padding: const EdgeInsets.fromLTRB(tepi, 8, tepi, 24),
              itemCount: kabar.length.clamp(0, 60),
              itemBuilder: (_, i) {
                final (:pesanan, :peristiwa) = kabar[i];
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: KartuDoIt(
                    padding: const EdgeInsets.all(14),
                    saatDitekan: () => context.push('/detail/${pesanan.id}'),
                    child: Row(
                      children: [
                        Icon(pesanan.kategori.ikon, color: context.warna.aksen),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                peristiwa.jenis.label,
                                style: context.teks.titleSmall,
                              ),
                              Text(
                                '${_pelaku(pesanan, peristiwa, uid)} · '
                                '${rincianSingkat(pesanan)}',
                                style: context.teks.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          waktuRelatif(peristiwa.pada, kini),
                          style: context.teks.bodySmall,
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}
