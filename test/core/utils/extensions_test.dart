import 'package:fintrack/core/constants/app_colors.dart';
import 'package:fintrack/core/constants/app_enums.dart';
import 'package:fintrack/core/utils/extensions.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  group('TransactionTypeExtension', () {
    test('income memakai warna, ikon, dan prefix masuk', () {
      expect(TransactionType.income.color, AppColors.income);
      expect(TransactionType.income.icon, Icons.arrow_downward_rounded);
      expect(TransactionType.income.prefix, '+');
    });

    test('expense memakai warna, ikon, dan prefix keluar', () {
      expect(TransactionType.expense.color, AppColors.expense);
      expect(TransactionType.expense.icon, Icons.arrow_upward_rounded);
      expect(TransactionType.expense.prefix, '-');
    });
  });

  group('DateTimeExtension', () {
    final date = DateTime(2026, 3, 15, 14, 30, 45);

    test('startOfDay membuang jam, menit, detik', () {
      expect(date.startOfDay, DateTime(2026, 3, 15));
    });

    test('endOfDay menempel di akhir hari', () {
      expect(date.endOfDay, DateTime(2026, 3, 15, 23, 59, 59));
    });

    test('startOfMonth ke tanggal 1', () {
      expect(date.startOfMonth, DateTime(2026, 3, 1));
    });

    test('endOfMonth menangani bulan 31 hari', () {
      expect(date.endOfMonth, DateTime(2026, 3, 31, 23, 59, 59));
    });

    test('endOfMonth menangani Februari (tahun non-kabisat)', () {
      expect(
        DateTime(2026, 2, 10).endOfMonth,
        DateTime(2026, 2, 28, 23, 59, 59),
      );
    });

    test('endOfMonth menangani Februari tahun kabisat', () {
      expect(
        DateTime(2028, 2, 10).endOfMonth,
        DateTime(2028, 2, 29, 23, 59, 59),
      );
    });

    test('addMonthsClamped menggeser hari ke akhir bulan tujuan', () {
      // 31 Januari + 3 bulan: bukan 3 Mei, tapi 30 April.
      expect(DateTime(2026, 1, 31).addMonthsClamped(3), DateTime(2026, 4, 30));
      // 31 Maret + 1 bulan → 30 April.
      expect(DateTime(2026, 3, 31).addMonthsClamped(1), DateTime(2026, 4, 30));
      // 31 Januari + 1 bulan → 28 Februari (2026 bukan kabisat).
      expect(DateTime(2026, 1, 31).addMonthsClamped(1), DateTime(2026, 2, 28));
      // 29 Februari 2028 + 12 bulan → 28 Februari 2029.
      expect(DateTime(2028, 2, 29).addMonthsClamped(12), DateTime(2029, 2, 28));
    });

    test('addMonthsClamped tetap memakai hari yang sama bila ada', () {
      expect(DateTime(2026, 3, 15).addMonthsClamped(3), DateTime(2026, 6, 15));
      // Lewat batas tahun.
      expect(DateTime(2026, 12, 15).addMonthsClamped(3), DateTime(2027, 3, 15));
    });

    test('startOfWeek selalu jatuh di hari Senin', () {
      // 15 Maret 2026 adalah hari Minggu → awal minggu = 9 Maret (Senin)
      final startOfWeek = date.startOfWeek;
      expect(startOfWeek.weekday, DateTime.monday);
      expect(startOfWeek, DateTime(2026, 3, 9));
    });
  });

  group('StringValidation.isValidAmount', () {
    test('angka positif valid', () {
      expect('15000'.isValidAmount, isTrue);
      expect('1.500.000'.isValidAmount, isTrue);
    });

    test('nol, kosong, dan teks tidak valid', () {
      expect('0'.isValidAmount, isFalse);
      expect(''.isValidAmount, isFalse);
      expect('abc'.isValidAmount, isFalse);
    });
  });
}
