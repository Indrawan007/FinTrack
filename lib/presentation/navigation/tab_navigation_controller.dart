import 'package:flutter/foundation.dart';

/// Tab pada bottom navigation Beranda, sesuai urutan tampil.
enum HomeTab { home, history, summary, analytics, budget }

/// Pengendali perpindahan tab dari luar widget tree.
///
/// `HomePage` menyimpan index tab aktif di `State`-nya, sehingga kode di luar
/// widget tree (mis. handler tap notifikasi anggaran) tidak bisa memindahkan
/// tab. Controller ini menjadi satu sumber kebenaran:
///
/// - `HomePage` menulis ke sini saat user mengetuk bottom navigation;
/// - `HomePage` mendengarkan perubahan dari luar (payload notifikasi) dan
///   memindahkan tab tanpa membangun ulang seluruh halaman.
///
/// Nilainya sengaja disimpan sebagai enum, bukan index mentah, supaya urutan
/// tab hanya didefinisikan di satu tempat.
class TabNavigationController extends ChangeNotifier {
  HomeTab _tab = HomeTab.home;

  /// Tab yang sedang diminta tampil.
  HomeTab get tab => _tab;

  /// Minta pindah ke [tab].
  ///
  /// Tidak ada notifikasi bila tab sama — mencegah `setState` berulang saat
  /// user mengetuk tab yang memang sudah aktif.
  void select(HomeTab tab) {
    if (tab == _tab) return;
    _tab = tab;
    notifyListeners();
  }
}
