import 'package:doit_app/core/util/galat.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

/// Mengambil posisi perangkat satu kali. Tidak pernah melacak.
abstract interface class LokasiPerangkat {
  Future<LatLng> ambil();
}

class LokasiGps implements LokasiPerangkat {
  const new();

  @override
  Future<LatLng> ambil() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw const GalatDoIt('GPS mati. Nyalakan dulu, atau geser petanya.');
    }
    var izin = await Geolocator.checkPermission();
    if (izin == LocationPermission.denied) {
      izin = await Geolocator.requestPermission();
    }
    if (izin == LocationPermission.denied ||
        izin == LocationPermission.deniedForever) {
      throw const GalatDoIt(
        'Izin lokasi belum diberikan. Kamu tetap bisa menggeser petanya.',
      );
    }
    final p = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        timeLimit: Duration(seconds: 15),
      ),
    );
    return LatLng(p.latitude, p.longitude);
  }
}

final lokasiPerangkatProvider = Provider<LokasiPerangkat>(
  (ref) => const LokasiGps(),
);
