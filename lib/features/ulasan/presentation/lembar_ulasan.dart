import 'package:doit_app/core/tema/tema.dart';
import 'package:doit_app/core/tema/warna.dart';
import 'package:doit_app/core/widget/dasar.dart';
import 'package:doit_app/features/pesanan/domain/pesanan.dart';
import 'package:doit_app/features/ulasan/data/ulasan_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

class LembarUlasan extends ConsumerStatefulWidget {
  const new(this.pesanan, {super.key});

  final Pesanan pesanan;

  @override
  ConsumerState<LembarUlasan> createState() => _LembarUlasanState();
}

class _LembarUlasanState extends ConsumerState<LembarUlasan> with AksiLayar {
  final _komentar = TextEditingController();
  int _bintang = 0;

  static const _arti = ['', 'Buruk', 'Kurang', 'Cukup', 'Bagus', 'Luar biasa'];

  @override
  void dispose() {
    _komentar.dispose();
    super.dispose();
  }

  Future<void> _kirim() async {
    final berhasil = await jalankan(
      () => ref
          .read(ulasanRepositoryProvider)
          .kirim(widget.pesanan, _bintang, _komentar.text),
    );
    if (berhasil && mounted) context.pop(true);
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    child: SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        tepi,
        0,
        tepi,
        16 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Gimana jasanya ${widget.pesanan.penyediaNama.split(' ').first}?',
            style: context.teks.headlineSmall,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 1; i <= 5; i++)
                IconButton(
                  key: Key('bintang-$i'),
                  tooltip: '$i bintang',
                  iconSize: 42,
                  onPressed: () => setState(() => _bintang = i),
                  icon: Icon(
                    i <= _bintang
                        ? Icons.star_rounded
                        : Icons.star_outline_rounded,
                    color: const Color(0xFFE8973A),
                  ),
                ),
            ],
          ),
          SizedBox(
            height: 22,
            child: Text(_arti[_bintang], style: context.teks.labelMedium),
          ),
          const SizedBox(height: 14),
          TextField(
            key: const Key('komentar'),
            controller: _komentar,
            maxLines: 3,
            maxLength: 300,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              hintText: 'Ceritakan pengalamanmu (opsional)',
            ),
          ),
          const SizedBox(height: 8),
          TombolUtama(
            label: 'Kirim ulasan',
            sibuk: sibuk,
            saatDitekan: _bintang == 0 ? null : _kirim,
          ),
        ],
      ),
    ),
  );
}
