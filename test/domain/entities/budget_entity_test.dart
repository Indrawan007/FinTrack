import 'package:fintrack/domain/entites/budget_entity.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final now = DateTime.now();

  BudgetEntity makeBudget({
    double limit = 1000000,
    double spent = 0,
  }) {
    return BudgetEntity(
      id: 'test-id',
      categoryId: 'cat-001',
      categoryName: 'Makanan',
      limitAmount: limit,
      spentAmount: spent,
      month: now.month,
      year: now.year,
      createdAt: now,
    );
  }

  group('BudgetEntity', () {
    // ── remainingAmount ──────────────────────────────────────

    group('remainingAmount', () {
      test('should return limit - spent', () {
        final budget = makeBudget(limit: 1000000, spent: 300000);
        expect(budget.remainingAmount, 700000);
      });

      test('should return 0 when exactly on limit', () {
        final budget = makeBudget(limit: 1000000, spent: 1000000);
        expect(budget.remainingAmount, 0);
      });

      test('should return negative when over limit', () {
        final budget = makeBudget(limit: 1000000, spent: 1200000);
        expect(budget.remainingAmount, -200000);
      });
    });

    // ── usagePercentage ──────────────────────────────────────

    group('usagePercentage', () {
      test('should return 0.5 when spent is 50% of limit', () {
        final budget = makeBudget(limit: 1000000, spent: 500000);
        expect(budget.usagePercentage, 0.5);
      });

      test('should return 1.0 when spent equals limit', () {
        final budget = makeBudget(limit: 1000000, spent: 1000000);
        expect(budget.usagePercentage, 1.0);
      });

      test('should return > 1.0 when over budget', () {
        final budget = makeBudget(limit: 1000000, spent: 1500000);
        expect(budget.usagePercentage, 1.5);
      });

      test('should return 0 when limit is 0', () {
        final budget = makeBudget(limit: 0, spent: 0);
        expect(budget.usagePercentage, 0);
      });
    });

    // ── isOverBudget ─────────────────────────────────────────

    group('isOverBudget', () {
      test('should be false when spent < limit', () {
        final budget = makeBudget(limit: 1000000, spent: 999999);
        expect(budget.isOverBudget, false);
      });

      test('should be false when spent == limit', () {
        final budget = makeBudget(limit: 1000000, spent: 1000000);
        expect(budget.isOverBudget, false);
      });

      test('should be true when spent > limit', () {
        final budget = makeBudget(limit: 1000000, spent: 1000001);
        expect(budget.isOverBudget, true);
      });
    });

    // ── isNearLimit ──────────────────────────────────────────

    group('isNearLimit', () {
      test('should be false when usage < 80%', () {
        final budget = makeBudget(limit: 1000000, spent: 799999);
        expect(budget.isNearLimit, false);
      });

      test('should be true when usage == 80%', () {
        final budget = makeBudget(limit: 1000000, spent: 800000);
        expect(budget.isNearLimit, true);
      });

      test('should be true when usage is 90%', () {
        final budget = makeBudget(limit: 1000000, spent: 900000);
        expect(budget.isNearLimit, true);
      });

      test('should be false when already over budget', () {
        // isNearLimit hanya true jika BELUM over
        final budget = makeBudget(limit: 1000000, spent: 1100000);
        expect(budget.isNearLimit, false);
        expect(budget.isOverBudget, true);
      });
    });

    // ── copyWith ─────────────────────────────────────────────

    group('copyWith', () {
      test('should create new entity with updated fields', () {
        final original = makeBudget(limit: 1000000, spent: 500000);
        final updated = original.copyWith(limitAmount: 2000000);

        expect(updated.limitAmount, 2000000);
        expect(updated.spentAmount, 500000); // tidak berubah
        expect(updated.categoryId, original.categoryId);
      });

      test('should not mutate original entity', () {
        final original = makeBudget(limit: 1000000);
        original.copyWith(limitAmount: 9999999);

        // Original tidak berubah
        expect(original.limitAmount, 1000000);
      });
    });

    // ── Equatable ────────────────────────────────────────────

    group('Equatable', () {
      test('should be equal when all props same', () {
        final a = makeBudget(limit: 1000000, spent: 500000);
        final b = makeBudget(limit: 1000000, spent: 500000);
        expect(a, equals(b));
      });

      test('should not be equal when props differ', () {
        final a = makeBudget(limit: 1000000);
        final b = makeBudget(limit: 2000000);
        expect(a, isNot(equals(b)));
      });
    });
  });
}
