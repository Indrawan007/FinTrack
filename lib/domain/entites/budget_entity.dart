import 'package:equatable/equatable.dart';

/// Entity yang merepresentasikan budget/anggaran per kategori.
///
/// User dapat menetapkan batas pengeluaran per kategori
/// untuk membantu kontrol keuangan.
///
/// Contoh:
/// - Budget "Makanan" = Rp 1.500.000/bulan
/// - Budget "Transportasi" = Rp 500.000/bulan
class BudgetEntity extends Equatable {
  final String id;
  final String categoryId;
  final String? categoryName;
  final double limitAmount; // Batas anggaran
  final double spentAmount; // Yang sudah dikeluarkan
  final int month; // Bulan (1-12)
  final int year;
  final DateTime createdAt;

  const BudgetEntity({
    required this.id,
    required this.categoryId,
    this.categoryName,
    required this.limitAmount,
    this.spentAmount = 0,
    required this.month,
    required this.year,
    required this.createdAt,
  });

  /// Sisa anggaran yang tersedia.
  double get remainingAmount => limitAmount - spentAmount;

  /// Persentase penggunaan anggaran (0.0 - 1.0+).
  double get usagePercentage {
    if (limitAmount <= 0) return 0;
    return spentAmount / limitAmount;
  }

  /// Apakah anggaran sudah melebihi batas.
  bool get isOverBudget => spentAmount > limitAmount;

  /// Apakah anggaran mendekati batas (>= 80%).
  bool get isNearLimit => usagePercentage >= 0.8 && !isOverBudget;

  @override
  List<Object?> get props => [
        id,
        categoryId,
        categoryName,
        limitAmount,
        spentAmount,
        month,
        year,
        createdAt,
      ];

  BudgetEntity copyWith({
    String? id,
    String? categoryId,
    String? categoryName,
    double? limitAmount,
    double? spentAmount,
    int? month,
    int? year,
    DateTime? createdAt,
  }) {
    return BudgetEntity(
      id: id ?? this.id,
      categoryId: categoryId ?? this.categoryId,
      categoryName: categoryName ?? this.categoryName,
      limitAmount: limitAmount ?? this.limitAmount,
      spentAmount: spentAmount ?? this.spentAmount,
      month: month ?? this.month,
      year: year ?? this.year,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
