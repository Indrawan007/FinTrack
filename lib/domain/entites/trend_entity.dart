import 'package:equatable/equatable.dart';

/// Entity untuk satu titik data trend keuangan.
///
/// Digunakan untuk membangun line chart trend
/// pemasukan & pengeluaran per periode.
///
/// Contoh:
/// ```dart
/// TrendPoint(
///   date: DateTime(2024, 1, 1),
///   income: 5000000,
///   expense: 3000000,
/// )
/// ```
class TrendPoint extends Equatable {
  final DateTime date;
  final double income;
  final double expense;

  const TrendPoint({
    required this.date,
    required this.income,
    required this.expense,
  });

  /// Saldo bersih pada periode ini.
  double get balance => income - expense;

  /// Apakah periode ini surplus (income > expense).
  bool get isSurplus => income >= expense;

  @override
  List<Object?> get props => [date, income, expense];
}
