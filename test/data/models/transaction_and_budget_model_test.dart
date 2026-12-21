import 'package:fintrack/data/models/budget_model.dart';
import 'package:fintrack/data/models/transaction_model.dart';
import 'package:fintrack/core/constants/app_enums.dart';
import 'package:fintrack/domain/entities/budget_entity.dart';
import 'package:fintrack/domain/entities/transaction_entity.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('BudgetModel', () {
    test('fromMap membaca kolom SQLite termasuk default is_archived', () {
      final model = BudgetModel.fromMap({
        'id': 'b1',
        'category_id': 'cat-food',
        'category_name': 'Makanan',
        'limit_amount': 500000,
        'start_date': '2024-05-01T00:00:00.000',
        'end_date': '2024-05-31T23:59:59.000',
        'created_at': '2024-05-01T07:00:00.000',
      });

      expect(model.id, 'b1');
      expect(model.categoryId, 'cat-food');
      expect(model.categoryName, 'Makanan');
      expect(model.limitAmount, 500000);
      // Kolom tidak ada di map → default 0 (belum diarsipkan).
      expect(model.isArchived, 0);
    });

    test('fromMap menerima nominal bertipe double dari SQLite', () {
      final model = BudgetModel.fromMap({
        'id': 'b1',
        'category_id': 'cat-food',
        'limit_amount': 250000.0,
        'start_date': '2024-05-01T00:00:00.000',
        'end_date': '2024-05-31T23:59:59.000',
        'is_archived': 1,
        'created_at': '2024-05-01T07:00:00.000',
      });

      expect(model.limitAmount, 250000);
      expect(model.isArchived, 1);
    });

    test('fromEntity → toMap tidak menyertakan kolom hasil JOIN', () {
      final entity = BudgetEntity(
        id: 'b1',
        categoryId: 'cat-food',
        categoryName: 'Makanan',
        limitAmount: 500000,
        spentAmount: 125000,
        startDate: DateTime(2024, 5, 1),
        endDate: DateTime(2024, 5, 31, 23, 59, 59),
        isArchived: true,
        createdAt: DateTime(2024, 5, 1, 7),
      );

      final map = BudgetModel.fromEntity(entity).toMap();

      expect(map['id'], 'b1');
      expect(map['category_id'], 'cat-food');
      expect(map['limit_amount'], 500000);
      expect(map['start_date'], '2024-05-01T00:00:00.000');
      expect(map['end_date'], '2024-05-31T23:59:59.000');
      expect(map['is_archived'], 1);
      expect(map['created_at'], '2024-05-01T07:00:00.000');
      expect(map.containsKey('category_name'), isFalse);
    });

    test('toEntity mengembalikan entity dengan tipe tanggal & bool', () {
      const model = BudgetModel(
        id: 'b1',
        categoryId: 'cat-food',
        categoryName: 'Makanan',
        limitAmount: 500000,
        startDate: '2024-05-01T00:00:00.000',
        endDate: '2024-05-31T23:59:59.000',
        isArchived: 0,
        createdAt: '2024-05-01T07:00:00.000',
      );

      final entity = model.toEntity();

      expect(entity.id, 'b1');
      expect(entity.limitAmount, 500000);
      // Pemakaian tidak disimpan di tabel budgets → mulai dari 0.
      expect(entity.spentAmount, 0);
      expect(entity.startDate, DateTime(2024, 5, 1));
      expect(entity.endDate, DateTime(2024, 5, 31, 23, 59, 59));
      expect(entity.isArchived, isFalse);
      expect(entity.createdAt, DateTime(2024, 5, 1, 7));
    });

    test('is_archived 1 dibaca sebagai true', () {
      const model = BudgetModel(
        id: 'b1',
        categoryId: 'cat-food',
        limitAmount: 100000,
        startDate: '2024-05-01T00:00:00.000',
        endDate: '2024-05-31T23:59:59.000',
        isArchived: 1,
        createdAt: '2024-05-01T00:00:00.000',
      );

      expect(model.toEntity().isArchived, isTrue);
      expect(model.toEntity().categoryName, isNull);
    });
  });

  group('TransactionModel', () {
    test('fromMap membaca kolom JOIN dan menganggap note null sebagai kosong',
        () {
      final model = TransactionModel.fromMap({
        'id': 't1',
        'amount': 25000,
        'type': 'expense',
        'category_id': 'cat-food',
        'category_name': 'Makanan',
        'category_icon': 'restaurant',
        'date': '2024-05-01T10:00:00.000',
        'created_at': '2024-05-01T09:00:00.000',
      });

      expect(model.amount, 25000);
      expect(model.note, '');
      expect(model.categoryName, 'Makanan');
      expect(model.categoryIcon, 'restaurant');
    });

    test('fromEntity lalu toMap menyimpan tipe sebagai teks', () {
      final entity = TransactionEntity(
        id: 't1',
        amount: 5000000,
        type: TransactionType.income,
        categoryId: 'cat-salary',
        categoryName: 'Gaji',
        note: 'gaji bulanan',
        date: DateTime(2024, 5, 1, 10),
        createdAt: DateTime(2024, 5, 1, 9),
      );

      final map = TransactionModel.fromEntity(entity).toMap();

      expect(map['type'], 'income');
      expect(map['amount'], 5000000);
      expect(map['note'], 'gaji bulanan');
      expect(map['date'], '2024-05-01T10:00:00.000');
      expect(map.containsKey('category_name'), isFalse);
    });

    test('toEntity memetakan tipe teks ke enum', () {
      const model = TransactionModel(
        id: 't1',
        amount: 25000,
        type: 'expense',
        categoryId: 'cat-food',
        categoryName: 'Makanan',
        categoryIcon: 'restaurant',
        note: 'makan siang',
        date: '2024-05-01T10:00:00.000',
        createdAt: '2024-05-01T09:00:00.000',
      );

      final entity = model.toEntity();

      expect(entity.type, TransactionType.expense);
      expect(entity.date, DateTime(2024, 5, 1, 10));
      expect(entity.categoryIcon, 'restaurant');
    });

    test('tipe selain income dibaca sebagai expense', () {
      const model = TransactionModel(
        id: 't1',
        amount: 1000,
        type: 'lainnya',
        categoryId: 'cat-food',
        note: '',
        date: '2024-05-01T10:00:00.000',
        createdAt: '2024-05-01T10:00:00.000',
      );

      expect(model.toEntity().type, TransactionType.expense);
    });
  });
}
