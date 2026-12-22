import 'package:fintrack/core/constants/error_strings.dart';
import 'package:fintrack/domain/repositories/budget_repository.dart';
import 'package:fintrack/domain/repositories/transaction_repository.dart';
import 'package:uuid/uuid.dart';

import '../entities/budget_entity.dart';
import '../entities/transaction_totals.dart';

class ManageBudget {
  final BudgetRepository _budgetRepo;
  final TransactionRepository _transactionRepo;

  ManageBudget({
    required BudgetRepository budgetRepository,
    required TransactionRepository transactionRepository,
  })  : _budgetRepo = budgetRepository,
        _transactionRepo = transactionRepository;

  /// Ambil semua budget aktif dengan usage aktual.
  Future<List<BudgetEntity>> getActiveBudgetsWithUsage() async {
    final budgets = await _budgetRepo.getActiveBudgets();
    return _calculateUsage(budgets);
  }

  /// Hitung spent amount aktual per budget berdasarkan transaksi.
  ///
  /// **PERFORMA:** dulu satu query per budget (N+1). Sekarang satu query
  /// untuk rentang gabungan semua budget, lalu tiap budget memfilter
  /// baris harian yang masuk rentangnya di memori.
  ///
  /// Pengeluaran dicocokkan lewat `categoryId`, bukan nama kategori: nama
  /// bisa kembar sehingga pengeluaran satu kategori bisa ikut terhitung di
  /// anggaran kategori lain.
  Future<List<BudgetEntity>> _calculateUsage(
    List<BudgetEntity> budgets,
  ) async {
    if (budgets.isEmpty) return const [];

    var rangeStart = budgets.first.startDate;
    var rangeEnd = budgets.first.endDate;

    for (final budget in budgets.skip(1)) {
      if (budget.startDate.isBefore(rangeStart)) {
        rangeStart = budget.startDate;
      }
      if (budget.endDate.isAfter(rangeEnd)) {
        rangeEnd = budget.endDate;
      }
    }

    final expenses = await _transactionRepo.getExpenseByCategoryPerDay(
      startDate: rangeStart,
      endDate: rangeEnd,
    );

    // Kelompokkan pengeluaran harian per kategori sekali saja.
    final expensesByCategory = <String, List<CategoryDailyExpense>>{};
    for (final expense in expenses) {
      final categoryId = expense.categoryId;
      if (categoryId == null) continue; // kategori sudah dihapus
      expensesByCategory.putIfAbsent(categoryId, () => []).add(expense);
    }

    return budgets.map((budget) {
      final expensesForCategory = expensesByCategory[budget.categoryId];

      if (expensesForCategory == null) {
        return budget.copyWith(spentAmount: 0);
      }

      // Bandingkan per tanggal (abaikan jam) karena bucket harian
      // selalu bertanda 00:00.
      final startDay = DateTime(
        budget.startDate.year,
        budget.startDate.month,
        budget.startDate.day,
      );
      final endDay = DateTime(
        budget.endDate.year,
        budget.endDate.month,
        budget.endDate.day,
      );

      var spent = 0;
      for (final expense in expensesForCategory) {
        final day = DateTime(
          expense.day.year,
          expense.day.month,
          expense.day.day,
        );

        if (day.isBefore(startDay) || day.isAfter(endDay)) continue;
        spent += expense.amount;
      }

      return budget.copyWith(spentAmount: spent);
    }).toList();
  }

  /// Samakan batas periode budget ke satu representasi.
  ///
  /// Tanggal dari date picker tidak membawa jam (00:00). Tanpa normalisasi,
  /// periode "1–31 Des" tersimpan sebagai `2026-12-31T00:00:00.000`, sehingga
  /// sejak 31 Des 00:00:01 budget dianggap berakhir: hilang dari daftar,
  /// diarsipkan `cleanupExpiredBudgets`, notifikasi berhenti, dan transaksi
  /// hari itu tidak masuk `spentAmount` (query memakai `date <= end_date`).
  ///
  /// Semua penulisan melewati [saveBudget], jadi cukup dinormalisasi di sini:
  /// [startDate] ke awal hari, [endDate] ke akhir hari.
  static BudgetEntity normalizeRange(BudgetEntity budget) {
    final start = DateTime(
      budget.startDate.year,
      budget.startDate.month,
      budget.startDate.day,
    );
    final end = DateTime(
      budget.endDate.year,
      budget.endDate.month,
      budget.endDate.day,
      23,
      59,
      59,
      999,
    );

    if (start == budget.startDate && end == budget.endDate) return budget;
    return budget.copyWith(startDate: start, endDate: end);
  }

  /// Buat budget baru.
  ///
  /// ID dan timestamp dibuat di sini (bukan di UI) supaya halaman hanya
  /// mengirim data yang diisi user.
  Future<BudgetEntity> createBudget({
    required String categoryId,
    String? categoryName,
    required int limitAmount,
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    final budget = normalizeRange(
      BudgetEntity(
        id: const Uuid().v4(),
        categoryId: categoryId,
        categoryName: categoryName,
        limitAmount: limitAmount,
        startDate: startDate,
        endDate: endDate,
        createdAt: DateTime.now(),
      ),
    );

    await saveBudget(budget);
    return budget;
  }

  /// Perbarui limit dan rentang waktu budget yang sudah ada.
  Future<BudgetEntity> updateBudget(
    BudgetEntity existing, {
    required int limitAmount,
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    final updated = normalizeRange(
      existing.copyWith(
        limitAmount: limitAmount,
        startDate: startDate,
        endDate: endDate,
      ),
    );

    await saveBudget(updated);
    return updated;
  }

  /// Simpan/update budget dengan validasi.
  ///
  /// Batas periode dinormalisasi dulu (lihat [normalizeRange]) supaya anggaran
  /// tidak berakhir di awal hari terakhirnya.
  Future<void> saveBudget(BudgetEntity budget) async {
    if (budget.limitAmount <= 0) {
      throw ArgumentError(ErrorStrings.budgetLimitMustBePositive);
    }
    if (budget.endDate.isBefore(budget.startDate)) {
      throw ArgumentError(ErrorStrings.endDateBeforeStartDate);
    }

    final normalized = normalizeRange(budget);
    final existing = await _budgetRepo.getBudgetById(normalized.id);
    if (existing != null) {
      await _budgetRepo.updateBudget(normalized);
    } else {
      await _budgetRepo.addBudget(normalized);
    }
  }

  Future<void> deleteBudget(String id) => _budgetRepo.deleteBudget(id);

  Future<void> archiveBudget(String id) => _budgetRepo.archiveBudget(id);

  /// Cek & archive budget yang sudah expired.
  ///
  /// Return: list budget yang baru saja di-archive
  /// (untuk ditampilkan summary/motivational message).
  Future<List<BudgetEntity>> cleanupExpiredBudgets() async {
    final expired = await _budgetRepo.getExpiredBudgets();
    final withUsage = await _calculateUsage(expired);

    // Archive semua budget yang expired
    for (final budget in expired) {
      await _budgetRepo.archiveBudget(budget.id);
    }

    return withUsage;
  }
}
