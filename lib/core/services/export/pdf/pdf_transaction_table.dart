import 'package:fintrack/core/constants/app_enums.dart';
import 'package:fintrack/core/constants/export_strings.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../../../domain/entities/transaction_entity.dart';
import 'pdf_report_style.dart';

/// Tabel seluruh transaksi pada periode laporan.
abstract class PdfTransactionTable {
  static pw.Widget build(List<TransactionEntity> transactions) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          ExportStrings.transactionListHeader(transactions.length),
          style: pw.TextStyle(
            fontSize: 15,
            fontWeight: pw.FontWeight.bold,
            color: PdfReportStyle.textPrimary,
          ),
        ),
        pw.SizedBox(height: 12),
        pw.Table(
          border: pw.TableBorder.all(
            color: PdfReportStyle.border,
            width: 0.5,
          ),
          columnWidths: {
            0: const pw.FixedColumnWidth(60), // No
            1: const pw.FlexColumnWidth(1.8), // Tanggal
            2: const pw.FlexColumnWidth(1.8), // Kategori
            3: const pw.FlexColumnWidth(2.5), // Catatan
            4: const pw.FlexColumnWidth(1.4), // Jenis
            5: const pw.FlexColumnWidth(2.2), // Jumlah
          },
          children: [
            pw.TableRow(
              decoration: pw.BoxDecoration(color: PdfReportStyle.primary),
              children: [
                PdfReportStyle.headerCell(ExportStrings.colNumber),
                PdfReportStyle.headerCell(ExportStrings.colDate),
                PdfReportStyle.headerCell(ExportStrings.colCategory),
                PdfReportStyle.headerCell(ExportStrings.colNote),
                PdfReportStyle.headerCell(ExportStrings.colType),
                PdfReportStyle.headerCell(ExportStrings.colAmount),
              ],
            ),
            ...transactions.asMap().entries.map((entry) {
              final index = entry.key;
              final tx = entry.value;
              final isIncome = tx.type == TransactionType.income;
              final amountColor = isIncome
                  ? PdfReportStyle.income
                  : PdfReportStyle.expense;
              final rowBg = index.isEven
                  ? PdfReportStyle.lightGray
                  : PdfColors.white;

              return pw.TableRow(
                decoration: pw.BoxDecoration(color: rowBg),
                children: [
                  PdfReportStyle.dataCell('${index + 1}'),
                  PdfReportStyle.dataCell(
                    PdfReportStyle.dateFormat.format(tx.date),
                  ),
                  PdfReportStyle.dataCell(tx.categoryName ?? '-'),
                  PdfReportStyle.dataCell(tx.note.isEmpty ? '-' : tx.note),
                  PdfReportStyle.dataCell(
                    isIncome
                        ? ExportStrings.typeIn
                        : ExportStrings.typeOut,
                    textColor: amountColor,
                  ),
                  PdfReportStyle.dataCell(
                    '${isIncome ? '+' : '-'} '
                    '${PdfReportStyle.currencyFormat.format(tx.amount)}',
                    textColor: amountColor,
                    bold: true,
                  ),
                ],
              );
            }),
          ],
        ),
      ],
    );
  }
}
