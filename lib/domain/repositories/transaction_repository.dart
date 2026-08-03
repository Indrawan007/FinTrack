import 'package:fintrack/core/constants/app_enums.dart';

import '../entites/transaction_entity.dart';

/// Kontrak repository untuk operasi transaksi.
///
/// Didefinisikan di domain layer agar tidak bergantung
/// pada implementasi database tertentu (Dependency Inversion).
abstract class TransactionRepository {
  /// Mengambil semua transaksi dengan filter opsional.
  ///
  /// [startDate] dan [endDate] untuk filter rentang tanggal.
  /// [type] untuk filter jenis transaksi.
  Future<List<TransactionEntity>> getTransactions({
    DateTime? startDate,
    DateTime? endDate,
    TransactionType? type,
  });

  /// Mengambil transaksi berdasarkan [id].
  Future<TransactionEntity?> getTransactionById(String id);

  /// Menyimpan transaksi baru.
  Future<void> addTransaction(TransactionEntity transaction);

  /// Memperbarui transaksi yang sudah ada.
  Future<void> updateTransaction(TransactionEntity transaction);

  /// Menghapus transaksi berdasarkan [id].
  Future<void> deleteTransaction(String id);

  /// Mendapatkan total pemasukan dalam rentang waktu.
  Future<double> getTotalIncome({
    required DateTime startDate,
    required DateTime endDate,
  });

  /// Mendapatkan total pengeluaran dalam rentang waktu.
  Future<double> getTotalExpense({
    required DateTime startDate,
    required DateTime endDate,
  });

  /// Mendapatkan pengeluaran per kategori untuk chart.
  Future<Map<String, double>> getExpenseByCategory({
    required DateTime startDate,
    required DateTime endDate,
  });
}
