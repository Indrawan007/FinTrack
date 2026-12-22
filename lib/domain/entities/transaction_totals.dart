import 'package:equatable/equatable.dart';

/// Agregat pemasukan & pengeluaran pada satu bucket waktu (hari atau bulan).
///
/// Dipakai untuk membangun trend dan ringkasan dengan **satu** query
/// agregasi, menggantikan pola lama yang menjalankan dua query per titik
/// data (mis. 24 query untuk trend tahunan).
class TransactionTotals extends Equatable {
  final int income;
  final int expense;

  const TransactionTotals({this.income = 0, this.expense = 0});

  /// Nilai nol untuk bucket yang tidak punya transaksi.
  static const TransactionTotals zero = TransactionTotals();

  int get balance => income - expense;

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
///
/// [categoryId] dipakai untuk mencocokkan anggaran. Mencocokkan lewat
/// [categoryName] salah saat dua kategori punya nama sama (mis. dua
/// kategori bernama "Lainnya") — pengeluaran kategori A ikut terhitung
/// di anggaran kategori B.
class CategoryDailyExpense extends Equatable {
  final String? categoryId;
  final String categoryName;
  final DateTime day;
  final int amount;

  const CategoryDailyExpense({
    required this.categoryId,
    required this.categoryName,
    required this.day,
    required this.amount,
  });

  @override
  List<Object?> get props => [categoryId, categoryName, day, amount];
}
