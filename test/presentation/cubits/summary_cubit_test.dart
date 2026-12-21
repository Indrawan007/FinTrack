import 'package:bloc_test/bloc_test.dart';
import 'package:fintrack/domain/usecases/get_summary.dart';
import 'package:fintrack/presentation/cubits/summary/summary_cubit.dart';
import 'package:fintrack/presentation/cubits/summary/summary_state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockGetSummary extends Mock implements GetSummary {}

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
}
