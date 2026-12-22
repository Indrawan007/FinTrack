import 'package:fintrack/core/constants/app_colors.dart';
import 'package:fintrack/core/utils/currency_formatter.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';

import '../../../domain/entities/trend_entity.dart';

/// Group bar & rod untuk grafik batang pemasukan vs pengeluaran.
abstract class BalanceBarSeries {
  /// Dua rod berdampingan (pemasukan, pengeluaran) untuk setiap periode.
  static List<BarChartGroupData> groups(
    List<TrendPoint> points, {
    required int touchedGroupIndex,
  }) {
    return points.asMap().entries.map((entry) {
      final index = entry.key;
      final point = entry.value;
      final isTouched = index == touchedGroupIndex;

      return BarChartGroupData(
        x: index,
        groupVertically: false,
        barsSpace: 4,
        barRods: [
          rod(
            value: point.income.toDouble(),
            color: AppColors.income,
            isTouched: isTouched,
          ),
          rod(
            value: point.expense.toDouble(),
            color: AppColors.expense,
            isTouched: isTouched,
          ),
        ],
        showingTooltipIndicators: isTouched ? [0, 1] : [],
      );
    }).toList();
  }

  /// Satu batang: warna lebih pekat saat group-nya disentuh.
  static BarChartRodData rod({
    required double value,
    required Color color,
    required bool isTouched,
  }) {
    return BarChartRodData(
      toY: value,
      color: color.withValues(alpha: isTouched ? 1.0 : 0.72),
      width: 12,
      borderRadius: const BorderRadius.vertical(
        top: Radius.circular(5),
      ),
      gradient: LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          color.withValues(alpha: isTouched ? 1.0 : 0.85),
          color.withValues(alpha: isTouched ? 0.85 : 0.65),
        ],
      ),
    );
  }

  /// Item tooltip untuk batang yang disentuh (index 0 = pemasukan).
  static BarTooltipItem tooltipItem({
    required BarChartRodData rod,
    required int rodIndex,
  }) {
    final isIncome = rodIndex == 0;
    return BarTooltipItem(
      '${isIncome ? '▲ Masuk' : '▼ Keluar'}\n'
      '${CurrencyFormatter.formatCompact(rod.toY)}',
      TextStyle(
        color: isIncome ? AppColors.income : AppColors.expense,
        fontWeight: FontWeight.w600,
        fontSize: 11,
      ),
    );
  }
}
