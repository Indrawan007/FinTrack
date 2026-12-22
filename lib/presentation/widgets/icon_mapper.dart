import 'package:material_ui/material_ui.dart';

/// Mapper untuk mengkonversi nama ikon (String) ke [IconData].
///
/// Karena SQLite tidak bisa menyimpan IconData secara langsung,
/// kita menyimpan nama string dan mengkonversinya saat render.
abstract class IconMapper {
  static const Map<String, IconData> _icons = {
    // Income
    'work': Icons.work_rounded,
    'laptop': Icons.laptop_mac_rounded,
    'trending_up': Icons.trending_up_rounded,
    'card_giftcard': Icons.card_giftcard_rounded,
    'add_circle': Icons.add_circle_rounded,

    // Expense
    'restaurant': Icons.restaurant_rounded,
    'directions_car': Icons.directions_car_rounded,
    'shopping_bag': Icons.shopping_bag_rounded,
    'receipt_long': Icons.receipt_long_rounded,
    'movie': Icons.movie_rounded,
    'local_hospital': Icons.local_hospital_rounded,
    'school': Icons.school_rounded,
    'more_horiz': Icons.more_horiz_rounded,

    // Default
    'category': Icons.category_rounded,
  };

  /// Mendapatkan [IconData] dari nama string.
  ///
  /// Jika nama tidak ditemukan, mengembalikan ikon default.
  static IconData getIcon(String name) {
    return _icons[name] ?? Icons.category_rounded;
  }

  /// Mendapatkan semua nama ikon yang tersedia.
  static List<String> get availableIcons => _icons.keys.toList();

  /// Mendapatkan semua entries untuk picker.
  static Map<String, IconData> get allIcons => _icons;
}
