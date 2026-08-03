import 'package:fintrack/domain/repositories/transaction_repository.dart';

/// Data class untuk ringkasan keuangan.
class FinancialSummary {
  final double totalIncome;
  final double totalExpense;
  final double balance;
  final Map<String, double> expenseByCategory;

  const FinancialSummary({
    required this.totalIncome,
    required this.totalExpense,
    required this.balance,
    required this.expenseByCategory,
  });
}

/// Use case untuk mendapatkan ringkasan keuangan.
///
/// Mengagregasi data dari beberapa query menjadi satu objek
/// [FinancialSummary] yang lengkap.
class GetSummary {
  final TransactionRepository _repository;

  GetSummary(this._repository);

  /// Mendapatkan ringkasan keuangan untuk periode [startDate] - [endDate].
  Future<FinancialSummary> call({
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    // Jalankan query secara paralel untuk performa optimal
    final results = await Future.wait([
      _repository.getTotalIncome(startDate: startDate, endDate: endDate),
      _repository.getTotalExpense(startDate: startDate, endDate: endDate),
      _repository.getExpenseByCategory(startDate: startDate, endDate: endDate),
    ]);

    final totalIncome = results[0] as double;
    final totalExpense = results[1] as double;
    final expenseByCategory = results[2] as Map<String, double>;

    return FinancialSummary(
      totalIncome: totalIncome,
      totalExpense: totalExpense,
      balance: totalIncome - totalExpense,
      expenseByCategory: expenseByCategory,
    );
  }
}
