import 'package:fintrack/core/constants/app_enums.dart';

import '../../domain/entities/category_entity.dart';

/// Model data untuk kategori yang digunakan di data layer.
///
/// Bertanggung jawab untuk konversi antara format database (Map)
/// dan entity domain ([CategoryEntity]).
class CategoryModel {
  final String id;
  final String name;
  final String icon;
  final String type; // 'income' atau 'expense'
  final String createdAt;

  const CategoryModel({
    required this.id,
    required this.name,
    required this.icon,
    required this.type,
    required this.createdAt,
  });

  // === Factory: dari Map (SQLite row) ===
  factory CategoryModel.fromMap(Map<String, dynamic> map) {
    return CategoryModel(
      id: map['id'] as String,
      name: map['name'] as String,
      icon: map['icon'] as String,
      type: map['type'] as String,
      createdAt: map['created_at'] as String,
    );
  }

  // === Factory: dari Entity (domain → data) ===
  factory CategoryModel.fromEntity(CategoryEntity entity) {
    return CategoryModel(
      id: entity.id,
      name: entity.name,
      icon: entity.icon,
      type: entity.type == TransactionType.income ? 'income' : 'expense',
      createdAt: entity.createdAt.toIso8601String(),
    );
  }

  /// Konversi ke Map untuk insert/update SQLite.
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'icon': icon,
      'type': type,
      'created_at': createdAt,
    };
  }

  /// Konversi ke Entity untuk digunakan di domain/presentation layer.
  CategoryEntity toEntity() {
    return CategoryEntity(
      id: id,
      name: name,
      icon: icon,
      type: type == 'income' ? TransactionType.income : TransactionType.expense,
      createdAt: DateTime.parse(createdAt),
    );
  }
}
