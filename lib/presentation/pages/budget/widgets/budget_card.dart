import 'package:fintrack/core/constants/app_colors.dart';
import 'package:fintrack/core/constants/app_strings.dart';
import 'package:fintrack/core/utils/currency_formatter.dart';
import 'package:fintrack/core/utils/date_formatter.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../domain/entities/budget_entity.dart';
import 'budget_status_badge.dart';
import 'card_action_menu.dart';

/// Kartu satu anggaran: kategori, nominal terpakai, sisa waktu, dan progress.
///
/// Badge status ada di `budget_status_badge.dart`, menu aksi di
/// `card_action_menu.dart`.
class BudgetCard extends StatelessWidget {
  final BudgetEntity budget;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const BudgetCard({
    super.key,
    required this.budget,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final progressColor = budget.isOverBudget
        ? AppColors.expense
        : budget.isNearLimit
            ? AppColors.warning
            : AppColors.income;

    final borderColor = budget.isOverBudget
        ? AppColors.expense.withValues(alpha: 0.4)
        : isDark
            ? AppColors.darkBorder
            : AppColors.lightBorder;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.cardTheme.color,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        children: [
          _buildHeader(theme, progressColor),
          const SizedBox(height: 10),
          _buildTimeInfo(theme),
          const SizedBox(height: 14),
          _buildProgressBar(theme, progressColor),
        ],
      ),
    );
  }

  Widget _buildHeader(ThemeData theme, Color progressColor) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: progressColor.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(
            Icons.category_rounded,
            color: progressColor,
            size: 20,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                budget.categoryName ?? AppStrings.category,
                style: theme.textTheme.titleMedium?.copyWith(fontSize: 15),
              ),
              const SizedBox(height: 2),
              Text(
                AppStrings.budgetSpentOf(
                  CurrencyFormatter.format(budget.spentAmount),
                  CurrencyFormatter.format(budget.limitAmount),
                ),
                style: theme.textTheme.bodyMedium?.copyWith(fontSize: 12),
              ),
            ],
          ),
        ),
        if (budget.isOverBudget)
          const StatusBadge(
            label: AppStrings.budgetOverLabel,
            color: AppColors.expense,
          )
        else if (budget.isNearLimit)
          const StatusBadge(
            label: AppStrings.budgetNearLabel,
            color: AppColors.warning,
          ),
        CardActionMenu(onEdit: onEdit, onDelete: onDelete),
      ],
    );
  }

  Widget _buildTimeInfo(ThemeData theme) {
    final daysLeft = budget.daysRemaining;
    final isUrgent = daysLeft <= 3 && daysLeft > 0;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.schedule_rounded,
            size: 12,
            color: AppColors.primary,
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              '${DateFormatter.formatShort(budget.startDate)} - '
              '${DateFormatter.formatShort(budget.endDate)}',
              style: theme.textTheme.bodyMedium?.copyWith(
                fontSize: 10,
                color: AppColors.primary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Text(
            daysLeft > 0
                ? AppStrings.budgetDaysLeft(daysLeft)
                : AppStrings.budgetEnded,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: isUrgent ? AppColors.expense : AppColors.primary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProgressBar(ThemeData theme, Color progressColor) {
    final percentage = budget.usagePercentage.clamp(0.0, 1.0);

    return Column(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(
            value: percentage,
            backgroundColor: progressColor.withValues(alpha: 0.15),
            valueColor: AlwaysStoppedAnimation<Color>(progressColor),
            minHeight: 8,
          ),
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              AppStrings.budgetUsedPercent(
                (budget.usagePercentage * 100).toStringAsFixed(1),
              ),
              style: theme.textTheme.bodyMedium?.copyWith(
                fontSize: 11,
                color: progressColor,
              ),
            ),
            Text(
              budget.isOverBudget
                  ? AppStrings.budgetOverAmount(
                      CurrencyFormatter.format(
                        budget.spentAmount - budget.limitAmount,
                      ),
                    )
                  : AppStrings.budgetRemaining(
                      CurrencyFormatter.format(budget.remainingAmount),
                    ),
              style: theme.textTheme.bodyMedium?.copyWith(
                fontSize: 11,
                color: progressColor,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
