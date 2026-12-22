import 'package:bloc_test/bloc_test.dart';
import 'package:fintrack/core/constants/app_enums.dart';
import 'package:fintrack/core/services/data_change_notifier.dart';
import 'package:fintrack/domain/entities/trend_entity.dart';
import 'package:fintrack/domain/usecases/get_trend.dart';
import 'package:fintrack/presentation/cubits/trend/trend_cubit.dart';
import 'package:fintrack/presentation/cubits/trend/trend_state.dart';
import 'package:flutter_test/flutter_test.dart';

TrendPoint point({
  required DateTime date,
  int income = 0,
  int expense = 0,
}) {
  return TrendPoint(date: date, income: income, expense: expense);
}

/// Fake usecase: mengembalikan poin yang sudah disiapkan.
class FakeGetTrend implements GetTrend {
  FakeGetTrend({this.points = const [], this.error});

  final List<TrendPoint> points;
  final Object? error;

  int calls = 0;
  DateRange? lastRange;

  @override
  Future<List<TrendPoint>> call(DateRange dateRange) async {
    calls++;
    lastRange = dateRange;
    if (error != null) throw error!;
    return points;
  }
}

void main() {
  group('TrendCubit', () {
    test('state awal adalah TrendInitial', () {
      final cubit = TrendCubit(getTrend: FakeGetTrend());
      expect(cubit.state, isA<TrendInitial>());
      cubit.close();
    });

    blocTest<TrendCubit, TrendState>(
      'memuat trend: loading lalu loaded',
      build: () => TrendCubit(
        getTrend: FakeGetTrend(
          points: [
            point(date: DateTime(2026, 3, 1), income: 1000000, expense: 250000),
            point(date: DateTime(2026, 3, 2), income: 0, expense: 50000),
          ],
        ),
      ),
      act: (cubit) => cubit.loadTrend(DateRange.weekly),
      expect: () => [
        isA<TrendLoading>(),
        isA<TrendLoaded>()
            .having((state) => state.points.length, 'jumlah titik', 2)
            .having(
              (state) => state.selectedRange,
              'rentang',
              DateRange.weekly,
            ),
      ],
    );

    blocTest<TrendCubit, TrendState>(
      'error saat memuat: loading lalu error',
      build: () => TrendCubit(
        getTrend: FakeGetTrend(error: Exception('query gagal')),
      ),
      act: (cubit) => cubit.loadTrend(DateRange.monthly),
      expect: () => [
        isA<TrendLoading>(),
        isA<TrendError>().having(
          (state) => state.message,
          'pesan',
          contains('Gagal memuat data trend'),
        ),
      ],
    );

    test('rentang terakhir dipakai untuk reload otomatis', () async {
      final fake = FakeGetTrend(
        points: [point(date: DateTime(2026, 3, 1), income: 100, expense: 50)],
      );
      final cubit = TrendCubit(getTrend: fake);

      await cubit.loadTrend(DateRange.yearly);
      await cubit.loadTrend(DateRange.weekly);

      expect(fake.calls, 2);
      expect(fake.lastRange, DateRange.weekly);

      final state = cubit.state;
      expect(state, isA<TrendLoaded>());
      expect((state as TrendLoaded).selectedRange, DateRange.weekly);

      await cubit.close();
    });

    test('event transaksi memicu reload dengan rentang terakhir', () async {
      final fake = FakeGetTrend(
        points: [point(date: DateTime(2026, 3, 1), income: 100, expense: 50)],
      );
      final cubit = TrendCubit(getTrend: fake);

      await cubit.loadTrend(DateRange.weekly);
      expect(fake.calls, 1);

      DataChangeNotifier().notify(DataChangeType.transactionAdded);
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);

      expect(fake.calls, 2);
      expect(fake.lastRange, DateRange.weekly);

      // Perubahan kategori/anggaran bukan urusan grafik trend.
      DataChangeNotifier().notify(DataChangeType.budgetChanged);
      await Future<void>.delayed(Duration.zero);
      expect(fake.calls, 2);

      await cubit.close();
    });

    test('cubit yang sudah ditutup tidak lagi memuat data', () async {
      final fake = FakeGetTrend();
      final cubit = TrendCubit(getTrend: fake);
      await cubit.close();

      await cubit.loadTrend(DateRange.weekly);

      expect(fake.calls, 0);
    });

    test('TrendLoaded menghitung maxValue dari data', () async {
      final cubit = TrendCubit(
        getTrend: FakeGetTrend(
          points: [
            point(date: DateTime(2026, 3, 1), income: 200000, expense: 100000),
            point(date: DateTime(2026, 3, 2), income: 0, expense: 400000),
          ],
        ),
      );

      await cubit.loadTrend(DateRange.monthly);

      final state = cubit.state as TrendLoaded;
      // Nilai terbesar (400rb) + 10% padding.
      expect(state.maxValue, closeTo(440000, 0.01));
      expect(state.maxIncome, 200000);
      expect(state.maxExpense, 400000);

      await cubit.close();
    });
  });
}
