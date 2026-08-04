import '../../domain/entites/budget_entity.dart';

/// Model data untuk budget yang digunakan di data layer.
class BudgetModel {
  final String id;
  final String categoryId;
  final String? categoryName;
  final double limitAmount;
  final int month;
  final int year;
  final String createdAt;

  const BudgetModel({
    required this.id,
    required this.categoryId,
    this.categoryName,
    required this.limitAmount,
    required this.month,
    required this.year,
    required this.createdAt,
  });

  factory BudgetModel.fromMap(Map<String, dynamic> map) {
    return BudgetModel(
      id: map['id'] as String,
      categoryId: map['category_id'] as String,
      categoryName: map['category_name'] as String?,
      limitAmount: (map['limit_amount'] as num).toDouble(),
      month: map['month'] as int,
      year: map['year'] as int,
      createdAt: map['created_at'] as String,
    );
  }

  factory BudgetModel.fromEntity(BudgetEntity entity) {
    return BudgetModel(
      id: entity.id,
      categoryId: entity.categoryId,
      categoryName: entity.categoryName,
      limitAmount: entity.limitAmount,
      month: entity.month,
      year: entity.year,
      createdAt: entity.createdAt.toIso8601String(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'category_id': categoryId,
      'limit_amount': limitAmount,
      'month': month,
      'year': year,
      'created_at': createdAt,
    };
  }

  BudgetEntity toEntity() {
    return BudgetEntity(
      id: id,
      categoryId: categoryId,
      categoryName: categoryName,
      limitAmount: limitAmount,
      month: month,
      year: year,
      createdAt: DateTime.parse(createdAt),
    );
  }
}
