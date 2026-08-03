import 'package:equatable/equatable.dart';
import 'package:fintrack/core/constants/app_enums.dart';

/// Entity yang merepresentasikan kategori transaksi.
///
/// Setiap transaksi harus memiliki satu kategori.
/// Kategori memiliki ikon dan tipe (income/expense).
///
/// Contoh:
/// - Kategori "Gaji" → type: income, icon: 'work'
/// - Kategori "Makan" → type: expense, icon: 'restaurant'
class CategoryEntity extends Equatable {
  final String id;
  final String name;
  final String icon;
  final TransactionType type;
  final DateTime createdAt;

  const CategoryEntity({
    required this.id,
    required this.name,
    required this.icon,
    required this.type,
    required this.createdAt,
  });

  @override
  List<Object?> get props => [id, name, icon, type, createdAt];

  /// Membuat salinan entity dengan nilai yang diubah.
  CategoryEntity copyWith({
    String? id,
    String? name,
    String? icon,
    TransactionType? type,
    DateTime? createdAt,
  }) {
    return CategoryEntity(
      id: id ?? this.id,
      name: name ?? this.name,
      icon: icon ?? this.icon,
      type: type ?? this.type,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
