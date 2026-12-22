import 'package:fintrack/core/constants/app_enums.dart';

import '../entities/transaction_entity.dart';
import '../entities/transaction_totals.dart';

/// Kontrak repository untuk operasi transaksi keuangan.
///
/// Didefinisikan di domain layer agar tidak bergantung pada
/// implementasi database tertentu (Dependency Inversion Principle).
///
/// Implementasi konkret ada di [TransactionRepositoryImpl].
abstract class TransactionRepository {
  /// Mengambil semua transaksi dengan filter opsional.
  ///
  /// Parameter opsional:
  /// - [startDate]: Filter tanggal mulai (inclusive)
  /// - [endDate]  : Filter tanggal akhir (inclusive)
  /// - [type]     : Filter jenis transaksi (income/expense)
  ///
  /// Return: List transaksi diurutkan dari terbaru ke terlama.
  Future<List<TransactionEntity>> getTransactions({
    DateTime? startDate,
    DateTime? endDate,
    TransactionType? type,
    int? limit,
    int? offset,
  });

  /// Menyimpan transaksi baru ke database.
  ///
  /// Throws [Exception] jika terjadi error saat insert.
  Future<void> addTransaction(TransactionEntity transaction);

  /// Memperbarui transaksi yang sudah ada.
  ///
  /// Transaksi dicari berdasarkan `transaction.id`.
  Future<void> updateTransaction(TransactionEntity transaction);

  /// Menghapus transaksi berdasarkan [id].
  Future<void> deleteTransaction(String id);

  /// Menghitung total pemasukan dalam rentang waktu.
  ///
  /// Return 0 jika tidak ada data.
  Future<int> getTotalIncome({
    required DateTime startDate,
    required DateTime endDate,
  });

  /// Menghitung total pengeluaran dalam rentang waktu.
  ///
  /// Return 0 jika tidak ada data.
  Future<int> getTotalExpense({
    required DateTime startDate,
    required DateTime endDate,
  });

  /// Total pemasukan **dan** pengeluaran dalam rentang, satu query.
  ///
  /// Implementasi bawaan menjalankan dua query yang sudah ada, sehingga kelas
  /// yang tidak bisa SQL (fake/mock di test) tetap bekerja. Implementasi
  /// sungguhan menimpanya dengan satu query agregat.
  Future<TransactionTotals> getTotals({
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    final totals = await Future.wait([
      getTotalIncome(startDate: startDate, endDate: endDate),
      getTotalExpense(startDate: startDate, endDate: endDate),
    ]);
    return TransactionTotals(income: totals[0], expense: totals[1]);
  }

  /// Total pemasukan & pengeluaran **per kategori** dalam rentang.
  ///
  /// Key = nama kategori, diurutkan dari pengeluaran terbesar.
  ///
  /// Satu query sudah cukup untuk seluruh ringkasan (total pemasukan,
  /// total pengeluaran, dan distribusi per kategori), sehingga
  /// `GetSummary` tidak menjalankan tiga query terpisah.
  Future<Map<String, TransactionTotals>> getTotalsByCategory({
    required DateTime startDate,
    required DateTime endDate,
  });

  /// Total pemasukan & pengeluaran **per hari** dalam rentang.
  ///
  /// Key = tanggal (jam 00:00). Satu query agregasi untuk seluruh rentang,
  /// sehingga membangun trend mingguan/bulanan tidak lagi N+1.
  Future<Map<DateTime, TransactionTotals>> getTotalsByDay({
    required DateTime startDate,
    required DateTime endDate,
  });

  /// Total pemasukan & pengeluaran **per bulan** dalam rentang.
  ///
  /// Key = tanggal 1 pada bulan tersebut.
  Future<Map<DateTime, TransactionTotals>> getTotalsByMonth({
    required DateTime startDate,
    required DateTime endDate,
  });

  /// Pengeluaran per kategori **per hari** dalam rentang.
  ///
  /// Satu query untuk banyak budget: rentang tanggal tiap budget difilter
  /// di memori oleh pemanggil.
  Future<List<CategoryDailyExpense>> getExpenseByCategoryPerDay({
    required DateTime startDate,
    required DateTime endDate,
  });
}
