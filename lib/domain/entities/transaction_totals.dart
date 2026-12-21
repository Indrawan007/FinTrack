import 'package:equatable/equatable.dart';

/// Agregat pemasukan & pengeluaran pada satu bucket waktu (hari atau bulan).
///
/// Dipakai untuk membangun trend dan ringkasan dengan **satu** query
/// agregasi, menggantikan pola lama yang menjalankan dua query per titik
/// data (mis. 24 query untuk trend tahunan).
class TransactionTotals extends Equatable {
  final double income;
  final double expense;

  const TransactionTotals({this.income = 0, this.expense = 0});

  /// Nilai nol untuk bucket yang tidak punya transaksi.
  static const TransactionTotals zero = TransactionTotals();

  double get balance => income - expense;

  TransactionTotals operator +(TransactionTotals other) {
    return TransactionTotals(
      income: income + other.income,
      expense: expense + other.expense,
    );
  }

  @override
  List<Object?> get props => [income, expense];
}

/// Total pengeluaran satu kategori pada satu hari.
///
/// Dipakai untuk menghitung pemakaian anggaran beberapa budget sekaligus
/// dalam satu query: rentang tiap budget difilter di memori.
class CategoryDailyExpense extends Equatable {
  final String categoryName;
  final DateTime day;
  final double amount;

  const CategoryDailyExpense({
    required this.categoryName,
    required this.day,
    required this.amount,
  });

  @override
  List<Object?> get props => [categoryName, day, amount];
}
