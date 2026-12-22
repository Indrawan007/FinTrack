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

  /// Proses buka yang sedang berjalan.
  ///
  /// Disimpan sebagai `Future` (bukan hasil) supaya dua pemanggil yang
  /// datang bersamaan memakai **satu** proses buka: dulu keduanya lolos
  /// pengecekan `_database == null`, membuka dua handle, dan handle
  /// pertama bocor (tidak pernah ditutup).
  static Future<Database>? _opening;

  /// Bump versi setiap kali schema berubah.
  static const int _currentVersion = 4;

  /// Nama file database default di folder database platform.
  static const String fileName = 'fintrack.db';

  /// Path khusus (dipakai test). Null berarti pakai [fileName] di folder
  /// database platform.
  static String? _pathOverride;

  AppDatabase._internal();

  /// Versi skema yang dipakai aplikasi saat ini.
  ///
  /// Dipakai untuk memvalidasi file backup sebelum di-restore: backup dari
  /// versi aplikasi yang lebih baru tidak boleh ditimpa ke database lama.
  static int get schemaVersion => _currentVersion;

  factory AppDatabase() => _instance;

  Future<Database> get database async {
    final cached = _database;
    if (cached != null) return cached;

    final opening = _opening ??= _openAndCache();
    try {
      return await opening;
    } finally {
      // Kalau buka gagal, future yang gagal jangan disimpan — percobaan
      // berikutnya harus membuka ulang.
      if (identical(_opening, opening)) _opening = null;
    }
  }

  /// Membuka database lalu menyimpannya di [_database].
  Future<Database> _openAndCache() async {
    final db = await _initDatabase();
    _database = db;
    return db;
  }

  /// Path lengkap file database yang sedang dipakai.
  ///
  /// Bisa berbeda dari default bila test memanggil [overrideDatabasePath].
  static Future<String> resolvePath() async =>
      _pathOverride ?? join(await getDatabasesPath(), fileName);

  /// Arahkan database ke file lain — **hanya untuk test**.
  ///
  /// Dipakai supaya tiap file test punya database sendiri: test berjalan
  /// paralel, dan sebelumnya semuanya memakai `fintrack.db` yang sama
  /// sehingga `deleteDatabase()` di satu test bisa menghapus database yang
  /// sedang dipakai test lain (penyebab test kadang gagal). Panggil
  /// [close] dulu sebelum mengubah path.
  static void overrideDatabasePath(String? path) {
    _pathOverride = path;
  }

  Future<Database> _initDatabase() async {
    final path = await resolvePath();

    return await openDatabase(
      path,
      version: _currentVersion,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
      onDowngrade: _onDowngrade,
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

  /// Dipanggil bila file database ternyata **lebih baru** dari aplikasi.
  ///
  /// Misal user memasang APK versi lama di atas data versi baru. sqflite
  /// secara default melempar error; di sini errornya dibuat eksplisit dan
  /// **database tidak dihapus/dibuat ulang**, supaya data tidak hilang
  /// hanya karena user salah memasang versi.
  Future<void> _onDowngrade(
    Database db,
    int oldVersion,
    int newVersion,
  ) async {
    throw StateError(
      'Database v$oldVersion lebih baru dari aplikasi (v$newVersion). '
      'Pasang kembali versi aplikasi terbaru agar data tidak rusak.',
    );
  }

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
    _database = null;
    _opening = null;
    if (db == null) return;
    await db.close();
  }

  /// Hapus database (untuk debugging).
  ///
  /// ⚠️ Semua data akan hilang!
  Future<void> deleteDatabase() async {
    await close();
    await databaseFactory.deleteDatabase(await resolvePath());
  }
}
