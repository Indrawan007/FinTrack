import 'package:fintrack/core/constants/app_colors.dart';
import 'package:fintrack/core/constants/app_strings.dart';
import 'package:fintrack/core/utils/currency_formatter.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';

/// Widget Pie Chart interaktif untuk distribusi pengeluaran.
///
/// Fitur:
/// - Touch untuk highlight satu slice
/// - Tooltip menampilkan nama & jumlah kategori
/// - Legend di bawah chart
class ExpensePieChart extends StatefulWidget {
  /// Nominal per kategori (rupiah utuh dari domain).
  final Map<String, num> data;
  final num totalExpense;

  /// Tampilkan legend di bawah chart. Set `false` bila halaman sudah punya
  /// daftar rincian sendiri (mis. kartu ringkasan di Beranda).
  final bool showLegend;

  const ExpensePieChart({
    super.key,
    required this.data,
    required this.totalExpense,
    this.showLegend = true,
  });

  @override
  State<ExpensePieChart> createState() => _ExpensePieChartState();
}

class _ExpensePieChartState extends State<ExpensePieChart> {
  int _touchedIndex = -1;

  @override
  Widget build(BuildContext context) {
    if (widget.data.isEmpty) {
      return const Center(
        child: Text(AppStrings.chartNoExpenseData),
      );
    }

    final entries = widget.data.entries.toList();

    return Column(
      children: [
        // ── Pie Chart ──
        SizedBox(
          height: 220,
          child: PieChart(
            PieChartData(
              pieTouchData: PieTouchData(
                touchCallback: (event, response) {
                  setState(() {
                    if (!event.isInterestedForInteractions ||
                        response == null ||
                        response.touchedSection == null) {
                      _touchedIndex = -1;
                      return;
                    }
                    _touchedIndex =
                        response.touchedSection!.touchedSectionIndex;
                  });
                },
              ),
              sectionsSpace: 2,
              centerSpaceRadius: 45,
              sections: entries.asMap().entries.map((entry) {
                final index = entry.key;
                final item = entry.value;
                final isTouched = index == _touchedIndex;
                final color = AppColors
                    .chartPalette[index % AppColors.chartPalette.length];
                final percentage = widget.totalExpense > 0
                    ? (item.value / widget.totalExpense * 100)
                    : 0.0;

                return PieChartSectionData(
                  value: item.value.toDouble(),
                  color: color,
                  // Slice yang di-touch membesar
                  radius: isTouched ? 95 : 80,
                  title: isTouched ? '${percentage.toStringAsFixed(1)}%' : '',
                  titleStyle: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                  badgeWidget: isTouched
                      ? _TooltipBadge(
                          name: item.key,
                          amount: item.value,
                          color: color,
                        )
                      : null,
                  badgePositionPercentageOffset: 1.3,
                );
              }).toList(),
            ),
          ),
        ),

        if (widget.showLegend) ...[
          const SizedBox(height: 20),

          // ── Legend ──
          _buildLegend(context, entries),
        ],
      ],
    );
  }

  /// Membangun legend di bawah pie chart.
  Widget _buildLegend(
    BuildContext context,
    List<MapEntry<String, num>> entries,
  ) {
    return Wrap(
      spacing: 16,
      runSpacing: 10,
      alignment: WrapAlignment.center,
      children: entries.asMap().entries.map((entry) {
        final index = entry.key;
        final item = entry.value;
        final isTouched = index == _touchedIndex;
        final color =
            AppColors.chartPalette[index % AppColors.chartPalette.length];
        final percentage = widget.totalExpense > 0
            ? (item.value / widget.totalExpense * 100)
            : 0.0;

        return GestureDetector(
          onTap: () => setState(() {
            _touchedIndex = _touchedIndex == index ? -1 : index;
          }),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.symmetric(
              horizontal: 10,
              vertical: 6,
            ),
            decoration: BoxDecoration(
              color:
                  isTouched ? color.withValues(alpha: 0.1) : Colors.transparent,
              borderRadius: BorderRadius.circular(8),
              border: isTouched
                  ? Border.all(color: color.withValues(alpha: 0.4))
                  : null,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Color dot
                Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  '${item.key} (${percentage.toStringAsFixed(1)}%)',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        fontSize: 12,
                        fontWeight:
                            isTouched ? FontWeight.w600 : FontWeight.w400,
                        color: isTouched ? color : null,
                      ),
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }
}

/// Tooltip badge yang muncul saat slice di-touch.
class _TooltipBadge extends StatelessWidget {
  final String name;
  final num amount;
  final Color color;

  const _TooltipBadge({
    required this.name,
    required this.amount,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(8),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.3),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            name,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 10,
              fontWeight: FontWeight.w600,
            ),
          ),
          Text(
            CurrencyFormatter.formatCompact(amount),
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 9,
            ),
          ),
        ],
      ),
    );
  }
}
