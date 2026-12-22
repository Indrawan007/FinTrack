import 'package:fintrack/core/constants/app_strings.dart';
import 'package:fintrack/presentation/widgets/charts/expense_pie_chart.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// Widget test untuk chart pie bersama (`ExpensePieChart`).
///
/// Chart ini dipakai dua tempat: tab Distribusi di Analytics (dengan legend)
/// dan kartu Ringkasan di Beranda (tanpa legend karena sudah ada rincian).
void main() {
  const data = <String, num>{
    'Makanan': 150000,
    'Transportasi': 50000,
  };

  Widget wrap(Widget child) => MaterialApp(home: Scaffold(body: child));

  testWidgets('menampilkan pesan kosong bila tidak ada data', (tester) async {
    await tester.pumpWidget(
      wrap(const ExpensePieChart(data: {}, totalExpense: 0)),
    );

    expect(find.text(AppStrings.chartNoExpenseData), findsOneWidget);
  });

  testWidgets('legend tampil secara default', (tester) async {
    await tester.pumpWidget(
      wrap(const ExpensePieChart(data: data, totalExpense: 200000)),
    );

    // Legend memuat nama kategori + persentasenya.
    expect(find.textContaining('Makanan (75.0%)'), findsOneWidget);
    expect(find.textContaining('Transportasi (25.0%)'), findsOneWidget);
  });

  testWidgets('total 0 tidak memicu pembagian dengan nol', (tester) async {
    await tester.pumpWidget(
      wrap(const ExpensePieChart(data: data, totalExpense: 0)),
    );

    // Persentase dihitung 0%, bukan NaN/Infinity.
    expect(find.textContaining('Makanan (0.0%)'), findsOneWidget);
    expect(find.textContaining('Transportasi (0.0%)'), findsOneWidget);
    expect(find.textContaining('NaN'), findsNothing);
  });

  testWidgets('menekan legend menyorot lalu melepas sorotan', (tester) async {
    await tester.pumpWidget(
      wrap(const ExpensePieChart(data: data, totalExpense: 200000)),
    );

    FontWeight? weightOfFood() => tester
        .widget<Text>(find.textContaining('Makanan (75.0%)'))
        .style
        ?.fontWeight;

    expect(weightOfFood(), FontWeight.w400);

    await tester.tap(find.textContaining('Makanan (75.0%)'));
    await tester.pumpAndSettle();
    expect(weightOfFood(), FontWeight.w600);

    // Ketukan kedua mengembalikan sorotan ke keadaan awal.
    await tester.tap(find.textContaining('Makanan (75.0%)'));
    await tester.pumpAndSettle();
    expect(weightOfFood(), FontWeight.w400);
  });

  testWidgets('legend disembunyikan saat showLegend: false', (tester) async {
    await tester.pumpWidget(
      wrap(
        const ExpensePieChart(
          data: data,
          totalExpense: 200000,
          showLegend: false,
        ),
      ),
    );

    expect(find.textContaining('Makanan'), findsNothing);
    expect(find.textContaining('Transportasi'), findsNothing);
  });
}
