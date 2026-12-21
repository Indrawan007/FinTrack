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
///
/// [totalIncome] dan [totalExpense] adalah total **seluruh rentang filter**
/// (dari query agregasi), bukan hasil penjumlahan [transactions] yang
/// mungkin baru sebagian karena pagination.
class TransactionLoaded extends TransactionState {
  final List<TransactionEntity> transactions;
  final double totalIncome;
  final double totalExpense;

  /// Masih ada transaksi lain yang belum dimuat.
  final bool hasMore;

  /// Sedang memuat halaman berikutnya (data lama tetap ditampilkan).
  final bool isLoadingMore;

  const TransactionLoaded({
    required this.transactions,
    this.totalIncome = 0,
    this.totalExpense = 0,
    this.hasMore = false,
    this.isLoadingMore = false,
  });

  /// Saldo = total pemasukan - total pengeluaran.
  double get balance => totalIncome - totalExpense;

  TransactionLoaded copyWith({
    List<TransactionEntity>? transactions,
    double? totalIncome,
    double? totalExpense,
    bool? hasMore,
    bool? isLoadingMore,
  }) {
    return TransactionLoaded(
      transactions: transactions ?? this.transactions,
      totalIncome: totalIncome ?? this.totalIncome,
      totalExpense: totalExpense ?? this.totalExpense,
      hasMore: hasMore ?? this.hasMore,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
    );
  }

  @override
  List<Object?> get props => [
        transactions,
        totalIncome,
        totalExpense,
        hasMore,
        isLoadingMore,
      ];
}

/// State ketika terjadi error.
class TransactionError extends TransactionState {
  final String message;

  const TransactionError(this.message);

  @override
  List<Object?> get props => [message];
}
