import 'package:fintrack/core/constants/app_enums.dart';
import 'package:fintrack/domain/entities/transaction_totals.dart';
import 'package:fintrack/domain/repositories/transaction_repository.dart';
import 'package:fintrack/domain/usecases/get_trend.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockTransactionRepository extends Mock implements TransactionRepository {}

void main() {
  late MockTransactionRepository repository;
  late GetTrend getTrend;

  // Rentang yang dihitung GetTrend selalu relatif terhadap "hari ini".
  // Nilainya identik dengan `now.endOfDay` di extensions.dart.
  final now = DateTime.now();
  final endOfToday = DateTime(now.year, now.month, now.day, 23, 59, 59);

  setUp(() {
    repository = MockTransactionRepository();
    getTrend = GetTrend(repository);
  });

  group('GetTrend.weekly', () {
    test('menghasilkan 7 titik dan hanya 1 query', () async {
      final firstDay = DateTime(now.year, now.month, now.day - 6);

      when(
        () => repository.getTotalsByDay(
          startDate: firstDay,
          endDate: endOfToday,
        ),
      ).thenAnswer((_) async => {
            DateTime(now.year, now.month, now.day):
                const TransactionTotals(income: 150000, expense: 50000),
          });

      final points = await getTrend(DateRange.weekly);

      expect(points, hasLength(7));
      expect(points.first.date, firstDay);
      expect(points.first.income, 0);
      expect(points.first.expense, 0);
      expect(points.last.income, 150000);
      expect(points.last.expense, 50000);

      verify(
        () => repository.getTotalsByDay(
          startDate: firstDay,
          endDate: endOfToday,
        ),
      ).called(1);
    });

    test('bucket di luar rentang tidak bocor ke titik mana pun', () async {
      final firstDay = DateTime(now.year, now.month, now.day - 6);

      when(
        () => repository.getTotalsByDay(
          startDate: firstDay,
          endDate: endOfToday,
        ),
      ).thenAnswer((_) async => {
            // 30 hari lalu, di luar jendela 7 hari.
            DateTime(now.year, now.month, now.day - 30):
                const TransactionTotals(income: 999000, expense: 888000),
          });

      final points = await getTrend(DateRange.weekly);

      final totalIncome =
          points.fold<int>(0, (sum, point) => sum + point.income);
      expect(totalIncome, 0);
    });
  });

  group('GetTrend.monthly', () {
    test('menggabungkan bucket harian ke minggu berjalan', () async {
      final firstDayOfMonth = DateTime(now.year, now.month, 1);

      when(
        () => repository.getTotalsByDay(
          startDate: firstDayOfMonth,
          endDate: endOfToday,
        ),
      ).thenAnswer((_) async => {
            firstDayOfMonth:
                const TransactionTotals(income: 200000, expense: 50000),
          });

      final points = await getTrend(DateRange.monthly);

      // Minggu ke-1 selalu ada, dan harinya mulai tanggal 1.
      expect(points, isNotEmpty);
      expect(points.first.date, firstDayOfMonth);
      expect(points.first.income, 200000);
      expect(points.first.expense, 50000);

      verify(
        () => repository.getTotalsByDay(
          startDate: firstDayOfMonth,
          endDate: endOfToday,
        ),
      ).called(1);
    });
  });

  group('GetTrend.yearly', () {
    test('menghasilkan satu titik per bulan sampai bulan ini', () async {
      final startOfYear = DateTime(now.year, 1, 1);

      when(
        () => repository.getTotalsByMonth(
          startDate: startOfYear,
          endDate: endOfToday,
        ),
      ).thenAnswer((_) async => {
            startOfYear:
                const TransactionTotals(income: 500000, expense: 200000),
          });

      final points = await getTrend(DateRange.yearly);

      expect(points, hasLength(now.month));
      expect(points.first.date, startOfYear);
      expect(points.first.income, 500000);
      expect(points.last.date, DateTime(now.year, now.month, 1));

      verify(
        () => repository.getTotalsByMonth(
          startDate: startOfYear,
          endDate: endOfToday,
        ),
      ).called(1);
    });
  });
}
