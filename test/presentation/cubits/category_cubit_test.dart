import 'package:bloc_test/bloc_test.dart';
import 'package:fintrack/core/constants/app_enums.dart';
import 'package:fintrack/domain/entities/category_entity.dart';
import 'package:fintrack/domain/usecases/manage_category.dart';
import 'package:fintrack/presentation/cubits/category/category_cubit.dart';
import 'package:fintrack/presentation/cubits/category/category_state.dart';
import 'package:flutter_test/flutter_test.dart';

CategoryEntity category({
  required String id,
  required String name,
  TransactionType type = TransactionType.expense,
}) {
  return CategoryEntity(
    id: id,
    name: name,
    icon: 'restaurant',
    type: type,
    createdAt: DateTime(2026, 1, 1),
  );
}

/// Fake usecase: tidak menyentuh database sama sekali.
class FakeManageCategory implements ManageCategory {
  FakeManageCategory({this.categories = const [], this.error});

  final List<CategoryEntity> categories;
  final Object? error;

  int getAllCalls = 0;
  TransactionType? lastType;
  final List<String> added = [];
  final List<String> deleted = [];

  @override
  Future<List<CategoryEntity>> getAll({TransactionType? type}) async {
    getAllCalls++;
    lastType = type;
    if (error != null) throw error!;
    if (type == null) return categories;
    return categories.where((item) => item.type == type).toList();
  }

  @override
  Future<void> add(CategoryEntity category) async => added.add(category.id);

  @override
  Future<void> delete(String id) async => deleted.add(id);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  group('CategoryCubit', () {
    test('state awal adalah CategoryInitial', () {
      final cubit = CategoryCubit(manageCategory: FakeManageCategory());
      expect(cubit.state, isA<CategoryInitial>());
      cubit.close();
    });

    blocTest<CategoryCubit, CategoryState>(
      'memuat kategori: loading lalu loaded',
      build: () => CategoryCubit(
        manageCategory: FakeManageCategory(
          categories: [
            category(id: 'c1', name: 'Makanan'),
            category(id: 'c2', name: 'Gaji', type: TransactionType.income),
          ],
        ),
      ),
      act: (cubit) => cubit.loadCategories(),
      expect: () => [
        isA<CategoryLoading>(),
        isA<CategoryLoaded>().having(
          (state) => state.categories.length,
          'jumlah kategori',
          2,
        ),
      ],
    );

    blocTest<CategoryCubit, CategoryState>(
      'filter tipe diteruskan ke usecase',
      build: () {
        final fake = FakeManageCategory(
          categories: [
            category(id: 'c1', name: 'Makanan'),
            category(id: 'c2', name: 'Gaji', type: TransactionType.income),
          ],
        );
        return CategoryCubit(manageCategory: fake);
      },
      act: (cubit) => cubit.loadCategories(type: TransactionType.income),
      expect: () => [
        isA<CategoryLoading>(),
        isA<CategoryLoaded>().having(
          (state) => state.categories.single.id,
          'kategori terpilih',
          'c2',
        ),
      ],
    );

    blocTest<CategoryCubit, CategoryState>(
      'error saat memuat: loading lalu error',
      build: () => CategoryCubit(
        manageCategory: FakeManageCategory(error: Exception('db rusak')),
      ),
      act: (cubit) => cubit.loadCategories(),
      expect: () => [
        isA<CategoryLoading>(),
        isA<CategoryError>().having(
          (state) => state.message,
          'pesan',
          contains('Gagal memuat kategori'),
        ),
      ],
    );

    test('reload memakai filter terakhir', () async {
      final fake = FakeManageCategory(
        categories: [
          category(id: 'c2', name: 'Gaji', type: TransactionType.income)
        ],
      );
      final cubit = CategoryCubit(manageCategory: fake);

      await cubit.loadCategories(type: TransactionType.income);
      await cubit.reload();

      expect(fake.lastType, TransactionType.income);
      expect(fake.getAllCalls, 2);
      expect(cubit.state, isA<CategoryLoaded>());

      await cubit.close();
    });

    test('deleteCategory memanggil usecase', () async {
      final fake = FakeManageCategory(
        categories: [category(id: 'c1', name: 'Makanan')],
      );
      final cubit = CategoryCubit(manageCategory: fake);

      await cubit.loadCategories();
      await cubit.deleteCategory('c1');
      await Future<void>.delayed(Duration.zero);

      expect(fake.deleted, ['c1']);

      await cubit.close();
    });

    test('addCategory memanggil usecase', () async {
      final fake = FakeManageCategory();
      final cubit = CategoryCubit(manageCategory: fake);

      await cubit.addCategory(category(id: 'c9', name: 'Kopi'));
      await Future<void>.delayed(Duration.zero);

      expect(fake.added, ['c9']);

      await cubit.close();
    });
  });
}
