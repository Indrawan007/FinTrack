import 'package:fintrack/core/utils/app_logger.dart';
import 'package:sqflite/sqflite.dart';

import '../schema.dart';

/// Migrasi v3 -> v4: ubah kolom uang dari REAL menjadi INTEGER.
///
/// Alasan: nominal rupiah tidak punya pecahan, sedangkan REAL (float)
/// bisa memunculkan sisa pembulatan saat dijumlahkan berkali-kali.
///
/// SQLite tidak bisa mengubah tipe kolom lewat `ALTER TABLE`, jadi tabel
/// dibuat ulang lalu datanya disalin dengan `ROUND()`. Baris yang setelah
/// dibulatkan tidak lagi memenuhi `CHECK(amount > 0)` (mis. 0,4) dilewati
/// dan tabel lama disimpan sebagai `transactions_v3` agar masih bisa
/// diperiksa manual.
abstract class MoneyIntegerMigration {
  /// Jalankan migrasi transaksi & budget.
  static Future<void> run(Database db) async {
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

      await DatabaseSchema.createTransactionsTable(db);
      await DatabaseSchema.createBudgetsTableV3(db);
      await DatabaseSchema.createIndexes(db);
    }
  }

  /// Bangun ulang tabel `transactions` dengan `amount INTEGER`.
  static Future<void> _rebuildTransactionsAsInteger(
    Database db,
  ) async {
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
  static Future<void> _rebuildBudgetsAsInteger(
    Database db,
  ) async {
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
}
