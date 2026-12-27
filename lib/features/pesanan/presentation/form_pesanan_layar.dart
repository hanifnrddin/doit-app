import 'dart:async';

import 'package:doit_app/core/tema/tema.dart';
import 'package:doit_app/core/tema/warna.dart';
import 'package:doit_app/core/util/format.dart';
import 'package:doit_app/core/util/waktu.dart';
import 'package:doit_app/core/widget/dasar.dart';
import 'package:doit_app/features/akun/data/akun_repository.dart';
import 'package:doit_app/features/foto/presentation/avatar.dart';
import 'package:doit_app/features/lokasi/domain/titik_lokasi.dart';
import 'package:doit_app/features/lokasi/presentation/pilih_lokasi_layar.dart';
import 'package:doit_app/features/pengaturan/data/pengaturan_repository.dart';
import 'package:doit_app/features/penyedia/data/penyedia_repository.dart';
import 'package:doit_app/features/penyedia/domain/penyedia.dart';
import 'package:doit_app/features/pesanan/data/pesanan_repository.dart';
import 'package:doit_app/features/pesanan/domain/kategori_jasa.dart';
import 'package:doit_app/features/pesanan/domain/pesanan.dart';
import 'package:doit_app/features/pesanan/domain/tarif.dart';
import 'package:doit_app/features/pesanan/presentation/gaya_pesanan.dart';
import 'package:doit_app/features/pesanan/presentation/pengatur_jumlah.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

class FormPesananLayar extends ConsumerWidget {
  const new({
    required this.penyediaId,
    this.kategori,
    this.ulangDari,
    super.key,
  });

  final String penyediaId;
  final KategoriJasa? kategori;
  final String? ulangDari;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final penyedia = ref.watch(penyediaProvider(penyediaId));
    final lama = ulangDari == null
        ? null
        : ref.watch(pesananProvider(ulangDari!)).value;
    return switch (penyedia) {
      AsyncValue(value: final Penyedia p) => _Form(
        penyedia: p,
        awal: p.harga.containsKey(kategori) ? kategori! : p.harga.keys.first,
        lama: lama,
      ),
      _ => LayarDoIt(
        judul: 'Buat pesanan',
        child: TampilkanAsync(
          nilai: penyedia,
          data: (_) => const KeadaanKosong(
            ikon: Icons.person_off_outlined,
            judul: 'Penyedia tidak ditemukan',
            isi: 'Pilih Penyedia lain untuk pesananmu.',
          ),
        ),
      ),
    };
  }
}

class _Form extends ConsumerStatefulWidget {
  const new({required this.penyedia, required this.awal, this.lama});

  final Penyedia penyedia;
  final KategoriJasa awal;

  /// Pesanan gagal yang detailnya dipakai ulang.
  final Pesanan? lama;

  @override
  ConsumerState<_Form> createState() => _FormState();
}

class _FormState extends ConsumerState<_Form> with AksiLayar {
  late KategoriJasa _kategori = widget.awal;
  late double _jumlah = widget.lama?.kategori == widget.awal
      ? widget.lama!.jumlah
      : (widget.awal == KategoriJasa.masak ? 1 : 2);
  late TitikLokasi? _lokasi =
      widget.lama?.lokasi ?? ref.read(penggunaProvider).value?.kos;
  late TitikLokasi? _tujuan = widget.lama?.tujuan;
  late final _catatan = TextEditingController(text: widget.lama?.catatan);
  DateTime? _jadwal;
  bool _dicoba = false;

  @override
  void dispose() {
    _catatan.dispose();
    super.dispose();
  }

  int get _harga => widget.penyedia.harga[_kategori]!;
  int get _tarifDasar => ref.read(tarifProvider)[_kategori]!.tarifDasar;
  int get _biaya => hitungBiaya(
    tarifDasar: _tarifDasar,
    hargaSatuan: _harga,
    jumlah: _jumlah,
  );

  void _hitungJarak() {
    final a = _lokasi;
    final b = _tujuan;
    if (_kategori.butuhTujuan && a != null && b != null) {
      _jumlah = perkiraanKmPerjalanan(a, b).clamp(1, _kategori.maks);
    }
  }

  Future<void> _pilihJadwal() async {
    final kini = ref.read(jamProvider)();
    final hari = await showDatePicker(
      context: context,
      initialDate: _jadwal ?? kini,
      firstDate: DateTime(kini.year, kini.month, kini.day),
      lastDate: kini.add(const Duration(days: 30)),
      helpText: 'Pilih tanggal',
    );
    if (hari == null || !mounted) return;
    final jam = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(
        _jadwal ?? kini.add(const Duration(hours: 1)),
      ),
      helpText: 'Pilih jam',
    );
    if (jam == null || !mounted) return;
    final pilihan = DateTime(
      hari.year,
      hari.month,
      hari.day,
      jam.hour,
      jam.minute,
    );
    if (!pilihan.isAfter(ref.read(jamProvider)())) {
      tampilkanPesan(context, 'Pilih jam yang belum lewat.');
      return;
    }
    setState(() => _jadwal = pilihan);
  }

  Future<void> _pesan() async {
    setState(() => _dicoba = true);
    final lokasi = _lokasi;
    if (lokasi == null || (_kategori.butuhTujuan && _tujuan == null)) return;
    final pelanggan = ref.read(penggunaProvider).value!;
    String? id;
    final berhasil = await jalankan(() async {
      id = await ref
          .read(pesananRepositoryProvider)
          .buat(
            pelanggan,
            DraftPesanan(
              penyedia: widget.penyedia,
              kategori: _kategori,
              jumlah: _jumlah,
              lokasi: lokasi,
              tujuan: _tujuan,
              jadwal: _jadwal,
              catatan: _catatan.text,
            ),
            pesananLain:
                ref.read(pesananSayaProvider).value ?? const <Pesanan>[],
          );
    });
    if (berhasil && mounted) {
      context.go('/pesanan');
      unawaited(context.push('/detail/$id'));
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(tarifProvider);
    final w = context.warna;
    final p = widget.penyedia;
    return LayarDoIt(
      judul: 'Buat pesanan',
      bawah: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: Text('Estimasi biaya', style: context.teks.bodyMedium),
              ),
              Text(
                rupiah(_biaya),
                key: const Key('estimasi'),
                style: context.teks.headlineSmall,
              ),
            ],
          ),
          const SizedBox(height: 10),
          TombolUtama(label: 'Pesan', sibuk: sibuk, saatDitekan: _pesan),
        ],
      ),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(tepi, 8, tepi, 24),
        children: [
          Row(
            children: [
              AvatarDoIt(nama: p.nama, fotoId: p.fotoId),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(p.nama, style: context.teks.titleMedium),
                    BintangRating(rating: p.rating, jumlah: p.jumlahUlasan),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          if (p.harga.length > 1) ...[
            Wrap(
              spacing: 8,
              children: [
                for (final k in p.harga.keys)
                  ChoiceChip(
                    label: Text(k.nama),
                    selected: k == _kategori,
                    onSelected: (_) => setState(() {
                      _kategori = k;
                      _jumlah = k == KategoriJasa.masak ? 1 : 2;
                      _hitungJarak();
                    }),
                  ),
              ],
            ),
            const SizedBox(height: 18),
          ] else ...[
            Row(
              children: [
                Icon(_kategori.ikon, color: w.aksen),
                const SizedBox(width: 10),
                Text(_kategori.nama, style: context.teks.titleLarge),
              ],
            ),
            const SizedBox(height: 14),
          ],
          KolomLokasi(
            label: switch (_kategori) {
              KategoriJasa.antarJemput => 'Dijemput di',
              KategoriJasa.laundry => 'Cucian diambil di',
              KategoriJasa.masak => 'Diantar ke',
            },
            nilai: _lokasi,
            galat: _dicoba && _lokasi == null ? 'Pilih lokasinya dulu' : null,
            saatBerubah: (t) => setState(() {
              _lokasi = t;
              _hitungJarak();
            }),
          ),
          if (_kategori.butuhTujuan) ...[
            const SizedBox(height: 14),
            KolomLokasi(
              key: const Key('tujuan'),
              label: 'Tujuan',
              nilai: _tujuan,
              galat: _dicoba && _tujuan == null ? 'Pilih tujuannya dulu' : null,
              saatBerubah: (t) => setState(() {
                _tujuan = t;
                _hitungJarak();
              }),
            ),
          ],
          const SizedBox(height: 14),
          KartuDoIt(
            child: PengaturJumlah(
              kategori: _kategori,
              jumlah: _jumlah,
              keterangan: _kategori.butuhTujuan
                  ? 'Terisi otomatis dari titik jemput dan tujuan'
                  : (_kategori.bisaDikoreksi
                        ? 'Kira-kira saja, nanti ditimbang'
                        : null),
              saatBerubah: (v) => setState(() => _jumlah = v),
            ),
          ),
          const JudulBagian('Jadwal'),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ChoiceChip(
                label: const Text('Secepatnya'),
                selected: _jadwal == null,
                onSelected: (_) => setState(() => _jadwal = null),
              ),
              ChoiceChip(
                label: Text(
                  _jadwal == null ? 'Pilih waktu' : tanggalJam(_jadwal!),
                ),
                selected: _jadwal != null,
                onSelected: (_) => _pilihJadwal(),
              ),
            ],
          ),
          const JudulBagian('Catatan'),
          TextField(
            key: const Key('catatan'),
            controller: _catatan,
            maxLines: 3,
            maxLength: 300,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(
              hintText: switch (_kategori) {
                KategoriJasa.antarJemput => 'Misalnya bawa satu koper kecil',
                KategoriJasa.laundry => 'Misalnya kemeja putih dipisah',
                KategoriJasa.masak => 'Misalnya jangan terlalu pedas',
              },
            ),
          ),
          const SizedBox(height: 8),
          KartuDoIt(
            child: Column(
              children: [
                BarisRincian('Tarif dasar', rupiah(_tarifDasar)),
                BarisRincian(
                  '${angka(_jumlah)} ${_kategori.satuan} × ${rupiah(_harga)}',
                  rupiah(_biaya - _tarifDasar),
                ),
                const Divider(height: 18),
                BarisRincian('Estimasi biaya', rupiah(_biaya), tebal: true),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'Kamu bayar setelah pesanan mulai dikerjakan. Kalau jumlahnya '
            'berubah dan biayanya naik, kamu diminta menyetujui dulu.',
            style: context.teks.bodySmall,
          ),
        ],
      ),
    );
  }
}
