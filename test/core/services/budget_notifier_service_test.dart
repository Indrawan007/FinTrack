import 'package:fintrack/core/constants/app_strings.dart';
import 'package:fintrack/core/services/budget_notifier_service.dart';
import 'package:fintrack/core/services/notification_service.dart';
import 'package:fintrack/domain/entities/budget_entity.dart';
import 'package:fintrack/domain/usecases/manage_budget.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Fake usecase: mengembalikan daftar anggaran yang bisa diubah per test.
class _FakeManageBudget implements ManageBudget {
  List<BudgetEntity> budgets = [];

  @override
  Future<List<BudgetEntity>> getActiveBudgetsWithUsage() async => budgets;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Satu peringatan anggaran yang diminta `BudgetNotifierService`.
class _Warning {
  const _Warning({
    required this.categoryId,
    required this.categoryName,
    required this.percentage,
    required this.isOverBudget,
  });

  final String categoryId;
  final String categoryName;
  final double percentage;
  final bool isOverBudget;
}

/// Fake notifikasi: mencatat panggilan tanpa menyentuh platform channel.
class _FakeNotificationService implements NotificationService {
  final List<_Warning> warnings = [];

  @override
  Future<void> showBudgetWarning({
    required String categoryId,
    required String categoryName,
    required double percentage,
    required bool isOverBudget,
  }) async {
    warnings.add(
      _Warning(
        categoryId: categoryId,
        categoryName: categoryName,
        percentage: percentage,
        isOverBudget: isOverBudget,
      ),
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Anggaran aktif hari ini dengan pemakaian [spent] dari [limit].
BudgetEntity budget({
  String id = 'b-1',
  String? categoryName = 'Makanan',
  int limit = 100000,
  int spent = 0,
  DateTime? startDate,
  DateTime? endDate,
}) {
  final now = DateTime.now();
  return BudgetEntity(
    id: id,
    categoryId: 'cat-1',
    categoryName: categoryName,
    limitAmount: limit,
    spentAmount: spent,
    startDate: startDate ?? now.subtract(const Duration(days: 1)),
    endDate: endDate ?? now.add(const Duration(days: 1)),
    createdAt: now,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _FakeManageBudget manageBudget;
  late _FakeNotificationService notificationService;

  // `BudgetNotifierService` singleton dan `initialize()` hanya jalan sekali
  // per isolate, jadi fake dipasang di `setUpAll`; tiap test hanya mereset
  // isi fake tersebut.
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    manageBudget = _FakeManageBudget();
    notificationService = _FakeNotificationService();

    await BudgetNotifierService().initialize(
      manageBudget: manageBudget,
      notificationService: notificationService,
    );
  });

  setUp(() async {
    manageBudget.budgets = [];
    notificationService.warnings.clear();
    await BudgetNotifierService().resetAllFlags();
  });

  test('anggaran melebihi limit memicu notifikasi "over" sekali', () async {
    manageBudget.budgets = [budget(spent: 120000)];

    await BudgetNotifierService().checkAllBudgets();
    await BudgetNotifierService().checkAllBudgets();

    expect(notificationService.warnings, hasLength(1));
    expect(notificationService.warnings.single.categoryId, 'cat-1');
    expect(notificationService.warnings.single.categoryName, 'Makanan');
    expect(notificationService.warnings.single.isOverBudget, isTrue);
    expect(notificationService.warnings.single.percentage, closeTo(120, 0.01));
  });

  test('pemakaian 80-99% memicu notifikasi warning, < 80% tidak', () async {
    manageBudget.budgets = [budget(spent: 85000)];
    await BudgetNotifierService().checkAllBudgets();

    expect(notificationService.warnings.single.isOverBudget, isFalse);

    notificationService.warnings.clear();
    manageBudget.budgets = [budget(spent: 50000)];
    await BudgetNotifierService().checkAllBudgets();

    expect(notificationService.warnings, isEmpty);
  });

  test('turun di bawah 80% me-reset flag sehingga bisa notifikasi lagi',
      () async {
    manageBudget.budgets = [budget(spent: 90000)];
    await BudgetNotifierService().checkAllBudgets();
    expect(notificationService.warnings, hasLength(1));

    // Pemakaian turun (mis. transaksi dihapus) → flag direset.
    manageBudget.budgets = [budget(spent: 10000)];
    await BudgetNotifierService().checkAllBudgets();

    // Naik lagi ke 90% → notifikasi boleh muncul lagi.
    manageBudget.budgets = [budget(spent: 90000)];
    await BudgetNotifierService().checkAllBudgets();

    expect(notificationService.warnings, hasLength(2));
  });

  test('anggaran yang belum mulai (upcoming) dilewati', () async {
    final now = DateTime.now();
    manageBudget.budgets = [
      budget(
        spent: 500000,
        startDate: now.add(const Duration(days: 3)),
        endDate: now.add(const Duration(days: 10)),
      ),
    ];

    await BudgetNotifierService().checkAllBudgets();

    expect(notificationService.warnings, isEmpty);
  });

  test('flag notifikasi hari-hari sebelumnya dipangkas', () async {
    final prefs = await SharedPreferences.getInstance();
    // Sisa flag dari hari lain (format key: ..._yyyy-m-d).
    await prefs.setBool('budget_notif_Makanan_over_2020-1-1', true);
    await prefs.setBool('budget_notif_Transportasi_warning_2020-1-1', true);

    manageBudget.budgets = [budget(spent: 90000)];
    await BudgetNotifierService().checkAllBudgets();

    final keys = prefs.getKeys().toList();
    expect(
      keys.where((key) => key.contains('2020-1-1')),
      isEmpty,
      reason: 'flag lama tidak boleh menumpuk di preferensi',
    );
    expect(notificationService.warnings, hasLength(1));
  });

  test('anggaran tanpa nama kategori memakai label "Tanpa kategori"', () async {
    manageBudget.budgets = [budget(spent: 120000, categoryName: null)];

    await BudgetNotifierService().checkAllBudgets();

    expect(notificationService.warnings, hasLength(1));
    expect(
      notificationService.warnings.single.categoryName,
      AppStrings.unknownCategory,
    );
  });

  test('dua kategori berbeda dinotifikasi masing-masing', () async {
    manageBudget.budgets = [
      budget(id: 'b-1', categoryName: 'Makanan', spent: 120000),
      budget(id: 'b-2', categoryName: 'Transportasi', spent: 85000),
    ];

    await BudgetNotifierService().checkAllBudgets();

    expect(notificationService.warnings, hasLength(2));
    expect(
      notificationService.warnings.map((w) => w.categoryName),
      containsAll(['Makanan', 'Transportasi']),
    );
  });
}
