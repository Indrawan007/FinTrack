import 'package:bloc_test/bloc_test.dart';
import 'package:fintrack/core/services/data_change_notifier.dart';
import 'package:fintrack/core/utils/extensions.dart';
import 'package:fintrack/domain/usecases/get_summary.dart';
import 'package:fintrack/presentation/cubits/summary/summary_cubit.dart';
import 'package:fintrack/presentation/cubits/summary/summary_state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockGetSummary extends Mock implements GetSummary {}

/// Fake penghitung panggilan: dipakai pada test yang bergantung pada
/// broadcast [DataChangeNotifier], supaya jumlah panggilan bisa diperiksa
/// tanpa bergantung pada pencatatan mock.
class _CountingGetSummary implements GetSummary {
  _CountingGetSummary(this.result);

  final FinancialSummary result;
  final List<(DateTime, DateTime)> calls = [];

  @override
  Future<FinancialSummary> call({
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    calls.add((startDate, endDate));
    return result;
  }
}

void main() {
  late MockGetSummary getSummary;

  final rangeStart = DateTime(2026, 3, 1);
  final rangeEnd = DateTime(2026, 3, 31, 23, 59, 59);

  const summary = FinancialSummary(
    totalIncome: 1000000,
    totalExpense: 400000,
    balance: 600000,
    expenseByCategory: {'Makanan': 400000},
  );

  setUp(() {
    getSummary = MockGetSummary();
  });

  /// Stub dengan argumen konkret (tanpa matcher `any`), supaya tidak perlu
  /// `registerFallbackValue` untuk [DateTime].
  void stubSummary() {
    when(
      () => getSummary(startDate: rangeStart, endDate: rangeEnd),
    ).thenAnswer((_) async => summary);
  }

  void stubSummaryError() {
    when(
      () => getSummary(startDate: rangeStart, endDate: rangeEnd),
    ).thenThrow(Exception('database error'));
  }

  group('SummaryCubit', () {
    blocTest<SummaryCubit, SummaryState>(
      'emit [Loading, Loaded] saat ringkasan berhasil dimuat',
      setUp: stubSummary,
      build: () => SummaryCubit(getSummary: getSummary),
      act: (cubit) => cubit.loadSummary(
        startDate: rangeStart,
        endDate: rangeEnd,
      ),
      expect: () => [
        isA<SummaryLoading>(),
        isA<SummaryLoaded>(),
      ],
    );

    blocTest<SummaryCubit, SummaryState>(
      'emit [Loading, Error] saat usecase melempar exception',
      setUp: stubSummaryError,
      build: () => SummaryCubit(getSummary: getSummary),
      act: (cubit) => cubit.loadSummary(
        startDate: rangeStart,
        endDate: rangeEnd,
      ),
      expect: () => [
        isA<SummaryLoading>(),
        isA<SummaryError>(),
      ],
    );

    test('reload memakai filter tanggal terakhir', () async {
      stubSummary();

      final cubit = SummaryCubit(getSummary: getSummary);
      addTearDown(cubit.close);

      await cubit.loadSummary(startDate: rangeStart, endDate: rangeEnd);
      expect(cubit.state, isA<SummaryLoaded>());

      await cubit.reload();
      expect(cubit.state, isA<SummaryLoaded>());

      verify(
        () => getSummary(startDate: rangeStart, endDate: rangeEnd),
      ).called(2);
    });
  });

  group('SummaryCubit auto-refresh', () {
    test('tanpa argumen memakai awal & akhir bulan berjalan', () async {
      final now = DateTime.now();
      when(
        () => getSummary(
          startDate: now.startOfMonth,
          endDate: now.endOfMonth,
        ),
      ).thenAnswer((_) async => summary);

      final cubit = SummaryCubit(getSummary: getSummary);
      await cubit.loadSummary();

      expect(cubit.state, isA<SummaryLoaded>());
      await cubit.close();
    });

    test('reload sebelum ada filter memakai bulan berjalan', () async {
      final now = DateTime.now();
      when(
        () => getSummary(
          startDate: now.startOfMonth,
          endDate: now.endOfMonth,
        ),
      ).thenAnswer((_) async => summary);

      final cubit = SummaryCubit(getSummary: getSummary);
      await cubit.reload();

      expect(cubit.state, isA<SummaryLoaded>());
      await cubit.close();
    });

    test('event transaksi memicu reload dengan rentang terakhir', () async {
      final fake = _CountingGetSummary(summary);
      final cubit = SummaryCubit(getSummary: fake);

      await cubit.loadSummary(startDate: rangeStart, endDate: rangeEnd);
      expect(fake.calls, hasLength(1));

      DataChangeNotifier().notify(DataChangeType.transactionAdded);
      await Future<void>.delayed(const Duration(milliseconds: 20));

      expect(fake.calls, hasLength(2));
      expect(fake.calls.last.$1, rangeStart);
      expect(fake.calls.last.$2, rangeEnd);

      // Perubahan anggaran bukan urusan ringkasan transaksi.
      DataChangeNotifier().notify(DataChangeType.budgetChanged);
      await Future<void>.delayed(const Duration(milliseconds: 20));

      expect(fake.calls, hasLength(2));

      await cubit.close();
    });

    test('cubit yang sudah ditutup tidak memuat ulang', () async {
      stubSummary();
      final cubit = SummaryCubit(getSummary: getSummary);
      await cubit.close();

      await cubit.loadSummary(startDate: rangeStart, endDate: rangeEnd);

      verifyNever(
        () => getSummary(startDate: rangeStart, endDate: rangeEnd),
      );
    });
  });
}
