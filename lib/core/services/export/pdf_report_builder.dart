import 'dart:typed_data';

import 'package:fintrack/core/constants/app_enums.dart';
import 'package:fintrack/core/constants/export_strings.dart';
import 'package:fintrack/domain/usecases/get_summary.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../../../domain/entities/transaction_entity.dart';

/// Pembangun dokumen PDF laporan keuangan.
///
/// Dipisah dari `ExportService` supaya file service tetap ramping: service
/// mengurus berbagi file, sedangkan file ini fokus pada tata letak dokumen.
class PdfReportBuilder {
  // === Palet warna PDF ===
  static final _primaryColor = PdfColor.fromHex('#2563EB');
  static final _incomeColor = PdfColor.fromHex('#10B981');
  static final _expenseColor = PdfColor.fromHex('#EF4444');
  static final _lightGray = PdfColor.fromHex('#F8FAFC');
  static final _borderColor = PdfColor.fromHex('#E2E8F0');
  static final _textPrimary = PdfColor.fromHex('#1E293B');
  static final _textSecondary = PdfColor.fromHex('#64748B');

  // === Formatter ===
  static final _currencyFormat = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );
  static final _dateFormat = DateFormat('dd/MM/yyyy');
  static final _dateTimeFormat = DateFormat('dd/MM/yyyy HH:mm');

  /// Membangun laporan PDF dan mengembalikan byte-nya.
  ///
  /// [transactions] : daftar transaksi yang dicetak
  /// [summary]      : ringkasan (total & per kategori) untuk kartu atas
  /// [period]       : label periode, mis. `"Januari 2024"`
  Future<Uint8List> build({
    required List<TransactionEntity> transactions,
    required FinancialSummary summary,
    required String period,
  }) async {
    // Font Inter disiapkan di sini agar dokumen bisa dirender offline
    // setelah bytes-nya jadi.
    final pdf = pw.Document(
      theme: pw.ThemeData.withFont(
        base: await PdfGoogleFonts.interRegular(),
        bold: await PdfGoogleFonts.interBold(),
        italic: await PdfGoogleFonts.interItalic(),
      ),
    );

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        footer: (context) => _buildFooter(context),
        build: (context) => [
          _buildHeader(period),
          pw.SizedBox(height: 24),
          _buildSummary(summary),
          pw.SizedBox(height: 24),
          _buildTransactionTable(transactions),
        ],
      ),
    );

    return pdf.save();
  }

  // ============================================================
  // SECTION BUILDERS
  // ============================================================

  /// Header halaman berisi nama aplikasi, periode, dan tanggal cetak.
  pw.Widget _buildHeader(String period) {
    return pw.Container(
      width: double.infinity,
      padding: const pw.EdgeInsets.all(20),
      decoration: pw.BoxDecoration(
        color: _primaryColor,
        borderRadius: pw.BorderRadius.circular(12),
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(
                ExportStrings.appName,
                style: pw.TextStyle(
                  color: PdfColors.white,
                  fontSize: 26,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              pw.SizedBox(height: 4),
              pw.Text(
                ExportStrings.reportTitle,
                style: const pw.TextStyle(
                  color: PdfColors.white,
                  fontSize: 13,
                ),
              ),
            ],
          ),
          pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.end,
            children: [
              pw.Text(
                period,
                style: pw.TextStyle(
                  color: PdfColors.white,
                  fontSize: 16,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              pw.SizedBox(height: 4),
              pw.Text(
                ExportStrings.printedAt(
                  _dateTimeFormat.format(DateTime.now()),
                ),
                style: const pw.TextStyle(
                  color: PdfColors.white,
                  fontSize: 10,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Tiga kartu ringkasan: pemasukan, pengeluaran, dan saldo.
  pw.Widget _buildSummary(FinancialSummary summary) {
    return pw.Row(
      children: [
        pw.Expanded(
          child: _buildSummaryCard(
            label: ExportStrings.totalIncome,
            amount: summary.totalIncome,
            color: _incomeColor,
          ),
        ),
        pw.SizedBox(width: 12),
        pw.Expanded(
          child: _buildSummaryCard(
            label: ExportStrings.totalExpense,
            amount: summary.totalExpense,
            color: _expenseColor,
          ),
        ),
        pw.SizedBox(width: 12),
        pw.Expanded(
          child: _buildSummaryCard(
            label: ExportStrings.balance,
            amount: summary.balance,
            color: summary.balance >= 0 ? _incomeColor : _expenseColor,
          ),
        ),
      ],
    );
  }

  pw.Widget _buildSummaryCard({
    required String label,
    required num amount,
    required PdfColor color,
  }) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(14),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: _borderColor, width: 0.8),
        borderRadius: pw.BorderRadius.circular(8),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            label,
            style: pw.TextStyle(
              color: _textSecondary,
              fontSize: 10,
            ),
          ),
          pw.SizedBox(height: 6),
          pw.Text(
            _currencyFormat.format(amount),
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

  /// Tabel seluruh transaksi pada periode laporan.
  pw.Widget _buildTransactionTable(List<TransactionEntity> transactions) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          ExportStrings.transactionListHeader(transactions.length),
          style: pw.TextStyle(
            fontSize: 15,
            fontWeight: pw.FontWeight.bold,
            color: _textPrimary,
          ),
        ),
        pw.SizedBox(height: 12),
        pw.Table(
          border: pw.TableBorder.all(
            color: _borderColor,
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
              decoration: pw.BoxDecoration(color: _primaryColor),
              children: [
                _headerCell(ExportStrings.colNumber),
                _headerCell(ExportStrings.colDate),
                _headerCell(ExportStrings.colCategory),
                _headerCell(ExportStrings.colNote),
                _headerCell(ExportStrings.colType),
                _headerCell(ExportStrings.colAmount),
              ],
            ),
            ...transactions.asMap().entries.map((entry) {
              final index = entry.key;
              final tx = entry.value;
              final isIncome = tx.type == TransactionType.income;
              final amountColor = isIncome ? _incomeColor : _expenseColor;
              final rowBg = index.isEven ? _lightGray : PdfColors.white;

              return pw.TableRow(
                decoration: pw.BoxDecoration(color: rowBg),
                children: [
                  _dataCell('${index + 1}'),
                  _dataCell(_dateFormat.format(tx.date)),
                  _dataCell(tx.categoryName ?? '-'),
                  _dataCell(tx.note.isEmpty ? '-' : tx.note),
                  _dataCell(
                    isIncome
                        ? ExportStrings.typeIn
                        : ExportStrings.typeOut,
                    textColor: amountColor,
                  ),
                  _dataCell(
                    '${isIncome ? '+' : '-'} '
                    '${_currencyFormat.format(tx.amount)}',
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

  /// Footer dengan nomor halaman.
  pw.Widget _buildFooter(pw.Context context) {
    return pw.Container(
      padding: const pw.EdgeInsets.symmetric(vertical: 10),
      decoration: const pw.BoxDecoration(
        border: pw.Border(
          top: pw.BorderSide(color: PdfColors.grey300, width: 0.5),
        ),
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(
            ExportStrings.footer,
            style: const pw.TextStyle(color: PdfColors.grey, fontSize: 9),
          ),
          pw.Text(
            ExportStrings.pageOf(context.pageNumber, context.pagesCount),
            style: const pw.TextStyle(color: PdfColors.grey, fontSize: 9),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // CELL HELPERS
  // ============================================================

  pw.Widget _headerCell(String text) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 10),
      child: pw.Text(
        text,
        style: pw.TextStyle(
          color: PdfColors.white,
          fontSize: 10,
          fontWeight: pw.FontWeight.bold,
        ),
      ),
    );
  }

  pw.Widget _dataCell(
    String text, {
    PdfColor? textColor,
    bool bold = false,
  }) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      child: pw.Text(
        text,
        style: pw.TextStyle(
          color: textColor ?? _textPrimary,
          fontSize: 9,
          fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
        ),
      ),
    );
  }
}
