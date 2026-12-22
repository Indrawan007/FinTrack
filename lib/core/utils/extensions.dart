import 'package:fintrack/core/constants/app_colors.dart';
import 'package:fintrack/core/constants/app_enums.dart';
import 'package:material_ui/material_ui.dart';

/// Extension pada [TransactionType] untuk mendapatkan
/// properti visual (warna, ikon) sesuai jenis transaksi.
extension TransactionTypeExtension on TransactionType {
  /// Warna yang merepresentasikan jenis transaksi.
  Color get color {
    switch (this) {
      case TransactionType.income:
        return AppColors.income;
      case TransactionType.expense:
        return AppColors.expense;
    }
  }

  /// Ikon yang merepresentasikan jenis transaksi.
  IconData get icon {
    switch (this) {
      case TransactionType.income:
        return Icons.arrow_downward_rounded;
      case TransactionType.expense:
        return Icons.arrow_upward_rounded;
    }
  }

  /// Prefix untuk display amount (+/-)
  String get prefix {
    switch (this) {
      case TransactionType.income:
        return '+';
      case TransactionType.expense:
        return '-';
    }
  }
}

/// Extension pada [DateTime] untuk operasi tanggal yang umum.
extension DateTimeExtension on DateTime {
  /// Mendapatkan awal hari (00:00:00)
  DateTime get startOfDay => DateTime(year, month, day);

  /// Mendapatkan akhir hari (23:59:59)
  DateTime get endOfDay => DateTime(year, month, day, 23, 59, 59);

  /// Mendapatkan awal bulan
  DateTime get startOfMonth => DateTime(year, month, 1);

  /// Mendapatkan akhir bulan
  DateTime get endOfMonth => DateTime(year, month + 1, 0, 23, 59, 59);

  /// Mendapatkan awal minggu (Senin)
  DateTime get startOfWeek {
    final daysToSubtract = weekday - 1;
    return subtract(Duration(days: daysToSubtract)).startOfDay;
  }

  /// Menambah [months] bulan dengan hari di-clamp ke akhir bulan tujuan.
  ///
  /// Konstruktor `DateTime` menggeser hari yang tidak ada ke bulan
  /// berikutnya: 31 Januari + 3 bulan menjadi 3 Mei, padahal maksudnya
  /// 30 April. Helper ini menjaga hasilnya tetap di bulan tujuan
  /// (29 Feb + 12 bulan menjadi 28 Feb, bukan 1 Mar).
  DateTime addMonthsClamped(int months) {
    final monthIndex = year * 12 + (month - 1) + months;
    final targetYear = monthIndex ~/ 12;
    final targetMonth = monthIndex % 12 + 1;
    final lastDayOfMonth = DateTime(targetYear, targetMonth + 1, 0).day;
    final targetDay = day <= lastDayOfMonth ? day : lastDayOfMonth;
    return DateTime(targetYear, targetMonth, targetDay);
  }
}

/// Extension pada [String] untuk validasi input.
extension StringValidation on String {
  /// Apakah string berisi nominal uang yang valid (> 0).
  ///
  /// Mendukung pemisah ribuan, mis. `"1.500.000"` atau `"1500000"`.
  /// Versi sebelumnya mempertahankan titik sehingga `"1.500.000"`
  /// dianggap tidak valid.
  bool get isValidAmount {
    final cleaned = replaceAll('.', '').replaceAll(',', '').trim();
    final parsed = double.tryParse(cleaned);
    return parsed != null && parsed > 0;
  }
}
