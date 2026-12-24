import 'package:doit_app/core/tema/tema.dart';
import 'package:doit_app/core/tema/warna.dart';
import 'package:doit_app/core/util/format.dart';
import 'package:doit_app/core/widget/dasar.dart';
import 'package:doit_app/core/widget/gerak.dart';
import 'package:doit_app/core/widget/kaca.dart';
import 'package:doit_app/features/penyedia/data/penyedia_repository.dart';
import 'package:doit_app/features/penyedia/presentation/kartu_penyedia.dart';
import 'package:doit_app/features/pesanan/domain/kategori_jasa.dart';
import 'package:doit_app/features/pesanan/presentation/gaya_pesanan.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

enum Urutan {
  terdekat('Terdekat'),
  rating('Rating tertinggi'),
  termurah('Termurah');

  new(this.label);

  final String label;
}

@immutable
class SaringanCari {
  const new({
    this.jarakMaks,
    this.hanyaSiap = false,
    this.urutan = Urutan.terdekat,
  });

  /// `null` berarti semua jarak.
  final double? jarakMaks;
  final bool hanyaSiap;
  final Urutan urutan;

  bool get aktif => jarakMaks != null || hanyaSiap || urutan != Urutan.terdekat;
}

/// Menyaring dan mengurutkan Penyedia untuk layar pencarian.
List<PenyediaDekat> saringPenyedia(
  List<PenyediaDekat> semua, {
  required String kata,
  required KategoriJasa? kategori,
  required SaringanCari saringan,
}) {
  final cari = kata.trim().toLowerCase();
  final hasil = [
    for (final d in semua)
      if ((kategori == null || d.penyedia.harga.containsKey(kategori)) &&
          (!saringan.hanyaSiap || d.penyedia.siap) &&
          (saringan.jarakMaks == null ||
              d.km == null ||
              d.km! <= saringan.jarakMaks!) &&
          (cari.isEmpty ||
              '${d.penyedia.nama} ${d.penyedia.bio} ${d.penyedia.kos.label} '
                      '${d.penyedia.harga.keys.map((k) => k.nama).join(' ')}'
                  .toLowerCase()
                  .contains(cari)))
        d,
  ];
  int harga(PenyediaDekat d) =>
      d.penyedia.harga[kategori] ??
      d.penyedia.harga.values.reduce((a, b) => a < b ? a : b);
  switch (saringan.urutan) {
    case Urutan.terdekat:
      break;
    case Urutan.rating:
      hasil.sort(
        (a, b) => (b.penyedia.rating ?? 0).compareTo(a.penyedia.rating ?? 0),
      );
    case Urutan.termurah:
      hasil.sort((a, b) => harga(a).compareTo(harga(b)));
  }
  return hasil;
}

class CariLayar extends ConsumerStatefulWidget {
  const new({
    this.kategori,
    this.ulangDari,
    this.bukaSaringan = false,
    super.key,
  });

  final KategoriJasa? kategori;
  final String? ulangDari;
  final bool bukaSaringan;

  @override
  ConsumerState<CariLayar> createState() => _CariLayarState();
}

class _CariLayarState extends ConsumerState<CariLayar> {
  late KategoriJasa? _kategori = widget.kategori;
  SaringanCari _saringan = const SaringanCari();
  String _kata = '';

  @override
  void initState() {
    super.initState();
    if (widget.bukaSaringan) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _aturSaringan());
    }
  }

  Future<void> _aturSaringan() async {
    final hasil = await bukaLembar<SaringanCari>(
      context,
      _LembarSaringan(_saringan),
    );
    if (hasil != null && mounted) setState(() => _saringan = hasil);
  }

  @override
  Widget build(BuildContext context) => LayarDoIt(
    judul: widget.ulangDari == null ? 'Cari Penyedia' : 'Pilih Penyedia lain',
    aksi: [
      TombolKaca(
        ikon: Icons.tune_rounded,
        label: 'Saring dan urutkan',
        adaTitik: _saringan.aktif,
        saatDitekan: _aturSaringan,
      ),
    ],
    child: Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(tepi, 6, tepi, 12),
          child: TextField(
            key: const Key('cari'),
            onChanged: (v) => setState(() => _kata = v),
            textInputAction: TextInputAction.search,
            decoration: const InputDecoration(
              hintText: 'Nama, jasa, atau area kos',
              prefixIcon: Icon(Icons.search_rounded),
            ),
          ),
        ),
        SizedBox(
          height: 48,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: tepi),
            children: [
              ChoiceChip(
                label: const Text('Semua'),
                selected: _kategori == null,
                onSelected: (_) => setState(() => _kategori = null),
              ),
              for (final k in KategoriJasa.values) ...[
                const SizedBox(width: 8),
                ChoiceChip(
                  label: Text(k.nama),
                  selected: _kategori == k,
                  onSelected: (_) => setState(() => _kategori = k),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: TampilkanAsync(
            nilai: ref.watch(penyediaDekatProvider),
            cobaLagi: () => ref.invalidate(semuaPenyediaProvider),
            data: (semua) {
              final hasil = saringPenyedia(
                semua,
                kata: _kata,
                kategori: _kategori,
                saringan: _saringan,
              );
              if (hasil.isEmpty) {
                return KeadaanKosong(
                  ikon: _kategori?.ikon ?? Icons.search_off_rounded,
                  judul: 'Belum ada yang cocok',
                  isi: 'Coba perluas jaraknya atau pilih jasa lain.',
                  aksi: 'Hapus saringan',
                  saatAksi: () => setState(() {
                    _saringan = const SaringanCari();
                    _kategori = null;
                  }),
                );
              }
              return ListView.builder(
                padding: const EdgeInsets.fromLTRB(tepi, 6, tepi, 24),
                itemCount: hasil.length,
                addRepaintBoundaries: false,
                findChildIndexCallback: (k) {
                  final i = hasil.indexWhere(
                    (d) => ValueKey(d.penyedia.id) == k,
                  );
                  return i < 0 ? null : i;
                },
                itemBuilder: (_, i) => PindahHalus(
                  key: ValueKey(hasil[i].penyedia.id),
                  versi: Object.hashAll([for (final d in hasil) d.penyedia.id]),
                  child: KartuPenyedia(
                    data: hasil[i],
                    asal: 'cari',
                    kategori: _kategori,
                    ulangDari: widget.ulangDari,
                  ),
                ),
              );
            },
          ),
        ),
      ],
    ),
  );
}

class _LembarSaringan extends StatefulWidget {
  const new(this.awal);

  final SaringanCari awal;

  @override
  State<_LembarSaringan> createState() => _LembarSaringanState();
}

class _LembarSaringanState extends State<_LembarSaringan> {
  late double? _jarak = widget.awal.jarakMaks;
  late bool _siap = widget.awal.hanyaSiap;
  late Urutan _urutan = widget.awal.urutan;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text('Jarak dari kosmu', style: context.teks.titleMedium),
      const SizedBox(height: 10),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final j in const [null, 0.5, 1.0, 3.0])
            ChoiceChip(
              label: Text(
                j == null
                    ? 'Semua'
                    : '≤ ${jarakTeks(j).replaceFirst('± ', '')}',
              ),
              selected: _jarak == j,
              onSelected: (_) => setState(() => _jarak = j),
            ),
        ],
      ),
      const SizedBox(height: 22),
      Text('Urutkan', style: context.teks.titleMedium),
      const SizedBox(height: 10),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final u in Urutan.values)
            ChoiceChip(
              label: Text(u.label),
              selected: _urutan == u,
              onSelected: (_) => setState(() => _urutan = u),
            ),
        ],
      ),
      const SizedBox(height: 12),
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        value: _siap,
        onChanged: (v) => setState(() => _siap = v),
        title: Text(
          'Hanya yang siap terima pesanan',
          style: context.teks.titleSmall,
        ),
      ),
      const SizedBox(height: 14),
      TombolUtama(
        label: 'Terapkan',
        saatDitekan: () => context.pop(
          SaringanCari(jarakMaks: _jarak, hanyaSiap: _siap, urutan: _urutan),
        ),
      ),
    ],
  );
}
