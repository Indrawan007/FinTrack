import 'dart:math';

import 'package:fintrack/core/utils/currency_formatter.dart';

import '../../domain/entities/budget_entity.dart';

/// Data class untuk hasil summary budget.
class BudgetSummaryMessage {
  final String title;
  final String message;
  final String emoji;
  final bool isPositive;

  const BudgetSummaryMessage({
    required this.title,
    required this.message,
    required this.emoji,
    required this.isPositive,
  });
}

/// Generator pesan motivasi berdasarkan hasil budget.
///
/// Menghasilkan pesan berbeda untuk:
/// - 🎉 Sisa banyak (< 50% terpakai) → apresiasi tinggi
/// - 👍 Sisa sedikit (50-99%) → apresiasi standar
/// - 😔 Melebihi sedikit (100-120%) → motivasi ringan
/// - 💪 Melebihi banyak (>120%) → motivasi improvement
abstract class BudgetMessageGenerator {
  static final _random = Random();

  // ═══════════════════════════════════════════════════════════
  // POSITIVE MESSAGES (Sisa uang)
  // ═══════════════════════════════════════════════════════════

  static const _excellentMessages = [
    'Luar biasa! Kamu sangat disiplin mengatur keuangan. Uang sisa ini bisa jadi tabungan atau investasi loh! 🌟',
    'Mantap sekali! Kamu berhasil hemat lebih dari setengah anggaran. Keep it up! 💪',
    'Wow, kamu jagoan keuangan! Pola ini kalau dipertahankan bisa bikin financial freedom lebih cepat. 🚀',
    'Selamat! Kamu buktikan bahwa gaya hidup hemat itu keren. Sisa uang bisa dijadikan dana darurat! 💎',
    'Amazing! Kontrol keuangan kamu top level. Sisihkan yg tersisa untuk goals jangka panjangmu! ⭐',
  ];

  static const _goodMessages = [
    'Great job! Kamu berhasil tetap di jalur anggaran. Kebiasaan baik ini pertahankan ya! 👏',
    'Well done! Meski pas-pasan, kamu tetap disiplin. Bulan depan bisa lebih hemat lagi! 🎯',
    'Bagus! Kamu berhasil mengendalikan pengeluaran. Sisa uangnya bisa untuk hal produktif! ✨',
    'Selamat! Anggaran terkendali dengan baik. Konsisten ya untuk periode berikutnya! 🌱',
    'Nice! Kamu punya kontrol diri yang bagus. Terus tingkatkan financial habit-mu! 📈',
  ];

  // ═══════════════════════════════════════════════════════════
  // NEGATIVE MESSAGES (Melebihi anggaran)
  // ═══════════════════════════════════════════════════════════

  static const _slightlyOverMessages = [
    'Hampir aja! Kelebihan kecil kok, wajar. Yuk atur lagi lebih ketat di periode berikutnya! 💪',
    'Sedikit over, tapi masih dalam batas wajar. Analisis pengeluaran untuk optimasi bulan depan ya! 📊',
    'Nyaris tepat sasaran! Coba review lagi transaksi mana yang bisa dikurangi. Kamu pasti bisa! 🎯',
    'Overspending kecil bukan masalah besar. Yang penting terus belajar dan improve! 🌱',
    'Tidak apa-apa, ini bagian dari proses. Coba naikkan limit atau kurangi pengeluaran non-esensial! 💡',
  ];

  static const _significantlyOverMessages = [
    'Waduh, cukup jauh dari target ya. Coba review pengeluaran & identifikasi kebocoran. Kamu pasti bisa lebih baik! 💪',
    'Kelebihan lumayan besar. Yuk buat daftar prioritas pengeluaran untuk periode berikutnya. Semangat! 🎯',
    'Anggaran kali ini kurang optimal. Jangan menyerah! Setiap kesalahan adalah pelajaran berharga. 🌟',
    'Overspending signifikan. Coba metode envelope budgeting atau 50/30/20 rule untuk kontrol yang lebih baik! 📚',
    'Fokus ke solusi, bukan masalah! Analisis kategori mana yang paling banyak menguras, lalu buat strategi baru! 🚀',
  ];

  // ═══════════════════════════════════════════════════════════
  // PUBLIC API
  // ═══════════════════════════════════════════════════════════

  /// Generate pesan summary untuk budget yang sudah expired.
  static BudgetSummaryMessage generate(BudgetEntity budget) {
    final percentage = budget.usagePercentage * 100;
    final remaining = budget.remainingAmount;
    final overAmount = -remaining;

    // ═══ CASE: Sisa banyak (hemat > 50%) ═══
    if (percentage < 50) {
      return BudgetSummaryMessage(
        title: '🎉 Luar Biasa!',
        emoji: '🌟',
        isPositive: true,
        message: 'Kamu hanya menggunakan ${percentage.toStringAsFixed(1)}% '
            'dari anggaran "${budget.categoryName}". '
            'Sisa: ${CurrencyFormatter.format(remaining)}.\n\n'
            '${_randomFrom(_excellentMessages)}',
      );
    }

    // ═══ CASE: Sisa sedikit (50-99%) ═══
    if (percentage < 100) {
      return BudgetSummaryMessage(
        title: '👍 Bagus Sekali!',
        emoji: '✨',
        isPositive: true,
        message: 'Kamu menggunakan ${percentage.toStringAsFixed(1)}% '
            'dari anggaran "${budget.categoryName}". '
            'Sisa: ${CurrencyFormatter.format(remaining)}.\n\n'
            '${_randomFrom(_goodMessages)}',
      );
    }

    // ═══ CASE: Melebihi sedikit (100-120%) ═══
    if (percentage <= 120) {
      return BudgetSummaryMessage(
        title: '⚠️  Sedikit Melebihi',
        emoji: '💡',
        isPositive: false,
        message: 'Anggaran "${budget.categoryName}" melebihi '
            '${(percentage - 100).toStringAsFixed(1)}%. '
            'Kelebihan: ${CurrencyFormatter.format(overAmount)}.\n\n'
            '${_randomFrom(_slightlyOverMessages)}',
      );
    }

    // ═══ CASE: Melebihi banyak (>120%) ═══
    return BudgetSummaryMessage(
      title: '💪 Yuk Bangkit Lagi!',
      emoji: '🎯',
      isPositive: false,
      message: 'Anggaran "${budget.categoryName}" melebihi '
          '${(percentage - 100).toStringAsFixed(1)}%. '
          'Kelebihan: ${CurrencyFormatter.format(overAmount)}.\n\n'
          '${_randomFrom(_significantlyOverMessages)}',
    );
  }

  static String _randomFrom(List<String> list) {
    return list[_random.nextInt(list.length)];
  }
}
