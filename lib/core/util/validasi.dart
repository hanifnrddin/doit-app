String? wajibIsi(String? nilai, String nama) =>
    (nilai ?? '').trim().isEmpty ? '$nama belum diisi' : null;

String? validasiEmail(String? nilai) {
  final teks = (nilai ?? '').trim();
  if (teks.isEmpty) return 'Email belum diisi';
  return RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(teks)
      ? null
      : 'Tulis email lengkap, misalnya nama@kampus.ac.id';
}

String? validasiSandi(String? nilai) =>
    (nilai ?? '').length < 8 ? 'Kata sandi minimal 8 karakter' : null;

/// Nomor HP Indonesia: 08xx atau 62xx, 10 sampai 14 angka.
String? validasiWa(String? nilai) {
  final teks = rapikanWa(nilai ?? '');
  if (teks.isEmpty) return 'Nomor WhatsApp belum diisi';
  return RegExp(r'^628\d{7,11}$').hasMatch(teks)
      ? null
      : 'Tulis nomor seperti 0812 3456 7890';
}

/// Menyeragamkan "0812-345", "+62 812 345" menjadi "62812345".
String rapikanWa(String nilai) {
  final angka = nilai.replaceAll(RegExp(r'\D'), '');
  if (angka.startsWith('0')) return '62${angka.substring(1)}';
  if (angka.startsWith('8')) return '62$angka';
  return angka;
}

String? validasiNim(String? nilai) {
  final teks = (nilai ?? '').trim();
  if (teks.isEmpty) return 'NIM belum diisi';
  return RegExp(r'^[A-Za-z0-9./-]{5,20}$').hasMatch(teks)
      ? null
      : 'NIM berisi 5 sampai 20 huruf atau angka';
}
