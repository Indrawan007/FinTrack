import 'package:fintrack/core/constants/app_colors.dart';
import 'package:fintrack/core/utils/currency_formatter.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';

import '../../../domain/entities/trend_entity.dart';

/// Garis, titik, dan tooltip untuk grafik trend pemasukan vs pengeluaran.
///
/// Dipisah dari `trend_line_chart.dart` supaya styling garis tidak bercampur
/// dengan pengaturan sumbu dan interaksi sentuh.
abstract class TrendLineSeries {
  /// Titik data satu seri (pemasukan atau pengeluaran).
  static List<FlSpot> spots(
    List<TrendPoint> points, {
    required bool income,
  }) {
    return points
        .asMap()
        .entries
        .map(
          (e) => FlSpot(
            e.key.toDouble(),
            (income ? e.value.income : e.value.expense).toDouble(),
          ),
        )
        .toList();
  }

  /// Satu garis lengkap dengan dot, area gradient, dan penanda titik aktif.
  static LineChartBarData line({
    required List<FlSpot> spots,
    required Color color,
    required int? touchedIndex,
  }) {
    return LineChartBarData(
      spots: spots,
      isCurved: true,
      curveSmoothness: 0.3,
      color: color,
      barWidth: 2.5,
      isStrokeCapRound: true,

      // Dot pada setiap titik data
      dotData: FlDotData(
        show: true,
        getDotPainter: (spot, percent, bar, index) {
          final isActive = index == touchedIndex;
          return FlDotCirclePainter(
            radius: isActive ? 6.0 : 3.5,
            color: color,
            strokeWidth: isActive ? 2.5 : 1.5,
            strokeColor: Colors.white,
          );
        },
      ),

      // Area gradient di bawah garis
      belowBarData: BarAreaData(
        show: true,
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            color.withValues(alpha: 0.18),
            color.withValues(alpha: 0.0),
          ],
        ),
      ),
    );
  }

  /// Item tooltip untuk tiap seri yang disentuh (index 0 = pemasukan).
  static List<LineTooltipItem> tooltipItems(List<LineBarSpot> spots) {
    return spots.map((spot) {
      final isIncome = spot.barIndex == 0;
      return LineTooltipItem(
        '${isIncome ? '▲ Masuk' : '▼ Keluar'}\n'
        '${CurrencyFormatter.formatCompact(spot.y)}',
        TextStyle(
          color: isIncome ? AppColors.income : AppColors.expense,
          fontWeight: FontWeight.w600,
          fontSize: 12,
        ),
      );
    }).toList();
  }
}
