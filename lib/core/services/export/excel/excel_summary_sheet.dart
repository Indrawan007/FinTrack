import 'package:excel/excel.dart';
import 'package:fintrack/core/constants/export_strings.dart';
import 'package:fintrack/domain/usecases/get_summary.dart';
import 'package:intl/intl.dart';

import 'excel_sheet_style.dart';

/// Sheet **Ringkasan**: total utama + agregasi pengeluaran per kategori.
abstract class ExcelSummarySheet {
  static final _dateTimeFormat = DateFormat('dd/MM/yyyy HH:mm');

  /// Menulis sheet ringkasan ke [excel].
  static void build({
    required Excel excel,
    required FinancialSummary summary,
    required String period,
  }) {
    final sheet = excel[ExportStrings.sheetSummary];

    // ── Styles ──
    final titleStyle = ExcelSheetStyle.title();
    final sectionHeaderStyle = ExcelSheetStyle.header();
    final labelStyle = ExcelSheetStyle.label();
    final incomeStyle = ExcelSheetStyle.amount(ExcelSheetStyle.income);
    final expenseStyle = ExcelSheetStyle.amount(ExcelSheetStyle.expense);

    // ── Column Widths ──
    sheet.setColumnWidth(0, 28);
    sheet.setColumnWidth(1, 22);
    sheet.setColumnWidth(2, 14);

    // ── Title ──
    ExcelSheetStyle.set(
      sheet,
      0,
      0,
      TextCellValue(ExportStrings.reportTitleUpper),
      style: titleStyle,
    );
    ExcelSheetStyle.set(
      sheet,
      0,
      1,
      TextCellValue(ExportStrings.period(period)),
    );
    ExcelSheetStyle.set(
      sheet,
      0,
      2,
      TextCellValue(
        ExportStrings.createdAt(_dateTimeFormat.format(DateTime.now())),
      ),
    );

    // ── Section: Ringkasan Utama (baris 4-7) ──
    ExcelSheetStyle.set(
      sheet,
      0,
      4,
      TextCellValue(ExportStrings.descriptionHeader),
      style: sectionHeaderStyle,
    );
    ExcelSheetStyle.set(
      sheet,
      1,
      4,
      TextCellValue(ExportStrings.amountHeaderRp),
      style: sectionHeaderStyle,
    );

    ExcelSheetStyle.set(
      sheet,
      0,
      5,
      TextCellValue(ExportStrings.totalIncome),
      style: labelStyle,
    );
    ExcelSheetStyle.set(
      sheet,
      1,
      5,
      DoubleCellValue(summary.totalIncome.toDouble()),
      style: incomeStyle,
    );

    ExcelSheetStyle.set(
      sheet,
      0,
      6,
      TextCellValue(ExportStrings.totalExpense),
      style: labelStyle,
    );
    ExcelSheetStyle.set(
      sheet,
      1,
      6,
      DoubleCellValue(summary.totalExpense.toDouble()),
      style: expenseStyle,
    );

    ExcelSheetStyle.set(
      sheet,
      0,
      7,
      TextCellValue(ExportStrings.balance),
      style: labelStyle,
    );
    final balanceStyle = ExcelSheetStyle.amount(
      summary.balance >= 0 ? ExcelSheetStyle.income : ExcelSheetStyle.expense,
    );
    ExcelSheetStyle.set(
      sheet,
      1,
      7,
      DoubleCellValue(summary.balance.toDouble()),
      style: balanceStyle,
    );

    // ── Section: Pengeluaran per Kategori (mulai baris 9) ──
    ExcelSheetStyle.set(
      sheet,
      0,
      9,
      TextCellValue(ExportStrings.expenseCategoryHeader),
      style: sectionHeaderStyle,
    );
    ExcelSheetStyle.set(
      sheet,
      1,
      9,
      TextCellValue(ExportStrings.amountHeaderRp),
      style: sectionHeaderStyle,
    );
    ExcelSheetStyle.set(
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

      ExcelSheetStyle.set(sheet, 0, currentRow, TextCellValue(entry.key));
      ExcelSheetStyle.set(
        sheet,
        1,
        currentRow,
        DoubleCellValue(entry.value.toDouble()),
        style: expenseStyle,
      );
      ExcelSheetStyle.set(
        sheet,
        2,
        currentRow,
        TextCellValue('${percentage.toStringAsFixed(1)}%'),
      );

      currentRow++;
    }

    // ── Baris Total Kategori ──
    if (summary.expenseByCategory.isNotEmpty) {
      final boldStyle = ExcelSheetStyle.label();
      ExcelSheetStyle.set(
        sheet,
        0,
        currentRow + 1,
        TextCellValue(ExportStrings.totalRow),
        style: boldStyle,
      );
      ExcelSheetStyle.set(
        sheet,
        1,
        currentRow + 1,
        DoubleCellValue(summary.totalExpense.toDouble()),
        style: expenseStyle,
      );
      ExcelSheetStyle.set(
        sheet,
        2,
        currentRow + 1,
        TextCellValue('100%'),
        style: boldStyle,
      );
    }
  }
}
