import 'package:fintrack/core/constants/app_colors.dart';
import 'package:fintrack/core/constants/app_strings.dart';
import 'package:fintrack/core/utils/currency_formatter.dart';
import 'package:material_ui/material_ui.dart';

// ============================================================
// BudgetPreview
// ============================================================

class BudgetPreview extends StatelessWidget {
  /// Limit anggaran dalam rupiah utuh.
  final int amount;
  final DateTime startDate;
  final DateTime endDate;

  const BudgetPreview({
    super.key,
    required this.amount,
    required this.startDate,
    required this.endDate,
  });

  @override
  Widget build(BuildContext context) {
    final totalDays = endDate.difference(startDate).inDays + 1;
    final perDay = totalDays > 0 ? amount / totalDays : 0.0;
    final perWeek = perDay * 7;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.income.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.income.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.lightbulb_rounded,
                color: AppColors.income,
                size: 16,
              ),
              const SizedBox(width: 6),
              Text(
                AppStrings.budgetPreviewTitle,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: AppColors.income,
                    ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: PreviewItem(label: AppStrings.perWeek, value: perWeek),
              ),
              Container(
                width: 1,
                height: 32,
                color: AppColors.income.withValues(alpha: 0.2),
              ),
              Expanded(
                child: PreviewItem(label: AppStrings.perDay, value: perDay),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class PreviewItem extends StatelessWidget {
  final String label;
  final double value;

  const PreviewItem({super.key, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          label,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: 10),
        ),
        const SizedBox(height: 2),
        Text(
          CurrencyFormatter.formatCompact(value),
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontSize: 13,
                color: AppColors.income,
                fontWeight: FontWeight.w700,
              ),
        ),
      ],
    );
  }
}
