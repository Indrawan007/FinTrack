import 'package:equatable/equatable.dart';

import '../../../domain/entities/budget_entity.dart';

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

  /// Budget yang baru saja expired & di-archive (untuk summary).
  final List<BudgetEntity> recentlyExpired;

  const BudgetLoaded({
    required this.budgets,
    this.recentlyExpired = const [],
  });

  List<BudgetEntity> get overBudgets =>
      budgets.where((b) => b.isOverBudget).toList();

  List<BudgetEntity> get nearLimitBudgets =>
      budgets.where((b) => b.isNearLimit).toList();

  BudgetLoaded copyWith({
    List<BudgetEntity>? budgets,
    List<BudgetEntity>? recentlyExpired,
  }) {
    return BudgetLoaded(
      budgets: budgets ?? this.budgets,
      recentlyExpired: recentlyExpired ?? this.recentlyExpired,
    );
  }

  @override
  List<Object?> get props => [budgets, recentlyExpired];
}

class BudgetError extends BudgetState {
  final String message;
  const BudgetError(this.message);

  @override
  List<Object?> get props => [message];
}
