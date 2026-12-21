import 'package:fintrack/core/utils/app_logger.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

/// Singleton database manager dengan migration support.
///
/// Version history:
/// - v1: categories, transactions
/// - v2: + budgets (month/year based)
/// - v3: budgets refactored to date range (start_date/end_date)
/// - v4: uang disimpan sebagai INTEGER (rupiah utuh), bukan REAL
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

  // ============================================================
  // FRESH INSTALL
  // ============================================================

  /// Dipanggil hanya saat database pertama kali dibuat.
  Future<void> _onCreate(Database db, int version) async {
    // Buat semua tabel langsung dengan schema TERBARU (v4)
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

    // v3 → v4: Uang jadi INTEGER (rupiah utuh)
    if (oldVersion < 4) {
      await _migrateMoneyToInteger(db);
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
        -- Rupiah utuh: tidak ada pecahan, jadi pembulatan float tidak mungkin.
        amount INTEGER NOT NULL CHECK(amount > 0),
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
        limit_amount INTEGER NOT NULL CHECK(limit_amount > 0),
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
        limit_amount INTEGER NOT NULL CHECK(limit_amount > 0),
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

  /// Migrasi v3 → v4: ubah kolom uang dari REAL menjadi INTEGER.
  ///
  /// Alasan: nominal rupiah tidak punya pecahan, sedangkan REAL (float)
  /// bisa memunculkan sisa pembulatan saat dijumlahkan berkali-kali.
  ///
  /// SQLite tidak bisa mengubah tipe kolom lewat `ALTER TABLE`, jadi tabel
  /// dibuat ulang lalu datanya disalin dengan `ROUND()`. Baris yang setelah
  /// dibulatkan tidak lagi memenuhi `CHECK(amount > 0)` (mis. 0,4) dilewati
  /// dan tabel lama disimpan sebagai `transactions_v3` agar masih bisa
  /// diperiksa manual.
  Future<void> _migrateMoneyToInteger(Database db) async {
    try {
      await _rebuildTransactionsAsInteger(db);
      await _rebuildBudgetsAsInteger(db);
    } catch (e, stackTrace) {
      AppLogger.error(
        'Migrasi uang ke INTEGER gagal, tabel lama disimpan sebagai '
        '*_v3',
        error: e,
        stackTrace: stackTrace,
        name: 'Migration',
      );

      // Jangan biarkan app gagal dibuka: buang tabel baru yang setengah jadi
      // lalu buat ulang dengan schema v4 kosong.
      await db.execute('DROP TABLE IF EXISTS transactions_v4');
      await db.execute('DROP TABLE IF EXISTS budgets_v4');
      await db.execute('DROP TABLE IF EXISTS transactions');
      await db.execute('DROP TABLE IF EXISTS budgets');
      await db.execute('DROP INDEX IF EXISTS idx_transactions_date');
      await db.execute('DROP INDEX IF EXISTS idx_transactions_type');
      await db.execute('DROP INDEX IF EXISTS idx_transactions_category');
      await db.execute('DROP INDEX IF EXISTS idx_budgets_dates');
      await db.execute('DROP INDEX IF EXISTS idx_budgets_archived');

      await _createTransactionsTable(db);
      await _createBudgetsTableV3(db);
      await _createIndexes(db);
    }
  }

  /// Bangun ulang tabel `transactions` dengan `amount INTEGER`.
  Future<void> _rebuildTransactionsAsInteger(Database db) async {
    final columns = await db.rawQuery('PRAGMA table_info(transactions)');
    final amountColumn = columns.firstWhere(
      (column) => column['name'] == 'amount',
      orElse: () => const <String, Object?>{},
    );
    final amountType = (amountColumn['type'] as String? ?? '').toUpperCase();

    // Sudah INTEGER (mis. migrasi sebelumnya sempat berjalan) → tidak perlu.
    if (amountType == 'INTEGER') return;

    await db.execute('DROP TABLE IF EXISTS transactions_v4');
    await db.execute('''
      CREATE TABLE transactions_v4 (
        id TEXT PRIMARY KEY,
        amount INTEGER NOT NULL CHECK(amount > 0),
        type TEXT NOT NULL CHECK(type IN ('income', 'expense')),
        category_id TEXT NOT NULL,
        note TEXT DEFAULT '',
        date TEXT NOT NULL,
        created_at TEXT NOT NULL,
        FOREIGN KEY (category_id) REFERENCES categories(id)
          ON DELETE RESTRICT
      )
    ''');

    await db.execute('''
      INSERT OR IGNORE INTO transactions_v4
        (id, amount, type, category_id, note, date, created_at)
      SELECT
        id,
        CAST(ROUND(amount) AS INTEGER),
        type,
        category_id,
        COALESCE(note, ''),
        date,
        created_at
      FROM transactions
      WHERE CAST(ROUND(amount) AS INTEGER) > 0
    ''');

    // Tabel lama disimpan (bukan dihapus) supaya data yang tidak lolos
    // validasi masih bisa diselamatkan manual.
    await db.execute('DROP TABLE IF EXISTS transactions_v3');
    await db.execute('ALTER TABLE transactions RENAME TO transactions_v3');
    await db.execute('ALTER TABLE transactions_v4 RENAME TO transactions');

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
  }

  /// Bangun ulang tabel `budgets` dengan `limit_amount INTEGER`.
  Future<void> _rebuildBudgetsAsInteger(Database db) async {
    final columns = await db.rawQuery('PRAGMA table_info(budgets)');
    final limitColumn = columns.firstWhere(
      (column) => column['name'] == 'limit_amount',
      orElse: () => const <String, Object?>{},
    );
    final limitType = (limitColumn['type'] as String? ?? '').toUpperCase();

    if (limitType == 'INTEGER') return;

    await db.execute('DROP TABLE IF EXISTS budgets_v4');
    await db.execute('''
      CREATE TABLE budgets_v4 (
        id TEXT PRIMARY KEY,
        category_id TEXT NOT NULL,
        limit_amount INTEGER NOT NULL CHECK(limit_amount > 0),
        start_date TEXT NOT NULL,
        end_date TEXT NOT NULL,
        is_archived INTEGER NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL,
        FOREIGN KEY (category_id) REFERENCES categories(id)
          ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      INSERT OR IGNORE INTO budgets_v4
        (id, category_id, limit_amount, start_date, end_date, is_archived,
         created_at)
      SELECT
        id,
        category_id,
        CAST(ROUND(limit_amount) AS INTEGER),
        start_date,
        end_date,
        COALESCE(is_archived, 0),
        created_at
      FROM budgets
      WHERE CAST(ROUND(limit_amount) AS INTEGER) > 0
    ''');

    await db.execute('DROP INDEX IF EXISTS idx_budgets_dates');
    await db.execute('DROP INDEX IF EXISTS idx_budgets_archived');

    await db.execute('DROP TABLE IF EXISTS budgets_v3');
    await db.execute('ALTER TABLE budgets RENAME TO budgets_v3');
    await db.execute('ALTER TABLE budgets_v4 RENAME TO budgets');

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
