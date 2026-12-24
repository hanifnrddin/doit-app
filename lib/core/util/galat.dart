/// Pelanggaran aturan bisnis DoIt yang pesannya aman ditampilkan ke pengguna.
class GalatDoIt implements Exception {
  const new(this.pesan);

  final String pesan;

  @override
  String toString() => pesan;
}

/// Mengubah kesalahan apa pun menjadi kalimat yang bisa dibaca pengguna.
String pesanGalat(Object galat) => galat is GalatDoIt
    ? galat.pesan
    : 'Ada kendala. Periksa koneksimu, lalu coba lagi.';
