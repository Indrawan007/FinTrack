import 'package:fintrack/core/constants/app_colors.dart';
import 'package:fintrack/core/constants/app_enums.dart';
import 'package:fintrack/core/utils/currency_formatter.dart';
import 'package:fintrack/core/constants/app_strings.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../../domain/entities/trend_entity.dart';

/// Widget Line Chart untuk menampilkan trend income vs expense.
///
/// Menampilkan dua garis:
/// - 🟢 Hijau = Pemasukan (income)
/// - 🔴 Merah = Pengeluaran (expense)
///
/// Mendukung tooltip interaktif saat user touch titik data.
///
/// Kompatibel dengan fl_chart ^0.69.0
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
      return const Center(child: Text(AppStrings.chartNoData));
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

    // ✅ FIX: Gunakan tooltipColor bukan getTooltipColor
    final tooltipBgColor =
        isDark ? AppColors.darkSurface : AppColors.lightSurface;

    final tooltipBorderColor =
        isDark ? AppColors.darkBorder : AppColors.lightBorder;

    return LineChartData(
      // ── Touch Interaction ──────────────────────────────────
      lineTouchData: LineTouchData(
        enabled: true,
        touchCallback: (FlTouchEvent event, LineTouchResponse? response) {
          setState(() {
            // Reset saat jari diangkat
            if (event is FlTapUpEvent ||
                event is FlLongPressEnd ||
                event is FlPanEndEvent) {
              _touchedIndex = null;
              return;
            }
            // Set index saat touch aktif
            if (response?.lineBarSpots != null &&
                response!.lineBarSpots!.isNotEmpty) {
              _touchedIndex = response.lineBarSpots!.first.spotIndex;
            }
          });
        },
        handleBuiltInTouches: true,
        touchTooltipData: LineTouchTooltipData(
          // ✅ FIX: 'tooltipColor' menggantikan 'getTooltipColor'
          tooltipBgColor: tooltipBgColor,

          // ✅ FIX: 'tooltipBorder' menggantikan parameter lama
          tooltipBorder: BorderSide(
            color: tooltipBorderColor,
            width: 1,
          ),

          tooltipRoundedRadius: 10,
          tooltipPadding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 8,
          ),

          getTooltipItems: (List<LineBarSpot> spots) {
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
          },
        ),
      ),

      // ── Grid ──────────────────────────────────────────────
      gridData: FlGridData(
        show: true,
        drawVerticalLine: false,
        horizontalInterval: widget.maxValue > 0 ? widget.maxValue / 4 : 250,
        getDrawingHorizontalLine: (_) => FlLine(
          color: gridColor,
          strokeWidth: 0.8,
        ),
      ),

      // ── Border ────────────────────────────────────────────
      borderData: FlBorderData(show: false),

      // ── Titles ────────────────────────────────────────────
      titlesData: FlTitlesData(
        // Bawah: label tanggal/periode
        bottomTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            interval: 1,
            reservedSize: 32,
            getTitlesWidget: (value, meta) =>
                _buildBottomLabel(value.toInt(), labelColor),
          ),
        ),
        // Kiri: label jumlah
        leftTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            reservedSize: 56,
            interval: widget.maxValue > 0 ? widget.maxValue / 4 : 250,
            getTitlesWidget: (value, meta) {
              // Sembunyikan label 0 & maxValue agar tidak terpotong
              if (value == 0 || value == meta.max) {
                return const SizedBox.shrink();
              }
              return Padding(
                padding: const EdgeInsets.only(right: 4),
                child: Text(
                  CurrencyFormatter.formatCompact(value),
                  style: TextStyle(
                    color: labelColor,
                    fontSize: 9,
                  ),
                  textAlign: TextAlign.right,
                ),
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

      // ── Y Axis Range ──────────────────────────────────────
      minY: 0,
      maxY: widget.maxValue > 0 ? widget.maxValue : 1000,

      // ── Lines Data ────────────────────────────────────────
      lineBarsData: [
        // Garis Pemasukan (index 0 = income)
        _buildLineBar(
          spots: widget.points
              .asMap()
              .entries
              .map((e) => FlSpot(
                    e.key.toDouble(),
                    e.value.income.toDouble(),
                  ))
              .toList(),
          color: AppColors.income,
        ),
        // Garis Pengeluaran (index 1 = expense)
        _buildLineBar(
          spots: widget.points
              .asMap()
              .entries
              .map((e) => FlSpot(
                    e.key.toDouble(),
                    e.value.expense.toDouble(),
                  ))
              .toList(),
          color: AppColors.expense,
        ),
      ],
    );
  }

  // ============================================================
  // HELPERS
  // ============================================================

  /// Membangun satu line bar dengan styling lengkap.
  LineChartBarData _buildLineBar({
    required List<FlSpot> spots,
    required Color color,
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
          final isActive = index == _touchedIndex;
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

  /// Membangun label sumbu X sesuai [dateRange].
  /// Label sumbu X berdasarkan DateRange.
  Widget _buildBottomLabel(int index, Color labelColor) {
    if (index < 0 || index >= widget.points.length) {
      return const SizedBox.shrink();
    }

    final date = widget.points[index].date;
    String label;

    switch (widget.dateRange) {
      case DateRange.weekly:
        // "Sen", "Sel", "Rab", dst.
        const days = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];
        label = days[(date.weekday - 1) % 7];
        break;

      case DateRange.monthly:
        // ✅ FIX: "M1", "M2" bukan "Mg 1", "Mg 2"
        // Hitung nomor minggu dari tanggal awal bulan
        final weekNum = ((date.day - 1) / 7).floor() + 1;
        label = 'M$weekNum';
        break;

      case DateRange.yearly:
        // ✅ FIX: Nama bulan sesuai date.month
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
        label = months[(date.month - 1) % 12];
        break;

      default:
        label = '${index + 1}';
    }

    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Text(
        label,
        style: TextStyle(
          color: labelColor,
          fontSize: 10,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}
