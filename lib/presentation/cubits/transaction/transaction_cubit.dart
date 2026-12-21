import 'dart:async';

import 'package:fintrack/core/constants/app_enums.dart';
import 'package:fintrack/core/services/data_change_notifier.dart';
import 'package:fintrack/core/utils/extensions.dart';
import 'package:fintrack/domain/usecases/add_transaction.dart';
import 'package:fintrack/domain/usecases/delete_transaction.dart';
import 'package:fintrack/presentation/cubits/transaction/transaction_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../domain/entities/transaction_entity.dart';
import '../../../domain/usecases/get_transaction.dart';

/// Cubit yang mengelola state transaksi keuangan.
///
/// Cubit ini di-register sebagai **factory** (satu instance per halaman,
/// ditutup lewat `dispose()` halaman). Sinkronisasi antar halaman
/// dilakukan lewat [DataChangeNotifier]: setiap perubahan data di-broadcast,
/// lalu semua cubit yang masih hidup memuat ulang datanya sendiri.
class TransactionCubit extends Cubit<TransactionState> {
  final GetTransactions _getTransactions;
  final AddTransaction _addTransaction;
  final DeleteTransaction _deleteTransaction;

  StreamSubscription<DataChangeType>? _dataChangeSubscription;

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
        super(const TransactionInitial()) {
    // Dengarkan perubahan dari halaman lain (mis. tambah transaksi).
    _dataChangeSubscription = DataChangeNotifier().stream.listen(_onDataChange);
  }

  void _onDataChange(DataChangeType type) {
    final isTransactionChange = type == DataChangeType.transactionAdded ||
        type == DataChangeType.transactionDeleted ||
        type == DataChangeType.transactionUpdated;

    if (isTransactionChange && !isClosed) {
      reload();
    }
  }

  /// Memuat transaksi bulan ini (atau range custom).
  Future<void> loadTransactions({
    DateTime? startDate,
    DateTime? endDate,
    TransactionType? type,
  }) async {
    if (isClosed) return;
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

      // Cubit bisa saja sudah ditutup (halaman ditutup) saat query selesai.
      if (isClosed) return;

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
      if (isClosed) return;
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
  /// Setelah berhasil, event di-broadcast via [DataChangeNotifier]
  /// sehingga cubit di halaman lain (Beranda, Riwayat, Ringkasan,
  /// Anggaran) ikut memuat ulang datanya.
  /// Mengembalikan `true` jika transaksi benar-benar tersimpan, sehingga
  /// UI bisa menampilkan pesan sukses/gagal yang akurat.
  Future<bool> addNewTransaction(TransactionEntity transaction) async {
    try {
      await _addTransaction(transaction);
      DataChangeNotifier().notify(DataChangeType.transactionAdded);
      return true;
    } catch (e) {
      if (!isClosed) {
        emit(TransactionError('Gagal menambahkan transaksi: ${e.toString()}'));
      }
      return false;
    }
  }

  /// Menghapus transaksi lalu broadcast perubahan.
  Future<void> removeTransaction(String id) async {
    try {
      await _deleteTransaction(id);
      DataChangeNotifier().notify(DataChangeType.transactionDeleted);
    } catch (e) {
      if (isClosed) return;
      emit(TransactionError('Gagal menghapus transaksi: ${e.toString()}'));
    }
  }

  @override
  Future<void> close() async {
    await _dataChangeSubscription?.cancel();
    return super.close();
  }
}
