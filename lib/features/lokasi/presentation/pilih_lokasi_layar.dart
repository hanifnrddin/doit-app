import 'package:doit_app/core/konfigurasi.dart';
import 'package:doit_app/core/tema/tema.dart';
import 'package:doit_app/core/tema/warna.dart';
import 'package:doit_app/core/util/validasi.dart';
import 'package:doit_app/core/widget/dasar.dart';
import 'package:doit_app/core/widget/kaca.dart';
import 'package:doit_app/demo/data_contoh.dart';
import 'package:doit_app/features/lokasi/data/lokasi_perangkat.dart';
import 'package:doit_app/features/lokasi/domain/titik_lokasi.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

typedef PermintaanLokasi = ({String judul, TitikLokasi? awal});

/// Memilih satu titik dengan menggeser peta di bawah pin. Hasilnya
/// dikembalikan lewat `context.pop`.
class PilihLokasiLayar extends ConsumerStatefulWidget {
  const new({required this.permintaan, super.key});

  final PermintaanLokasi permintaan;

  @override
  ConsumerState<PilihLokasiLayar> createState() => _PilihLokasiLayarState();
}

class _PilihLokasiLayarState extends ConsumerState<PilihLokasiLayar>
    with AksiLayar {
  final _peta = MapController();
  final _form = GlobalKey<FormState>();
  late final TitikLokasi _awal = widget.permintaan.awal ?? pusatContoh;
  late final _label = TextEditingController(
    text: widget.permintaan.awal?.label,
  );
  late final _detail = TextEditingController(
    text: widget.permintaan.awal?.detail,
  );
  late LatLng _pusat = LatLng(_awal.lat, _awal.lng);

  @override
  void dispose() {
    _peta.dispose();
    _label.dispose();
    _detail.dispose();
    super.dispose();
  }

  Future<void> _pakaiGps() => jalankan(() async {
    final posisi = await ref.read(lokasiPerangkatProvider).ambil();
    _peta.move(posisi, 17);
    setState(() => _pusat = posisi);
  });

  void _simpan() {
    if (!_form.currentState!.validate()) return;
    context.pop(
      TitikLokasi(
        lat: _pusat.latitude,
        lng: _pusat.longitude,
        label: _label.text.trim(),
        detail: _detail.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final w = context.warna;
    return LayarDoIt(
      judul: widget.permintaan.judul,
      bawah: TombolUtama(label: 'Pakai lokasi ini', saatDitekan: _simpan),
      child: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(tepi, 8, tepi, 16),
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(Sudut.besar),
              child: SizedBox(
                height: 340,
                child: Stack(
                  children: [
                    FlutterMap(
                      mapController: _peta,
                      options: MapOptions(
                        initialCenter: _pusat,
                        initialZoom: 16,
                        minZoom: 5,
                        maxZoom: 19,
                        backgroundColor: w.garis,
                        interactionOptions: const InteractionOptions(
                          flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
                        ),
                        onPositionChanged: (kamera, _) =>
                            _pusat = kamera.center,
                      ),
                      children: [
                        TileLayer(
                          urlTemplate: Konfigurasi.alamatPeta,
                          userAgentPackageName: Konfigurasi.idAplikasi,
                          errorTileCallback: (_, _, _) {},
                        ),
                        SimpleAttributionLayer.singleLink(
                          text: 'Kontributor OpenStreetMap',
                          backgroundColor: Colors.white70,
                          foregroundColor: WarnaDoIt.hitam,
                          onTap: () => launchUrl(
                            Uri.parse('https://openstreetmap.org/copyright'),
                          ),
                        ),
                      ],
                    ),
                    const IgnorePointer(
                      child: Center(
                        child: Padding(
                          padding: EdgeInsets.only(bottom: 44),
                          child: Icon(
                            Icons.location_pin,
                            size: 52,
                            color: WarnaDoIt.oranye,
                            shadows: [
                              Shadow(blurRadius: 10, color: Color(0x55000000)),
                            ],
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      right: 12,
                      top: 12,
                      child: TombolKaca(
                        ikon: Icons.my_location_rounded,
                        label: 'Pakai lokasi saya',
                        padat: true,
                        saatDitekan: _pakaiGps,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'Geser peta sampai pin tepat di lokasinya.',
              style: context.teks.bodySmall,
            ),
            const SizedBox(height: 18),
            TextFormField(
              key: const Key('lokasi-label'),
              controller: _label,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: 'Nama tempat',
                hintText: 'Misalnya Kos Melati',
              ),
              validator: (v) => wajibIsi(v, 'Nama tempat'),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _detail,
              decoration: const InputDecoration(
                labelText: 'Detail (opsional)',
                hintText: 'Kamar 12, pagar hijau',
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Kolom yang membuka [PilihLokasiLayar].
class KolomLokasi extends StatelessWidget {
  const new({
    required this.label,
    required this.nilai,
    required this.saatBerubah,
    this.galat,
    super.key,
  });

  final String label;
  final TitikLokasi? nilai;
  final ValueChanged<TitikLokasi> saatBerubah;
  final String? galat;

  @override
  Widget build(BuildContext context) {
    final w = context.warna;
    return Semantics(
      button: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () async {
          final hasil = await context.push<TitikLokasi>(
            '/lokasi',
            extra: (judul: label, awal: nilai),
          );
          if (hasil != null) saatBerubah(hasil);
        },
        child: InputDecorator(
          isEmpty: nilai == null,
          decoration: InputDecoration(
            labelText: label,
            errorText: galat,
            prefixIcon: Icon(Icons.place_outlined, color: w.aksen),
            suffixIcon: Icon(Icons.chevron_right_rounded, color: w.redup),
          ),
          child: nilai == null ? null : Text(nilai!.teks),
        ),
      ),
    );
  }
}
