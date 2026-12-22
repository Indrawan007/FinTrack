import 'package:fintrack/domain/entities/budget_entity.dart';
import 'package:flutter_test/flutter_test.dart';

/// Budget dengan nominal rupiah utuh (int).
BudgetEntity budget({int limit = 1000000, int spent = 0}) {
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

/// Budget dengan rentang di sekitar [now] supaya status & sisa hari teruji
/// secara deterministik (perhitungan memakai `DateTime.now()`).
BudgetEntity budgetAroundNow({required int endInDays}) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  return BudgetEntity(
    id: 'budget-2',
    categoryId: 'cat-1',
    limitAmount: 1000000,
    startDate: DateTime(now.year, now.month, now.day - 5),
    endDate: DateTime(
      today.year,
      today.month,
      today.day + endInDays,
      23,
      59,
      59,
      999,
    ),
    createdAt: now,
  );
}

void main() {
  group('BudgetEntity — sisa hari', () {
    test('hari terakhir dihitung 1 hari lagi, bukan 0', () {
      final budget = budgetAroundNow(endInDays: 0);

      expect(budget.isExpired, isFalse);
      expect(budget.daysRemaining, 1);
    });

    test('menghitung per tanggal tanpa terpengaruh jam', () {
      // Tiga hari ke depan = hari ini + 3 (inklusif), berapa pun jam sekarang.
      expect(budgetAroundNow(endInDays: 3).daysRemaining, 4);
    });

    test('budget yang sudah lewat tidak punya sisa hari', () {
      expect(budgetAroundNow(endInDays: -1).daysRemaining, 0);
    });

    test('totalDays tetap menghitung hari terakhir', () {
      final budget = BudgetEntity(
        id: 'b',
        categoryId: 'c',
        limitAmount: 1000,
        startDate: DateTime(2026, 12, 1),
        endDate: DateTime(2026, 12, 31, 23, 59, 59, 999),
        createdAt: DateTime(2026, 12, 1),
      );

      expect(budget.totalDays, 31);
    });
  });

  group('BudgetEntity — nominal integer', () {
    test('remainingAmount tetap bilangan bulat', () {
      final result = budget(limit: 1000000, spent: 250000);

      expect(result.remainingAmount, 750000);
      expect(result.remainingAmount, isA<int>());
    });

    test('usagePercentage memakai pembagian int yang menghasilkan double', () {
      expect(budget(limit: 1000000, spent: 300000).usagePercentage, 0.3);
      // 100 / 3 tidak boleh terpotong jadi 33 (pembagian int/int = double).
      expect(
        budget(limit: 3, spent: 1).usagePercentage,
        closeTo(0.3333, 0.001),
      );
    });

    test('limit nol tidak memicu pembagian dengan nol', () {
      expect(budget(limit: 0, spent: 0).usagePercentage, 0.0);
    });

    test('batas over budget & near limit tetap akurat', () {
      // 80% dari 1.000.000
      expect(budget(limit: 1000000, spent: 800000).isNearLimit, isTrue);
      expect(budget(limit: 1000000, spent: 799999).isNearLimit, isFalse);
      expect(budget(limit: 1000000, spent: 1000001).isOverBudget, isTrue);
      expect(budget(limit: 1000000, spent: 1000000).isOverBudget, isFalse);
      // Tepat 100% masih dihitung "near limit" (belum lewat batas).
      expect(budget(limit: 1000000, spent: 1000000).isNearLimit, isTrue);
    });

    test('spentAmount hasil pengurangan tetap utuh tanpa sisa float', () {
      var total = 0;
      for (var i = 0; i < 10; i++) {
        total += 100000; // 10 × Rp100.000
      }

      final result = budget(limit: 1000000, spent: total);

      expect(total, 1000000);
      expect(result.remainingAmount, 0);
      expect(result.usagePercentage, 1.0);
    });
  });
}
