import 'package:fintrack/core/constants/app_strings.dart';
import 'package:intl/intl.dart';

/// Utility class untuk format tanggal dalam Bahasa Indonesia.
///
/// Contoh penggunaan:
/// ```dart
/// DateFormatter.formatFull(DateTime.now()); // "Senin, 15 Januari 2024"
/// DateFormatter.formatShort(DateTime.now()); // "15 Jan 2024"
/// ```
abstract class DateFormatter {
  /// "Senin, 15 Januari 2024"
  static String formatFull(DateTime date) {
    return DateFormat('EEEE, d MMMM yyyy', 'id_ID').format(date);
  }

  /// "15 Jan 2024"
  static String formatShort(DateTime date) {
    return DateFormat('d MMM yyyy', 'id_ID').format(date);
  }

  /// "15 Januari 2024"
  static String formatMedium(DateTime date) {
    return DateFormat('d MMMM yyyy', 'id_ID').format(date);
  }

  /// "Januari 2024"
  static String formatMonthYear(DateTime date) {
    return DateFormat('MMMM yyyy', 'id_ID').format(date);
  }

  /// "15/01/2024"
  static String formatNumeric(DateTime date) {
    return DateFormat('dd/MM/yyyy').format(date);
  }

  /// Cek apakah tanggal adalah hari ini
  static bool isToday(DateTime date) {
    final now = DateTime.now();
    return date.year == now.year &&
        date.month == now.month &&
        date.day == now.day;
  }

  /// Cek apakah tanggal adalah kemarin
  static bool isYesterday(DateTime date) {
    final yesterday = DateTime.now().subtract(const Duration(days: 1));
    return date.year == yesterday.year &&
        date.month == yesterday.month &&
        date.day == yesterday.day;
  }

  /// Format relatif: "Hari ini", "Kemarin", atau tanggal
  static String formatRelative(DateTime date) {
    if (isToday(date)) return AppStrings.today;
    if (isYesterday(date)) return AppStrings.yesterday;
    return formatShort(date);
  }
}
