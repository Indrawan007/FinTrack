import 'dart:io';

import 'package:fintrack/core/utils/app_logger.dart';
import 'package:sqflite/sqflite.dart';

import 'backup_result.dart';

/// Memeriksa file backup sebelum dipakai untuk menimpa database aplikasi.
///
/// Dipisah dari `BackupService` supaya aturan validasi bisa dibaca (dan
/// nantinya diuji) tanpa menyentuh file picker atau share sheet.
class BackupValidator {
  /// Versi skema aplikasi saat ini. Backup dengan skema lebih baru ditolak.
  final int? expectedSchemaVersion;

  const BackupValidator({this.expectedSchemaVersion});

  /// Tabel yang wajib ada di file backup FinTrack.
  static const Set<String> requiredTables = {
    'categories',
    'transactions',
    'budgets',
  };

  /// Validasi file backup sebelum menimpa database.
  ///
  /// Pengecekan berlapis:
  /// 1. ekstensi & ukuran file
  /// 2. magic header SQLite
  /// 3. `PRAGMA integrity_check` (file tidak korup)
  /// 4. `user_version` tidak lebih baru dari skema aplikasi
  /// 5. tabel wajib (`categories`, `transactions`, `budgets`) tersedia
  Future<BackupResult> validate(File file) async {
    // Cek ekstensi file
    if (!file.path.toLowerCase().endsWith('.db')) {
      return const BackupResult(
        success: false,
        message: 'File harus berformat .db',
      );
    }

    // Cek ukuran file (minimal 100 bytes untuk SQLite yang valid)
    final stat = await file.stat();
    if (stat.size < 100) {
      return const BackupResult(
        success: false,
        message: 'File backup tidak valid (terlalu kecil)',
      );
    }

    // Cek SQLite magic header ("SQLite format 3\x00")
    final bytes = await file.openRead(0, 16).first;
    final header = String.fromCharCodes(bytes);
    if (!header.startsWith('SQLite format 3')) {
      return const BackupResult(
        success: false,
        message: 'File bukan merupakan database SQLite yang valid',
      );
    }

    Database? inspection;
    try {
      inspection = await openDatabase(
        file.path,
        readOnly: true,
        singleInstance: false,
      );

      // 3. Integrity check
      if (!await _isHealthy(inspection)) {
        return const BackupResult(
          success: false,
          message: 'File backup rusak (integrity check gagal)',
        );
      }

      // 4. Versi skema
      final version = await inspection.getVersion();
      final expected = expectedSchemaVersion;

      if (version < 1) {
        return const BackupResult(
          success: false,
          message: 'File backup tidak memiliki versi skema yang valid',
        );
      }

      if (expected != null && version > expected) {
        return BackupResult(
          success: false,
          message: 'Backup dibuat oleh aplikasi versi lebih baru '
              '(skema v$version). Perbarui aplikasi sebelum restore.',
        );
      }

      // 5. Tabel wajib
      final tables = await inspection.rawQuery(
        "SELECT name FROM sqlite_master WHERE type = 'table'",
      );
      final tableNames = tables
          .map((row) => row['name'])
          .whereType<String>()
          .toSet();
      final missing = requiredTables.difference(tableNames);

      if (missing.isNotEmpty) {
        return BackupResult(
          success: false,
          message:
              'Struktur backup tidak lengkap: '
              '${missing.join(', ')} tidak ditemukan',
        );
      }

      return const BackupResult(success: true, message: 'File valid');
    } catch (e, stackTrace) {
      AppLogger.error(
        'File backup tidak dapat dibaca',
        error: e,
        stackTrace: stackTrace,
        name: 'BackupService',
      );
      return BackupResult(
        success: false,
        message: 'File backup tidak dapat dibaca: ${e.toString()}',
      );
    } finally {
      await inspection?.close();
    }
  }

  /// Cek `PRAGMA integrity_check` pada file database yang sudah dibuka.
  static Future<bool> _isHealthy(Database db) async {
    final result = await db.rawQuery('PRAGMA integrity_check');
    final message = result.isEmpty
        ? ''
        : '${result.first.values.first}'.toLowerCase();
    return message == 'ok';
  }

  /// Buka file database dan pastikan hasilnya lolos `PRAGMA integrity_check`.
  static Future<bool> isHealthyFile(File file) async {
    Database? db;
    try {
      db = await openDatabase(
        file.path,
        readOnly: true,
        singleInstance: false,
      );
      return await _isHealthy(db);
    } catch (_) {
      return false;
    } finally {
      await db?.close();
    }
  }
}
