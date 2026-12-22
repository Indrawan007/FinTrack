import 'package:fintrack/core/constants/app_enums.dart';
import 'package:fintrack/domain/entities/transaction_entity.dart';
import 'package:flutter_test/flutter_test.dart';

TransactionEntity sample() {
  return TransactionEntity(
    id: 't1',
    amount: 25000,
    type: TransactionType.expense,
    categoryId: 'cat-food',
    categoryName: 'Makanan',
    categoryIcon: 'restaurant',
    note: 'makan siang',
    date: DateTime(2024, 5, 1, 10),
    createdAt: DateTime(2024, 5, 1, 9),
  );
}

void main() {
  test('dua entity dengan isi sama dianggap setara', () {
    expect(sample(), sample());
    expect(sample().hashCode, sample().hashCode);
  });

  test('entity dengan satu field berbeda tidak setara', () {
    expect(sample().copyWith(amount: 30000), isNot(sample()));
    expect(sample().copyWith(note: 'lain'), isNot(sample()));
    expect(sample().copyWith(type: TransactionType.income), isNot(sample()));
  });

  test('copyWith tanpa argumen menyalin seluruh nilai', () {
    final copy = sample().copyWith();

    expect(copy, sample());
    expect(copy.id, 't1');
    expect(copy.amount, 25000);
    expect(copy.type, TransactionType.expense);
    expect(copy.categoryId, 'cat-food');
    expect(copy.categoryName, 'Makanan');
    expect(copy.categoryIcon, 'restaurant');
    expect(copy.note, 'makan siang');
    expect(copy.date, DateTime(2024, 5, 1, 10));
    expect(copy.createdAt, DateTime(2024, 5, 1, 9));
  });

  test('copyWith mengganti tiap field satu per satu', () {
    final base = sample();

    expect(base.copyWith(id: 't2').id, 't2');
    expect(base.copyWith(amount: 90000).amount, 90000);
    expect(
      base.copyWith(type: TransactionType.income).type,
      TransactionType.income,
    );
    expect(base.copyWith(categoryId: 'cat-2').categoryId, 'cat-2');
    expect(base.copyWith(categoryName: 'Belanja').categoryName, 'Belanja');
    expect(base.copyWith(categoryIcon: 'bag').categoryIcon, 'bag');
    expect(base.copyWith(note: 'baru').note, 'baru');
    expect(
      base.copyWith(date: DateTime(2024, 6, 1)).date,
      DateTime(2024, 6, 1),
    );
    expect(
      base.copyWith(createdAt: DateTime(2024, 6, 2)).createdAt,
      DateTime(2024, 6, 2),
    );
  });

  test('copyWith tidak mengubah objek asal', () {
    final base = sample();
    final changed = base.copyWith(amount: 1000, note: 'diubah');

    expect(base.amount, 25000);
    expect(base.note, 'makan siang');
    expect(changed.amount, 1000);
    expect(changed.note, 'diubah');
  });

  test('field opsional boleh null', () {
    final entity = TransactionEntity(
      id: 't1',
      amount: 1000,
      type: TransactionType.income,
      categoryId: 'cat-salary',
      note: '',
      date: DateTime(2024, 5, 1),
      createdAt: DateTime(2024, 5, 1),
    );

    expect(entity.categoryName, isNull);
    expect(entity.categoryIcon, isNull);
    // copyWith dengan null tetap mempertahankan nilai lama (null).
    expect(entity.copyWith(amount: 2000).categoryName, isNull);
  });
}
