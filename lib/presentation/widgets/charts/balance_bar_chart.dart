import 'package:fintrack/core/constants/app_colors.dart';
import 'package:fintrack/core/utils/currency_formatter.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../../domain/entites/trend_entity.dart';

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
      return const Center(child: Text('Tidak ada data'));
    }

    final isDark = Theme.of(context).brightness == Brightness.dark;

    final gridColor = isDark ? AppColors.darkBorder : AppColors.lightBorder;

    final labelColor =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;

    // ✅ FIX: Siapkan warna tooltip sebagai variable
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
              // Reset saat jari diangkat
              if (event is FlTapUpEvent ||
                  event is FlLongPressEnd ||
                  event is FlPanEndEvent) {
                _touchedGroupIndex = -1;
                return;
              }
              // Set index group yang di-touch
              if (response?.spot != null) {
                _touchedGroupIndex = response!.spot!.touchedBarGroupIndex;
              }
            });
          },
          handleBuiltInTouches: true,
          touchTooltipData: BarTouchTooltipData(
            // ✅ FIX: 'tooltipColor' menggantikan 'getTooltipColor'
            tooltipBgColor: tooltipBgColor,

            // ✅ FIX: 'tooltipBorder' tetap sama namanya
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
          // Bawah: label periode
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
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                );
              },
            ),
          ),
          // Kiri: label jumlah
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 56,
              interval: widget.maxValue > 0 ? widget.maxValue / 4 : 250,
              getTitlesWidget: (value, meta) {
                // Sembunyikan 0 & max agar tidak terpotong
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
          // Sembunyikan axis kanan & atas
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
  // HELPERS
  // ============================================================

  /// Membangun semua group bar dari data [widget.points].
  List<BarChartGroupData> _buildBarGroups() {
    return widget.points.asMap().entries.map((entry) {
      final index = entry.key;
      final point = entry.value;
      final isTouched = index == _touchedGroupIndex;

      return BarChartGroupData(
        x: index,
        groupVertically: false,
        // Jarak antar bar dalam satu group
        barsSpace: 4,
        barRods: [
          // ── Income Bar (kiri) ──
          _buildRod(
            value: point.income,
            color: AppColors.income,
            isTouched: isTouched,
          ),
          // ── Expense Bar (kanan) ──
          _buildRod(
            value: point.expense,
            color: AppColors.expense,
            isTouched: isTouched,
          ),
        ],
        // Garis vertikal di bawah group saat di-touch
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
      // Bar yang di-touch lebih opaque
      color: color.withOpacity(isTouched ? 1.0 : 0.72),
      width: 12,
      borderRadius: const BorderRadius.vertical(
        top: Radius.circular(5),
      ),
      // Gradient subtle pada bar
      gradient: LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          color.withOpacity(isTouched ? 1.0 : 0.85),
          color.withOpacity(isTouched ? 0.85 : 0.65),
        ],
      ),
    );
  }
}
