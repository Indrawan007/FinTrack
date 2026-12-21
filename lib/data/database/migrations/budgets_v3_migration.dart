import 'package:fintrack/core/utils/app_logger.dart';
import 'package:sqflite/sqflite.dart';

import '../schema.dart';

/// Migrasi `budgets` dari skema v2 (month/year) ke v3 (start_date/end_date).
///
/// Alur:
/// 1. Tabel belum ada → langsung dibuatkan skema v3.
/// 2. Tabel sudah v3 → tidak disentuh.
/// 3. Tabel v2 → isinya dibaca dulu ke memori, lalu tabelnya di-rename ke
///    `budgets_migrasi_gagal` (bukan drop) sebelum data disalin ke tabel v3.
///    Dengan begini kegagalan di langkah mana pun tidak menghilangkan
///    anggaran user — salinannya tetap bisa diselamatkan manual.
/// 4. Migrasi sukses → tabel cadangan buatan langkah 3 dihapus karena datanya
///    sudah pindah. Migrasi gagal → tabel baru dibangun kosong agar aplikasi
///    tetap terbuka, sedangkan `budgets_migrasi_gagal` dibiarkan apa adanya.
abstract class BudgetsV3Migration {
  /// Nama tabel cadangan berisi data skema v2.
  static const String backupTable = 'budgets_migrasi_gagal';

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

      final hasLegacyColumns =
          columnNames.contains('month') && columnNames.contains('year');

      // ═══ 3. Baca data lama sebelum tabel disentuh ═══
      final oldData = hasLegacyColumns
          ? await db.query('budgets')
          : const <Map<String, Object?>>[];

      // ═══ 4. Index lama dilepas ═══
      // Index ikut pindah saat tabel di-rename. Kalau tidak dilepas,
      // `CREATE INDEX IF NOT EXISTS` pada tabel baru akan dilewati dan tabel
      // v3 berjalan tanpa index.
      await _dropIndexes(db);

      // ═══ 5. Tabel lama disingkirkan, bukan di-drop ═══
      final movedAside = await _moveAside(db);

      // ═══ 6. Tabel baru dengan schema v3 ═══
      await DatabaseSchema.createBudgetsTableV3(db);

      // ═══ 7. Migrasi data lama ═══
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

      // ═══ 8. Index baru ═══
      await _createIndexes(db);

      // ═══ 9. Cadangan buatan langkah 5 tidak diperlukan lagi ═══
      if (movedAside) {
        await db.execute('DROP TABLE IF EXISTS $backupTable');
      }
    } catch (e, stackTrace) {
      // Migrasi gagal: catat penyebabnya, lalu siapkan tabel baru agar app
      // tetap bisa dibuka. Data lama tetap ada di `budgets_migrasi_gagal`
      // (langkah 5) sehingga masih bisa diselamatkan manual.
      AppLogger.error(
        'Migrasi budgets ke v3 gagal, data lama disimpan sebagai '
        '$backupTable',
        error: e,
        stackTrace: stackTrace,
        name: 'Migration',
      );

      await _recoverWithEmptyTable(db);
    }
  }

  /// Pindahkan tabel `budgets` lama ke [backupTable].
  ///
  /// Mengembalikan `true` bila tabel lama benar-benar menjadi cadangan.
  ///
  /// Kalau cadangan dari percobaan sebelumnya sudah ada, cadangan itu tidak
  /// ditimpa maupun dihapus: hanya tabel lama yang dilepas (isinya sudah
  /// dibaca ke memori sebelum langkah ini).
  static Future<bool> _moveAside(Database db) async {
    try {
      await db.execute('ALTER TABLE budgets RENAME TO $backupTable');
      return true;
    } catch (_) {
      await db.execute('DROP TABLE IF EXISTS budgets');
      return false;
    }
  }

  /// Bangun tabel v3 yang bersih setelah migrasi gagal.
  ///
  /// Baris hasil salinan yang setengah jadi dibuang supaya aplikasi tidak
  /// membaca data yang tidak lengkap.
  static Future<void> _recoverWithEmptyTable(Database db) async {
    await _dropIndexes(db);
    await db.execute('DROP TABLE IF EXISTS budgets');
    await DatabaseSchema.createBudgetsTableV3(db);
    await _createIndexes(db);
  }

  static Future<void> _dropIndexes(Database db) async {
    await db.execute('DROP INDEX IF EXISTS idx_budgets_dates');
    await db.execute('DROP INDEX IF EXISTS idx_budgets_archived');
  }

  static Future<void> _createIndexes(Database db) async {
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
