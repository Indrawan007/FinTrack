import 'package:fintrack/core/utils/app_logger.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

/// Singleton database manager dengan migration support.
///
/// Version history:
/// - v1: categories, transactions
/// - v2: + budgets (month/year based)
/// - v3: budgets refactored to date range (start_date/end_date)
class AppDatabase {
  static final AppDatabase _instance = AppDatabase._internal();
  static Database? _database;

  // ✅ PENTING: Bump versi setiap kali schema berubah
  static const int _currentVersion = 3;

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

  // ============================================================
  // FRESH INSTALL
  // ============================================================

  /// Dipanggil hanya saat database pertama kali dibuat.
  Future<void> _onCreate(Database db, int version) async {
    // Buat semua tabel langsung dengan schema TERBARU (v3)
    await _createCategoriesTable(db);
    await _createTransactionsTable(db);
    await _createBudgetsTableV3(db);
    await _createIndexes(db);
  }

  // ============================================================
  // MIGRATION
  // ============================================================

  /// Handle upgrade dari versi lama ke versi baru.
  Future<void> _onUpgrade(
    Database db,
    int oldVersion,
    int newVersion,
  ) async {
    // v1 → v2: Tambah tabel budgets (schema lama dengan month/year)
    if (oldVersion < 2) {
      await _createBudgetsTableV2(db);
    }

    // v2 → v3: Refactor budgets dari month/year ke start_date/end_date
    if (oldVersion < 3) {
      await _migrateBudgetsToV3(db);
    }
  }

  // ============================================================
  // TABLE CREATION
  // ============================================================

  Future<void> _createCategoriesTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS categories (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        icon TEXT NOT NULL,
        type TEXT NOT NULL CHECK(type IN ('income', 'expense')),
        created_at TEXT NOT NULL
      )
    ''');
  }

  Future<void> _createTransactionsTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS transactions (
        id TEXT PRIMARY KEY,
        amount REAL NOT NULL CHECK(amount > 0),
        type TEXT NOT NULL CHECK(type IN ('income', 'expense')),
        category_id TEXT NOT NULL,
        note TEXT DEFAULT '',
        date TEXT NOT NULL,
        created_at TEXT NOT NULL,
        FOREIGN KEY (category_id) REFERENCES categories(id)
          ON DELETE RESTRICT
      )
    ''');
  }

  /// Schema budget v2 (LAMA) - untuk migration path.
  Future<void> _createBudgetsTableV2(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS budgets (
        id TEXT PRIMARY KEY,
        category_id TEXT NOT NULL,
        limit_amount REAL NOT NULL CHECK(limit_amount > 0),
        month INTEGER NOT NULL CHECK(month BETWEEN 1 AND 12),
        year INTEGER NOT NULL,
        created_at TEXT NOT NULL,
        FOREIGN KEY (category_id) REFERENCES categories(id)
          ON DELETE CASCADE,
        UNIQUE(category_id, month, year)
      )
    ''');
  }

  /// Schema budget v3 (BARU) - dengan date range.
  Future<void> _createBudgetsTableV3(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS budgets (
        id TEXT PRIMARY KEY,
        category_id TEXT NOT NULL,
        limit_amount REAL NOT NULL CHECK(limit_amount > 0),
        start_date TEXT NOT NULL,
        end_date TEXT NOT NULL,
        is_archived INTEGER NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL,
        FOREIGN KEY (category_id) REFERENCES categories(id)
          ON DELETE CASCADE
      )
    ''');
  }

  Future<void> _createIndexes(Database db) async {
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_transactions_date '
      'ON transactions(date)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_transactions_type '
      'ON transactions(type)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_transactions_category '
      'ON transactions(category_id)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_budgets_dates '
      'ON budgets(start_date, end_date)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_budgets_archived '
      'ON budgets(is_archived)',
    );
  }

  // ============================================================
  // MIGRATION LOGIC
  // ============================================================

  /// Migrasi v2 → v3: Convert month/year → start_date/end_date.
  ///
  /// Strategy:
  /// 1. Backup data lama ke variable
  /// 2. Drop table lama
  /// 3. Create table baru dengan schema v3
  /// 4. Insert data lama dengan konversi field
  Future<void> _migrateBudgetsToV3(Database db) async {
    try {
      // ═══ 1. Cek apakah tabel budgets ada ═══
      final tables = await db.rawQuery(
        "SELECT name FROM sqlite_master "
        "WHERE type='table' AND name='budgets'",
      );

      if (tables.isEmpty) {
        // Tabel belum ada → create baru dengan schema v3
        await _createBudgetsTableV3(db);
        return;
      }

      // ═══ 2. Cek apakah tabel sudah pakai schema v3 ═══
      final columns = await db.rawQuery('PRAGMA table_info(budgets)');
      final columnNames = columns.map((c) => c['name'] as String).toSet();

      // Jika sudah punya start_date → sudah v3, skip
      if (columnNames.contains('start_date')) {
        return;
      }

      // ═══ 3. Backup data lama (schema v2) ═══
      List<Map<String, Object?>> oldData = [];
      if (columnNames.contains('month') && columnNames.contains('year')) {
        oldData = await db.query('budgets');
      }

      // ═══ 4. Drop table lama ═══
      await db.execute('DROP TABLE IF EXISTS budgets');

      // ═══ 5. Create table baru ═══
      await _createBudgetsTableV3(db);

      // ═══ 6. Migrasi data lama ═══
      for (final row in oldData) {
        final month = row['month'] as int?;
        final year = row['year'] as int?;

        if (month == null || year == null) continue;

        // Konversi month/year → date range
        final startDate = DateTime(year, month, 1);
        final endDate = DateTime(year, month + 1, 0, 23, 59, 59);

        await db.insert('budgets', {
          'id': row['id'],
          'category_id': row['category_id'],
          'limit_amount': row['limit_amount'],
          'start_date': startDate.toIso8601String(),
          'end_date': endDate.toIso8601String(),
          'is_archived': 0,
          'created_at': row['created_at'] ?? DateTime.now().toIso8601String(),
        });
      }

      // ═══ 7. Buat index baru ═══
      await db.execute(
        'CREATE INDEX IF NOT EXISTS idx_budgets_dates '
        'ON budgets(start_date, end_date)',
      );
      await db.execute(
        'CREATE INDEX IF NOT EXISTS idx_budgets_archived '
        'ON budgets(is_archived)',
      );
    } catch (e, stackTrace) {
      // Migrasi gagal: catat penyebabnya, lalu siapkan tabel baru agar app
      // tetap bisa dibuka.
      //
      // Data lama TIDAK langsung di-drop: tabel di-rename supaya masih bisa
      // diselamatkan manual (mis. lewat DB browser) sebelum dihapus.
      AppLogger.error(
        'Migrasi budgets ke v3 gagal, tabel lama disimpan sebagai '
        'budgets_migrasi_gagal',
        error: e,
        stackTrace: stackTrace,
        name: 'Migration',
      );

      // Index lama harus dilepas dulu, kalau tidak `CREATE INDEX IF NOT EXISTS`
      // akan dilewati dan tabel baru berjalan tanpa index.
      await db.execute('DROP INDEX IF EXISTS idx_budgets_dates');
      await db.execute('DROP INDEX IF EXISTS idx_budgets_archived');

      try {
        await db.execute('ALTER TABLE budgets RENAME TO budgets_migrasi_gagal');
      } catch (_) {
        // Rename gagal (mis. tabel cadangan sudah ada dari percobaan sebelumnya).
        await db.execute('DROP TABLE IF EXISTS budgets');
      }

      await _createBudgetsTableV3(db);
      await db.execute(
        'CREATE INDEX IF NOT EXISTS idx_budgets_dates '
        'ON budgets(start_date, end_date)',
      );
      await db.execute(
        'CREATE INDEX IF NOT EXISTS idx_budgets_archived '
        'ON budgets(is_archived)',
      );
    }
  }

  // ============================================================
  // UTILITIES
  // ============================================================

  Future<void> close() async {
    final db = await database;
    await db.close();
    _database = null;
  }

  /// Hapus database (untuk debugging).
  ///
  /// ⚠️ Semua data akan hilang!
  Future<void> deleteDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'fintrack.db');
    await databaseFactory.deleteDatabase(path);
    _database = null;
  }
}
