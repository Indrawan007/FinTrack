import 'package:flutter/material.dart';

/// Konstanta warna yang digunakan di seluruh aplikasi.
///
/// Menggunakan palet warna yang konsisten untuk memastikan
/// UI yang kohesif dan mudah dibaca.
abstract class AppColors {
  // === Brand Colors ===
  static const Color primary = Color(0xFF2563EB);
  static const Color primaryLight = Color(0xFF3B82F6);
  static const Color primaryDark = Color(0xFF1D4ED8);

  // === Semantic Colors ===
  static const Color income = Color(0xFF10B981); // Hijau untuk pemasukan
  static const Color expense = Color(0xFFEF4444); // Merah untuk pengeluaran
  static const Color warning = Color(0xFFF59E0B);

  // === Neutral Colors ===
  static const Color background = Color(0xFFF8FAFC);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color textPrimary = Color(0xFF1E293B);
  static const Color textSecondary = Color(0xFF64748B);
  static const Color border = Color(0xFFE2E8F0);
  static const Color divider = Color(0xFFF1F5F9);

  // === Chart Colors ===
  static const List<Color> chartPalette = [
    Color(0xFF2563EB),
    Color(0xFF10B981),
    Color(0xFFF59E0B),
    Color(0xFFEF4444),
    Color(0xFF8B5CF6),
    Color(0xFFEC4899),
    Color(0xFF06B6D4),
    Color(0xFFF97316),
  ];
}
