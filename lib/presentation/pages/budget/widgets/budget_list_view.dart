import 'package:fintrack/core/constants/app_colors.dart';
import 'package:fintrack/core/constants/app_strings.dart';
import 'package:fintrack/presentation/cubits/budget/budget_state.dart';
import 'package:fintrack/presentation/widgets/empty_state.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../domain/entities/budget_entity.dart';
import 'budget_alert.dart';
import 'budget_card.dart';

// ============================================================
// BudgetListView
// ============================================================

class BudgetListView extends StatelessWidget {
  final BudgetLoaded state;
  final void Function(BudgetEntity) onEdit;
  final void Function(BudgetEntity) onDelete;

  const BudgetListView({
    super.key,
    required this.state,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (state.overBudgets.isNotEmpty)
          BudgetAlert(
            message: AppStrings.budgetOverCount(state.overBudgets.length),
            color: AppColors.expense,
            icon: Icons.warning_rounded,
          ),
        if (state.nearLimitBudgets.isNotEmpty)
          BudgetAlert(
            message: AppStrings.budgetNearLimitCount(
              state.nearLimitBudgets.length,
            ),
            color: AppColors.warning,
            icon: Icons.info_rounded,
          ),
        const SizedBox(height: 8),
        ...state.budgets.map(
          (budget) => Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: BudgetCard(
              budget: budget,
              onEdit: () => onEdit(budget),
              onDelete: () => onDelete(budget),
            ),
          ),
        ),
        const SizedBox(height: 80),
      ],
    );
  }
}

class EmptyBudgetState extends StatelessWidget {
  final VoidCallback onAddTap;

  const EmptyBudgetState({super.key, required this.onAddTap});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const EmptyState(
              icon: Icons.savings_rounded,
              title: AppStrings.noBudgetYet,
              subtitle: AppStrings.noBudgetYetSub,
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: onAddTap,
              icon: const Icon(Icons.add_rounded),
              label: const Text(AppStrings.createBudget),
            ),
          ],
        ),
      ),
    );
  }
}
