import 'package:fintrack/core/constants/app_enums.dart';

import '../../domain/entities/transaction_entity.dart';

/// Model data untuk transaksi yang digunakan di data layer.
///
/// Menangani serialisasi/deserialisasi antara SQLite dan domain entity.
class TransactionModel {
  final String id;
  final double amount;
  final String type; // 'income' atau 'expense'
  final String categoryId;
  final String? categoryName; // Dari JOIN query
  final String? categoryIcon; // Dari JOIN query
  final String note;
  final String date;
  final String createdAt;

  const TransactionModel({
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

  // === Factory: dari Map (SQLite row) ===
  factory TransactionModel.fromMap(Map<String, dynamic> map) {
    return TransactionModel(
      id: map['id'] as String,
      amount: (map['amount'] as num).toDouble(),
      type: map['type'] as String,
      categoryId: map['category_id'] as String,
      categoryName: map['category_name'] as String?,
      categoryIcon: map['category_icon'] as String?,
      note: map['note'] as String? ?? '',
      date: map['date'] as String,
      createdAt: map['created_at'] as String,
    );
  }

  // === Factory: dari Entity ===
  factory TransactionModel.fromEntity(TransactionEntity entity) {
    return TransactionModel(
      id: entity.id,
      amount: entity.amount,
      type: entity.type == TransactionType.income ? 'income' : 'expense',
      categoryId: entity.categoryId,
      categoryName: entity.categoryName,
      categoryIcon: entity.categoryIcon,
      note: entity.note,
      date: entity.date.toIso8601String(),
      createdAt: entity.createdAt.toIso8601String(),
    );
  }

  /// Konversi ke Map untuk SQLite (tanpa field JOIN).
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'amount': amount,
      'type': type,
      'category_id': categoryId,
      'note': note,
      'date': date,
      'created_at': createdAt,
    };
  }

  /// Konversi ke Entity domain.
  TransactionEntity toEntity() {
    return TransactionEntity(
      id: id,
      amount: amount,
      type: type == 'income' ? TransactionType.income : TransactionType.expense,
      categoryId: categoryId,
      categoryName: categoryName,
      categoryIcon: categoryIcon,
      note: note,
      date: DateTime.parse(date),
      createdAt: DateTime.parse(createdAt),
    );
  }
}
