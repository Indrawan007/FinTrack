import 'package:fintrack/core/constants/app_enums.dart';
import 'package:fintrack/core/utils/extensions.dart';
import 'package:fintrack/domain/repositories/transaction_repository.dart';

import '../entites/trend_entity.dart';

/// Use case untuk mendapatkan data trend keuangan.
///
/// Mengagregasi data transaksi menjadi titik-titik trend
/// berdasarkan [DateRange] yang dipilih.
///
/// - [DateRange.weekly]  → 7 hari terakhir (per hari)
/// - [DateRange.monthly] → 4 minggu terakhir (per minggu)
/// - [DateRange.yearly]  → 12 bulan terakhir (per bulan)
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

  /// Trend harian: 7 hari terakhir.
  Future<List<TrendPoint>> _getWeeklyTrend() async {
    final now = DateTime.now();
    final points = <TrendPoint>[];

    for (int i = 6; i >= 0; i--) {
      final day = now.subtract(Duration(days: i));
      final start = day.startOfDay;
      final end = day.endOfDay;

      // Jalankan query paralel untuk performa optimal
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

  /// Trend mingguan: 4 minggu terakhir.
  Future<List<TrendPoint>> _getMonthlyTrend() async {
    final now = DateTime.now();
    final points = <TrendPoint>[];

    for (int i = 3; i >= 0; i--) {
      final weekStart = now.subtract(Duration(days: i * 7)).startOfWeek;
      final weekEnd = weekStart.add(const Duration(days: 6)).endOfDay;

      final results = await Future.wait([
        _repository.getTotalIncome(startDate: weekStart, endDate: weekEnd),
        _repository.getTotalExpense(startDate: weekStart, endDate: weekEnd),
      ]);

      points.add(TrendPoint(
        date: weekStart,
        income: results[0],
        expense: results[1],
      ));
    }

    return points;
  }

  /// Trend bulanan: 12 bulan terakhir.
  Future<List<TrendPoint>> _getYearlyTrend() async {
    final now = DateTime.now();
    final points = <TrendPoint>[];

    for (int i = 11; i >= 0; i--) {
      // Hitung bulan mundur dari bulan ini
      int month = now.month - i;
      int year = now.year;

      while (month <= 0) {
        month += 12;
        year -= 1;
      }

      final start = DateTime(year, month, 1);
      final end = DateTime(year, month + 1, 0, 23, 59, 59);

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
