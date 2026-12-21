import 'package:fintrack/core/constants/app_colors.dart';
import 'package:fintrack/core/constants/app_strings.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';

import '../../../domain/entities/trend_entity.dart';
import 'balance_axis_titles.dart';
import 'balance_bar_series.dart';

/// Widget Bar Chart untuk perbandingan income vs expense per periode.
///
/// Setiap periode menampilkan dua bar berdampingan:
/// - 🟢 Bar hijau = Pemasukan (income)
/// - 🔴 Bar merah = Pengeluaran (expense)
///
/// Group/rod & tooltip ada di `balance_bar_series.dart`, label sumbu di
/// `balance_axis_titles.dart`.
///
/// Dipakai dengan fl_chart 0.66.x (versi yang di-pin `pubspec.yaml`).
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
          touchCallback: _handleTouch,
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
            getTooltipItem: (group, groupIndex, rod, rodIndex) =>
                BalanceBarSeries.tooltipItem(rod: rod, rodIndex: rodIndex),
          ),
        ),

        // ── Grid ─────────────────────────────────────────────
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          horizontalInterval: widget.maxValue > 0 ? widget.maxValue / 4 : 250.0,
          getDrawingHorizontalLine: (_) => FlLine(
            color: gridColor,
            strokeWidth: 0.8,
          ),
        ),

        // ── Border ───────────────────────────────────────────
        borderData: FlBorderData(show: false),

        // ── Titles ───────────────────────────────────────────
        titlesData: FlTitlesData(
          bottomTitles: BalanceAxisTitles.bottom(
            points: widget.points,
            labelColor: labelColor,
          ),
          leftTitles: BalanceAxisTitles.left(
            maxValue: widget.maxValue,
            labelColor: labelColor,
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
        barGroups: BalanceBarSeries.groups(
          widget.points,
          touchedGroupIndex: _touchedGroupIndex,
        ),
      ),
    );
  }

  /// Menandai group bar yang sedang disentuh agar warnanya lebih pekat.
  void _handleTouch(FlTouchEvent event, BarTouchResponse? response) {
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
  }
}
