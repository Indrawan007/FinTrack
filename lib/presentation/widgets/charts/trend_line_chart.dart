import 'package:fintrack/core/constants/app_colors.dart';
import 'package:fintrack/core/constants/app_enums.dart';
import 'package:fintrack/core/constants/app_strings.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';

import '../../../domain/entities/trend_entity.dart';
import 'trend_axis_titles.dart';
import 'trend_line_series.dart';

/// Widget Line Chart untuk menampilkan trend income vs expense.
///
/// Menampilkan dua garis:
/// - 🟢 Hijau = Pemasukan (income)
/// - 🔴 Merah = Pengeluaran (expense)
///
/// Mendukung tooltip interaktif saat user touch titik data.
///
/// Data garis & tooltip ada di `trend_line_series.dart`, label sumbu di
/// `trend_axis_titles.dart`.
///
/// Dipakai dengan fl_chart 0.66.x (versi yang di-pin `pubspec.yaml`).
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

    final tooltipBgColor =
        isDark ? AppColors.darkSurface : AppColors.lightSurface;

    final tooltipBorderColor =
        isDark ? AppColors.darkBorder : AppColors.lightBorder;

    final interval = widget.maxValue > 0 ? widget.maxValue / 4 : 250.0;

    return LineChartData(
      // ── Touch Interaction ──────────────────────────────────
      lineTouchData: LineTouchData(
        enabled: true,
        touchCallback: _handleTouch,
        handleBuiltInTouches: true,
        touchTooltipData: LineTouchTooltipData(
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
          getTooltipItems: TrendLineSeries.tooltipItems,
        ),
      ),

      // ── Grid ──────────────────────────────────────────────
      gridData: FlGridData(
        show: true,
        drawVerticalLine: false,
        horizontalInterval: interval,
        getDrawingHorizontalLine: (_) => FlLine(
          color: gridColor,
          strokeWidth: 0.8,
        ),
      ),

      // ── Border ────────────────────────────────────────────
      borderData: FlBorderData(show: false),

      // ── Titles ────────────────────────────────────────────
      titlesData: FlTitlesData(
        bottomTitles: TrendAxisTitles.bottom(
          points: widget.points,
          dateRange: widget.dateRange,
          labelColor: labelColor,
        ),
        leftTitles: TrendAxisTitles.left(
          maxValue: widget.maxValue,
          labelColor: labelColor,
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
        TrendLineSeries.line(
          spots: TrendLineSeries.spots(widget.points, income: true),
          color: AppColors.income,
          touchedIndex: _touchedIndex,
        ),
        // Garis Pengeluaran (index 1 = expense)
        TrendLineSeries.line(
          spots: TrendLineSeries.spots(widget.points, income: false),
          color: AppColors.expense,
          touchedIndex: _touchedIndex,
        ),
      ],
    );
  }

  /// Menandai titik yang sedang disentuh agar dot-nya membesar.
  void _handleTouch(FlTouchEvent event, LineTouchResponse? response) {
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
  }
}
