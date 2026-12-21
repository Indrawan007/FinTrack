import 'package:fintrack/core/utils/app_logger.dart';
import 'package:sqflite/sqflite.dart';

import '../schema.dart';

/// Migrasi `budgets` dari skema v2 (month/year) ke v3 (start_date/end_date).
///
/// Strategy:
/// 1. Backup data lama ke variable
/// 2. Drop table lama
/// 3. Create table baru dengan schema v3
/// 4. Insert data lama dengan konversi field
abstract class BudgetsV3Migration {
  /// Jalankan migrasi; aman dipanggil kalau tabel sudah v3.
  static Future<void> run(Database db) async {
    try {
      // ═══ 1. Cek apakah tabel budgets ada ═══
      final tables = await db.rawQuery(
        "SELECT name FROM sqlite_master "
        "WHERE type='table' AND name='budgets'",
      );

      if (tables.isEmpty) {
        // Tabel belum ada → create baru dengan schema v3
        await DatabaseSchema.createBudgetsTableV3(db);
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
      await DatabaseSchema.createBudgetsTableV3(db);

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

      await DatabaseSchema.createBudgetsTableV3(db);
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
}
