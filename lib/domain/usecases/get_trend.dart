import 'package:fintrack/core/constants/app_enums.dart';
import 'package:fintrack/core/utils/extensions.dart';
import 'package:fintrack/domain/repositories/transaction_repository.dart';

import '../entities/transaction_totals.dart';
import '../entities/trend_entity.dart';

/// Use case untuk mendapatkan data trend keuangan.
///
/// **PERUBAHAN LOGIC:**
/// - Weekly  → 7 hari terakhir (termasuk hari ini)
/// - Monthly → Minggu-minggu dari awal bulan ini sampai hari ini
/// - Yearly  → Bulan-bulan dari Januari sampai bulan ini
///
/// Tidak lagi menampilkan periode masa depan yang kosong.
///
/// **PERFORMA:** sebelumnya setiap titik trend butuh 2 query
/// (`getTotalIncome` + `getTotalExpense`), sehingga trend tahunan = 24 query.
/// Sekarang cukup **satu** query agregasi per pemanggilan, lalu bucket-nya
/// dijumlahkan di memori.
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
      case DateRange.daily:
        // Belum ada tampilan harian; pakai bulanan seperti sebelumnya.
        return _getMonthlyTrend();
    }
  }

  /// **Weekly**: 7 hari terakhir sampai hari ini.
  ///
  /// Contoh (hari ini 4 Agustus):
  /// - 29 Jul, 30 Jul, 31 Jul, 1 Agu, 2 Agu, 3 Agu, 4 Agu
  Future<List<TrendPoint>> _getWeeklyTrend() async {
    final now = DateTime.now();
    final firstDay = DateTime(now.year, now.month, now.day - 6);

    final totals = await _repository.getTotalsByDay(
      startDate: firstDay,
      endDate: now.endOfDay,
    );

    return List<TrendPoint>.generate(7, (index) {
      final day = DateTime(firstDay.year, firstDay.month, firstDay.day + index);
      final total = totals[day] ?? TransactionTotals.zero;

      return TrendPoint(
        date: day,
        income: total.income,
        expense: total.expense,
      );
    });
  }

  /// **Monthly**: minggu ke-1 sampai minggu berjalan di bulan ini.
  ///
  /// Pembagian minggu: tanggal 1-7, 8-14, 15-21, 22-... (dipotong hari ini).
  Future<List<TrendPoint>> _getMonthlyTrend() async {
    final now = DateTime.now();
    final firstDayOfMonth = DateTime(now.year, now.month, 1);

    final totals = await _repository.getTotalsByDay(
      startDate: firstDayOfMonth,
      endDate: now.endOfDay,
    );

    // Minggu ke berapa hari ini di bulan berjalan.
    final currentWeekOfMonth = ((now.day - 1) / 7).floor() + 1;
    final points = <TrendPoint>[];

    for (var weekNum = 1; weekNum <= currentWeekOfMonth; weekNum++) {
      final weekStartDay = (weekNum - 1) * 7 + 1;
      final weekEndDay = weekNum * 7;

      final start = DateTime(now.year, now.month, weekStartDay);

      // Batasi akhir minggu di hari ini (jangan masa depan).
      final rawEnd = DateTime(now.year, now.month, weekEndDay);
      final endDay = rawEnd.isAfter(now) ? now.day : weekEndDay;

      var total = TransactionTotals.zero;
      for (var day = weekStartDay; day <= endDay; day++) {
        total += totals[DateTime(now.year, now.month, day)] ??
            TransactionTotals.zero;
      }

      points.add(TrendPoint(
        date: start,
        income: total.income,
        expense: total.expense,
      ));
    }

    return points;
  }

  /// **Yearly**: Januari sampai bulan berjalan.
  Future<List<TrendPoint>> _getYearlyTrend() async {
    final now = DateTime.now();
    final startOfYear = DateTime(now.year, 1, 1);

    final totals = await _repository.getTotalsByMonth(
      startDate: startOfYear,
      endDate: now.endOfDay,
    );

    return List<TrendPoint>.generate(now.month, (index) {
      final month = index + 1;
      final key = DateTime(now.year, month, 1);
      final total = totals[key] ?? TransactionTotals.zero;

      return TrendPoint(
        date: key,
        income: total.income,
        expense: total.expense,
      );
    });
  }
}
