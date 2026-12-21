import 'package:equatable/equatable.dart';

import 'transaction_entity.dart';

/// Satu halaman transaksi beserta total **seluruh rentang filter**.
///
/// Total dihitung lewat query agregasi (`getTotalIncome` / `getTotalExpense`),
/// bukan dari daftar yang dimuat, sehingga tetap benar walaupun daftar
/// transaksi dipaginasi.
class TransactionPage extends Equatable {
  final List<TransactionEntity> transactions;
  final double totalIncome;
  final double totalExpense;

  /// Apakah masih ada transaksi lain setelah halaman ini.
  final bool hasMore;

  const TransactionPage({
    required this.transactions,
    this.totalIncome = 0,
    this.totalExpense = 0,
    this.hasMore = false,
  });

  double get balance => totalIncome - totalExpense;

  @override
  List<Object?> get props => [
        transactions,
        totalIncome,
        totalExpense,
        hasMore,
      ];
}
