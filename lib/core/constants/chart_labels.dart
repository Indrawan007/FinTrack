/// Label pendek untuk sumbu chart.
///
/// Sebelumnya daftar hari/bulan disalin di `trend_axis_titles.dart` dan
/// `balance_axis_titles.dart`; kalau salah satu diubah, label kedua chart
/// jadi berbeda. Sekarang keduanya memakai daftar yang sama.
abstract class ChartLabels {
  /// Nama hari singkat, indeks 0 = Senin (sesuai `DateTime.weekday - 1`).
  static const List<String> weekdaysShort = [
    'Sen',
    'Sel',
    'Rab',
    'Kam',
    'Jum',
    'Sab',
    'Min',
  ];

  /// Nama bulan singkat, indeks 0 = Januari.
  static const List<String> monthsShort = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];
}
