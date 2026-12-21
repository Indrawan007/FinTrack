import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:fintrack/core/utils/app_logger.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:sqflite/sqflite.dart';

/// Hasil operasi backup/restore.
class BackupResult {
  final bool success;
  final String message;

  const BackupResult({
    required this.success,
    required this.message,
  });
}

/// Service untuk backup dan restore database SQLite.
///
/// Backup: Menyalin file .db ke lokasi yang bisa diakses user
/// Restore: Mengganti file .db dengan file backup yang dipilih
///
/// ⚠️ PENTING: Setelah restore, app sebaiknya di-restart agar semua
/// halaman memuat ulang data dari database baru.
class BackupService {
  static const String _dbName = 'fintrack.db';
  static const String _backupPrefix = 'FinTrack_Backup_';

  /// Menutup koneksi database yang sedang dipakai aplikasi.
  ///
  /// Diisi dari DI (`AppDatabase.close`) supaya service ini tetap tidak
  /// bergantung langsung ke layer data.
  final Future<void> Function()? _closeDatabase;

  /// Versi skema aplikasi saat ini. Backup dengan skema lebih baru ditolak.
  final int? _expectedSchemaVersion;

  BackupService({
    Future<void> Function()? closeDatabase,
    int? expectedSchemaVersion,
  })  : _closeDatabase = closeDatabase,
        _expectedSchemaVersion = expectedSchemaVersion;

  /// Nama file backup unik sampai level menit, mis.
  /// `FinTrack_Backup_2026-12-21_1435.db`.
  ///
  /// Sebelumnya hanya memakai tanggal sehingga dua backup pada hari yang
  /// sama saling menimpa di folder temporary.
  String _backupFileName(DateTime now) {
    String two(int value) => value.toString().padLeft(2, '0');

    return '$_backupPrefix${now.year}-${two(now.month)}-${two(now.day)}'
        '_${two(now.hour)}${two(now.minute)}.db';
  }

  /// Melakukan backup database ke folder Downloads/Share.
  ///
  /// Menyalin file database SQLite dan membagikannya via share sheet.
  /// Nama file: `FinTrack_Backup_2026-12-21_1435.db`
  Future<BackupResult> createBackup() async {
    try {
      // Lokasi database asli
      final dbPath = await getDatabasesPath();
      final sourceFile = File(p.join(dbPath, _dbName));

      if (!await sourceFile.exists()) {
        return const BackupResult(
          success: false,
          message: 'Database tidak ditemukan',
        );
      }

      // Buat nama file backup dengan timestamp (tanggal + jam:menit)
      final timestamp = DateTime.now();
      final backupName = _backupFileName(timestamp);

      // Salin ke folder temporary
      final tempDir = await getTemporaryDirectory();
      final backupFile = File(p.join(tempDir.path, backupName));
      await sourceFile.copy(backupFile.path);

      // Pastikan hasil copy benar-benar database yang sehat sebelum
      // dibagikan ke user.
      if (!await _isHealthyDatabase(backupFile)) {
        return const BackupResult(
          success: false,
          message: 'Backup gagal: file hasil copy tidak lolos integrity check',
        );
      }

      // Share file backup
      await Share.shareXFiles(
        [XFile(backupFile.path)],
        subject: 'FinTrack Database Backup - $backupName',
        text: 'Simpan file backup ini di tempat yang aman.\n'
            'Gunakan fitur "Restore" untuk memulihkan data.',
      );

      return BackupResult(
        success: true,
        message: 'Backup berhasil dibuat: $backupName',
      );
    } catch (e, stackTrace) {
      AppLogger.error(
        'Backup database gagal',
        error: e,
        stackTrace: stackTrace,
        name: 'BackupService',
      );
      return BackupResult(
        success: false,
        message: 'Backup gagal: ${e.toString()}',
      );
    }
  }

  /// Melakukan restore database dari file backup.
  ///
  /// User memilih file .db dari file picker.
  /// Database yang ada akan diganti dengan file backup.
  ///
  /// ⚠️ Data yang ada saat ini akan TERHAPUS.
  Future<BackupResult> restoreBackup() async {
    try {
      // Buka file picker untuk pilih file .db
      final result = await FilePicker.platform.pickFiles(
        type: FileType.any,
        allowMultiple: false,
        dialogTitle: 'Pilih File Backup FinTrack (.db)',
      );

      if (result == null || result.files.isEmpty) {
        return const BackupResult(
          success: false,
          message: 'Tidak ada file yang dipilih',
        );
      }

      final selectedFile = File(result.files.first.path!);

      // Validasi file
      final validation = await _validateBackupFile(selectedFile);
      if (!validation.success) return validation;

      // Tutup database yang aktif sebelum file diganti. Kalau handle masih
      // terbuka, copy bisa gagal atau data ditulis ke file yang sedang
      // ditimpa (race dengan reload cubit yang masih berjalan).
      await _closeActiveDatabase();

      // Ganti database dengan file backup
      final dbPath = await getDatabasesPath();
      final targetFile = File(p.join(dbPath, _dbName));
      await selectedFile.copy(targetFile.path);

      return const BackupResult(
        success: true,
        message:
            'Restore berhasil! Silakan restart aplikasi untuk memuat data.',
      );
    } catch (e, stackTrace) {
      AppLogger.error(
        'Restore database gagal',
        error: e,
        stackTrace: stackTrace,
        name: 'BackupService',
      );
      return BackupResult(
        success: false,
        message: 'Restore gagal: ${e.toString()}',
      );
    }
  }

  /// Tutup koneksi database aktif.
  ///
  /// Prioritas memakai callback dari DI; fallback-nya membuka lalu menutup
  /// handle agar file tidak terkunci saat ditimpa.
  Future<void> _closeActiveDatabase() async {
    final closer = _closeDatabase;
    if (closer != null) {
      await closer();
      return;
    }

    final dbPath = await getDatabasesPath();
    final db = await openDatabase(p.join(dbPath, _dbName));
    await db.close();
  }

  /// Cek `PRAGMA integrity_check` pada sebuah file database.
  Future<bool> _isHealthyDatabase(File file) async {
    Database? db;
    try {
      db = await openDatabase(
        file.path,
        readOnly: true,
        singleInstance: false,
      );
      final result = await db.rawQuery('PRAGMA integrity_check');
      final message = result.isEmpty
          ? ''
          : '${result.first.values.first}'.toLowerCase();
      return message == 'ok';
    } catch (_) {
      return false;
    } finally {
      await db?.close();
    }
  }

  /// Tabel yang wajib ada di file backup FinTrack.
  static const Set<String> _requiredTables = {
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
  Future<BackupResult> _validateBackupFile(File file) async {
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
      final integrity = await inspection.rawQuery('PRAGMA integrity_check');
      final integrityResult = integrity.isEmpty
          ? ''
          : '${integrity.first.values.first}'.toLowerCase();
      if (integrityResult != 'ok') {
        return const BackupResult(
          success: false,
          message: 'File backup rusak (integrity check gagal)',
        );
      }

      // 4. Versi skema
      final version = await inspection.getVersion();
      final expected = _expectedSchemaVersion;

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
      final missing = _requiredTables.difference(tableNames);

      if (missing.isNotEmpty) {
        return BackupResult(
          success: false,
          message: 'Struktur backup tidak lengkap: '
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

  /// Mendapatkan informasi backup terakhir.
  Future<String?> getLastBackupInfo() async {
    final tempDir = await getTemporaryDirectory();
    final files = tempDir
        .listSync()
        .whereType<File>()
        .where((f) => p.basename(f.path).startsWith(_backupPrefix))
        .toList();

    if (files.isEmpty) return null;

    // Sort by modified date, ambil yang terbaru
    files
        .sort((a, b) => b.statSync().modified.compareTo(a.statSync().modified));
    return p.basename(files.first.path);
  }
}
