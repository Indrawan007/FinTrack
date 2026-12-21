import 'package:fintrack/core/utils/extensions.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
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
