import 'package:fintrack/core/constants/app_colors.dart';
import 'package:fintrack/core/constants/app_strings.dart';
import 'package:fintrack/core/utils/currency_formatter.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../../domain/entities/trend_entity.dart';

/// Widget Bar Chart untuk perbandingan income vs expense per periode.
///
/// Setiap periode menampilkan dua bar berdampingan:
/// - 🟢 Bar hijau = Pemasukan (income)
/// - 🔴 Bar merah = Pengeluaran (expense)
///
/// Kompatibel dengan fl_chart ^0.69.0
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
      return const Center(child: Text(AppStrings.chartNoData));
    }

    final isDark = Theme.of(context).brightness == Brightness.dark;

    final gridColor = isDark ? AppColors.darkBorder : AppColors.lightBorder;

    final labelColor =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;

    final tooltipBgColor =
        isDark ? AppColors.darkSurface : AppColors.lightSurface;

    final tooltipBorderColor =
        isDark ? AppColors.darkBorder : AppColors.lightBorder;

    return BarChart(
      BarChartData(
        // ── Touch ────────────────────────────────────────────
        barTouchData: BarTouchData(
          enabled: true,
          touchCallback: (FlTouchEvent event, BarTouchResponse? response) {
            setState(() {
              if (event is FlTapUpEvent ||
                  event is FlLongPressEnd ||
                  event is FlPanEndEvent) {
                _touchedGroupIndex = -1;
                return;
              }
              if (response?.spot != null) {
                _touchedGroupIndex = response!.spot!.touchedBarGroupIndex;
              }
            });
          },
          handleBuiltInTouches: true,
          touchTooltipData: BarTouchTooltipData(
            tooltipBgColor: tooltipBgColor,
            tooltipBorder: BorderSide(
              color: tooltipBorderColor,
              width: 1,
            ),
            tooltipRoundedRadius: 10,
            tooltipPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 8,
            ),
            getTooltipItem: (
              BarChartGroupData group,
              int groupIndex,
              BarChartRodData rod,
              int rodIndex,
            ) {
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

        // ── Grid ─────────────────────────────────────────────
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          horizontalInterval: widget.maxValue > 0 ? widget.maxValue / 4 : 250,
          getDrawingHorizontalLine: (_) => FlLine(
            color: gridColor,
            strokeWidth: 0.8,
          ),
        ),

        // ── Border ───────────────────────────────────────────
        borderData: FlBorderData(show: false),

        // ── Titles ───────────────────────────────────────────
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

                // ✅ FIX: Panggil method class-level, bukan local function
                final date = widget.points[index].date;
                final label = _formatBottomLabel(date);

                return Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    label,
                    style: TextStyle(
                      color: labelColor,
                      fontSize: 10,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                );
              },
            ),
          ),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 56,
              interval: widget.maxValue > 0 ? widget.maxValue / 4 : 250,
              getTitlesWidget: (value, meta) {
                if (value == 0 || value == meta.max) {
                  return const SizedBox.shrink();
                }
                return Text(
                  CurrencyFormatter.formatCompact(value),
                  style: TextStyle(
                    color: labelColor,
                    fontSize: 9,
                  ),
                  textAlign: TextAlign.right,
                );
              },
            ),
          ),
          rightTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          topTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
        ),

        // ── Y Axis Range ─────────────────────────────────────
        minY: 0,
        maxY: widget.maxValue > 0 ? widget.maxValue : 1000,

        // ── Bar Groups ───────────────────────────────────────
        barGroups: _buildBarGroups(),
      ),
    );
  }

  // ============================================================
  // HELPERS (Class-level methods)
  // ============================================================

  /// ✅ FIX: Method class-level agar bisa dipanggil dari mana saja.
  ///
  /// Format label sumbu X berdasarkan konteks periode data.
  /// Otomatis mendeteksi apakah data mingguan, bulanan, atau tahunan
  /// berdasarkan selisih hari antara titik pertama & terakhir.
  String _formatBottomLabel(DateTime date) {
    if (widget.points.length <= 1) return _formatDate(date);

    final firstDate = widget.points.first.date;
    final lastDate = widget.points.last.date;
    final diffDays = lastDate.difference(firstDate).inDays;

    if (diffDays <= 8) {
      // Weekly range → nama hari
      const days = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];
      return days[(date.weekday - 1) % 7];
    } else if (diffDays <= 35) {
      // Monthly range → "M1", "M2", dst.
      final weekNum = ((date.day - 1) / 7).floor() + 1;
      return 'M$weekNum';
    } else {
      // Yearly range → nama bulan singkat
      const months = [
        'Jan',
        'Feb',
        'Mar',
        'Apr',
        'Mei',
        'Jun',
        'Jul',
        'Agu',
        'Sep',
        'Okt',
        'Nov',
        'Des',
      ];
      return months[(date.month - 1) % 12];
    }
  }

  /// Format tanggal singkat: "4/8"
  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}';
  }

  /// Membangun semua group bar dari data [widget.points].
  List<BarChartGroupData> _buildBarGroups() {
    return widget.points.asMap().entries.map((entry) {
      final index = entry.key;
      final point = entry.value;
      final isTouched = index == _touchedGroupIndex;

      return BarChartGroupData(
        x: index,
        groupVertically: false,
        barsSpace: 4,
        barRods: [
          _buildRod(
            value: point.income.toDouble(),
            color: AppColors.income,
            isTouched: isTouched,
          ),
          _buildRod(
            value: point.expense.toDouble(),
            color: AppColors.expense,
            isTouched: isTouched,
          ),
        ],
        showingTooltipIndicators: isTouched ? [0, 1] : [],
      );
    }).toList();
  }

  /// Membangun satu rod (bar) dengan styling.
  BarChartRodData _buildRod({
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
}
