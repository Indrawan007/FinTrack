import 'package:equatable/equatable.dart';
import 'package:fintrack/domain/entities/transaction_totals.dart';
import 'package:fintrack/domain/repositories/transaction_repository.dart';

/// Data class untuk ringkasan keuangan.
///
/// Memakai [Equatable] supaya `SummaryLoaded.props` membandingkan **nilai**,
/// bukan identitas objek — sebelumnya ringkasan yang isinya sama tetap
/// dianggap state baru sehingga widget ikut rebuild.
class FinancialSummary extends Equatable {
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

  @override
  List<Object?> get props => [
        totalIncome,
        totalExpense,
        balance,
        // Map tidak punya `==` berbasis isi, jadi dibandingkan per entri.
        expenseByCategory.entries
            .map((entry) => '${entry.key}:${entry.value}')
            .join('|'),
      ];
}

/// Use case untuk mendapatkan ringkasan keuangan.
///
/// Semua angka diambil dari **satu** query agregasi per kategori
/// ([TransactionRepository.getTotalsByCategory]): total pemasukan dan
/// pengeluaran cukup dijumlahkan dari hasil tersebut. Sebelumnya usecase
/// ini menjalankan tiga query paralel untuk data yang sama.
class GetSummary {
  final TransactionRepository _repository;

  GetSummary(this._repository);

  /// Mendapatkan ringkasan keuangan untuk periode [startDate] - [endDate].
  Future<FinancialSummary> call({
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    final totalsByCategory = await _repository.getTotalsByCategory(
      startDate: startDate,
      endDate: endDate,
    );

    var totalIncome = 0.0;
    var totalExpense = 0.0;
    final expenseByCategory = <String, double>{};

    // Urutan iterasi mengikuti query (`ORDER BY expense DESC`), jadi peta
    // yang dihasilkan tetap terurut untuk pie chart / daftar kategori.
    for (final entry in totalsByCategory.entries) {
      final totals = entry.value;
      totalIncome += totals.income;
      totalExpense += totals.expense;

      if (totals.expense > 0) {
        expenseByCategory[entry.key] = totals.expense;
      }
    }

    return FinancialSummary(
      totalIncome: totalIncome,
      totalExpense: totalExpense,
      balance: totalIncome - totalExpense,
      expenseByCategory: expenseByCategory,
    );
  }
}
