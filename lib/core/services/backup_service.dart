import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:fintrack/core/utils/app_logger.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:sqflite/sqflite.dart';

import 'backup/backup_result.dart';
import 'backup/backup_validator.dart';

export 'backup/backup_result.dart';

/// Service untuk backup dan restore database SQLite.
///
/// Backup: Menyalin file .db ke lokasi yang bisa diakses user
/// Restore: Mengganti file .db dengan file backup yang dipilih
///
/// ⚠️ PENTING: Setelah restore, app sebaiknya di-restart agar semua
/// halaman memuat ulang data dari database baru.
///
/// Aturan validasi file backup ada di `backup/backup_validator.dart` supaya
/// file ini fokus ke alur backup/restore + share sheet.
class BackupService {
  static const String _dbName = 'fintrack.db';
  static const String _backupPrefix = 'FinTrack_Backup_';

  /// Menutup koneksi database yang sedang dipakai aplikasi.
  ///
  /// Diisi dari DI (`AppDatabase.close`) supaya service ini tetap tidak
  /// bergantung langsung ke layer data.
  final Future<void> Function()? _closeDatabase;

  /// Pemeriksa file backup (ekstensi, header, integrity, versi skema, tabel).
  final BackupValidator _validator;

  BackupService({
    Future<void> Function()? closeDatabase,
    int? expectedSchemaVersion,
  })  : _closeDatabase = closeDatabase,
        _validator = BackupValidator(
          expectedSchemaVersion: expectedSchemaVersion,
        );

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
      if (!await BackupValidator.isHealthyFile(backupFile)) {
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
      final validation = await _validator.validate(selectedFile);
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
