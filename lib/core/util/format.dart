import 'package:intl/intl.dart';

String rupiah(num nilai) => NumberFormat.currency(
  locale: 'id_ID',
  symbol: 'Rp',
  decimalDigits: 0,
).format(nilai);

/// "3", "4,5": tanpa nol di belakang koma.
String angka(num nilai) => NumberFormat('#,##0.##', 'id_ID').format(nilai);

/// Jarak selalu ditulis sebagai perkiraan karena tidak mengikuti jalan.
String jarakTeks(double km) {
  if (km < 0.1) return '± 100 m';
  if (km < 1) return '± ${(km * 10).round() * 100} m';
  return '± ${NumberFormat('0.0', 'id_ID').format(km)} km';
}

String tanggalJam(DateTime w) =>
    DateFormat("EEE, d MMM 'pukul' HH.mm", 'id_ID').format(w);

String jamMenit(DateTime w) => DateFormat('HH.mm', 'id_ID').format(w);

String tanggal(DateTime w) => DateFormat('d MMM yyyy', 'id_ID').format(w);

bool _hariSama(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

/// "Baru saja", "5 menit lalu", "14.30", "Kemarin", atau tanggal.
String waktuRelatif(DateTime w, DateTime sekarang) {
  final selisih = sekarang.difference(w);
  if (selisih.inMinutes < 1) return 'Baru saja';
  if (selisih.inMinutes < 60) return '${selisih.inMinutes} menit lalu';
  if (_hariSama(w, sekarang)) return jamMenit(w);
  if (_hariSama(w, sekarang.subtract(const Duration(days: 1)))) {
    return 'Kemarin';
  }
  return DateFormat('d MMM', 'id_ID').format(w);
}
