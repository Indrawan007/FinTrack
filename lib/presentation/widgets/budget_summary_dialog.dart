import 'package:fintrack/core/constants/app_colors.dart';
import 'package:fintrack/core/constants/app_strings.dart';
import 'package:fintrack/core/utils/budget_message_generator.dart';
import 'package:fintrack/core/utils/date_formatter.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/entities/budget_entity.dart';

/// Dialog motivasi setelah budget expired.
///
/// Menampilkan hasil akhir budget dengan pesan penyemangat
/// atau motivasi improvement.
class BudgetSummaryDialog extends StatelessWidget {
  final List<BudgetEntity> expiredBudgets;
  final VoidCallback onDismiss;

  const BudgetSummaryDialog({
    super.key,
    required this.expiredBudgets,
    required this.onDismiss,
  });

  /// Show dialog helper.
  static Future<void> show(
    BuildContext context, {
    required List<BudgetEntity> expiredBudgets,
    required VoidCallback onDismiss,
  }) {
    return showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => BudgetSummaryDialog(
        expiredBudgets: expiredBudgets,
        onDismiss: onDismiss,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
      ),
      backgroundColor: Theme.of(context).cardTheme.color,
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.75,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header
            _buildHeader(context),

            // Content
            Flexible(
              child: ListView.separated(
                shrinkWrap: true,
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 12,
                ),
                itemCount: expiredBudgets.length,
                separatorBuilder: (_, __) => const SizedBox(height: 12),
                itemBuilder: (context, index) {
                  return _BudgetResultCard(
                    budget: expiredBudgets[index],
                  );
                },
              ),
            ),

            // Footer
            _buildFooter(context),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
      child: Column(
        children: [
          const Text('🎊', style: TextStyle(fontSize: 40)),
          const SizedBox(height: 8),
          Text(
            AppStrings.budgetExpiredTitle,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
          ),
          const SizedBox(height: 4),
          Text(
            AppStrings.budgetExpiredCount(expiredBudgets.length),
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        ],
      ),
    );
  }

  Widget _buildFooter(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: SizedBox(
        width: double.infinity,
        child: ElevatedButton(
          onPressed: () {
            Navigator.pop(context);
            onDismiss();
          },
          style: ElevatedButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: 12),
          ),
          child: const Text(AppStrings.understoodThanks),
        ),
      ),
    );
  }
}

/// Card individual untuk hasil satu budget.
class _BudgetResultCard extends StatelessWidget {
  final BudgetEntity budget;

  const _BudgetResultCard({required this.budget});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final summary = BudgetMessageGenerator.generate(budget);
    final accentColor =
        summary.isPositive ? AppColors.income : AppColors.warning;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: accentColor.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: accentColor.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Category header
          Row(
            children: [
              Text(
                summary.emoji,
                style: const TextStyle(fontSize: 20),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      summary.title,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: accentColor,
                      ),
                    ),
                    Text(
                      '${DateFormatter.formatShort(budget.startDate)} - '
                      '${DateFormatter.formatShort(budget.endDate)}',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Message
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: isDark
                  ? AppColors.darkSurface.withValues(alpha: 0.5)
                  : Colors.white.withValues(alpha: 0.7),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              summary.message,
              style: theme.textTheme.bodyLarge?.copyWith(
                fontSize: 12,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
