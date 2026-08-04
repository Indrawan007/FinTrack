import 'dart:io';

import 'package:file_picker/file_picker.dart';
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
/// ⚠️ PENTING: Setelah restore, app harus di-restart agar
/// database diinisialisasi ulang dengan data baru.
class BackupService {
  static const String _dbName = 'fintrack.db';
  static const String _backupPrefix = 'FinTrack_Backup_';

  /// Melakukan backup database ke folder Downloads/Share.
  ///
  /// Menyalin file database SQLite dan membagikannya via share sheet.
  /// Nama file: `FinTrack_Backup_2024-01-15.db`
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

      // Buat nama file backup dengan timestamp
      final timestamp = DateTime.now().toIso8601String().substring(0, 10);
      final backupName = '$_backupPrefix$timestamp.db';

      // Salin ke folder temporary
      final tempDir = await getTemporaryDirectory();
      final backupFile = File(p.join(tempDir.path, backupName));
      await sourceFile.copy(backupFile.path);

      // Share file backup
      await Share.shareXFiles(
        [XFile(backupFile.path)],
        subject: 'FinTrack Database Backup - $timestamp',
        text: 'Simpan file backup ini di tempat yang aman.\n'
            'Gunakan fitur "Restore" untuk memulihkan data.',
      );

      return BackupResult(
        success: true,
        message: 'Backup berhasil dibuat: $backupName',
      );
    } catch (e) {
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

      // Tutup database yang aktif
      final db = await openDatabase(
        p.join(await getDatabasesPath(), _dbName),
      );
      await db.close();

      // Ganti database dengan file backup
      final dbPath = await getDatabasesPath();
      final targetFile = File(p.join(dbPath, _dbName));
      await selectedFile.copy(targetFile.path);

      return const BackupResult(
        success: true,
        message:
            'Restore berhasil! Silakan restart aplikasi untuk memuat data.',
      );
    } catch (e) {
      return BackupResult(
        success: false,
        message: 'Restore gagal: ${e.toString()}',
      );
    }
  }

  /// Validasi apakah file backup valid.
  ///
  /// Mengecek magic bytes SQLite (header 16 bytes pertama).
  Future<BackupResult> _validateBackupFile(File file) async {
    // Cek ekstensi file
    if (!file.path.endsWith('.db')) {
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

    // Cek SQLite magic header
    final bytes = await file.openRead(0, 16).first;
    final sqliteHeader = 'SQLite format 3\x00';
    final headerMatch = String.fromCharCodes(bytes).startsWith(
      sqliteHeader.substring(0, 6),
    );

    if (!headerMatch) {
      return const BackupResult(
        success: false,
        message: 'File bukan merupakan database SQLite yang valid',
      );
    }

    return const BackupResult(success: true, message: 'File valid');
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
