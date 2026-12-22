/// Pesan hasil backup/restore yang ditampilkan ke user.
///
/// Dipakai oleh `BackupService` (alur file) dan `BackupValidator` (validasi
/// file sebelum database ditimpa) supaya kalimatnya konsisten dan mudah
/// diubah di satu tempat.
abstract class BackupStrings {
  // === Alur backup ===
  static const String databaseNotFound = 'Database tidak ditemukan';
  static const String copyUnhealthy =
      'Backup gagal: file hasil copy tidak lolos integrity check';

  /// Judul dialog pemilih file saat restore.
  static const String pickDialogTitle = 'Pilih File Backup FinTrack (.db)';

  static const String shareText =
      'Simpan file backup ini di tempat yang aman.\n'
      'Gunakan fitur "Restore" untuk memulihkan data.';

  /// `"FinTrack Database Backup - FinTrack_Backup_2026-12-21_1435.db"`
  static String shareSubject(String fileName) =>
      'FinTrack Database Backup - $fileName';

  /// `"Backup berhasil dibuat: <nama file>"`
  static String backupSuccess(String fileName) =>
      'Backup berhasil dibuat: $fileName';

  /// Pesan generik untuk UI. Detail teknis (exception) hanya dicatat
  /// lewat `AppLogger`, tidak ditampilkan ke user.
  static const String backupFailed = 'Backup gagal. Coba lagi.';

  // === Alur restore ===
  static const String noFilePicked = 'Tidak ada file yang dipilih';
  static const String restoreSuccess =
      'Restore berhasil! Silakan restart aplikasi untuk memuat data.';

  /// Pesan generik untuk UI; detail exception masuk `AppLogger`.
  static const String restoreFailed = 'Restore gagal. File mungkin rusak.';

  // === Validasi file ===
  static const String mustBeDbFile = 'File harus berformat .db';
  static const String fileTooSmall = 'File backup tidak valid (terlalu kecil)';
  static const String notSqlite =
      'File bukan merupakan database SQLite yang valid';
  static const String corruptFile = 'File backup rusak (integrity check gagal)';
  static const String noSchemaVersion =
      'File backup tidak memiliki versi skema yang valid';
  static const String validFile = 'File valid';

  /// `"Backup dibuat oleh aplikasi versi lebih baru (skema v5)..."`.
  static String newerSchema(int version) =>
      'Backup dibuat oleh aplikasi versi lebih baru '
      '(skema v$version). Perbarui aplikasi sebelum restore.';

  /// `"Struktur backup tidak lengkap: transactions tidak ditemukan"`.
  static String incompleteStructure(String tables) =>
      'Struktur backup tidak lengkap: $tables tidak ditemukan';

  static String unreadable(String error) =>
      'File backup tidak dapat dibaca: $error';
}
