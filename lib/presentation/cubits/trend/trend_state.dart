import 'package:equatable/equatable.dart';
import 'package:fintrack/core/constants/app_enums.dart';

import '../../../domain/entities/trend_entity.dart';

/// State untuk TrendCubit.
sealed class TrendState extends Equatable {
  const TrendState();

  @override
  List<Object?> get props => [];
}

class TrendInitial extends TrendState {
  const TrendInitial();
}

class TrendLoading extends TrendState {
  const TrendLoading();
}

class TrendLoaded extends TrendState {
  final List<TrendPoint> points;
  final DateRange selectedRange;

  const TrendLoaded({
    required this.points,
    required this.selectedRange,
  });

  /// Nilai income tertinggi untuk skala Y axis chart.
  int get maxIncome => points.isEmpty
      ? 0
      : points.map((p) => p.income).reduce((a, b) => a > b ? a : b);

  /// Nilai expense tertinggi untuk skala Y axis chart.
  int get maxExpense => points.isEmpty
      ? 0
      : points.map((p) => p.expense).reduce((a, b) => a > b ? a : b);

  /// Nilai maksimum keseluruhan (untuk scale chart).
  double get maxValue {
    final max = maxIncome > maxExpense ? maxIncome : maxExpense;
    // Tambah 10% padding agar chart tidak terpotong (int * double = double)
    return max * 1.1;
  }

  @override
  List<Object?> get props => [points, selectedRange];
}

class TrendError extends TrendState {
  final String message;

  const TrendError(this.message);

  @override
  List<Object?> get props => [message];
}
