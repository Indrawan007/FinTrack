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
    // Nama tabel cadangan data v2 (diisi di langkah 5). Dibutuhkan di `catch`
    // untuk membedakan "tabel budgets masih data lama" dari "salinan setengah
    // jadi".
    String? backup;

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
      backup = await _moveAside(db);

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
      if (backup != null) {
        await db.execute('DROP TABLE IF EXISTS $backup');
      }
    } catch (e, stackTrace) {
      // Migrasi gagal: catat penyebabnya, lalu siapkan tabel baru agar app
      // tetap bisa dibuka. Data lama sudah disingkirkan di langkah 5 —
      // `budgets_migrasi_gagal` atau nama bercap waktu — sehingga masih bisa
      // diselamatkan manual.
      AppLogger.error(
        'Migrasi budgets ke v3 gagal, data lama disimpan sebagai '
        '$backupTable',
        error: e,
        stackTrace: stackTrace,
        name: 'Migration',
      );

      await _recoverWithEmptyTable(db, legacyBackup: backup);
    }
  }

  /// Pindahkan tabel `budgets` lama ke tabel cadangan.
  ///
  /// Mengembalikan **nama** tabel cadangan yang dipakai, atau `null` bila tabel
  /// lama tidak bisa dipindahkan sama sekali.
  ///
  /// Cadangan dari percobaan sebelumnya tidak pernah ditimpa maupun dihapus:
  /// kalau [backupTable] sudah terpakai, tabel lama dipindahkan ke nama
  /// bercap waktu (`budgets_migrasi_gagal_<epoch>`). Dulu fungsi ini menjawab
  /// `false` setelah **membuang** tabel lama, sehingga data v2 user hilang
  /// persis pada kasus "cadangan lama sudah ada" — bertentangan dengan janji
  /// docstring migrasi ini.
  static Future<String?> _moveAside(Database db) async {
    try {
      await db.execute('ALTER TABLE budgets RENAME TO $backupTable');
      return backupTable;
    } catch (_) {
      // Cadangan lama ada (atau nama lain tidak bisa dipakai): tetap
      // singkirkan tabel lama dengan nama unik, jangan di-drop.
      final suffix = DateTime.now().millisecondsSinceEpoch;
      final fallback = '${backupTable}_$suffix';
      try {
        await db.execute('ALTER TABLE budgets RENAME TO $fallback');
        return fallback;
      } catch (_) {
        return null;
      }
    }
  }

  /// Bangun tabel v3 yang bersih setelah migrasi gagal.
  ///
  /// Baris hasil salinan yang setengah jadi dibuang supaya aplikasi tidak
  /// membaca data yang tidak lengkap. Tabel berisi data **lama** hanya dibuang
  /// sebagai jalan terakhir — didahulukan menyimpannya sebagai cadangan.
  ///
  /// [legacyBackup] adalah nama tabel cadangan hasil langkah 5: kalau sudah
  /// ada, tabel `budgets` yang tersisa pasti salinan setengah jadi.
  static Future<void> _recoverWithEmptyTable(
    Database db, {
    required String? legacyBackup,
  }) async {
    await _dropIndexes(db);

    if (legacyBackup != null) {
      await db.execute('DROP TABLE IF EXISTS budgets');
    } else {
      final rescued = await _moveAside(db);
      if (rescued == null) {
        AppLogger.error(
          'Tabel budgets lama tidak bisa dipindahkan ke tabel cadangan; '
          'terpaksa dibuang agar aplikasi tetap bisa dibuka',
          name: 'Migration',
        );
        await db.execute('DROP TABLE IF EXISTS budgets');
      }
    }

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
