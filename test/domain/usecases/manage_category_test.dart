import 'package:fintrack/core/constants/app_enums.dart';
import 'package:fintrack/core/constants/error_strings.dart';
import 'package:fintrack/domain/entities/category_entity.dart';
import 'package:fintrack/domain/repositories/category_repository.dart';
import 'package:fintrack/domain/usecases/manage_category.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockCategoryRepository extends Mock implements CategoryRepository {}

CategoryEntity category({
  String id = 'cat-1',
  String name = 'Makanan',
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

void main() {
  late MockCategoryRepository repository;
  late ManageCategory manageCategory;

  setUpAll(() {
    // `any()` untuk tipe kustom butuh fallback di mocktail.
    registerFallbackValue(category());
  });

  setUp(() {
    repository = MockCategoryRepository();
    manageCategory = ManageCategory(repository);

    when(() => repository.getCategories()).thenAnswer((_) async => []);
    when(() => repository.addCategory(any())).thenAnswer((_) async {});
    when(() => repository.updateCategory(any())).thenAnswer((_) async {});
  });

  group('validasi nama', () {
    test('nama kosong ditolak sebelum menyentuh repository', () async {
      await expectLater(
        manageCategory.add(category(name: '   ')),
        throwsA(
          isA<ArgumentError>().having(
            (e) => e.message,
            'message',
            ErrorStrings.categoryNameRequired,
          ),
        ),
      );

      verifyNever(() => repository.addCategory(any()));
    });

    test('nama yang sama (beda huruf besar/kecil) ditolak', () async {
      when(() => repository.getCategories()).thenAnswer(
        (_) async => [category(id: 'cat-lama', name: 'Makanan')],
      );

      await expectLater(
        manageCategory.add(category(id: 'cat-baru', name: '  mAKANAN ')),
        throwsA(
          isA<ArgumentError>().having(
            (e) => e.message,
            'message',
            ErrorStrings.categoryNameDuplicate,
          ),
        ),
      );

      verifyNever(() => repository.addCategory(any()));
    });

    test('nama unik diteruskan ke repository', () async {
      when(() => repository.getCategories()).thenAnswer(
        (_) async => [category(name: 'Makanan')],
      );

      await manageCategory.add(category(id: 'cat-baru', name: 'Transportasi'));

      verify(() => repository.addCategory(any())).called(1);
    });

    test('update boleh memakai nama miliknya sendiri', () async {
      when(() => repository.getCategories()).thenAnswer(
        (_) async => [category(id: 'cat-1', name: 'Makanan')],
      );

      await manageCategory.update(category(id: 'cat-1', name: 'Makanan'));

      verify(() => repository.updateCategory(any())).called(1);
    });

    test('update tidak boleh memakai nama kategori lain', () async {
      when(() => repository.getCategories()).thenAnswer(
        (_) async => [
          category(id: 'cat-1', name: 'Makanan'),
          category(id: 'cat-2', name: 'Transportasi'),
        ],
      );

      await expectLater(
        manageCategory.update(category(id: 'cat-1', name: 'transportasi')),
        throwsA(isA<ArgumentError>()),
      );

      verifyNever(() => repository.updateCategory(any()));
    });
  });
}
