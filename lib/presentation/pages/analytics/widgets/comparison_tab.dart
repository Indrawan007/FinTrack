import 'package:fintrack/core/constants/app_strings.dart';
import 'package:fintrack/presentation/cubits/trend/trend_cubit.dart';
import 'package:fintrack/presentation/cubits/trend/trend_state.dart';
import 'package:fintrack/presentation/widgets/charts/balance_bar_chart.dart';
import 'package:fintrack/presentation/widgets/empty_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import 'chart_legend.dart';
import 'period_summary_table.dart';

// ============================================================
// TAB 2: COMPARISON (BAR CHART)
// ============================================================

class ComparisonTab extends StatelessWidget {
  const ComparisonTab({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<TrendCubit, TrendState>(
      builder: (context, state) {
        return switch (state) {
          TrendLoading() => const Center(child: CircularProgressIndicator()),
          TrendLoaded(:final points, :final maxValue) => points.isEmpty
              ? const EmptyState(
                  icon: Icons.bar_chart_rounded,
                  title: AppStrings.noData,
                  subtitle: AppStrings.emptyComparisonSub,
                )
              : SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        AppStrings.comparisonTitle,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        AppStrings.comparisonSubtitle,
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                      const SizedBox(height: 16),

                      Semantics(
                        label: AppStrings.a11yBalanceChart,
                        child: SizedBox(
                          height: 240,
                          child: BalanceBarChart(
                            points: points,
                            maxValue: maxValue,
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),

                      const ChartLegend(),
                      const SizedBox(height: 24),

                      // Tabel ringkasan per periode
                      PeriodSummaryTable(points: points),
                    ],
                  ),
                ),
          _ => const SizedBox.shrink(),
        };
      },
    );
  }
}
