import 'dart:typed_data';

import 'package:excel/excel.dart';
import 'package:fintrack/core/constants/app_enums.dart';
import 'package:fintrack/core/constants/export_strings.dart';
import 'package:fintrack/core/services/export/excel_report_builder.dart';
import 'package:fintrack/domain/entities/transaction_entity.dart';
import 'package:fintrack/domain/usecases/get_summary.dart';
import 'package:flutter_test/flutter_test.dart';

/// Test workbook Excel hasil ekspor (`ExcelReportBuilder`).
///
/// Byte hasil `build()` dibaca ulang dengan `Excel.decodeBytes`, jadi yang
/// diuji adalah isi file sungguhan — bukan sekadar "tidak melempar error".
void main() {
  TransactionEntity transaction({
    required String id,
    required int amount,
    required TransactionType type,
    required String category,
    String note = '',
  }) {
    final when = DateTime(2026, 12, 20, 10, 30);
    return TransactionEntity(
      id: id,
      amount: amount,
      type: type,
      categoryId: category.toLowerCase(),
      categoryName: category,
      note: note,
      date: when,
      createdAt: when,
    );
  }

  final transactions = [
    transaction(
      id: 't1',
      amount: 1500000,
      type: TransactionType.income,
      category: 'Gaji',
      note: 'Gaji Desember',
    ),
    transaction(
      id: 't2',
      amount: 500000,
      type: TransactionType.expense,
      category: 'Makanan',
    ),
    transaction(
      id: 't3',
      amount: 100000,
      type: TransactionType.expense,
      category: 'Transportasi',
    ),
  ];

  const summary = FinancialSummary(
    totalIncome: 1500000,
    totalExpense: 600000,
    balance: 900000,
    expenseByCategory: {'Makanan': 500000, 'Transportasi': 100000},
  );

  Excel buildWorkbook() {
    final bytes = ExcelReportBuilder().build(
      transactions: transactions,
      summary: summary,
      period: 'Desember 2026',
    );
    expect(bytes.length, greaterThan(0));
    return Excel.decodeBytes(bytes);
  }

  /// Teks dari sebuah sel, apa pun tipe `CellValue`-nya.
  ///
  /// `CellValue.toString()` milik paket `excel` mengembalikan representasi
  /// kelas (mis. `TextCellValue(TextSpan(...))`), jadi nilainya dibongkar
  /// manual sesuai tipenya.
  String? textOf(Data? cell) {
    final value = cell?.value;

    return switch (value) {
      null => null,
      TextCellValue() => value.value.text,
      IntCellValue() => value.value.toString(),
      DoubleCellValue() => value.value.toString(),
      BoolCellValue() => value.value.toString(),
      DateCellValue() => value.toString(),
      _ => value.toString(),
    };
  }

  /// Teks semua sel pada satu sheet (untuk pencarian sederhana).
  List<String> allText(Sheet sheet) {
    final result = <String>[];
    for (final row in sheet.rows) {
      for (final cell in row) {
        final text = textOf(cell);
        if (text != null) result.add(text);
      }
    }
    return result;
  }

  String? cellAt(Sheet sheet, int column, int row) {
    final rows = sheet.rows;
    if (row >= rows.length) return null;
    final cells = rows[row];
    if (column >= cells.length) return null;
    return textOf(cells[column]);
  }

  test('workbook berisi dua sheet: Transaksi dan Ringkasan', () {
    final excel = buildWorkbook();

    expect(excel.tables.keys, contains(ExportStrings.sheetTransactions));
    expect(excel.tables.keys, contains(ExportStrings.sheetSummary));
    // Catatan: `Excel.decodeBytes` menambahkan kembali sheet "Sheet1" kosong,
    // jadi keberadaan sheet itu setelah decode tidak bisa dipakai sebagai
    // bukti bahwa builder sudah menghapusnya.
  });

  test('sheet Transaksi memuat header, baris transaksi, dan total', () {
    final sheet = buildWorkbook().tables[ExportStrings.sheetTransactions]!;
    final text = allText(sheet);

    // Header kolom.
    expect(text, contains(ExportStrings.colDate));
    expect(text, contains(ExportStrings.colCategory));
    expect(text, contains(ExportStrings.colAmountRp));

    // Isi transaksi.
    expect(text, contains('Gaji'));
    expect(text, contains('Makanan'));
    expect(text, contains('Transportasi'));
    expect(text, contains('Gaji Desember'));

    // Nominal tertulis sebagai angka 1500000 (boleh 1500000 atau 1500000.0).
    final amounts = text
        .map((t) => double.tryParse(t))
        .whereType<double>()
        .toList();
    expect(amounts, contains(1500000.0));
    expect(amounts, contains(500000.0));
  });

  test('sheet Ringkasan memuat total, saldo, dan persentase kategori', () {
    final sheet = buildWorkbook().tables[ExportStrings.sheetSummary]!;

    expect(cellAt(sheet, 0, 0), ExportStrings.reportTitleUpper);
    expect(cellAt(sheet, 1, 4), ExportStrings.amountHeaderRp);

    // Total pemasukan / pengeluaran / saldo ada di kolom B (baris 5-7).
    expect(cellAt(sheet, 0, 5), ExportStrings.totalIncome);
    expect(double.parse(cellAt(sheet, 1, 5)!), 1500000.0);
    expect(cellAt(sheet, 0, 6), ExportStrings.totalExpense);
    expect(double.parse(cellAt(sheet, 1, 6)!), 600000.0);
    expect(cellAt(sheet, 0, 7), ExportStrings.balance);
    expect(double.parse(cellAt(sheet, 1, 7)!), 900000.0);

    // Distribusi kategori + persentase (Makanan 500rb/600rb = 83.3%).
    expect(cellAt(sheet, 0, 10), 'Makanan');
    expect(double.parse(cellAt(sheet, 1, 10)!), 500000.0);
    expect(cellAt(sheet, 2, 10), '83.3%');
    expect(cellAt(sheet, 0, 11), 'Transportasi');
    expect(cellAt(sheet, 2, 11), '16.7%');

    // Baris total di bawah daftar kategori.
    expect(cellAt(sheet, 0, 13), ExportStrings.totalRow);
    expect(cellAt(sheet, 2, 13), '100%');
  });

  test('ringkasan tanpa pengeluaran tidak menulis baris total kategori', () {
    final bytes = ExcelReportBuilder().build(
      transactions: const [],
      summary: const FinancialSummary(
        totalIncome: 0,
        totalExpense: 0,
        balance: 0,
        expenseByCategory: {},
      ),
      period: 'Desember 2026',
    );

    final sheet = Excel.decodeBytes(Uint8List.fromList(bytes))
        .tables[ExportStrings.sheetSummary]!;
    expect(allText(sheet), isNot(contains(ExportStrings.totalRow)));
  });
}
