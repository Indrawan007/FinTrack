import 'package:fintrack/core/constants/app_strings.dart';
import 'package:fintrack/core/di/injection.dart';
import 'package:fintrack/core/services/budget_notifier_service.dart';
import 'package:fintrack/presentation/cubits/budget/budget_cubit.dart';
import 'package:fintrack/presentation/cubits/budget/budget_state.dart';
import 'package:fintrack/presentation/widgets/budget_summary_dialog.dart';
import 'package:fintrack/presentation/widgets/confirm_dialog.dart';
import 'package:fintrack/presentation/widgets/empty_state.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../domain/entities/budget_entity.dart';
import 'widgets/add_budget_sheet.dart';
import 'widgets/budget_list_view.dart';

/// Halaman manajemen anggaran (budget) per kategori.
class BudgetPage extends StatefulWidget {
  const BudgetPage({super.key});

  @override
  State<BudgetPage> createState() => _BudgetPageState();
}

class _BudgetPageState extends State<BudgetPage> {
  late final BudgetCubit _budgetCubit;

  @override
  void initState() {
    super.initState();
    _budgetCubit = sl<BudgetCubit>();
    _budgetCubit.loadBudgets();
  }

  @override
  void dispose() {
    _budgetCubit.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider.value(
      value: _budgetCubit,
      child: Scaffold(
        appBar: AppBar(
          title: const Text(AppStrings.titleBudget),
          actions: [
            // Tombol cek notifikasi manual — hanya untuk debugging,
            // tidak ditampilkan di build release.
            if (kDebugMode)
              IconButton(
                icon: const Icon(Icons.notifications_active_rounded),
                tooltip: AppStrings.checkBudgetNotification,
                onPressed: () async {
                  await sl<BudgetNotifierService>().resetAllFlags();
                  await sl<BudgetNotifierService>().checkAllBudgets();

                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(AppStrings.budgetCheckDone),
                        behavior: SnackBarBehavior.floating,
                        duration: Duration(seconds: 2),
                      ),
                    );
                  }
                },
              ),
            IconButton(
              icon: const Icon(Icons.add_rounded),
              tooltip: AppStrings.addBudget,
              onPressed: () => _showAddBudgetSheet(context),
            ),
          ],
        ),
        body: BlocConsumer<BudgetCubit, BudgetState>(
          listener: (context, state) {
            // Show dialog summary untuk budget yang baru expired
            if (state is BudgetLoaded && state.recentlyExpired.isNotEmpty) {
              Future.delayed(const Duration(milliseconds: 500), () {
                if (context.mounted) {
                  BudgetSummaryDialog.show(
                    context,
                    expiredBudgets: state.recentlyExpired,
                    onDismiss: () {
                      context.read<BudgetCubit>().dismissExpiredSummary();
                    },
                  );
                }
              });
            }
          },
          builder: (context, state) {
            return switch (state) {
              BudgetLoading() => const Center(
                  child: CircularProgressIndicator(),
                ),
              BudgetError(:final message) => EmptyState(
                  icon: Icons.error_outline_rounded,
                  title: AppStrings.errorTitle,
                  subtitle: message,
                ),
              BudgetLoaded(:final budgets) => budgets.isEmpty
                  ? EmptyBudgetState(
                      onAddTap: () => _showAddBudgetSheet(context),
                    )
                  : BudgetListView(
                      state: state,
                      onEdit: (b) => _showAddBudgetSheet(context, budget: b),
                      onDelete: (b) => _confirmDelete(context, b),
                    ),
              _ => const SizedBox.shrink(),
            };
          },
        ),
      ),
    );
  }

  void _showAddBudgetSheet(BuildContext context, {BudgetEntity? budget}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      enableDrag: true,
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.9,
      ),
      builder: (_) => BlocProvider.value(
        value: _budgetCubit,
        child: AddBudgetSheet(existingBudget: budget),
      ),
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    BudgetEntity budget,
  ) async {
    final confirmed = await ConfirmDialog.show(
      context,
      title: AppStrings.deleteBudget,
      message: AppStrings.deleteBudgetConfirm(budget.categoryName ?? ''),
    );

    // deleteBudget hanya butuh ID; periode tidak relevan.
    if (confirmed && context.mounted) {
      _budgetCubit.deleteBudget(budget.id);
    }
  }
}
