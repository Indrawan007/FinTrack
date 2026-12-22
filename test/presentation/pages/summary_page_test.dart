import 'package:fintrack/core/constants/app_strings.dart';
import 'package:fintrack/core/constants/error_strings.dart';
import 'package:fintrack/core/di/injection.dart';
import 'package:fintrack/domain/usecases/get_summary.dart';
import 'package:fintrack/presentation/cubits/summary/summary_cubit.dart';
import 'package:fintrack/presentation/pages/home/summary/summary_page.dart';
import 'package:fintrack/presentation/widgets/charts/expense_pie_chart.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';

/// Fake use case ringkasan: mengembalikan data siap pakai atau melempar error.
class _FakeGetSummary implements GetSummary {
  _FakeGetSummary({this.summary, this.error});

  final FinancialSummary? summary;
  final Object? error;

  @override
  Future<FinancialSummary> call({
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    final failure = error;
    if (failure != null) throw failure;

    return summary ??
        const FinancialSummary(
          totalIncome: 0,
          totalExpense: 0,
          balance: 0,
          expenseByCategory: {},
        );
  }
}

const _summary = FinancialSummary(
  totalIncome: 1500000,
  totalExpense: 600000,
  balance: 900000,
  expenseByCategory: {'Makanan': 500000, 'Transportasi': 100000},
);

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID', null);
  });

  setUp(() async {
    await sl.reset();
  });

  void registerCubit({FinancialSummary? summary, Object? error}) {
    sl.registerFactory<SummaryCubit>(
      () => SummaryCubit(
        getSummary: _FakeGetSummary(summary: summary, error: error),
      ),
    );
  }

  testWidgets('menampilkan total dan rincian kategori', (tester) async {
    registerCubit(summary: _summary);

    await tester.pumpWidget(const MaterialApp(home: SummaryPage()));
    await tester.pumpAndSettle();

    // Judul halaman + kartu ringkasan.
    expect(find.text(AppStrings.navSummary), findsOneWidget);
    expect(find.text(AppStrings.totalIncome), findsOneWidget);
    expect(find.text(AppStrings.totalExpense), findsOneWidget);
    expect(find.textContaining('1.500.000'), findsOneWidget);
    expect(find.textContaining('600.000'), findsOneWidget);

    // Chart bersama dipakai (bukan pie chart duplikat) dan legendanya tidak
    // ditampilkan karena rincian di bawah sudah jadi legend.
    expect(find.byType(ExpensePieChart), findsOneWidget);
    expect(find.text(AppStrings.summaryDetailTitle), findsOneWidget);
    expect(find.text('Makanan'), findsOneWidget);
    expect(find.text('Transportasi'), findsOneWidget);
    // Persentase dihitung dari total pengeluaran.
    expect(find.textContaining('83.3%'), findsOneWidget);
  });

  testWidgets('menampilkan empty state saat belum ada data', (tester) async {
    registerCubit();

    await tester.pumpWidget(const MaterialApp(home: SummaryPage()));
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.noSummaryYet), findsOneWidget);
    expect(find.byType(ExpensePieChart), findsNothing);
  });

  testWidgets('menampilkan pesan error saat pemuatan gagal', (tester) async {
    registerCubit(error: Exception('database terkunci'));

    await tester.pumpWidget(const MaterialApp(home: SummaryPage()));
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.errorTitle), findsOneWidget);
    expect(find.textContaining(ErrorStrings.loadSummary), findsOneWidget);
    // Detail exception hanya masuk AppLogger, bukan UI.
    expect(find.textContaining('database terkunci'), findsNothing);
  });
}
