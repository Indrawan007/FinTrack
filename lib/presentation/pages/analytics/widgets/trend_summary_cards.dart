import 'package:fintrack/core/constants/app_colors.dart';
import 'package:fintrack/core/constants/app_strings.dart';
import 'package:fintrack/core/utils/currency_formatter.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../domain/entities/trend_entity.dart';

/// Card ringkasan total dari data trend.
class TrendSummaryCards extends StatelessWidget {
  final List<TrendPoint> points;

  const TrendSummaryCards({
    super.key,
    required this.points,
  });

  @override
  Widget build(BuildContext context) {
    var totalIncome = 0;
    var totalExpense = 0;

    for (final p in points) {
      totalIncome += p.income;
      totalExpense += p.expense;
    }

    return Row(
      children: [
        Expanded(
          child: MiniSummaryCard(
            label: AppStrings.totalIn,
            amount: totalIncome,
            color: AppColors.income,
            icon: Icons.arrow_downward_rounded,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: MiniSummaryCard(
            label: AppStrings.totalOut,
            amount: totalExpense,
            color: AppColors.expense,
            icon: Icons.arrow_upward_rounded,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: MiniSummaryCard(
            label: AppStrings.difference,
            amount: totalIncome - totalExpense,
            color: totalIncome >= totalExpense
                ? AppColors.income
                : AppColors.expense,
            icon: Icons.account_balance_rounded,
          ),
        ),
      ],
    );
  }
}

class MiniSummaryCard extends StatelessWidget {
  final String label;
  final int amount;
  final Color color;
  final IconData icon;

  const MiniSummaryCard({
    super.key,
    required this.label,
    required this.amount,
    required this.color,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 18),
          const SizedBox(height: 6),
          Text(
            label,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  fontSize: 11,
                ),
          ),
          const SizedBox(height: 2),
          Text(
            CurrencyFormatter.formatCompact(amount.abs()),
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w700,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }
}
