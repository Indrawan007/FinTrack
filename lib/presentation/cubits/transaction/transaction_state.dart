import 'package:equatable/equatable.dart';

import '../../../domain/entities/transaction_entity.dart';

/// State untuk TransactionCubit.
///
/// Menggunakan sealed class pattern untuk state yang type-safe
/// dan exhaustive switch matching.
sealed class TransactionState extends Equatable {
  const TransactionState();

  @override
  List<Object?> get props => [];
}

/// State awal sebelum data dimuat.
class TransactionInitial extends TransactionState {
  const TransactionInitial();
}

/// State saat data sedang dimuat.
class TransactionLoading extends TransactionState {
  const TransactionLoading();
}

/// State ketika data berhasil dimuat.
class TransactionLoaded extends TransactionState {
  final List<TransactionEntity> transactions;
  final double totalIncome;
  final double totalExpense;

  const TransactionLoaded({
    required this.transactions,
    this.totalIncome = 0,
    this.totalExpense = 0,
  });

  /// Saldo = total pemasukan - total pengeluaran.
  double get balance => totalIncome - totalExpense;

  @override
  List<Object?> get props => [transactions, totalIncome, totalExpense];
}

/// State ketika terjadi error.
class TransactionError extends TransactionState {
  final String message;

  const TransactionError(this.message);

  @override
  List<Object?> get props => [message];
}
