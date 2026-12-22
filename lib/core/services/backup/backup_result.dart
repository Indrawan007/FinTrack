/// Hasil operasi backup/restore.
class BackupResult {
  final bool success;
  final String message;

  const BackupResult({
    required this.success,
    required this.message,
  });
}
