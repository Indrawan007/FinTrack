import 'package:fintrack/core/constants/app_colors.dart';
import 'package:fintrack/core/constants/app_strings.dart';
import 'package:fintrack/core/di/injection.dart';
import 'package:fintrack/core/utils/currency_formatter.dart';
import 'package:fintrack/core/utils/date_formatter.dart';
import 'package:fintrack/presentation/cubits/summary/summary_cubit.dart';
import 'package:fintrack/presentation/cubits/summary/summary_state.dart';
import 'package:fintrack/presentation/widgets/empty_state.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// Halaman ringkasan/laporan keuangan.
///
/// Menampilkan:
/// - Pie chart distribusi pengeluaran per kategori
/// - Breakdown per kategori dengan persentase
class SummaryPage extends StatefulWidget {
  const SummaryPage({super.key});

  @override
  State<SummaryPage> createState() => _SummaryPageState();
}

class _SummaryPageState extends State<SummaryPage> {
  late final SummaryCubit _cubit;

  @override
  void initState() {
    super.initState();
    _cubit = sl<SummaryCubit>();
    _cubit.loadSummary();
  }

  @override
  void dispose() {
    _cubit.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider.value(
      value: _cubit,
      child: Scaffold(
        appBar: AppBar(
          title: const Text(AppStrings.navSummary),
        ),
        body: BlocBuilder<SummaryCubit, SummaryState>(
          builder: (context, state) {
            if (state is SummaryLoading) {
              return const Center(child: CircularProgressIndicator());
            }

            if (state is SummaryError) {
              return EmptyState(
                icon: Icons.error_outline_rounded,
                title: AppStrings.errorTitle,
                subtitle: state.message,
              );
            }

            if (state is SummaryLoaded) {
              final summary = state.summary;

              if (summary.expenseByCategory.isEmpty &&
                  summary.totalIncome == 0) {
                return const EmptyState(
                  icon: Icons.pie_chart_rounded,
                  title: AppStrings.noSummaryYet,
                  subtitle: AppStrings.noSummaryYetSub,
                );
              }

              return SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // === Period Label ===
                    Center(
                      child: Text(
                        DateFormatter.formatMonthYear(DateTime.now()),
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                    const SizedBox(height: 24),

                    // === Overview Cards ===
                    Row(
                      children: [
                        Expanded(
                          child: _OverviewCard(
                            label: AppStrings.totalIncome,
                            amount: summary.totalIncome,
                            color: AppColors.income,
                            icon: Icons.arrow_downward_rounded,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _OverviewCard(
                            label: AppStrings.totalExpense,
                            amount: summary.totalExpense,
                            color: AppColors.expense,
                            icon: Icons.arrow_upward_rounded,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),

                    // === Pie Chart ===
                    if (summary.expenseByCategory.isNotEmpty) ...[
                      Text(
                        AppStrings.distributionTitle,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 16),
                      Semantics(
                        label: AppStrings.a11yExpenseChart,
                        child: SizedBox(
                          height: 220,
                          child: _buildPieChart(summary.expenseByCategory),
                        ),
                      ),
                      const SizedBox(height: 24),

                      // === Breakdown List ===
                      Text(
                        AppStrings.summaryDetailTitle,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 12),
                      ..._buildCategoryBreakdown(
                        summary.expenseByCategory,
                        summary.totalExpense,
                      ),
                    ],
                  ],
                ),
              );
            }

            return const SizedBox.shrink();
          },
        ),
      ),
    );
  }

  /// Membangun Pie Chart dari data pengeluaran per kategori.
  Widget _buildPieChart(Map<String, int> data) {
    final entries = data.entries.toList();

    return PieChart(
      PieChartData(
        sections: entries.asMap().entries.map((entry) {
          final index = entry.key;
          final item = entry.value;
          final color =
              AppColors.chartPalette[index % AppColors.chartPalette.length];

          return PieChartSectionData(
            value: item.value.toDouble(),
            color: color,
            radius: 80,
            title: '',
            titleStyle: const TextStyle(fontSize: 0),
          );
        }).toList(),
        sectionsSpace: 2,
        centerSpaceRadius: 30,
      ),
    );
  }

  /// Membangun daftar breakdown per kategori.
  List<Widget> _buildCategoryBreakdown(
    Map<String, int> data,
    int total,
  ) {
    final entries = data.entries.toList();

    return entries.asMap().entries.map((entry) {
      final index = entry.key;
      final item = entry.value;
      final percentage = total > 0 ? (item.value / total * 100) : 0.0;
      final color =
          AppColors.chartPalette[index % AppColors.chartPalette.length];

      return Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Row(
          children: [
            // Color dot
            Container(
              width: 12,
              height: 12,
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            const SizedBox(width: 12),

            // Category name
            Expanded(
              child: Text(
                item.key,
                style: Theme.of(context).textTheme.bodyLarge,
              ),
            ),

            // Amount
            Text(
              CurrencyFormatter.format(item.value),
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontSize: 14,
                  ),
            ),
            const SizedBox(width: 8),

            // Percentage
            SizedBox(
              width: 45,
              child: Text(
                '${percentage.toStringAsFixed(1)}%',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      fontSize: 12,
                    ),
                textAlign: TextAlign.right,
              ),
            ),
          ],
        ),
      );
    }).toList();
  }
}

/// Card kecil untuk overview pemasukan/pengeluaran.
class _OverviewCard extends StatelessWidget {
  final String label;
  final int amount;
  final Color color;
  final IconData icon;

  const _OverviewCard({
    required this.label,
    required this.amount,
    required this.color,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 18),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(color: color, fontSize: 12),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            CurrencyFormatter.format(amount),
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: color,
                  fontWeight: FontWeight.w700,
                ),
          ),
        ],
      ),
    );
  }
}
