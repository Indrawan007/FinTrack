/// Teks notifikasi lokal: nama channel, judul, dan isi pesan.
///
/// Dipisah dari `AppStrings` karena teks ini muncul di sistem (notification
/// shade) dan sebagian dibangun dari `NotificationService`, bukan widget.
abstract class NotificationStrings {
  // === Channel Android ===
  static const String channelBudget = 'Peringatan Anggaran';
  static const String channelBudgetDescription =
      'Peringatan anggaran mendekati atau melebihi batas';
  static const String channelReminder = 'Pengingat Harian';
  static const String channelReminderDescription =
      'Pengingat harian untuk mencatat transaksi';

  // === Anggaran ===
  static const String budgetOverTitle = '🔴 Anggaran Terlampaui!';
  static const String budgetNearTitle = '🟡 Anggaran Hampir Habis';

  /// `"Kategori "Makanan" melebihi batas anggaran (112,4% terpakai)."`
  static String budgetOverBody(String categoryName, String percent) =>
      'Kategori "$categoryName" melebihi batas anggaran '
      '($percent% terpakai).';

  /// `"Kategori "Makanan" sudah 85,0% dari batas anggaran."`
  static String budgetNearBody(String categoryName, String percent) =>
      'Kategori "$categoryName" sudah $percent% dari batas anggaran.';
}
