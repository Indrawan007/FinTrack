import 'package:fintrack/core/constants/app_enums.dart';
import 'package:fintrack/core/constants/app_strings.dart';
import 'package:fintrack/core/constants/error_strings.dart';
import 'package:fintrack/core/di/injection.dart';
import 'package:fintrack/core/services/budget_notifier_service.dart';
import 'package:fintrack/core/services/notification_service.dart';
import 'package:fintrack/domain/entities/budget_entity.dart';
import 'package:fintrack/domain/entities/category_entity.dart';
import 'package:fintrack/domain/usecases/manage_budget.dart';
import 'package:fintrack/domain/usecases/manage_category.dart';
import 'package:fintrack/presentation/cubits/budget/budget_cubit.dart';
import 'package:fintrack/presentation/cubits/budget/budget_state.dart';
import 'package:fintrack/presentation/cubits/category/category_cubit.dart';
import 'package:fintrack/presentation/pages/budget/budget_page.dart';
import 'package:fintrack/presentation/pages/budget/widgets/add_budget_sheet.dart';
import 'package:fintrack/presentation/pages/budget/widgets/budget_card.dart';
import 'package:fintrack/presentation/widgets/budget_summary_dialog.dart';
import 'package:fintrack/presentation/widgets/confirm_dialog.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';

BudgetEntity budget({
  String id = 'b1',
  String? categoryName = 'Makanan',
  int limitAmount = 1000000,
  int spentAmount = 250000,
  bool expired = false,
}) {
  final now = DateTime.now();
  final start = expired
      ? now.subtract(const Duration(days: 40))
      : now.subtract(const Duration(days: 10));
  final end = expired
      ? now.subtract(const Duration(days: 1))
      : now.add(const Duration(days: 20));

  return BudgetEntity(
    id: id,
    categoryId: 'cat-$id',
    categoryName: categoryName,
    limitAmount: limitAmount,
    spentAmount: spentAmount,
    startDate: start,
    endDate: end,
    createdAt: start,
  );
}

class _FakeManageBudget implements ManageBudget {
  List<BudgetEntity> budgets = const [];
  List<BudgetEntity> expired = const [];
  Object? error;
  final List<String> deletedIds = [];

  @override
  Future<List<BudgetEntity>> cleanupExpiredBudgets() async {
    if (error != null) throw error!;
    return expired;
  }

  @override
  Future<List<BudgetEntity>> getActiveBudgetsWithUsage() async {
    if (error != null) throw error!;
    return budgets;
  }

  @override
  Future<void> deleteBudget(String id) async {
    deletedIds.add(id);
    budgets = budgets.where((item) => item.id != id).toList();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeCategoryManager implements ManageCategory {
  @override
  Future<List<CategoryEntity>> getAll({TransactionType? type}) async => [
        CategoryEntity(
          id: 'cat-1',
          name: 'Makanan',
          icon: 'restaurant',
          type: TransactionType.expense,
          createdAt: DateTime(2026, 1, 1),
        ),
      ];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeNotificationService implements NotificationService {
  @override
  Future<bool> requestPermissionOnce() async => true;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeBudgetNotifier implements BudgetNotifierService {
  int resets = 0;
  int checks = 0;

  @override
  Future<void> resetAllFlags() async => resets++;

  @override
  Future<void> checkAllBudgets() async => checks++;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late _FakeManageBudget manageBudget;
  late _FakeBudgetNotifier notifier;
  late BudgetCubit cubit;

  setUpAll(() async {
    await initializeDateFormatting('id_ID', null);
  });

  setUp(() async {
    await sl.reset();
    manageBudget = _FakeManageBudget();
    notifier = _FakeBudgetNotifier();

    sl.registerFactory<BudgetCubit>(() {
      cubit = BudgetCubit(manageBudget: manageBudget);
      return cubit;
    });
    sl.registerFactory<CategoryCubit>(
      () => CategoryCubit(manageCategory: _FakeCategoryManager()),
    );
    sl.registerLazySingleton<NotificationService>(
      () => _FakeNotificationService(),
    );
    sl.registerLazySingleton<BudgetNotifierService>(() => notifier);
  });

  Future<void> pumpPage(WidgetTester tester, {bool settle = true}) async {
    await tester.pumpWidget(const MaterialApp(home: BudgetPage()));
    if (settle) await tester.pumpAndSettle();
  }

  testWidgets('menampilkan indikator loading saat memuat', (tester) async {
    await pumpPage(tester, settle: false);

    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    await tester.pumpAndSettle();
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  testWidgets('menampilkan pesan error saat pemuatan gagal', (tester) async {
    manageBudget.error = Exception('db rusak');

    await pumpPage(tester);

    expect(find.text(AppStrings.errorTitle), findsOneWidget);
    expect(find.textContaining(ErrorStrings.loadBudget), findsOneWidget);
    // Detail exception hanya masuk AppLogger, bukan UI.
    expect(find.textContaining('db rusak'), findsNothing);
  });

  testWidgets('daftar kosong menampilkan ajakan membuat anggaran',
      (tester) async {
    await pumpPage(tester);

    expect(find.text(AppStrings.noBudgetYet), findsOneWidget);
    expect(find.byType(BudgetCard), findsNothing);

    await tester.tap(find.text(AppStrings.createBudget));
    await tester.pumpAndSettle();

    expect(find.byType(AddBudgetSheet), findsOneWidget);
    expect(find.text(AppStrings.addBudget), findsWidgets);
  });

  testWidgets('menampilkan satu kartu per anggaran', (tester) async {
    manageBudget.budgets = [budget(), budget(id: 'b2')];

    await pumpPage(tester);

    expect(find.byType(BudgetCard), findsNWidgets(2));
    expect(find.text(AppStrings.noBudgetYet), findsNothing);
  });

  testWidgets('tombol tambah di app bar membuka sheet', (tester) async {
    manageBudget.budgets = [budget()];

    await pumpPage(tester);
    await tester.tap(find.byIcon(Icons.add_rounded));
    await tester.pumpAndSettle();

    expect(find.byType(AddBudgetSheet), findsOneWidget);
  });

  testWidgets('hapus lewat menu kartu memakai dialog konfirmasi',
      (tester) async {
    manageBudget.budgets = [budget()];
    manageBudget.expired = [];

    await pumpPage(tester);

    await tester.tap(find.byIcon(Icons.more_vert_rounded));
    await tester.pumpAndSettle();
    await tester.tap(find.text(AppStrings.delete));
    await tester.pumpAndSettle();

    expect(find.byType(ConfirmDialog), findsOneWidget);
    expect(find.text(AppStrings.deleteBudget), findsOneWidget);

    await tester.tap(find.text(AppStrings.delete).last);
    await tester.pumpAndSettle();

    expect(manageBudget.deletedIds, ['b1']);
    expect(find.byType(ConfirmDialog), findsNothing);
  });

  testWidgets('membatalkan konfirmasi tidak menghapus anggaran',
      (tester) async {
    manageBudget.budgets = [budget()];

    await pumpPage(tester);

    await tester.tap(find.byIcon(Icons.more_vert_rounded));
    await tester.pumpAndSettle();
    await tester.tap(find.text(AppStrings.delete));
    await tester.pumpAndSettle();
    await tester.tap(find.text(AppStrings.cancel));
    await tester.pumpAndSettle();

    expect(manageBudget.deletedIds, isEmpty);
    expect(find.byType(BudgetCard), findsOneWidget);
  });

  testWidgets('dialog ringkasan tampil untuk anggaran yang baru berakhir',
      (tester) async {
    manageBudget.expired = [budget(id: 'b1', expired: true)];

    await pumpPage(tester, settle: false);
    await tester.pumpAndSettle();

    // Dialog muncul setelah jeda 500 ms.
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pumpAndSettle();

    expect(find.byType(BudgetSummaryDialog), findsOneWidget);

    await tester.tap(find.text(AppStrings.understoodThanks));
    await tester.pumpAndSettle();

    expect(find.byType(BudgetSummaryDialog), findsNothing);
    expect(cubit.state, isA<BudgetLoaded>());
    expect(
      (cubit.state as BudgetLoaded).recentlyExpired,
      isEmpty,
    );
  });

  testWidgets('tombol cek notifikasi menjalankan pengecekan manual',
      (tester) async {
    await pumpPage(tester);

    await tester.tap(find.byIcon(Icons.notifications_active_rounded));
    await tester.pumpAndSettle();

    expect(notifier.resets, 1);
    expect(notifier.checks, 1);
    expect(find.text(AppStrings.budgetCheckDone), findsOneWidget);
  });
}
