import 'package:excel/excel.dart';
import 'package:fintrack/core/constants/app_enums.dart';
import 'package:fintrack/core/constants/export_strings.dart';
import 'package:fintrack/domain/usecases/get_summary.dart';
import 'package:intl/intl.dart';

import '../../../../domain/entities/transaction_entity.dart';
import 'excel_sheet_style.dart';

/// Sheet **Transaksi**: seluruh transaksi + baris total di bawahnya.
abstract class ExcelTransactionSheet {
  static final _dateFormat = DateFormat('dd/MM/yyyy');

  /// Menulis sheet transaksi ke [excel].
  static void build({
    required Excel excel,
    required List<TransactionEntity> transactions,
    required FinancialSummary summary,
  }) {
    final sheet = excel[ExportStrings.sheetTransactions];

    // ── Cell Styles ──
    final headerStyle = ExcelSheetStyle.header();
    final totalLabelStyle = CellStyle(
      bold: true,
      backgroundColorHex: ExcelSheetStyle.labelBackground,
    );
    final incomeTotalStyle = ExcelSheetStyle.amount(ExcelSheetStyle.income);
    final expenseTotalStyle = ExcelSheetStyle.amount(ExcelSheetStyle.expense);
    final incomeRowStyle = CellStyle(fontColorHex: ExcelSheetStyle.income);
    final expenseRowStyle = CellStyle(fontColorHex: ExcelSheetStyle.expense);

    // ── Header Row (Row 0) ──
    const headers = [
      ExportStrings.colNumber,
      ExportStrings.colDate,
      ExportStrings.colCategory,
      ExportStrings.colType,
      ExportStrings.colNote,
      ExportStrings.colAmountRp,
    ];
    for (int col = 0; col < headers.length; col++) {
      final cell = sheet.cell(
        CellIndex.indexByColumnRow(columnIndex: col, rowIndex: 0),
      );
      cell.value = TextCellValue(headers[col]);
      cell.cellStyle = headerStyle;
    }

    // ── Column Widths ──
    sheet.setColumnWidth(0, 6); // No
    sheet.setColumnWidth(1, 15); // Tanggal
    sheet.setColumnWidth(2, 20); // Kategori
    sheet.setColumnWidth(3, 14); // Jenis
    sheet.setColumnWidth(4, 35); // Catatan
    sheet.setColumnWidth(5, 20); // Jumlah

    // ── Data Rows ──
    for (int i = 0; i < transactions.length; i++) {
      final tx = transactions[i];
      final row = i + 1;
      final isIncome = tx.type == TransactionType.income;
      final rowStyle = isIncome ? incomeRowStyle : expenseRowStyle;

      ExcelSheetStyle.set(sheet, 0, row, TextCellValue('${i + 1}'));
      ExcelSheetStyle.set(
        sheet,
        1,
        row,
        TextCellValue(_dateFormat.format(tx.date)),
      );
      ExcelSheetStyle.set(
        sheet,
        2,
        row,
        TextCellValue(tx.categoryName ?? '-'),
      );
      ExcelSheetStyle.set(
        sheet,
        3,
        row,
        TextCellValue(
          isIncome ? ExportStrings.typeIncome : ExportStrings.typeExpense,
        ),
        style: rowStyle,
      );
      ExcelSheetStyle.set(
        sheet,
        4,
        row,
        TextCellValue(tx.note.isEmpty ? '-' : tx.note),
      );
      ExcelSheetStyle.set(
        sheet,
        5,
        row,
        // Income positif, expense negatif agar bisa dijumlahkan di Excel.
        DoubleCellValue((isIncome ? tx.amount : -tx.amount).toDouble()),
        style: rowStyle,
      );
    }

    // ── Total Row ──
    final totalRow = transactions.length + 2; // Satu baris kosong pemisah

    ExcelSheetStyle.set(
      sheet,
      4,
      totalRow,
      TextCellValue(ExportStrings.totalIncomeUpper),
      style: totalLabelStyle,
    );
    ExcelSheetStyle.set(
      sheet,
      5,
      totalRow,
      DoubleCellValue(summary.totalIncome.toDouble()),
      style: incomeTotalStyle,
    );

    ExcelSheetStyle.set(
      sheet,
      4,
      totalRow + 1,
      TextCellValue(ExportStrings.totalExpenseUpper),
      style: totalLabelStyle,
    );
    ExcelSheetStyle.set(
      sheet,
      5,
      totalRow + 1,
      DoubleCellValue(summary.totalExpense.toDouble()),
      style: expenseTotalStyle,
    );

    ExcelSheetStyle.set(
      sheet,
      4,
      totalRow + 2,
      TextCellValue(ExportStrings.balanceUpper),
      style: totalLabelStyle,
    );

    final balanceStyle = ExcelSheetStyle.amount(
      summary.balance >= 0 ? ExcelSheetStyle.income : ExcelSheetStyle.expense,
    );
    ExcelSheetStyle.set(
      sheet,
      5,
      totalRow + 2,
      DoubleCellValue(summary.balance.toDouble()),
      style: balanceStyle,
    );
  }
}
