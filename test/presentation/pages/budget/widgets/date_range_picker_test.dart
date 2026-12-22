import 'package:fintrack/core/constants/app_strings.dart';
import 'package:fintrack/presentation/pages/budget/widgets/date_range_picker.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// Pemilih rentang tanggal anggaran: dua kartu tanggal + badge durasi.
void main() {
  final startDate = DateTime(2026, 12, 1);
  final endDate = DateTime(2026, 12, 31);

  late List<(DateTime, DateTime)> changes;

  Widget wrap(Widget child) => MaterialApp(
        locale: const Locale('id', 'ID'),
        supportedLocales: const [Locale('id', 'ID')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: Scaffold(body: child),
      );

  setUp(() {
    changes = [];
  });

  testWidgets('menampilkan kedua tanggal dan durasi rentang', (tester) async {
    await tester.pumpWidget(
      wrap(
        DateRangePicker(
          startDate: startDate,
          endDate: endDate,
          onChanged: (start, end) => changes.add((start, end)),
        ),
      ),
    );

    expect(find.text(AppStrings.fromLabel), findsOneWidget);
    expect(find.text(AppStrings.toLabel), findsOneWidget);
    expect(find.text('1/12/2026'), findsOneWidget);
    expect(find.text('31/12/2026'), findsOneWidget);
    expect(find.text(AppStrings.durationDays(31)), findsOneWidget);
  });

  testWidgets('tanggal sama dihitung satu hari', (tester) async {
    await tester.pumpWidget(
      wrap(
        DateRangePicker(
          startDate: startDate,
          endDate: startDate,
          onChanged: (start, end) => changes.add((start, end)),
        ),
      ),
    );

    expect(find.text(AppStrings.durationDays(1)), findsOneWidget);
  });

  testWidgets('memilih tanggal mulai lebih awal tidak menggeser tanggal akhir',
      (tester) async {
    await tester.pumpWidget(
      wrap(
        DateRangePicker(
          startDate: DateTime(2026, 12, 10),
          endDate: endDate,
          onChanged: (start, end) => changes.add((start, end)),
        ),
      ),
    );

    await tester.tap(find.text(AppStrings.fromLabel));
    await tester.pumpAndSettle();
    expect(find.byType(DatePickerDialog), findsOneWidget);

    await tester.tap(find.text('5'));
    await tester.pumpAndSettle();
    await _confirm(tester);

    expect(changes, hasLength(1));
    expect(changes.single.$1, DateTime(2026, 12, 5));
    expect(changes.single.$2, endDate);
  });

  testWidgets('tanggal mulai melewati tanggal akhir memperpanjang 30 hari',
      (tester) async {
    await tester.pumpWidget(
      wrap(
        DateRangePicker(
          startDate: startDate,
          endDate: DateTime(2026, 12, 10),
          onChanged: (start, end) => changes.add((start, end)),
        ),
      ),
    );

    await tester.tap(find.text(AppStrings.fromLabel));
    await tester.pumpAndSettle();

    await tester.tap(find.text('20'));
    await tester.pumpAndSettle();
    await _confirm(tester);

    expect(changes, hasLength(1));
    expect(changes.single.$1, DateTime(2026, 12, 20));
    expect(
      changes.single.$2,
      DateTime(2027, 1, 19),
    );
  });

  testWidgets('memilih tanggal akhir hanya mengubah tanggal akhir',
      (tester) async {
    await tester.pumpWidget(
      wrap(
        DateRangePicker(
          startDate: startDate,
          endDate: endDate,
          onChanged: (start, end) => changes.add((start, end)),
        ),
      ),
    );

    await tester.tap(find.text(AppStrings.toLabel));
    await tester.pumpAndSettle();

    await tester.tap(find.text('20'));
    await tester.pumpAndSettle();
    await _confirm(tester);

    expect(changes, hasLength(1));
    expect(changes.single.$1, startDate);
    expect(changes.single.$2, DateTime(2026, 12, 20));
  });

  testWidgets('membatalkan pemilihan tidak memanggil onChanged',
      (tester) async {
    await tester.pumpWidget(
      wrap(
        DateRangePicker(
          startDate: startDate,
          endDate: endDate,
          onChanged: (start, end) => changes.add((start, end)),
        ),
      ),
    );

    await tester.tap(find.text(AppStrings.fromLabel));
    await tester.pumpAndSettle();

    // Tombol pertama pada dialog date picker adalah batal.
    await tester.tap(find.byType(TextButton).first);
    await tester.pumpAndSettle();

    expect(find.byType(DatePickerDialog), findsNothing);
    expect(changes, isEmpty);
  });

  testWidgets('DateCard meneruskan ketukan', (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      wrap(
        DateCard(
          label: AppStrings.fromLabel,
          date: startDate,
          onTap: () => taps++,
        ),
      ),
    );

    await tester.tap(find.byType(DateCard));
    await tester.pump();

    expect(taps, 1);
    expect(find.text(AppStrings.fromLabel), findsOneWidget);
  });
}

/// Menekan tombol konfirmasi dialog date picker (tombol terakhir).
Future<void> _confirm(WidgetTester tester) async {
  await tester.tap(find.byType(TextButton).last);
  await tester.pumpAndSettle();
}
