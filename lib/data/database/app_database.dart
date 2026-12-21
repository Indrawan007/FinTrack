import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import 'migrations/budgets_v3_migration.dart';
import 'migrations/money_integer_migration.dart';
import 'schema.dart';

/// Singleton database manager dengan migration support.
///
/// Version history:
/// - v1: categories, transactions
/// - v2: + budgets (month/year based)
/// - v3: budgets refactored to date range (start_date/end_date)
/// - v4: uang disimpan sebagai INTEGER (rupiah utuh), bukan REAL
///
/// DDL tabel ada di [DatabaseSchema]; langkah migrasi ada di
/// `data/database/migrations/`. Kelas ini hanya mengurus koneksi dan urutan
/// migrasi.
class AppDatabase {
  static final AppDatabase _instance = AppDatabase._internal();
  static Database? _database;

  // ✅ PENTING: Bump versi setiap kali schema berubah
  static const int _currentVersion = 4;

  AppDatabase._internal();

  /// Versi skema yang dipakai aplikasi saat ini.
  ///
  /// Dipakai untuk memvalidasi file backup sebelum di-restore: backup dari
  /// versi aplikasi yang lebih baru tidak boleh ditimpa ke database lama.
  static int get schemaVersion => _currentVersion;

  factory AppDatabase() => _instance;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'fintrack.db');

    return await openDatabase(
      path,
      version: _currentVersion,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
      // ✅ Enable foreign keys
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
    );
  }

  /// Dipanggil hanya saat database pertama kali dibuat.
  ///
  /// Semua tabel langsung dibuat dengan schema TERBARU (v4).
  Future<void> _onCreate(Database db, int version) =>
      DatabaseSchema.createAll(db);

  /// Handle upgrade dari versi lama ke versi baru.
  Future<void> _onUpgrade(
    Database db,
    int oldVersion,
    int newVersion,
  ) async {
    // v1 → v2: Tambah tabel budgets (schema lama dengan month/year)
    if (oldVersion < 2) {
      await DatabaseSchema.createBudgetsTableV2(db);
    }

    // v2 → v3: Refactor budgets dari month/year ke start_date/end_date
    if (oldVersion < 3) {
      await BudgetsV3Migration.run(db);
    }

    // v3 → v4: Uang jadi INTEGER (rupiah utuh)
    if (oldVersion < 4) {
      await MoneyIntegerMigration.run(db);
    }
  }

  // ============================================================
  // UTILITIES
  // ============================================================

  /// Tutup koneksi bila sedang terbuka.
  ///
  /// Aman dipanggil walau database belum pernah dibuka (tidak ikut membuka).
  Future<void> close() async {
    final db = _database;
    if (db == null) return;
    await db.close();
    _database = null;
  }

  /// Hapus database (untuk debugging).
  ///
  /// ⚠️ Semua data akan hilang!
  Future<void> deleteDatabase() async {
    await close();
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'fintrack.db');
    await databaseFactory.deleteDatabase(path);
    _database = null;
  }
}
