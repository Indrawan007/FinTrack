import 'package:fintrack/data/database/app_database.dart';
import 'package:fintrack/data/models/category_model.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Aktifkan SQLite ffi supaya DAO bisa diuji tanpa device / emulator.
///
/// Dipanggil sekali di `setUpAll` setiap file test DAO.
void initDaoTestDatabase() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;
}

/// Hapus sisa database lalu buka schema terbaru yang masih kosong.
Future<void> resetDaoTestDatabase() async {
  await AppDatabase().deleteDatabase();
  await AppDatabase().database;
}

/// Kategori contoh untuk test yang butuh foreign key valid.
CategoryModel sampleCategory({
  String id = 'cat-food',
  String name = 'Makanan',
  String icon = 'restaurant',
  String type = 'expense',
}) {
  return CategoryModel(
    id: id,
    name: name,
    icon: icon,
    type: type,
    createdAt: DateTime(2024, 1, 1).toIso8601String(),
  );
}
