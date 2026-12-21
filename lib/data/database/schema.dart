import 'package:sqflite/sqflite.dart';

/// Definisi tabel & index yang dipakai aplikasi.
///
/// Semua DDL dikumpulkan di sini supaya `AppDatabase` hanya mengurus koneksi
/// dan urutan migrasi, dan supaya migrasi bisa memakai ulang DDL yang sama.
abstract class DatabaseSchema {
  static Future<void> createCategoriesTable(Database db) async {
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

  static Future<void> createTransactionsTable(Database db) async {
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
  static Future<void> createBudgetsTableV2(Database db) async {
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
  static Future<void> createBudgetsTableV3(Database db) async {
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

  static Future<void> createIndexes(Database db) async {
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

  /// Buat seluruh tabel + index schema terbaru (fresh install).
  static Future<void> createAll(Database db) async {
    await createCategoriesTable(db);
    await createTransactionsTable(db);
    await createBudgetsTableV3(db);
    await createIndexes(db);
  }
}
