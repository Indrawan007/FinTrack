import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:fintrack/core/constants/backup_strings.dart';
import 'package:fintrack/core/utils/app_logger.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:sqflite/sqflite.dart';

import 'backup/backup_result.dart';
import 'backup/backup_validator.dart';

export 'backup/backup_result.dart';

/// Sumber path folder database aktif (default: `getDatabasesPath()` sqflite).
typedef DatabasesPathResolver = Future<String> Function();

/// Folder sementara untuk menaruh file backup sebelum dibagikan.
typedef TemporaryDirectoryResolver = Future<Directory> Function();

/// Pemilih file backup. Mengembalikan `null` bila user membatalkan dialog.
typedef BackupFilePicker = Future<String?> Function();

/// Pembagi file (share sheet). Dipisah agar alur backup bisa diuji tanpa
/// memanggil platform channel.
typedef BackupFileSharer = Future<void> Function(
  String path, {
  String? subject,
  String? text,
});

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
///
/// Semua akses platform (folder database, folder sementara, file picker,
/// share sheet) bisa diganti lewat konstruktor — dipakai oleh test supaya
/// alur ini bisa diuji tanpa device.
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

  final DatabasesPathResolver _databasesPath;
  final TemporaryDirectoryResolver _temporaryDirectory;
  final BackupFilePicker _pickBackupFile;
  final BackupFileSharer _shareFile;

  BackupService({
    Future<void> Function()? closeDatabase,
    int? expectedSchemaVersion,
    DatabasesPathResolver? databasesPath,
    TemporaryDirectoryResolver? temporaryDirectory,
    BackupFilePicker? pickBackupFile,
    BackupFileSharer? shareFile,
  })  : _closeDatabase = closeDatabase,
        _databasesPath = databasesPath ?? getDatabasesPath,
        _temporaryDirectory = temporaryDirectory ?? getTemporaryDirectory,
        _pickBackupFile = pickBackupFile ?? _pickBackupFileWithDialog,
        _shareFile = shareFile ?? _shareWithSheet,
        _validator = BackupValidator(
          expectedSchemaVersion: expectedSchemaVersion,
        );

  /// Jumlah file backup yang disimpan di folder temporary.
  ///
  /// File lama hanya sampah: yang dibagikan ke user sudah tersalin di luar
  /// folder aplikasi. Menyimpan beberapa file terakhir berguna untuk
  /// skenario "tadi berhasil, sekarang file-nya tidak ketemu".
  static const int _maxTemporaryBackups = 5;

  /// Nama file backup unik sampai level detik, mis.
  /// `FinTrack_Backup_2026-12-21_143512.db`.
  ///
  /// Sebelumnya hanya tanggal, lalu menit — dua backup dalam satu menit
  /// masih bisa saling menimpa di folder temporary.
  String _backupFileName(DateTime now) {
    String two(int value) => value.toString().padLeft(2, '0');

    return '$_backupPrefix${now.year}-${two(now.month)}-${two(now.day)}'
        '_${two(now.hour)}${two(now.minute)}${two(now.second)}.db';
  }

  /// Hapus backup lama di folder temporary, sisakan
  /// [_maxTemporaryBackups] yang terbaru.
  Future<void> _pruneTemporaryBackups(Directory dir) async {
    final files = dir
        .listSync()
        .whereType<File>()
        .where((file) => p.basename(file.path).startsWith(_backupPrefix))
        .toList();

    if (files.length <= _maxTemporaryBackups) return;

    files.sort(
      (a, b) => b.statSync().modified.compareTo(a.statSync().modified),
    );
    for (final file in files.skip(_maxTemporaryBackups)) {
      try {
        await file.delete();
      } catch (e, stackTrace) {
        // Gagal menghapus file sementara tidak boleh menggagalkan backup.
        AppLogger.error(
          'Gagal menghapus backup lama',
          error: e,
          stackTrace: stackTrace,
          name: 'BackupService',
        );
      }
    }
  }

  /// Membuka dialog file picker sistem lalu mengembalikan path file terpilih.
  static Future<String?> _pickBackupFileWithDialog() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.any,
      allowMultiple: false,
      dialogTitle: BackupStrings.pickDialogTitle,
    );

    if (result == null || result.files.isEmpty) return null;
    return result.files.first.path;
  }

  /// Membagikan file lewat share sheet sistem.
  static Future<void> _shareWithSheet(
    String path, {
    String? subject,
    String? text,
  }) async {
    await Share.shareXFiles([XFile(path)], subject: subject, text: text);
  }

  /// Melakukan backup database ke folder Downloads/Share.
  ///
  /// Menyalin file database SQLite dan membagikannya via share sheet.
  /// Nama file: `FinTrack_Backup_2026-12-21_1435.db`
  Future<BackupResult> createBackup() async {
    try {
      // Lokasi database asli
      final dbPath = await _databasesPath();
      final sourceFile = File(p.join(dbPath, _dbName));

      if (!await sourceFile.exists()) {
        return const BackupResult(
          success: false,
          message: BackupStrings.databaseNotFound,
        );
      }

      // Tidak ada checkpoint WAL di sini karena database memakai rollback
      // journal (`PRAGMA journal_mode = DELETE`, lihat `AppDatabase`): semua
      // transaksi yang sudah commit berada di file `.db` utama, jadi salinan
      // file tidak kehilangan baris terakhir. Hasil salinan tetap divalidasi
      // dengan `PRAGMA integrity_check` sebelum dibagikan.
      //
      // Buat nama file backup dengan timestamp (tanggal + jam:menit)
      final timestamp = DateTime.now();
      final backupName = _backupFileName(timestamp);

      // Salin ke folder temporary
      final tempDir = await _temporaryDirectory();
      final backupFile = File(p.join(tempDir.path, backupName));
      await sourceFile.copy(backupFile.path);

      // Pastikan hasil copy benar-benar database yang sehat sebelum
      // dibagikan ke user.
      if (!await BackupValidator.isHealthyFile(backupFile)) {
        return const BackupResult(
          success: false,
          message: BackupStrings.copyUnhealthy,
        );
      }

      // Share file backup
      await _shareFile(
        backupFile.path,
        subject: BackupStrings.shareSubject(backupName),
        text: BackupStrings.shareText,
      );

      // Rapikan file backup lama agar folder temporary tidak menumpuk.
      await _pruneTemporaryBackups(tempDir);

      return BackupResult(
        success: true,
        message: BackupStrings.backupSuccess(backupName),
      );
    } catch (e, stackTrace) {
      AppLogger.error(
        'Backup database gagal',
        error: e,
        stackTrace: stackTrace,
        name: 'BackupService',
      );
      return const BackupResult(
        success: false,
        message: BackupStrings.backupFailed,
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
      final pickedPath = await _pickBackupFile();

      if (pickedPath == null) {
        return const BackupResult(
          success: false,
          message: BackupStrings.noFilePicked,
        );
      }

      final selectedFile = File(pickedPath);

      // Validasi file
      final validation = await _validator.validate(selectedFile);
      if (!validation.success) return validation;

      // Tutup database yang aktif sebelum file diganti. Kalau handle masih
      // terbuka, copy bisa gagal atau data ditulis ke file yang sedang
      // ditimpa (race dengan reload cubit yang masih berjalan).
      await _closeActiveDatabase();

      // Ganti database dengan file backup
      final dbPath = await _databasesPath();
      final targetFile = File(p.join(dbPath, _dbName));

      // SQLite menerapkan `-wal` lama ke file database baru bila file
      // pendampingnya tertinggal — hasilnya data campur/rusak. Hapus dulu
      // `-wal`/`-shm` milik database lama, lalu bersihkan sisa copy.
      await _deleteSidecars(targetFile);
      await selectedFile.copy(targetFile.path);
      await _deleteSidecars(targetFile);

      return const BackupResult(
        success: true,
        message: BackupStrings.restoreSuccess,
      );
    } catch (e, stackTrace) {
      AppLogger.error(
        'Restore database gagal',
        error: e,
        stackTrace: stackTrace,
        name: 'BackupService',
      );
      return const BackupResult(
        success: false,
        message: BackupStrings.restoreFailed,
      );
    }
  }

  /// Menghapus file pendamping WAL/SHM milik [dbFile] bila ada.
  ///
  /// File pendamping hanya bermakna bersama database aslinya. Setelah
  /// database ditimpa, sisa `-wal`/`-shm` justru bisa merusak data.
  Future<void> _deleteSidecars(File dbFile) async {
    // `-journal` adalah pendamping mode rollback (yang dipakai aplikasi ini);
    // `-wal`/`-shm` tetap dibersihkan sebagai jaring pengaman kalau suatu saat
    // mode jurnal berubah.
    for (final suffix in const ['-journal', '-wal', '-shm']) {
      final sidecar = File('${dbFile.path}$suffix');
      if (await sidecar.exists()) await sidecar.delete();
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

    final dbPath = await _databasesPath();
    final db = await openDatabase(p.join(dbPath, _dbName));
    await db.close();
  }
}
