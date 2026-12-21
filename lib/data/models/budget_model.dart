import '../../domain/entities/budget_entity.dart';

class BudgetModel {
  final String id;
  final String categoryId;
  final String? categoryName;
  final double limitAmount;
  final String startDate;
  final String endDate;
  final int isArchived;
  final String createdAt;

  const BudgetModel({
    required this.id,
    required this.categoryId,
    this.categoryName,
    required this.limitAmount,
    required this.startDate,
    required this.endDate,
    required this.isArchived,
    required this.createdAt,
  });

  factory BudgetModel.fromMap(Map<String, dynamic> map) {
    return BudgetModel(
      id: map['id'] as String,
      categoryId: map['category_id'] as String,
      categoryName: map['category_name'] as String?,
      limitAmount: (map['limit_amount'] as num).toDouble(),
      startDate: map['start_date'] as String,
      endDate: map['end_date'] as String,
      isArchived: (map['is_archived'] as int?) ?? 0,
      createdAt: map['created_at'] as String,
    );
  }

  factory BudgetModel.fromEntity(BudgetEntity entity) {
    return BudgetModel(
      id: entity.id,
      categoryId: entity.categoryId,
      categoryName: entity.categoryName,
      limitAmount: entity.limitAmount,
      startDate: entity.startDate.toIso8601String(),
      endDate: entity.endDate.toIso8601String(),
      isArchived: entity.isArchived ? 1 : 0,
      createdAt: entity.createdAt.toIso8601String(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'category_id': categoryId,
      'limit_amount': limitAmount,
      'start_date': startDate,
      'end_date': endDate,
      'is_archived': isArchived,
      'created_at': createdAt,
    };
  }

  BudgetEntity toEntity() {
    return BudgetEntity(
      id: id,
      categoryId: categoryId,
      categoryName: categoryName,
      limitAmount: limitAmount,
      startDate: DateTime.parse(startDate),
      endDate: DateTime.parse(endDate),
      isArchived: isArchived == 1,
      createdAt: DateTime.parse(createdAt),
    );
  }
}
