import 'package:doit_app/core/tema/tema.dart';
import 'package:doit_app/core/tema/warna.dart';
import 'package:doit_app/core/util/format.dart';
import 'package:doit_app/core/util/waktu.dart';
import 'package:doit_app/core/widget/dasar.dart';
import 'package:doit_app/core/widget/gerak.dart';
import 'package:doit_app/core/widget/navbar.dart';
import 'package:doit_app/features/akun/data/akun_repository.dart';
import 'package:doit_app/features/foto/presentation/avatar.dart';
import 'package:doit_app/features/notifikasi/data/bacaan.dart';
import 'package:doit_app/features/pesanan/data/pesanan_repository.dart';
import 'package:doit_app/features/pesanan/domain/aturan_pesanan.dart';
import 'package:doit_app/features/pesanan/domain/pesanan.dart';
import 'package:doit_app/features/pesanan/presentation/kartu_pesanan.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

class DaftarChatLayar extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final uid = ref.watch(uidProvider).value ?? '';
    final kini = ref.read(jamProvider)();
    final bacaan = ref.watch(bacaanProvider);
    return SafeArea(
      bottom: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(tepi, 20, tepi, 14),
            child: Semantics(
              header: true,
              child: JudulPerKata('Chat', gaya: context.teks.headlineMedium),
            ),
          ),
          Expanded(
            child: TampilkanAsync<List<Pesanan>>(
              nilai: ref.watch(pesananPeranProvider),
              data: (semua) {
                DateTime akhir(Pesanan p) =>
                    p.pesanTerakhir?.pada ?? p.riwayat.last.pada;
                final daftar = [
                  for (final p in semua)
                    if (p.chatTerbuka(kini) || p.pesanTerakhir != null) p,
                ]..sort((a, b) => akhir(b).compareTo(akhir(a)));
                if (daftar.isEmpty) {
                  return KeadaanKosong(
                    ikon: Icons.chat_bubble_outline_rounded,
                    judul: 'Belum ada chat',
                    isi: 'Chat terbuka setelah pesanan diterima.',
                    ruangBawah: NavbarDoIt.ruang(context),
                  );
                }
                return ListView.builder(
                  padding: EdgeInsets.fromLTRB(
                    tepi,
                    4,
                    tepi,
                    NavbarDoIt.ruang(context),
                  ),
                  itemCount: daftar.length,
                  addRepaintBoundaries: false,
                  findChildIndexCallback: (k) {
                    final i = daftar.indexWhere((p) => ValueKey(p.id) == k);
                    return i < 0 ? null : i;
                  },
                  itemBuilder: (_, i) {
                    final p = daftar[i];
                    final baru = chatBelumDibaca(
                      p,
                      uid,
                      bacaan['$uid/${p.id}'],
                    );
                    return PindahHalus(
                      key: ValueKey(p.id),
                      versi: Object.hashAll([for (final x in daftar) x.id]),
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: KartuDoIt(
                          padding: const EdgeInsets.all(14),
                          saatDitekan: () => context.push('/obrolan/${p.id}'),
                          child: Row(
                            children: [
                              AvatarDoIt(nama: p.namaLawan(uid)),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            p.namaLawan(uid),
                                            style: context.teks.titleSmall,
                                          ),
                                        ),
                                        Text(
                                          waktuRelatif(akhir(p), kini),
                                          style: context.teks.bodySmall,
                                        ),
                                      ],
                                    ),
                                    Text(
                                      p.pesanTerakhir?.teks ??
                                          p.riwayat.last.jenis.label,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: context.teks.bodyMedium?.copyWith(
                                        fontWeight: baru
                                            ? FontWeight.w700
                                            : null,
                                        color: baru
                                            ? null
                                            : context.warna.redup,
                                      ),
                                    ),
                                    Text(
                                      rincianSingkat(p),
                                      style: context.teks.bodySmall,
                                    ),
                                  ],
                                ),
                              ),
                              if (baru)
                                Semantics(
                                  label: 'Belum dibaca',
                                  child: const Padding(
                                    padding: EdgeInsets.only(left: 10),
                                    child: CircleAvatar(
                                      radius: 5,
                                      backgroundColor: WarnaDoIt.oranye,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
