/// Jenis bantuan yang bisa dipesan, lengkap dengan aturan tarif dari DoIt.
enum KategoriJasa {
  antarJemput(
    nama: 'Antar Jemput',
    ringkas: 'Diantar atau dijemput teman kos',
    satuan: 'km',
    labelJumlah: 'Perkiraan jarak',
    tarifDasar: 5000,
    hargaMin: 2000,
    hargaMaks: 4000,
    hargaTengah: 3000,
    langkah: 0.5,
    maks: 20,
    bisaDikoreksi: true,
    butuhTujuan: true,
  ),
  laundry(
    nama: 'Laundry',
    ringkas: 'Cuci, kering, dan lipat',
    satuan: 'kg',
    labelJumlah: 'Perkiraan berat',
    tarifDasar: 3000,
    hargaMin: 4000,
    hargaMaks: 8000,
    hargaTengah: 6000,
    langkah: 0.5,
    maks: 15,
    bisaDikoreksi: true,
  ),
  masak(
    nama: 'Jasa Masak',
    ringkas: 'Masakan rumahan harga anak kos',
    satuan: 'porsi',
    labelJumlah: 'Jumlah porsi',
    tarifDasar: 4000,
    hargaMin: 8000,
    hargaMaks: 20000,
    hargaTengah: 12000,
    langkah: 1,
    maks: 10,
  );

  new({
    required this.nama,
    required this.ringkas,
    required this.satuan,
    required this.labelJumlah,
    required this.tarifDasar,
    required this.hargaMin,
    required this.hargaMaks,
    required this.hargaTengah,
    required this.langkah,
    required this.maks,
    this.bisaDikoreksi = false,
    this.butuhTujuan = false,
  });

  final String nama;
  final String ringkas;
  final String satuan;
  final String labelJumlah;
  final int tarifDasar;
  final int hargaMin;
  final int hargaMaks;
  final int hargaTengah;

  /// Kelipatan jumlah di form.
  final double langkah;
  final double maks;

  /// Jumlah porsi sudah pasti sejak awal, jadi Jasa Masak tidak dikoreksi.
  final bool bisaDikoreksi;
  final bool butuhTujuan;

  /// Tarif Dasar + Harga Satuan × jumlah, dibulatkan ke ratusan terdekat.
  int hitungBiaya({required int hargaSatuan, required double jumlah}) =>
      ((tarifDasar + hargaSatuan * jumlah) / 100).round() * 100;

  bool hargaDalamRentang(int harga) => harga >= hargaMin && harga <= hargaMaks;
}
