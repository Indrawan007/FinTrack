import 'package:fintrack/core/constants/app_colors.dart';
import 'package:fintrack/core/constants/app_enums.dart';
import 'package:fintrack/core/utils/currency_formatter.dart';
import 'package:fintrack/core/utils/date_formatter.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../../domain/entites/trend_entity.dart';

/// Widget Line Chart untuk menampilkan trend income vs expense.
///
/// Menampilkan dua garis:
/// - 🟢 Hijau = Pemasukan (income)
/// - 🔴 Merah = Pengeluaran (expense)
///
/// Mendukung tooltip interaktif saat user touch titik data.
class TrendLineChart extends StatefulWidget {
  final List<TrendPoint> points;
  final DateRange dateRange;
  final double maxValue;

  const TrendLineChart({
    super.key,
    required this.points,
    required this.dateRange,
    required this.maxValue,
  });

  @override
  State<TrendLineChart> createState() => _TrendLineChartState();
}

class _TrendLineChartState extends State<TrendLineChart> {
  int? _touchedIndex;

  @override
  Widget build(BuildContext context) {
    if (widget.points.isEmpty) {
      return const Center(child: Text('Tidak ada data'));
    }

    return LineChart(
      _buildChartData(context),
      duration: const Duration(milliseconds: 300),
    );
  }

  LineChartData _buildChartData(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final gridColor = isDark ? AppColors.darkBorder : AppColors.lightBorder;
    final labelColor =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;

    return LineChartData(
      // ── Touch Interaction ──
      lineTouchData: LineTouchData(
        touchCallback: (event, response) {
          if (event is FlTapUpEvent || event is FlLongPressEnd) {
            setState(() => _touchedIndex = null);
            return;
          }
          if (response?.lineBarSpots != null) {
            setState(() {
              _touchedIndex = response!.lineBarSpots!.first.spotIndex;
            });
          }
        },
        touchTooltipData: LineTouchTooltipData(
          getTooltipColor: (_) =>
              isDark ? AppColors.darkSurface : AppColors.lightSurface,
          tooltipBorder: BorderSide(
            color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
          ),
          getTooltipItems: (spots) => spots.map((spot) {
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
          }).toList(),
        ),
      ),

      // ── Grid ──
      gridData: FlGridData(
        show: true,
        drawVerticalLine: false,
        horizontalInterval: widget.maxValue / 4,
        getDrawingHorizontalLine: (_) => FlLine(
          color: gridColor,
          strokeWidth: 0.8,
        ),
      ),

      // ── Border ──
      borderData: FlBorderData(show: false),

      // ── Axis Titles ──
      titlesData: FlTitlesData(
        // Bottom: label tanggal/periode
        bottomTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            interval: 1,
            reservedSize: 32,
            getTitlesWidget: (value, meta) =>
                _buildBottomLabel(value.toInt(), labelColor),
          ),
        ),
        // Left: label jumlah
        leftTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            reservedSize: 52,
            interval: widget.maxValue > 0 ? widget.maxValue / 4 : 1,
            getTitlesWidget: (value, meta) => Padding(
              padding: const EdgeInsets.only(right: 4),
              child: Text(
                CurrencyFormatter.formatCompact(value),
                style: TextStyle(
                  color: labelColor,
                  fontSize: 9,
                ),
                textAlign: TextAlign.right,
              ),
            ),
          ),
        ),
        rightTitles: const AxisTitles(
          sideTitles: SideTitles(showTitles: false),
        ),
        topTitles: const AxisTitles(
          sideTitles: SideTitles(showTitles: false),
        ),
      ),

      // ── Y Axis Range ──
      minY: 0,
      maxY: widget.maxValue > 0 ? widget.maxValue : 1000,

      // ── Lines ──
      lineBarsData: [
        _buildLine(
          spots: widget.points
              .asMap()
              .entries
              .map((e) => FlSpot(e.key.toDouble(), e.value.income))
              .toList(),
          color: AppColors.income,
          label: 'Pemasukan',
        ),
        _buildLine(
          spots: widget.points
              .asMap()
              .entries
              .map((e) => FlSpot(e.key.toDouble(), e.value.expense))
              .toList(),
          color: AppColors.expense,
          label: 'Pengeluaran',
        ),
      ],
    );
  }

  /// Membangun satu line data dengan styling.
  LineChartBarData _buildLine({
    required List<FlSpot> spots,
    required Color color,
    required String label,
  }) {
    return LineChartBarData(
      spots: spots,
      isCurved: true,
      curveSmoothness: 0.35,
      color: color,
      barWidth: 2.5,
      isStrokeCapRound: true,
      dotData: FlDotData(
        show: true,
        getDotPainter: (spot, percent, bar, index) {
          final isActive = index == _touchedIndex;
          return FlDotCirclePainter(
            radius: isActive ? 6 : 3.5,
            color: color,
            strokeWidth: isActive ? 2 : 1,
            strokeColor: Colors.white,
          );
        },
      ),
      // Area fill dengan opacity rendah
      belowBarData: BarAreaData(
        show: true,
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            color.withOpacity(0.15),
            color.withOpacity(0.0),
          ],
        ),
      ),
    );
  }

  /// Label sumbu X berdasarkan DateRange.
  Widget _buildBottomLabel(int index, Color labelColor) {
    if (index < 0 || index >= widget.points.length) {
      return const SizedBox.shrink();
    }

    final date = widget.points[index].date;
    String label;

    switch (widget.dateRange) {
      case DateRange.weekly:
        // "Sen", "Sel", dst
        label = DateFormatter.formatShort(date).substring(0, 3);
        break;
      case DateRange.monthly:
        // "Mg 1", "Mg 2", dst
        label = 'Mg ${index + 1}';
        break;
      case DateRange.yearly:
        // "Jan", "Feb", dst
        label = DateFormatter.formatMonthYear(date).substring(0, 3);
        break;
      default:
        label = '';
    }

    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Text(
        label,
        style: TextStyle(color: labelColor, fontSize: 10),
      ),
    );
  }
}
