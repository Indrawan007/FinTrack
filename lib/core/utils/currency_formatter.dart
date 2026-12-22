import 'package:intl/intl.dart';

/// Utility class untuk format mata uang Rupiah.
///
/// Contoh penggunaan:
/// ```dart
/// CurrencyFormatter.format(1500000); // "Rp 1.500.000"
/// CurrencyFormatter.formatCompact(1500000); // "Rp 1,5 jt"
/// ```
abstract class CurrencyFormatter {
  static final _formatter = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );

  static final _compactFormatter = NumberFormat.compactCurrency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 1,
  );

  /// Format angka menjadi format Rupiah penuh.
  /// [amount] = 1500000 → "Rp 1.500.000"
  ///
  /// Menerima [num] agar nominal `int` (rupiah utuh) bisa langsung
  /// diformat tanpa konversi.
  static String format(num amount) {
    return _formatter.format(amount);
  }

  /// Format angka menjadi format Rupiah ringkas.
  /// [amount] = 1500000 → "Rp 1,5 jt"
  static String formatCompact(num amount) {
    return _compactFormatter.format(amount);
  }

  /// Parse string format Rupiah kembali ke nominal rupiah utuh.
  /// "1.500.000" → 1500000
  static int parse(String formatted) {
    final cleaned = formatted.replaceAll(RegExp(r'[^0-9]'), '');
    return int.tryParse(cleaned) ?? 0;
  }
}
