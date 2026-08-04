import 'package:fintrack/core/constants/app_colors.dart';
import 'package:fintrack/core/utils/currency_formatter.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../../domain/entites/trend_entity.dart';

/// Widget Bar Chart untuk perbandingan income vs expense per periode.
///
/// Setiap periode menampilkan dua bar berdampingan:
/// - Bar hijau = Pemasukan
/// - Bar merah = Pengeluaran
class BalanceBarChart extends StatefulWidget {
  final List<TrendPoint> points;
  final double maxValue;

  const BalanceBarChart({
    super.key,
    required this.points,
    required this.maxValue,
  });

  @override
  State<BalanceBarChart> createState() => _BalanceBarChartState();
}

class _BalanceBarChartState extends State<BalanceBarChart> {
  int _touchedGroupIndex = -1;

  @override
  Widget build(BuildContext context) {
    if (widget.points.isEmpty) {
      return const Center(child: Text('Tidak ada data'));
    }

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final gridColor = isDark ? AppColors.darkBorder : AppColors.lightBorder;
    final labelColor =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;

    return BarChart(
      BarChartData(
        // ── Touch ──
        barTouchData: BarTouchData(
          touchCallback: (event, response) {
            setState(() {
              if (!event.isInterestedForInteractions ||
                  response == null ||
                  response.spot == null) {
                _touchedGroupIndex = -1;
                return;
              }
              _touchedGroupIndex = response.spot!.touchedBarGroupIndex;
            });
          },
          touchTooltipData: BarTouchTooltipData(
            getTooltipColor: (_) =>
                isDark ? AppColors.darkSurface : AppColors.lightSurface,
            tooltipBorder: BorderSide(
              color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
            ),
            getTooltipItem: (group, groupIndex, rod, rodIndex) {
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
            },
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

        borderData: FlBorderData(show: false),

        // ── Titles ──
        titlesData: FlTitlesData(
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 28,
              getTitlesWidget: (value, meta) {
                final index = value.toInt();
                if (index < 0 || index >= widget.points.length) {
                  return const SizedBox.shrink();
                }
                return Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    'W${index + 1}',
                    style: TextStyle(
                      color: labelColor,
                      fontSize: 10,
                    ),
                  ),
                );
              },
            ),
          ),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 52,
              interval: widget.maxValue > 0 ? widget.maxValue / 4 : 1,
              getTitlesWidget: (value, meta) => Text(
                CurrencyFormatter.formatCompact(value),
                style: TextStyle(color: labelColor, fontSize: 9),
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

        maxY: widget.maxValue > 0 ? widget.maxValue : 1000,

        // ── Bar Groups ──
        barGroups: widget.points.asMap().entries.map((entry) {
          final index = entry.key;
          final point = entry.value;
          final isTouched = index == _touchedGroupIndex;

          return BarChartGroupData(
            x: index,
            groupVertically: false,
            barRods: [
              // Income bar
              BarChartRodData(
                toY: point.income,
                color: AppColors.income.withOpacity(isTouched ? 1.0 : 0.75),
                width: 10,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(4),
                ),
              ),
              // Expense bar
              BarChartRodData(
                toY: point.expense,
                color: AppColors.expense.withOpacity(isTouched ? 1.0 : 0.75),
                width: 10,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(4),
                ),
              ),
            ],
          );
        }).toList(),
      ),
    );
  }
}
