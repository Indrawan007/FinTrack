import 'dart:io';

import 'package:excel/excel.dart';
import 'package:fintrack/core/constants/app_enums.dart';
import 'package:fintrack/domain/usecases/get_summary.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';

import '../../domain/entites/transaction_entity.dart';

/// Service untuk mengekspor data ke format PDF dan Excel.
///
/// Mendukung dua format export:
/// - PDF: Laporan visual dengan tabel dan ringkasan
/// - Excel: Data mentah yang bisa diolah lebih lanjut
///
/// Penggunaan:
/// ```dart
/// final service = ExportService();
///
/// // Export PDF
/// await service.exportToPdf(
///   transactions: transactions,
///   summary: summary,
///   period: 'Januari 2024',
/// );
///
/// // Export Excel
/// await service.exportToExcel(
///   transactions: transactions,
///   period: 'Januari 2024',
/// );
/// ```
class ExportService {
  // Warna tema PDF
  static final _primaryColor = PdfColor.fromHex('#2563EB');
  static final _incomeColor = PdfColor.fromHex('#10B981');
  static final _expenseColor = PdfColor.fromHex('#EF4444');
  static final _lightGray = PdfColor.fromHex('#F8FAFC');
  static final _borderColor = PdfColor.fromHex('#E2E8F0');
  static final _textPrimary = PdfColor.fromHex('#1E293B');
  static final _textSecondary = PdfColor.fromHex('#64748B');

  // Number formatter
  static final _currencyFormat = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );

  // ============================================================
  // PDF EXPORT
  // ============================================================

  /// Mengekspor laporan ke format PDF dan membagikannya.
  ///
  /// [transactions] - Daftar transaksi yang akan diekspor
  /// [summary] - Ringkasan keuangan (total income/expense/balance)
  /// [period] - Label periode laporan (e.g. "Januari 2024")
  Future<void> exportToPdf({
    required List<TransactionEntity> transactions,
    required FinancialSummary summary,
    required String period,
  }) async {
    final pdf = pw.Document(
      theme: pw.ThemeData.withFont(
        base: await PdfGoogleFonts.interRegular(),
        bold: await PdfGoogleFonts.interBold(),
        italic: await PdfGoogleFonts.interItalic(),
      ),
    );

    // Buat halaman laporan
    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        build: (context) => [
          // Header
          _buildPdfHeader(period),
          pw.SizedBox(height: 24),

          // Summary Cards
          _buildPdfSummary(summary),
          pw.SizedBox(height: 24),

          // Tabel Transaksi
          _buildPdfTransactionTable(transactions),
          pw.SizedBox(height: 16),

          // Footer
          _buildPdfFooter(),
        ],
      ),
    );

    // Simpan ke file sementara
    final output = await getTemporaryDirectory();
    final fileName = 'FinTrack_Laporan_$period.pdf'.replaceAll(' ', '_');
    final file = File('${output.path}/$fileName');
    await file.writeAsBytes(await pdf.save());

    // Share file
    await Share.shareXFiles(
      [XFile(file.path)],
      subject: 'Laporan Keuangan FinTrack - $period',
    );
  }

  /// Membangun header PDF.
  pw.Widget _buildPdfHeader(String period) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(16),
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
                'FinTrack',
                style: pw.TextStyle(
                  color: PdfColors.white,
                  fontSize: 24,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              pw.SizedBox(height: 4),
              pw.Text(
                'Laporan Keuangan',
                style: pw.TextStyle(
                  color: PdfColors.white70,
                  fontSize: 14,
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
                'Dibuat: ${DateFormat('dd/MM/yyyy HH:mm').format(DateTime.now())}',
                style: const pw.TextStyle(
                  color: PdfColors.white70,
                  fontSize: 10,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Membangun section ringkasan keuangan di PDF.
  pw.Widget _buildPdfSummary(FinancialSummary summary) {
    return pw.Row(
      children: [
        Expanded(
          child: _buildPdfSummaryCard(
            label: 'Total Pemasukan',
            amount: summary.totalIncome,
            color: _incomeColor,
          ),
        ),
        pw.SizedBox(width: 12),
        Expanded(
          child: _buildPdfSummaryCard(
            label: 'Total Pengeluaran',
            amount: summary.totalExpense,
            color: _expenseColor,
          ),
        ),
        pw.SizedBox(width: 12),
        Expanded(
          child: _buildPdfSummaryCard(
            label: 'Saldo',
            amount: summary.balance,
            color: summary.balance >= 0 ? _incomeColor : _expenseColor,
          ),
        ),
      ],
    );
  }

  pw.Widget _buildPdfSummaryCard({
    required String label,
    required double amount,
    required PdfColor color,
  }) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(12),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: _borderColor),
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
              fontSize: 14,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  /// Membangun tabel transaksi di PDF.
  pw.Widget _buildPdfTransactionTable(List<TransactionEntity> transactions) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          'Daftar Transaksi',
          style: pw.TextStyle(
            fontSize: 16,
            fontWeight: pw.FontWeight.bold,
            color: _textPrimary,
          ),
        ),
        pw.SizedBox(height: 12),
        pw.Table(
          border: pw.TableBorder.all(color: _borderColor, width: 0.5),
          columnWidths: {
            0: const pw.FlexColumnWidth(2), // Tanggal
            1: const pw.FlexColumnWidth(2), // Kategori
            2: const pw.FlexColumnWidth(3), // Catatan
            3: const pw.FlexColumnWidth(2), // Jenis
            4: const pw.FlexColumnWidth(2.5), // Jumlah
          },
          children: [
            // Header row
            pw.TableRow(
              decoration: pw.BoxDecoration(color: _primaryColor),
              children: [
                _buildTableHeaderCell('Tanggal'),
                _buildTableHeaderCell('Kategori'),
                _buildTableHeaderCell('Catatan'),
                _buildTableHeaderCell('Jenis'),
                _buildTableHeaderCell('Jumlah'),
              ],
            ),
            // Data rows
            ...transactions.asMap().entries.map((entry) {
              final index = entry.key;
              final tx = entry.value;
              final isEven = index % 2 == 0;
              final isIncome = tx.type == TransactionType.income;

              return pw.TableRow(
                decoration: isEven ? pw.BoxDecoration(color: _lightGray) : null,
                children: [
                  _buildTableCell(
                    DateFormat('dd/MM/yyyy').format(tx.date),
                  ),
                  _buildTableCell(tx.categoryName ?? '-'),
                  _buildTableCell(
                    tx.note.isEmpty ? '-' : tx.note,
                  ),
                  _buildTableCell(
                    isIncome ? 'Pemasukan' : 'Pengeluaran',
                    color: isIncome ? _incomeColor : _expenseColor,
                  ),
                  _buildTableCell(
                    '${isIncome ? '+' : '-'} ${_currencyFormat.format(tx.amount)}',
                    color: isIncome ? _incomeColor : _expenseColor,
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

  pw.Widget _buildTableHeaderCell(String text) {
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

  pw.Widget _buildTableCell(
    String text, {
    PdfColor? color,
    bool bold = false,
  }) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      child: pw.Text(
        text,
        style: pw.TextStyle(
          color: color ?? _textPrimary,
          fontSize: 9,
          fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
        ),
      ),
    );
  }

  pw.Widget _buildPdfFooter() {
    return pw.Container(
      padding: const pw.EdgeInsets.symmetric(vertical: 12),
      decoration: const pw.BoxDecoration(
        border: pw.Border(
          top: pw.BorderSide(color: PdfColors.grey300),
        ),
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(
            'Dibuat oleh FinTrack',
            style: const pw.TextStyle(
              color: PdfColors.grey,
              fontSize: 9,
            ),
          ),
          pw.Text(
            'Laporan ini dibuat secara otomatis',
            style: const pw.TextStyle(
              color: PdfColors.grey,
              fontSize: 9,
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // EXCEL EXPORT
  // ============================================================

  /// Mengekspor data transaksi ke format Excel (.xlsx).
  ///
  /// Membuat 2 sheet:
  /// - 'Transaksi': Data semua transaksi
  /// - 'Ringkasan': Agregasi per kategori
  Future<void> exportToExcel({
    required List<TransactionEntity> transactions,
    required FinancialSummary summary,
    required String period,
  }) async {
    final excel = Excel.createExcel();

    // Hapus default sheet
    excel.delete('Sheet1');

    // Sheet 1: Semua Transaksi
    _buildTransactionSheet(excel, transactions);

    // Sheet 2: Ringkasan
    _buildSummarySheet(excel, summary, period);

    // Simpan file
    final output = await getTemporaryDirectory();
    final fileName = 'FinTrack_Laporan_$period.xlsx'.replaceAll(' ', '_');
    final file = File('${output.path}/$fileName');
    await file.writeAsBytes(excel.save()!);

    // Share file
    await Share.shareXFiles(
      [XFile(file.path)],
      subject: 'Laporan Keuangan FinTrack - $period',
    );
  }

  /// Membangun sheet 'Transaksi' di Excel.
  void _buildTransactionSheet(
    Excel excel,
    List<TransactionEntity> transactions,
  ) {
    final sheet = excel['Transaksi'];

    // Definisi style
    final headerStyle = CellStyle(
      bold: true,
      horizontalAlign: HorizontalAlign.Center,
      backgroundColorHex: ExcelColor.fromHexString('#2563EB'),
      fontColorHex: ExcelColor.fromHexString('#FFFFFF'),
    );

    final incomeStyle = CellStyle(
      fontColorHex: ExcelColor.fromHexString('#10B981'),
      bold: true,
    );

    final expenseStyle = CellStyle(
      fontColorHex: ExcelColor.fromHexString('#EF4444'),
      bold: true,
    );

    // Header row
    final headers = [
      'No',
      'Tanggal',
      'Kategori',
      'Jenis',
      'Catatan',
      'Jumlah (Rp)',
    ];

    for (int i = 0; i < headers.length; i++) {
      final cell = sheet.cell(
        CellIndex.indexByColumnRow(columnIndex: i, rowIndex: 0),
      );
      cell.value = TextCellValue(headers[i]);
      cell.cellStyle = headerStyle;
    }

    // Set column widths
    sheet.setColumnWidth(0, 6); // No
    sheet.setColumnWidth(1, 15); // Tanggal
    sheet.setColumnWidth(2, 18); // Kategori
    sheet.setColumnWidth(3, 14); // Jenis
    sheet.setColumnWidth(4, 30); // Catatan
    sheet.setColumnWidth(5, 18); // Jumlah

    // Data rows
    for (int i = 0; i < transactions.length; i++) {
      final tx = transactions[i];
      final row = i + 1;
      final isIncome = tx.type == TransactionType.income;

      _setCell(sheet, 0, row, TextCellValue('${i + 1}'));
      _setCell(
        sheet,
        1,
        row,
        TextCellValue(DateFormat('dd/MM/yyyy').format(tx.date)),
      );
      _setCell(sheet, 2, row, TextCellValue(tx.categoryName ?? '-'));
      _setCell(
        sheet,
        3,
        row,
        TextCellValue(isIncome ? 'Pemasukan' : 'Pengeluaran'),
        style: isIncome ? incomeStyle : expenseStyle,
      );
      _setCell(
        sheet,
        4,
        row,
        TextCellValue(tx.note.isEmpty ? '-' : tx.note),
      );
      _setCell(
        sheet,
        5,
        row,
        DoubleCellValue(isIncome ? tx.amount : -tx.amount),
        style: isIncome ? incomeStyle : expenseStyle,
      );
    }

    // Total row
    final totalRow = transactions.length + 2;
    final totalCell = sheet.cell(
      CellIndex.indexByColumnRow(columnIndex: 4, rowIndex: totalRow),
    );
    totalCell.value = const TextCellValue('TOTAL');
    totalCell.cellStyle = CellStyle(bold: true);

    final totalAmountCell = sheet.cell(
      CellIndex.indexByColumnRow(columnIndex: 5, rowIndex: totalRow),
    );
    totalAmountCell.value = DoubleCellValue(
      summary.totalIncome - summary.totalExpense,
    );
    totalAmountCell.cellStyle = CellStyle(bold: true);
  }

  /// Membangun sheet 'Ringkasan' di Excel.
  void _buildSummarySheet(
    Excel excel,
    FinancialSummary summary,
    String period,
  ) {
    final sheet = excel['Ringkasan'];

    final headerStyle = CellStyle(
      bold: true,
      backgroundColorHex: ExcelColor.fromHexString('#2563EB'),
      fontColorHex: ExcelColor.fromHexString('#FFFFFF'),
    );

    final labelStyle = CellStyle(bold: true);

    // Title
    _setCell(sheet, 0, 0, TextCellValue('LAPORAN KEUANGAN FINTRACK'));
    _setCell(sheet, 0, 1, TextCellValue('Periode: $period'));

    // Ringkasan Utama
    _setCell(sheet, 0, 3, TextCellValue('RINGKASAN'), style: headerStyle);
    _setCell(sheet, 1, 3, TextCellValue('NOMINAL'), style: headerStyle);

    _setCell(sheet, 0, 4, TextCellValue('Total Pemasukan'), style: labelStyle);
    _setCell(sheet, 1, 4, DoubleCellValue(summary.totalIncome));

    _setCell(sheet, 0, 5, TextCellValue('Total Pengeluaran'),
        style: labelStyle);
    _setCell(sheet, 1, 5, DoubleCellValue(summary.totalExpense));

    _setCell(sheet, 0, 6, TextCellValue('Saldo Bersih'), style: labelStyle);
    _setCell(sheet, 1, 6, DoubleCellValue(summary.balance));

    // Pengeluaran per Kategori
    _setCell(sheet, 0, 8, TextCellValue('PENGELUARAN PER KATEGORI'),
        style: headerStyle);
    _setCell(sheet, 1, 8, TextCellValue('NOMINAL'), style: headerStyle);
    _setCell(sheet, 2, 8, TextCellValue('PERSENTASE'), style: headerStyle);

    int row = 9;
    for (final entry in summary.expenseByCategory.entries) {
      final percentage = summary.totalExpense > 0
          ? (entry.value / summary.totalExpense * 100)
          : 0.0;

      _setCell(sheet, 0, row, TextCellValue(entry.key));
      _setCell(sheet, 1, row, DoubleCellValue(entry.value));
      _setCell(
        sheet,
        2,
        row,
        TextCellValue('${percentage.toStringAsFixed(1)}%'),
      );
      row++;
    }

    // Column widths
    sheet.setColumnWidth(0, 25);
    sheet.setColumnWidth(1, 18);
    sheet.setColumnWidth(2, 12);
  }

  void _setCell(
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
    if (style != null) cell.cellStyle = style;
  }
}

// Helper extension untuk pw.Expanded
extension _ExpandedHelper on pw.Widget {
  pw.Expanded get expanded => pw.Expanded(child: this);
}

extension IntExtension on int {
  pw.Expanded get expanded => pw.Expanded(flex: this, child: pw.SizedBox());
}
