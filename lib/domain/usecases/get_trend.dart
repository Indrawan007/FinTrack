import 'package:fintrack/core/constants/app_enums.dart';
import 'package:fintrack/core/utils/extensions.dart';
import 'package:fintrack/domain/repositories/transaction_repository.dart';

import '../entities/trend_entity.dart';

/// Use case untuk mendapatkan data trend keuangan.
///
/// **PERUBAHAN LOGIC:**
/// - Weekly  → 7 hari terakhir (termasuk hari ini)
/// - Monthly → Minggu-minggu dari awal bulan ini sampai hari ini
/// - Yearly  → Bulan-bulan dari Januari sampai bulan ini
///
/// Tidak lagi menampilkan periode masa depan yang kosong.
class GetTrend {
  final TransactionRepository _repository;

  GetTrend(this._repository);

  /// Mendapatkan data trend sesuai [dateRange].
  Future<List<TrendPoint>> call(DateRange dateRange) async {
    switch (dateRange) {
      case DateRange.weekly:
        return _getWeeklyTrend();
      case DateRange.monthly:
        return _getMonthlyTrend();
      case DateRange.yearly:
        return _getYearlyTrend();
      default:
        return _getMonthlyTrend();
    }
  }

  /// **Weekly**: 7 hari terakhir sampai hari ini.
  ///
  /// Contoh (hari ini 4 Agustus):
  /// - 29 Jul, 30 Jul, 31 Jul, 1 Agu, 2 Agu, 3 Agu, 4 Agu
  Future<List<TrendPoint>> _getWeeklyTrend() async {
    final now = DateTime.now();
    final points = <TrendPoint>[];

    for (int i = 6; i >= 0; i--) {
      final day = now.subtract(Duration(days: i));
      final start = day.startOfDay;
      final end = day.endOfDay;

      final results = await Future.wait([
        _repository.getTotalIncome(startDate: start, endDate: end),
        _repository.getTotalExpense(startDate: start, endDate: end),
      ]);

      points.add(TrendPoint(
        date: start,
        income: results[0],
        expense: results[1],
      ));
    }

    return points;
  }

  /// **Monthly**: Minggu-minggu dari awal bulan ini sampai hari ini.
  ///
  /// Contoh (hari ini 4 Agustus):
  /// - Hanya Minggu 1 Agustus (karena baru minggu pertama)
  ///
  /// Contoh (hari ini 20 Agustus):
  /// - Minggu 1, Minggu 2, Minggu 3 (Minggu 4 belum sampai)
  Future<List<TrendPoint>> _getMonthlyTrend() async {
    final now = DateTime.now();
    final points = <TrendPoint>[];

    // Tentukan awal bulan
    final firstDayOfMonth = DateTime(now.year, now.month, 1);

    // Hitung berapa minggu yang sudah berlalu di bulan ini
    // Minggu ke-1 = tanggal 1-7
    // Minggu ke-2 = tanggal 8-14
    // Minggu ke-3 = tanggal 15-21
    // Minggu ke-4 = tanggal 22-akhir bulan
    final currentWeekOfMonth = ((now.day - 1) / 7).floor() + 1;

    for (int weekNum = 1; weekNum <= currentWeekOfMonth; weekNum++) {
      // Hitung tanggal awal & akhir minggu ini
      final weekStartDay = (weekNum - 1) * 7 + 1;
      var weekEndDay = weekNum * 7;

      // Batasi akhir minggu terakhir di hari ini (jangan masa depan)
      final start = DateTime(now.year, now.month, weekStartDay);
      var end = DateTime(now.year, now.month, weekEndDay, 23, 59, 59);

      // Jika minggu terakhir dan belum sampai hari ke-7,
      // batasi end di hari ini
      if (end.isAfter(now)) {
        end = now.endOfDay;
      }

      final results = await Future.wait([
        _repository.getTotalIncome(startDate: start, endDate: end),
        _repository.getTotalExpense(startDate: start, endDate: end),
      ]);

      points.add(TrendPoint(
        date: start,
        income: results[0],
        expense: results[1],
      ));
    }

    return points;
  }

  /// **Yearly**: Bulan-bulan dari Januari sampai bulan ini.
  ///
  /// Contoh (sekarang Agustus 2025):
  /// - Jan, Feb, Mar, Apr, Mei, Jun, Jul, Agu (8 bulan)
  ///
  /// Bulan-bulan yang akan datang (Sep-Des) tidak ditampilkan.
  Future<List<TrendPoint>> _getYearlyTrend() async {
    final now = DateTime.now();
    final points = <TrendPoint>[];

    // Loop dari Januari sampai bulan ini
    for (int month = 1; month <= now.month; month++) {
      final start = DateTime(now.year, month, 1);

      // Untuk bulan berjalan: end = hari ini
      // Untuk bulan lampau: end = akhir bulan
      DateTime end;
      if (month == now.month) {
        end = now.endOfDay;
      } else {
        end = DateTime(now.year, month + 1, 0, 23, 59, 59);
      }

      final results = await Future.wait([
        _repository.getTotalIncome(startDate: start, endDate: end),
        _repository.getTotalExpense(startDate: start, endDate: end),
      ]);

      points.add(TrendPoint(
        date: start,
        income: results[0],
        expense: results[1],
      ));
    }

    return points;
  }
}
