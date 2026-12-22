import 'package:fintrack/core/constants/app_strings.dart';
import 'package:fintrack/core/utils/date_formatter.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID');
  });

  group('DateFormatter.formatRelative', () {
    test('hari ini memakai label dari AppStrings', () {
      expect(DateFormatter.formatRelative(DateTime.now()), AppStrings.today);
    });

    test('kemarin memakai label dari AppStrings', () {
      final yesterday = DateTime.now().subtract(const Duration(days: 1));
      expect(DateFormatter.formatRelative(yesterday), AppStrings.yesterday);
    });

    test('tanggal lain memakai format pendek', () {
      final old = DateTime(2026, 1, 5);
      final formatted = DateFormatter.formatRelative(old);

      expect(formatted, isNot(AppStrings.today));
      expect(formatted, isNot(AppStrings.yesterday));
      expect(formatted, contains('5'));
    });
  });
}
