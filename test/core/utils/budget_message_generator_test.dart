import 'package:fintrack/core/utils/budget_message_generator.dart';
import 'package:fintrack/domain/entities/budget_entity.dart';
import 'package:flutter_test/flutter_test.dart';

/// Membuat budget dengan limit dan pemakaian tertentu.
BudgetEntity budgetWith({required double limit, required double spent}) {
  return BudgetEntity(
    id: 'budget-1',
    categoryId: 'cat-1',
    categoryName: 'Makanan',
    limitAmount: limit,
    spentAmount: spent,
    startDate: DateTime(2026, 3, 1),
    endDate: DateTime(2026, 3, 31),
    createdAt: DateTime(2026, 3, 1),
  );
}

void main() {
  group('BudgetMessageGenerator.generate', () {
    test('pemakaian < 50% → pesan positif "Luar Biasa"', () {
      final result = BudgetMessageGenerator.generate(
        budgetWith(limit: 1000000, spent: 300000),
      );

      expect(result.isPositive, isTrue);
      expect(result.title, contains('Luar Biasa'));
      expect(result.message, contains('30.0%'));
    });

    test('pemakaian 50-99% → pesan positif "Bagus Sekali"', () {
      final result = BudgetMessageGenerator.generate(
        budgetWith(limit: 1000000, spent: 800000),
      );

      expect(result.isPositive, isTrue);
      expect(result.title, contains('Bagus Sekali'));
      expect(result.message, contains('Rp 200.000'));
    });

    test('pemakaian 100-120% → peringatan "Sedikit Melebihi"', () {
      final result = BudgetMessageGenerator.generate(
        budgetWith(limit: 1000000, spent: 1100000),
      );

      expect(result.isPositive, isFalse);
      expect(result.title, contains('Sedikit Melebihi'));
      expect(result.message, contains('10.0%'));
    });

    test('pemakaian > 120% → pesan "Yuk Bangkit Lagi"', () {
      final result = BudgetMessageGenerator.generate(
        budgetWith(limit: 1000000, spent: 1500000),
      );

      expect(result.isPositive, isFalse);
      expect(result.title, contains('Yuk Bangkit'));
      expect(result.message, contains('50.0%'));
    });

    test('limit 0 tidak menyebabkan pembagian nol', () {
      final result = BudgetMessageGenerator.generate(
        budgetWith(limit: 0, spent: 0),
      );

      expect(result.title, isNotEmpty);
      expect(result.message, isNotEmpty);
    });
  });
}
