import 'dart:typed_data';

import 'package:excel/excel.dart';
import 'package:fintrack/core/constants/app_enums.dart';
import 'package:fintrack/core/constants/export_strings.dart';
import 'package:fintrack/domain/usecases/get_summary.dart';
import 'package:intl/intl.dart';

import '../../../domain/entities/transaction_entity.dart';

/// Pembangun workbook Excel (.xlsx) laporan keuangan.
///
/// Dua sheet:
/// - **Transaksi** : seluruh transaksi + baris total
/// - **Ringkasan** : total utama & agregasi pengeluaran per kategori
class ExcelReportBuilder {
  static final _dateFormat = DateFormat('dd/MM/yyyy');
  static final _dateTimeFormat = DateFormat('dd/MM/yyyy HH:mm');

  // Warna hex dipakai bersama kedua sheet.
  static final _primaryHex = ExcelColor.fromHexString('#2563EB');
  static final _incomeHex = ExcelColor.fromHexString('#10B981');
  static final _expenseHex = ExcelColor.fromHexString('#EF4444');
  static final _darkHex = ExcelColor.fromHexString('#1E293B');

  /// Membangun workbook dan mengembalikan byte-nya.
  Uint8List build({
    required List<TransactionEntity> transactions,
    required FinancialSummary summary,
    required String period,
  }) {
    final excel = Excel.createExcel();

    // Sheet default bawaan paket dihapus supaya file hanya berisi sheet kita.
    excel.delete('Sheet1');

    _buildTransactionSheet(
      excel: excel,
      transactions: transactions,
      summary: summary,
    );
    _buildSummarySheet(
      excel: excel,
      summary: summary,
      period: period,
    );

    final bytes = excel.save();
    if (bytes == null) {
      throw Exception('Gagal menyimpan file Excel');
    }

    return Uint8List.fromList(bytes);
  }

  // ============================================================
  // SHEET: TRANSAKSI
  // ============================================================

  void _buildTransactionSheet({
    required Excel excel,
    required List<TransactionEntity> transactions,
    required FinancialSummary summary,
  }) {
    final sheet = excel[ExportStrings.sheetTransactions];

    // ── Cell Styles ──
    final headerStyle = CellStyle(
      bold: true,
      horizontalAlign: HorizontalAlign.Center,
      backgroundColorHex: _primaryHex,
      fontColorHex: ExcelColor.fromHexString('#FFFFFF'),
    );
    final totalLabelStyle = CellStyle(
      bold: true,
      backgroundColorHex: ExcelColor.fromHexString('#F1F5F9'),
    );
    final incomeTotalStyle = CellStyle(
      bold: true,
      fontColorHex: _incomeHex,
    );
    final expenseTotalStyle = CellStyle(
      bold: true,
      fontColorHex: _expenseHex,
    );
    final incomeRowStyle = CellStyle(fontColorHex: _incomeHex);
    final expenseRowStyle = CellStyle(fontColorHex: _expenseHex);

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

      _setCellValue(sheet, 0, row, TextCellValue('${i + 1}'));
      _setCellValue(
        sheet,
        1,
        row,
        TextCellValue(_dateFormat.format(tx.date)),
      );
      _setCellValue(
        sheet,
        2,
        row,
        TextCellValue(tx.categoryName ?? '-'),
      );
      _setCellValue(
        sheet,
        3,
        row,
        TextCellValue(
          isIncome
              ? ExportStrings.typeIncome
              : ExportStrings.typeExpense,
        ),
        style: rowStyle,
      );
      _setCellValue(
        sheet,
        4,
        row,
        TextCellValue(tx.note.isEmpty ? '-' : tx.note),
      );
      _setCellValue(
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

    _setCellValue(
      sheet,
      4,
      totalRow,
      TextCellValue(ExportStrings.totalIncomeUpper),
      style: totalLabelStyle,
    );
    _setCellValue(
      sheet,
      5,
      totalRow,
      DoubleCellValue(summary.totalIncome.toDouble()),
      style: incomeTotalStyle,
    );

    _setCellValue(
      sheet,
      4,
      totalRow + 1,
      TextCellValue(ExportStrings.totalExpenseUpper),
      style: totalLabelStyle,
    );
    _setCellValue(
      sheet,
      5,
      totalRow + 1,
      DoubleCellValue(summary.totalExpense.toDouble()),
      style: expenseTotalStyle,
    );

    _setCellValue(
      sheet,
      4,
      totalRow + 2,
      TextCellValue(ExportStrings.balanceUpper),
      style: totalLabelStyle,
    );

    final balanceStyle = CellStyle(
      bold: true,
      fontColorHex: summary.balance >= 0 ? _incomeHex : _expenseHex,
    );
    _setCellValue(
      sheet,
      5,
      totalRow + 2,
      DoubleCellValue(summary.balance.toDouble()),
      style: balanceStyle,
    );
  }

  // ============================================================
  // SHEET: RINGKASAN
  // ============================================================

  void _buildSummarySheet({
    required Excel excel,
    required FinancialSummary summary,
    required String period,
  }) {
    final sheet = excel[ExportStrings.sheetSummary];

    // ── Styles ──
    final titleStyle = CellStyle(
      bold: true,
      fontSize: 16,
      fontColorHex: _darkHex,
    );
    final sectionHeaderStyle = CellStyle(
      bold: true,
      backgroundColorHex: _primaryHex,
      fontColorHex: ExcelColor.fromHexString('#FFFFFF'),
    );
    final labelStyle = CellStyle(bold: true);
    final incomeStyle = CellStyle(
      fontColorHex: _incomeHex,
      bold: true,
    );
    final expenseStyle = CellStyle(
      fontColorHex: _expenseHex,
      bold: true,
    );

    // ── Column Widths ──
    sheet.setColumnWidth(0, 28);
    sheet.setColumnWidth(1, 22);
    sheet.setColumnWidth(2, 14);

    // ── Title ──
    _setCellValue(
      sheet,
      0,
      0,
      TextCellValue(ExportStrings.reportTitleUpper),
      style: titleStyle,
    );
    _setCellValue(sheet, 0, 1, TextCellValue(ExportStrings.period(period)));
    _setCellValue(
      sheet,
      0,
      2,
      TextCellValue(
        ExportStrings.createdAt(_dateTimeFormat.format(DateTime.now())),
      ),
    );

    // ── Section: Ringkasan Utama (baris 4-7) ──
    _setCellValue(
      sheet,
      0,
      4,
      TextCellValue(ExportStrings.descriptionHeader),
      style: sectionHeaderStyle,
    );
    _setCellValue(
      sheet,
      1,
      4,
      TextCellValue(ExportStrings.amountHeaderRp),
      style: sectionHeaderStyle,
    );

    _setCellValue(
      sheet,
      0,
      5,
      TextCellValue(ExportStrings.totalIncome),
      style: labelStyle,
    );
    _setCellValue(
      sheet,
      1,
      5,
      DoubleCellValue(summary.totalIncome.toDouble()),
      style: incomeStyle,
    );

    _setCellValue(
      sheet,
      0,
      6,
      TextCellValue(ExportStrings.totalExpense),
      style: labelStyle,
    );
    _setCellValue(
      sheet,
      1,
      6,
      DoubleCellValue(summary.totalExpense.toDouble()),
      style: expenseStyle,
    );

    _setCellValue(
      sheet,
      0,
      7,
      TextCellValue(ExportStrings.balance),
      style: labelStyle,
    );
    final balanceStyle = CellStyle(
      bold: true,
      fontColorHex: summary.balance >= 0 ? _incomeHex : _expenseHex,
    );
    _setCellValue(
      sheet,
      1,
      7,
      DoubleCellValue(summary.balance.toDouble()),
      style: balanceStyle,
    );

    // ── Section: Pengeluaran per Kategori (mulai baris 9) ──
    _setCellValue(
      sheet,
      0,
      9,
      TextCellValue(ExportStrings.expenseCategoryHeader),
      style: sectionHeaderStyle,
    );
    _setCellValue(
      sheet,
      1,
      9,
      TextCellValue(ExportStrings.amountHeaderRp),
      style: sectionHeaderStyle,
    );
    _setCellValue(
      sheet,
      2,
      9,
      TextCellValue(ExportStrings.percentageHeader),
      style: sectionHeaderStyle,
    );

    // ── Data per Kategori ──
    int currentRow = 10;
    for (final entry in summary.expenseByCategory.entries) {
      final percentage = summary.totalExpense > 0
          ? (entry.value / summary.totalExpense * 100)
          : 0.0;

      _setCellValue(sheet, 0, currentRow, TextCellValue(entry.key));
      _setCellValue(
        sheet,
        1,
        currentRow,
        DoubleCellValue(entry.value.toDouble()),
        style: expenseStyle,
      );
      _setCellValue(
        sheet,
        2,
        currentRow,
        TextCellValue('${percentage.toStringAsFixed(1)}%'),
      );

      currentRow++;
    }

    // ── Baris Total Kategori ──
    if (summary.expenseByCategory.isNotEmpty) {
      _setCellValue(
        sheet,
        0,
        currentRow + 1,
        TextCellValue(ExportStrings.totalRow),
        style: CellStyle(bold: true),
      );
      _setCellValue(
        sheet,
        1,
        currentRow + 1,
        DoubleCellValue(summary.totalExpense.toDouble()),
        style: expenseStyle,
      );
      _setCellValue(
        sheet,
        2,
        currentRow + 1,
        TextCellValue('100%'),
        style: CellStyle(bold: true),
      );
    }
  }

  // ============================================================
  // HELPER
  // ============================================================

  /// Mengisi nilai (dan opsional style) satu cell.
  void _setCellValue(
    Sheet sheet,
    int col,
    int row,
    CellValue value, {
    CellStyle? style,
  }) {
    final cell = sheet.cell(
      CellIndex.indexByColumnRow(columnIndex: col, rowIndex: row),
    );
    cell.value = value;
    if (style != null) {
      cell.cellStyle = style;
    }
  }
}
