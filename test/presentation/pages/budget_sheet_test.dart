import 'dart:async';

import 'package:fintrack/core/constants/app_enums.dart';
import 'package:fintrack/core/constants/app_strings.dart';
import 'package:fintrack/core/di/injection.dart';
import 'package:fintrack/core/services/notification_service.dart';
import 'package:fintrack/domain/entities/budget_entity.dart';
import 'package:fintrack/domain/entities/category_entity.dart';
import 'package:fintrack/domain/usecases/manage_budget.dart';
import 'package:fintrack/domain/usecases/manage_category.dart';
import 'package:fintrack/presentation/cubits/budget/budget_cubit.dart';
import 'package:fintrack/presentation/cubits/category/category_cubit.dart';
import 'package:fintrack/presentation/pages/budget/widgets/add_budget_sheet.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';

CategoryEntity category({
  required String id,
  required String name,
}) {
  return CategoryEntity(
    id: id,
    name: name,
    icon: 'restaurant',
    type: TransactionType.expense,
    createdAt: DateTime(2026, 1, 1),
  );
}

class _FakeManageCategory implements ManageCategory {
  _FakeManageCategory(this.categories);

  final List<CategoryEntity> categories;

  @override
  Future<List<CategoryEntity>> getAll({TransactionType? type}) async {
    if (type == null) return categories;
    return categories.where((item) => item.type == type).toList();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeManageBudget implements ManageBudget {
  int? createdLimit;
  String? createdCategoryId;
  int createCalls = 0;

  /// Bila true, pembuatan anggaran melempar — untuk menguji jalur gagal simpan.
  bool failCreate = false;

  /// Bila diisi, pembuatan anggaran ditahan sampai completer diselesaikan.
  Completer<void>? gate;

  @override
  Future<List<BudgetEntity>> cleanupExpiredBudgets() async => [];

  @override
  Future<List<BudgetEntity>> getActiveBudgetsWithUsage() async => [];

  @override
  Future<BudgetEntity> createBudget({
    required String categoryId,
    String? categoryName,
    required int limitAmount,
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    createCalls++;
    createdLimit = limitAmount;
    createdCategoryId = categoryId;

    if (failCreate) throw Exception('database penuh');

    final pending = gate;
    if (pending != null) await pending.future;

    return BudgetEntity(
      id: 'budget-baru',
      categoryId: categoryId,
      categoryName: categoryName,
      limitAmount: limitAmount,
      startDate: startDate,
      endDate: endDate,
      createdAt: DateTime(2026, 1, 1),
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeNotificationService implements NotificationService {
  int permissionRequests = 0;

  @override
  Future<bool> requestPermissionOnce() async {
    permissionRequests++;
    return true;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late _FakeManageBudget manageBudget;
  late _FakeNotificationService notificationService;
  late BudgetCubit budgetCubit;

  setUpAll(() async {
    await initializeDateFormatting('id_ID', null);
  });

  setUp(() async {
    await sl.reset();

    manageBudget = _FakeManageBudget();
    notificationService = _FakeNotificationService();
    budgetCubit = BudgetCubit(manageBudget: manageBudget);

    sl.registerFactory<CategoryCubit>(
      () => CategoryCubit(
        manageCategory: _FakeManageCategory([
          category(id: 'cat-1', name: 'Makanan'),
          category(id: 'cat-2', name: 'Transportasi'),
        ]),
      ),
    );
    sl.registerLazySingleton<NotificationService>(
      () => notificationService,
    );
  });

  tearDown(() async {
    await budgetCubit.close();
  });

  /// Buka sheet lewat tombol, sama seperti `budget_page`.
  Future<void> openSheet(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => Center(
              child: ElevatedButton(
                onPressed: () => showModalBottomSheet(
                  context: context,
                  isScrollControlled: true,
                  builder: (_) => BlocProvider<BudgetCubit>.value(
                    value: budgetCubit,
                    child: const AddBudgetSheet(),
                  ),
                ),
                child: const Text('buka'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('buka'));
    await tester.pumpAndSettle();
  }

  testWidgets('menampilkan kategori pengeluaran di sheet', (tester) async {
    await openSheet(tester);

    expect(find.text(AppStrings.addBudget), findsOneWidget);
    expect(find.text('Makanan'), findsOneWidget);
    expect(find.text('Transportasi'), findsOneWidget);
  });

  testWidgets('simpan tanpa kategori memunculkan pesan', (tester) async {
    await openSheet(tester);

    await tester.tap(find.text(AppStrings.save));
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.selectCategoryFirst), findsOneWidget);
    expect(manageBudget.createdLimit, isNull);
  });

  testWidgets('simpan anggaran mengirim nominal & kategori', (tester) async {
    await openSheet(tester);

    await tester.enterText(find.byType(TextFormField).first, '750000');
    await tester.ensureVisible(find.text('Makanan'));
    await tester.tap(find.text('Makanan'));
    await tester.pumpAndSettle();

    await tester.tap(find.text(AppStrings.save));
    await tester.pumpAndSettle();

    expect(manageBudget.createdLimit, 750000);
    expect(manageBudget.createdCategoryId, 'cat-1');
    // Izin notifikasi diminta sekali, setelah anggaran pertama tersimpan.
    expect(notificationService.permissionRequests, 1);
  });

  testWidgets('nominal anggaran dibatasi 12 digit', (tester) async {
    await openSheet(tester);

    await tester.enterText(find.byType(TextFormField).first, '123456789012345');
    await tester.ensureVisible(find.text('Makanan'));
    await tester.tap(find.text('Makanan'));
    await tester.pumpAndSettle();

    await tester.tap(find.text(AppStrings.save));
    await tester.pumpAndSettle();

    expect(manageBudget.createdLimit, 123456789012);
  });

  testWidgets('dua ketukan cepat hanya membuat satu anggaran', (tester) async {
    await openSheet(tester);

    await tester.enterText(find.byType(TextFormField).first, '300000');
    await tester.ensureVisible(find.text('Makanan'));
    await tester.tap(find.text('Makanan'));
    await tester.pumpAndSettle();

    manageBudget.gate = Completer<void>();

    await tester.tap(find.text(AppStrings.save));
    await tester.pump();
    await tester.tap(find.text(AppStrings.save));
    await tester.pump();

    expect(manageBudget.createCalls, 1, reason: 'ketukan kedua diabaikan');

    manageBudget.gate!.complete();
    await tester.pumpAndSettle();
  });

  testWidgets('simpan gagal: pesan gagal tampil dan sheet tetap terbuka',
      (tester) async {
    manageBudget.failCreate = true;
    await openSheet(tester);

    await tester.enterText(find.byType(TextFormField).first, '300000');
    await tester.ensureVisible(find.text('Makanan'));
    await tester.tap(find.text('Makanan'));
    await tester.pumpAndSettle();

    await tester.tap(find.text(AppStrings.save));
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.budgetSaveFailed), findsOneWidget);
    expect(find.text(AppStrings.addBudget), findsOneWidget);
    // Izin notifikasi tidak diminta karena anggaran tidak tersimpan.
    expect(notificationService.permissionRequests, 0);
  });

  testWidgets('nominal 0 ditolak validasi form dan tidak dikirim',
      (tester) async {
    await openSheet(tester);

    await tester.enterText(find.byType(TextFormField).first, '0');
    await tester.ensureVisible(find.text('Makanan'));
    await tester.tap(find.text('Makanan'));
    await tester.pumpAndSettle();

    await tester.tap(find.text(AppStrings.save));
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.amountMustBePositive), findsOneWidget);
    expect(manageBudget.createCalls, 0);
  });
}
