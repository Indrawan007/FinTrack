import 'dart:async';

import 'package:fintrack/core/constants/app_enums.dart';
import 'package:fintrack/core/services/data_change_notifier.dart';
import 'package:fintrack/core/utils/extensions.dart';
import 'package:fintrack/domain/usecases/add_transaction.dart';
import 'package:fintrack/domain/usecases/delete_transaction.dart';
import 'package:fintrack/presentation/cubits/transaction/transaction_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../domain/entites/transaction_entity.dart';
import '../../../domain/usecases/get_transaction.dart';

/// Cubit yang mengelola state transaksi keuangan.
///
/// **PENTING**: Cubit ini di-register sebagai SINGLETON di DI.
/// Jadi semua halaman share instance yang sama = data real-time!
///
/// Setelah setiap perubahan (add/delete), akan broadcast event
/// via [DataChangeNotifier] agar cubit lain bisa refresh.
class TransactionCubit extends Cubit<TransactionState> {
  final GetTransactions _getTransactions;
  final AddTransaction _addTransaction;
  final DeleteTransaction _deleteTransaction;

  // Simpan filter terakhir untuk auto-reload
  DateTime? _lastStartDate;
  DateTime? _lastEndDate;
  TransactionType? _lastType;

  TransactionCubit({
    required GetTransactions getTransactions,
    required AddTransaction addTransaction,
    required DeleteTransaction deleteTransaction,
  })  : _getTransactions = getTransactions,
        _addTransaction = addTransaction,
        _deleteTransaction = deleteTransaction,
        super(const TransactionInitial());

  /// Memuat transaksi bulan ini (atau range custom).
  Future<void> loadTransactions({
    DateTime? startDate,
    DateTime? endDate,
    TransactionType? type,
  }) async {
    emit(const TransactionLoading());

    try {
      final now = DateTime.now();
      final start = startDate ?? now.startOfMonth;
      final end = endDate ?? now.endOfMonth;

      // Simpan filter untuk reload
      _lastStartDate = start;
      _lastEndDate = end;
      _lastType = type;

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

  /// Reload dengan filter terakhir.
  Future<void> reload() async {
    await loadTransactions(
      startDate: _lastStartDate,
      endDate: _lastEndDate,
      type: _lastType,
    );
  }

  /// Menambahkan transaksi baru.
  ///
  /// Setelah berhasil:
  /// 1. Refresh data lokal
  /// 2. Broadcast event agar cubit lain (Summary, Budget, dll) refresh
  Future<void> addNewTransaction(TransactionEntity transaction) async {
    try {
      await _addTransaction(transaction);

      // ✅ Refresh data cubit ini
      await reload();

      // ✅ Broadcast agar cubit lain refresh
      DataChangeNotifier().notify(DataChangeType.transactionAdded);
    } catch (e) {
      emit(TransactionError('Gagal menambahkan transaksi: ${e.toString()}'));
    }
  }

  /// Menghapus transaksi.
  Future<void> removeTransaction(String id) async {
    try {
      await _deleteTransaction(id);
      await reload();

      // ✅ Broadcast event
      DataChangeNotifier().notify(DataChangeType.transactionDeleted);
    } catch (e) {
      emit(TransactionError('Gagal menghapus transaksi: ${e.toString()}'));
    }
  }
}
