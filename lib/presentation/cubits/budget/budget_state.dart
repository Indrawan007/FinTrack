import 'package:equatable/equatable.dart';

import '../../../domain/entites/budget_entity.dart';

/// State untuk BudgetCubit.
sealed class BudgetState extends Equatable {
  const BudgetState();

  @override
  List<Object?> get props => [];
}

class BudgetInitial extends BudgetState {
  const BudgetInitial();
}

class BudgetLoading extends BudgetState {
  const BudgetLoading();
}

class BudgetLoaded extends BudgetState {
  final List<BudgetEntity> budgets;

  const BudgetLoaded(this.budgets);

  /// Budget yang sudah melebihi limit.
  List<BudgetEntity> get overBudgets =>
      budgets.where((b) => b.isOverBudget).toList();

  /// Budget yang mendekati limit (>= 80%).
  List<BudgetEntity> get nearLimitBudgets =>
      budgets.where((b) => b.isNearLimit).toList();

  @override
  List<Object?> get props => [budgets];
}

class BudgetError extends BudgetState {
  final String message;

  const BudgetError(this.message);

  @override
  List<Object?> get props => [message];
}
