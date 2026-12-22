import 'package:equatable/equatable.dart';
import 'package:fintrack/core/constants/app_enums.dart';

/// Entity utama yang merepresentasikan satu transaksi keuangan.
///
/// Menyimpan informasi lengkap tentang pemasukan atau pengeluaran
/// termasuk jumlah, kategori, catatan, dan tanggal.
class TransactionEntity extends Equatable {
  final String id;

  /// Nominal dalam rupiah utuh (tanpa desimal).
  final int amount;
  final TransactionType type;
  final String categoryId;
  final String? categoryName; // Untuk display (join dari kategori)
  final String? categoryIcon;
  final String note;
  final DateTime date;
  final DateTime createdAt;

  const TransactionEntity({
    required this.id,
    required this.amount,
    required this.type,
    required this.categoryId,
    this.categoryName,
    this.categoryIcon,
    required this.note,
    required this.date,
    required this.createdAt,
  });

  @override
  List<Object?> get props => [
        id,
        amount,
        type,
        categoryId,
        categoryName,
        categoryIcon,
        note,
        date,
        createdAt,
      ];

  TransactionEntity copyWith({
    String? id,
    int? amount,
    TransactionType? type,
    String? categoryId,
    String? categoryName,
    String? categoryIcon,
    String? note,
    DateTime? date,
    DateTime? createdAt,
  }) {
    return TransactionEntity(
      id: id ?? this.id,
      amount: amount ?? this.amount,
      type: type ?? this.type,
      categoryId: categoryId ?? this.categoryId,
      categoryName: categoryName ?? this.categoryName,
      categoryIcon: categoryIcon ?? this.categoryIcon,
      note: note ?? this.note,
      date: date ?? this.date,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
