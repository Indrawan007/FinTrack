import 'package:sqflite/sqflite.dart';

/// Migrasi v5: samakan batas akhir periode anggaran.
///
/// Sampai v4 ada dua representasi untuk satu konsep:
/// - migrasi v2→v3 menulis `end_date` = `23:59:59` (akhir hari),
/// - sheet anggaran menulis `end_date` = `00:00` hari terakhir
///   (`DateTime(y, m + 1, 0)`), lalu disimpan apa adanya.
///
/// Dampak representasi kedua: sejak pukul 00:00:01 di hari terakhir, anggaran
/// dianggap kedaluwarsa — hilang dari halaman Anggaran, diarsipkan
/// `cleanupExpiredBudgets`, notifikasi berhenti, dan transaksi hari itu tidak
/// masuk `spentAmount`.
///
/// Migrasi ini memperbaiki data yang sudah ada:
/// 1. `end_date` yang jamnya 00:00 digeser ke 23:59:59.999 pada tanggal yang
///    sama;
/// 2. anggaran yang terlanjur terarsip padahal periodenya masih mencakup hari
///    ini dikembalikan ke daftar aktif (`is_archived = 0`).
///
/// Penulisan baru sudah dinormalisasi di `ManageBudget.saveBudget`, jadi
/// migrasi ini hanya jalan sekali (saat `user_version` naik ke 5).
abstract class BudgetEndDateMigration {
  static Future<void> run(Database db) async {
    final rows = await db.query(
      'budgets',
      columns: ['id', 'end_date', 'is_archived'],
    );

    if (rows.isEmpty) return;

    final now = DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day);

    final batch = db.batch();
    var changes = 0;

    for (final row in rows) {
      final id = row['id'] as String;
      final rawEnd = row['end_date'] as String?;
      final isArchived = (row['is_archived'] as int?) ?? 0;

      if (rawEnd == null) continue;
      final endDate = DateTime.tryParse(rawEnd);
      if (endDate == null) continue;

      final values = <String, Object?>{};

      final normalizedEnd = DateTime(
        endDate.year,
        endDate.month,
        endDate.day,
        23,
        59,
        59,
        999,
      );
      if (normalizedEnd != endDate) {
        values['end_date'] = normalizedEnd.toIso8601String();
      }

      // Diarsipkan terlalu awal: periode masih berjalan hari ini.
      final coversToday = !endDate.isBefore(todayStart);
      if (isArchived == 1 && coversToday) {
        values['is_archived'] = 0;
      }

      if (values.isNotEmpty) {
        batch.update('budgets', values, where: 'id = ?', whereArgs: [id]);
        changes++;
      }
    }

    if (changes == 0) return;
    await batch.commit(noResult: true);
  }
}
