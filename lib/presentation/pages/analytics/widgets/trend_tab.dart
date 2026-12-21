import 'package:fintrack/core/constants/app_strings.dart';
import 'package:fintrack/presentation/cubits/trend/trend_cubit.dart';
import 'package:fintrack/presentation/cubits/trend/trend_state.dart';
import 'package:fintrack/presentation/widgets/charts/trend_line_chart.dart';
import 'package:fintrack/presentation/widgets/empty_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import 'chart_legend.dart';
import 'trend_summary_cards.dart';

// ============================================================
// TAB 1: TREND (LINE CHART)
// ============================================================

class TrendTab extends StatelessWidget {
  const TrendTab({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<TrendCubit, TrendState>(
      builder: (context, state) {
        return switch (state) {
          TrendLoading() => const Center(child: CircularProgressIndicator()),
          TrendError(:final message) => EmptyState(
              icon: Icons.error_outline_rounded,
              title: AppStrings.loadDataFailed,
              subtitle: message,
            ),
          TrendLoaded(:final points, :final selectedRange, :final maxValue) =>
            points.isEmpty
                ? const EmptyState(
                    icon: Icons.show_chart_rounded,
                    title: AppStrings.noData,
                    subtitle: AppStrings.emptyTrendSub,
                  )
                : SingleChildScrollView(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // ── Chart ──
                        Text(
                          AppStrings.trendTitle,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          AppStrings.trendSubtitle,
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                        const SizedBox(height: 16),

                        // Line Chart (dibungkus Semantics agar terbaca
                        // pembaca layar)
                        Semantics(
                          label: AppStrings.a11yTrendChart,
                          child: SizedBox(
                            height: 220,
                            child: TrendLineChart(
                              points: points,
                              dateRange: selectedRange,
                              maxValue: maxValue,
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),

                        // ── Legend ──
                        const ChartLegend(),
                        const SizedBox(height: 24),

                        // ── Summary Cards ──
                        TrendSummaryCards(points: points),
                      ],
                    ),
                  ),
          _ => const SizedBox.shrink(),
        };
      },
    );
  }
}
