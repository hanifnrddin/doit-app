import 'dart:async';

import 'package:doit_app/core/tema/tema.dart';
import 'package:doit_app/core/tema/warna.dart';
import 'package:doit_app/core/util/format.dart';
import 'package:doit_app/core/util/waktu.dart';
import 'package:doit_app/core/widget/dasar.dart';
import 'package:doit_app/features/akun/data/akun_repository.dart';
import 'package:doit_app/features/notifikasi/data/bacaan.dart';
import 'package:doit_app/features/obrolan/data/obrolan_repository.dart';
import 'package:doit_app/features/obrolan/domain/pesan_chat.dart';
import 'package:doit_app/features/pesanan/data/pesanan_repository.dart';
import 'package:doit_app/features/pesanan/domain/aturan_pesanan.dart';
import 'package:doit_app/features/pesanan/domain/pesanan.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

const _balasanCepat = [
  'Saya sudah di depan',
  'Tunggu 5 menit ya',
  'Alamatnya di mana?',
  'Oke, makasih!',
];

class ObrolanLayar extends ConsumerStatefulWidget {
  const new({required this.id, super.key});

  final String id;

  @override
  ConsumerState<ObrolanLayar> createState() => _ObrolanLayarState();
}

class _ObrolanLayarState extends ConsumerState<ObrolanLayar> with AksiLayar {
  final _teks = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _tandaiDibaca());
  }

  @override
  void dispose() {
    _teks.dispose();
    super.dispose();
  }

  void _tandaiDibaca() {
    final uid = ref.read(uidProvider).value;
    if (!mounted || uid == null) return;
    unawaited(ref.read(bacaanProvider.notifier).tandaiChat(uid, widget.id));
  }

  Future<void> _kirim([String? cepat]) async {
    final uid = ref.read(uidProvider).value;
    final isi = cepat ?? _teks.text;
    if (uid == null || isi.trim().isEmpty) return;
    final berhasil = await jalankan(
      () => ref.read(obrolanRepositoryProvider).kirim(widget.id, uid, isi),
    );
    if (berhasil && cepat == null) _teks.clear();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(chatProvider(widget.id), (_, _) => _tandaiDibaca());
    final uid = ref.watch(uidProvider).value ?? '';
    final nilai = ref.watch(pesananProvider(widget.id));
    final p = nilai.value;
    final buka = p?.chatTerbuka(ref.read(jamProvider)()) ?? false;
    return LayarDoIt(
      judul: p?.namaLawan(uid) ?? 'Chat',
      child: Column(
        children: [
          Expanded(
            child: TampilkanAsync(
              nilai: ref.watch(chatProvider(widget.id)),
              data: (chat) => p == null
                  ? const SizedBox.shrink()
                  : _DaftarPesan(p: p, chat: chat, uid: uid),
            ),
          ),
          if (buka)
            _kolomTulis(context)
          else if (p != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(tepi, 8, tepi, 20),
              child: Text(
                'Chat ini sudah jadi arsip dan hanya bisa dibaca.',
                textAlign: TextAlign.center,
                style: context.teks.bodySmall,
              ),
            ),
        ],
      ),
    );
  }

  Widget _kolomTulis(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      SizedBox(
        height: 48,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: tepi),
          itemCount: _balasanCepat.length,
          separatorBuilder: (_, _) => const SizedBox(width: 8),
          itemBuilder: (_, i) => ActionChip(
            label: Text(_balasanCepat[i]),
            onPressed: sibuk ? null : () => _kirim(_balasanCepat[i]),
          ),
        ),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(tepi, 8, tepi, 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: TextField(
                key: const Key('tulis-chat'),
                controller: _teks,
                minLines: 1,
                maxLines: 4,
                textCapitalization: TextCapitalization.sentences,
                inputFormatters: [
                  LengthLimitingTextInputFormatter(panjangPesanMaks),
                ],
                onSubmitted: (_) => _kirim(),
                decoration: const InputDecoration(hintText: 'Tulis chat'),
              ),
            ),
            const SizedBox(width: 10),
            IconButton.filled(
              key: const Key('kirim-chat'),
              tooltip: 'Kirim',
              style: IconButton.styleFrom(
                backgroundColor: WarnaDoIt.oranye,
                foregroundColor: Colors.white,
                minimumSize: const Size.square(52),
              ),
              onPressed: sibuk ? null : _kirim,
              icon: const Icon(Icons.arrow_upward_rounded),
            ),
          ],
        ),
      ),
    ],
  );
}

class _DaftarPesan extends StatelessWidget {
  const new({required this.p, required this.chat, required this.uid});

  final Pesanan p;
  final List<PesanChat> chat;
  final String uid;

  @override
  Widget build(BuildContext context) {
    // Catatan pesanan menjadi chat pertama, dan perubahan status ikut tampil.
    final butir = <({DateTime pada, Widget isi})>[
      if (p.catatan.isNotEmpty)
        (
          pada: p.dibuatPada.add(const Duration(milliseconds: 1)),
          isi: _Gelembung(
            teks: p.catatan,
            pada: p.dibuatPada,
            sendiri: uid == p.pelangganId,
          ),
        ),
      for (final r in p.riwayat) (pada: r.pada, isi: _Kejadian(r)),
      for (final c in chat)
        (
          pada: c.pada,
          isi: _Gelembung(teks: c.teks, pada: c.pada, sendiri: c.oleh == uid),
        ),
    ]..sort((a, b) => b.pada.compareTo(a.pada));
    return ListView.builder(
      reverse: true,
      padding: const EdgeInsets.fromLTRB(tepi, 12, tepi, 12),
      itemCount: butir.length,
      itemBuilder: (_, i) => butir[i].isi,
    );
  }
}

class _Kejadian extends StatelessWidget {
  const new(this.r);

  final Peristiwa r;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 10),
    child: Text(
      '${r.jenis.label} · ${jamMenit(r.pada)}',
      textAlign: TextAlign.center,
      style: context.teks.bodySmall,
    ),
  );
}

class _Gelembung extends StatelessWidget {
  const new({required this.teks, required this.pada, required this.sendiri});

  final String teks;
  final DateTime pada;
  final bool sendiri;

  @override
  Widget build(BuildContext context) {
    final w = context.warna;
    const r = Radius.circular(20);
    final isi = sendiri ? w.latar : w.tinta;
    return Align(
      alignment: sendiri ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * 0.76,
        ),
        child: Container(
          margin: const EdgeInsets.symmetric(vertical: 3),
          padding: const EdgeInsets.fromLTRB(15, 10, 15, 8),
          decoration: BoxDecoration(
            color: sendiri ? w.tinta : w.permukaan,
            borderRadius: BorderRadius.only(
              topLeft: r,
              topRight: r,
              bottomLeft: sendiri ? r : const Radius.circular(6),
              bottomRight: sendiri ? const Radius.circular(6) : r,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(teks, style: context.teks.bodyMedium?.copyWith(color: isi)),
              const SizedBox(height: 2),
              Text(
                jamMenit(pada),
                style: context.teks.labelSmall?.copyWith(
                  color: isi.withValues(alpha: 0.72),
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
