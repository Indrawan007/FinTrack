import 'dart:io';

import 'package:fintrack/data/database/app_database.dart';
import 'package:fintrack/data/models/category_model.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Path database milik isolate test ini.
///
/// Tiap file test berjalan di isolate sendiri dan bisa berjalan paralel.
/// Kalau semuanya memakai `fintrack.db` yang sama, `deleteDatabase()` di satu
/// file akan menghapus database yang sedang dipakai file lain — inilah
/// penyebab test kadang gagal (flaky). Karena itu tiap isolate memakai file
/// sendiri di direktori sementara.
String? _databasePath;

/// Aktifkan SQLite ffi supaya DAO bisa diuji tanpa device / emulator.
///
/// Dipanggil sekali di `setUpAll` setiap file test DAO.
void initDaoTestDatabase() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;
}

/// Hapus sisa database lalu buka schema terbaru yang masih kosong.
Future<void> resetDaoTestDatabase() async {
  if (_databasePath == null) {
    final dir = await Directory.systemTemp.createTemp('fintrack_dao_test');
    _databasePath = p.join(dir.path, 'fintrack_test.db');
    AppDatabase.overrideDatabasePath(_databasePath);
  }

  await AppDatabase().close();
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
