import 'package:fintrack/core/constants/export_strings.dart';
import 'package:fintrack/domain/usecases/get_summary.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import 'pdf_report_style.dart';

/// Tiga kartu ringkasan: pemasukan, pengeluaran, dan saldo.
abstract class PdfSummarySection {
  static pw.Widget build(FinancialSummary summary) {
    return pw.Row(
      children: [
        pw.Expanded(
          child: _card(
            label: ExportStrings.totalIncome,
            amount: summary.totalIncome,
            color: PdfReportStyle.income,
          ),
        ),
        pw.SizedBox(width: 12),
        pw.Expanded(
          child: _card(
            label: ExportStrings.totalExpense,
            amount: summary.totalExpense,
            color: PdfReportStyle.expense,
          ),
        ),
        pw.SizedBox(width: 12),
        pw.Expanded(
          child: _card(
            label: ExportStrings.balance,
            amount: summary.balance,
            color: summary.balance >= 0
                ? PdfReportStyle.income
                : PdfReportStyle.expense,
          ),
        ),
      ],
    );
  }

  static pw.Widget _card({
    required String label,
    required num amount,
    required PdfColor color,
  }) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(14),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: PdfReportStyle.border, width: 0.8),
        borderRadius: pw.BorderRadius.circular(8),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            label,
            style: pw.TextStyle(
              color: PdfReportStyle.textSecondary,
              fontSize: 10,
            ),
          ),
          pw.SizedBox(height: 6),
          pw.Text(
            PdfReportStyle.currencyFormat.format(amount),
            style: pw.TextStyle(
              color: color,
              fontSize: 13,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}
