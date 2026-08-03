import 'package:fintrack/core/constants/app_enums.dart';
import 'package:fintrack/core/utils/extensions.dart';
import 'package:fintrack/domain/usecases/add_transaction.dart';
import 'package:fintrack/domain/usecases/delete_transaction.dart';
import 'package:fintrack/presentation/cubits/transaction/transaction_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../domain/entites/transaction_entity.dart';
import '../../../domain/usecases/get_transaction.dart';

/// Cubit yang mengelola state transaksi keuangan.
///
/// Bertanggung jawab untuk:
/// - Memuat daftar transaksi (dengan filter)
/// - Menambahkan transaksi baru
/// - Menghapus transaksi
/// - Menghitung total pemasukan/pengeluaran
class TransactionCubit extends Cubit<TransactionState> {
  final GetTransactions _getTransactions;
  final AddTransaction _addTransaction;
  final DeleteTransaction _deleteTransaction;

  TransactionCubit({
    required GetTransactions getTransactions,
    required AddTransaction addTransaction,
    required DeleteTransaction deleteTransaction,
  })  : _getTransactions = getTransactions,
        _addTransaction = addTransaction,
        _deleteTransaction = deleteTransaction,
        super(const TransactionInitial());

  /// Memuat transaksi bulan ini.
  ///
  /// Dipanggil saat halaman pertama kali dibuka
  /// dan setelah ada perubahan data (add/delete).
  Future<void> loadTransactions({
    DateTime? startDate,
    DateTime? endDate,
    TransactionType? type,
  }) async {
    emit(const TransactionLoading());

    try {
      // Default: bulan ini
      final now = DateTime.now();
      final start = startDate ?? now.startOfMonth;
      final end = endDate ?? now.endOfMonth;

      final transactions = await _getTransactions(
        startDate: start,
        endDate: end,
        type: type,
      );

      // Hitung total
      double totalIncome = 0;
      double totalExpense = 0;

      for (final tx in transactions) {
        if (tx.type == TransactionType.income) {
          totalIncome += tx.amount;
        } else {
          totalExpense += tx.amount;
        }
      }

      emit(TransactionLoaded(
        transactions: transactions,
        totalIncome: totalIncome,
        totalExpense: totalExpense,
      ));
    } catch (e) {
      emit(TransactionError('Gagal memuat transaksi: ${e.toString()}'));
    }
  }

  /// Menambahkan transaksi baru dan me-refresh daftar.
  Future<void> addNewTransaction(TransactionEntity transaction) async {
    try {
      await _addTransaction(transaction);
      await loadTransactions(); // Refresh data
    } catch (e) {
      emit(TransactionError('Gagal menambahkan transaksi: ${e.toString()}'));
    }
  }

  /// Menghapus transaksi dan me-refresh daftar.
  Future<void> removeTransaction(String id) async {
    try {
      await _deleteTransaction(id);
      await loadTransactions(); // Refresh data
    } catch (e) {
      emit(TransactionError('Gagal menghapus transaksi: ${e.toString()}'));
    }
  }
}
