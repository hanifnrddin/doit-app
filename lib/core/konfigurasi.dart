/// Pengaturan saat build, diisi lewat `--dart-define`.
///
/// Bawaannya mode demo: app berjalan penuh tanpa Firebase dan tanpa internet
/// (kecuali gambar peta).
abstract final class Konfigurasi {
  static const backend = String.fromEnvironment(
    'DOIT_BACKEND',
    defaultValue: 'demo',
  );

  static const alamatWorker = String.fromEnvironment('DOIT_WORKER_URL');

  static const googleServerClientId = String.fromEnvironment(
    'DOIT_GOOGLE_SERVER_CLIENT_ID',
  );

  /// Ganti ke penyedia tile lain sebelum pemakaian besar. Server publik OSM
  /// hanya untuk pemakaian wajar.
  static const alamatPeta = String.fromEnvironment(
    'DOIT_PETA_URL',
    defaultValue: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
  );

  static const idAplikasi = 'id.doit.doit_app';

  static bool get demo => backend != 'firebase';
}
