import 'package:fintrack/core/constants/app_strings.dart';
import 'package:fintrack/core/utils/date_formatter.dart';
import 'package:fintrack/presentation/cubits/summary/summary_cubit.dart';
import 'package:fintrack/presentation/cubits/summary/summary_state.dart';
import 'package:fintrack/presentation/widgets/charts/expense_pie_chart.dart';
import 'package:fintrack/presentation/widgets/empty_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import 'category_detail_list.dart';

// ============================================================
// TAB 3: DISTRIBUTION (PIE CHART)
// ============================================================

class DistributionTab extends StatelessWidget {
  const DistributionTab({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SummaryCubit, SummaryState>(
      builder: (context, state) {
        return switch (state) {
          SummaryLoading() => const Center(child: CircularProgressIndicator()),
          SummaryError(:final message) => EmptyState(
              icon: Icons.error_outline_rounded,
              title: AppStrings.loadDataFailed,
              subtitle: message,
            ),
          SummaryLoaded(:final summary) => summary.expenseByCategory.isEmpty
              ? const EmptyState(
                  icon: Icons.pie_chart_rounded,
                  title: AppStrings.emptyDistributionTitle,
                  subtitle: AppStrings.emptyDistributionSub,
                )
              : SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        AppStrings.distributionTitle,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      Text(
                        DateFormatter.formatMonthYear(DateTime.now()),
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                      const SizedBox(height: 20),

                      // Pie Chart
                      Semantics(
                        label: AppStrings.a11yExpenseChart,
                        child: ExpensePieChart(
                          data: summary.expenseByCategory,
                          totalExpense: summary.totalExpense,
                        ),
                      ),
                      const SizedBox(height: 24),

                      // Detail list
                      CategoryDetailList(
                        data: summary.expenseByCategory,
                        total: summary.totalExpense,
                      ),
                    ],
                  ),
                ),
          _ => const SizedBox.shrink(),
        };
      },
    );
  }
}
