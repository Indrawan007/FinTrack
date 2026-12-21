import 'dart:io';

import 'package:excel/excel.dart';
import 'package:fintrack/core/constants/app_enums.dart';
import 'package:fintrack/domain/usecases/get_summary.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';

import '../../domain/entities/transaction_entity.dart';

/// Service untuk mengekspor data ke format PDF dan Excel.
///
/// Mendukung dua format:
/// - [exportToPdf] : Laporan visual siap cetak
/// - [exportToExcel]: Spreadsheet untuk analisis lebih lanjut
class ExportService {
  // === PDF Color Palette ===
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

  // ============================================================
  // PUBLIC: PDF EXPORT
  // ============================================================

  /// Mengekspor laporan keuangan ke format PDF.
  ///
  /// Membuat dokumen PDF dengan:
  /// - Header berisi nama app dan periode
  /// - Kartu ringkasan (income, expense, balance)
  /// - Tabel lengkap semua transaksi
  /// - Footer otomatis
  ///
  /// [transactions] : Daftar transaksi yang diekspor
  /// [summary]      : Ringkasan keuangan (total & per kategori)
  /// [period]       : Label periode, e.g. "Januari 2024"
  Future<void> exportToPdf({
    required List<TransactionEntity> transactions,
    required FinancialSummary summary,
    required String period,
  }) async {
    // Load font Google (Inter)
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
        footer: (context) => _buildPdfFooter(context),
        build: (context) => [
          _buildPdfHeader(period),
          pw.SizedBox(height: 24),
          _buildPdfSummary(summary), // ✅ Passing summary
          pw.SizedBox(height: 24),
          _buildPdfTransactionTable(transactions),
        ],
      ),
    );

    // Simpan ke temporary directory
    final tempDir = await getTemporaryDirectory();
    final safeperiod = period.replaceAll(' ', '_');
    final fileName = 'FinTrack_Laporan_$safeperiod.pdf';
    final file = File('${tempDir.path}/$fileName');
    await file.writeAsBytes(await pdf.save());

    // Bagikan file
    await Share.shareXFiles(
      [XFile(file.path)],
      subject: 'Laporan Keuangan FinTrack - $period',
      text: 'Laporan keuangan FinTrack periode $period.',
    );
  }

  // ============================================================
  // PRIVATE: PDF BUILDERS
  // ============================================================

  /// Membangun header halaman PDF.
  pw.Widget _buildPdfHeader(String period) {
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
          // Kiri: Nama app
          pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(
                'FinTrack',
                style: pw.TextStyle(
                  color: PdfColors.white,
                  fontSize: 26,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              pw.SizedBox(height: 4),
              pw.Text(
                'Laporan Keuangan',
                style: const pw.TextStyle(
                  color: PdfColors.white,
                  fontSize: 13,
                ),
              ),
            ],
          ),
          // Kanan: Periode & tanggal cetak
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
                'Dicetak: ${_dateTimeFormat.format(DateTime.now())}',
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

  /// Membangun section ringkasan keuangan (3 kartu).
  ///
  /// Menerima [summary] sebagai parameter untuk menghindari
  /// ketergantungan pada variabel luar (closure).
  pw.Widget _buildPdfSummary(FinancialSummary summary) {
    return pw.Row(
      children: [
        pw.Expanded(
          child: _buildPdfSummaryCard(
            label: 'Total Pemasukan',
            amount: summary.totalIncome,
            color: _incomeColor,
          ),
        ),
        pw.SizedBox(width: 12),
        pw.Expanded(
          child: _buildPdfSummaryCard(
            label: 'Total Pengeluaran',
            amount: summary.totalExpense,
            color: _expenseColor,
          ),
        ),
        pw.SizedBox(width: 12),
        pw.Expanded(
          child: _buildPdfSummaryCard(
            label: 'Saldo Bersih',
            amount: summary.balance,
            color: summary.balance >= 0 ? _incomeColor : _expenseColor,
          ),
        ),
      ],
    );
  }

  /// Membangun satu kartu ringkasan PDF.
  pw.Widget _buildPdfSummaryCard({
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

  /// Membangun tabel transaksi lengkap di PDF.
  pw.Widget _buildPdfTransactionTable(List<TransactionEntity> transactions) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        // Section title
        pw.Text(
          'Daftar Transaksi (${transactions.length} transaksi)',
          style: pw.TextStyle(
            fontSize: 15,
            fontWeight: pw.FontWeight.bold,
            color: _textPrimary,
          ),
        ),
        pw.SizedBox(height: 12),

        // Tabel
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
            // ── Header ──
            pw.TableRow(
              decoration: pw.BoxDecoration(color: _primaryColor),
              children: [
                _pdfHeaderCell('No'),
                _pdfHeaderCell('Tanggal'),
                _pdfHeaderCell('Kategori'),
                _pdfHeaderCell('Catatan'),
                _pdfHeaderCell('Jenis'),
                _pdfHeaderCell('Jumlah'),
              ],
            ),

            // ── Data Rows ──
            ...transactions.asMap().entries.map((entry) {
              final index = entry.key;
              final tx = entry.value;
              final isIncome = tx.type == TransactionType.income;
              final amountColor = isIncome ? _incomeColor : _expenseColor;
              final rowBg = index.isEven ? _lightGray : PdfColors.white;

              return pw.TableRow(
                decoration: pw.BoxDecoration(color: rowBg),
                children: [
                  _pdfDataCell('${index + 1}'),
                  _pdfDataCell(_dateFormat.format(tx.date)),
                  _pdfDataCell(tx.categoryName ?? '-'),
                  _pdfDataCell(tx.note.isEmpty ? '-' : tx.note),
                  _pdfDataCell(
                    isIncome ? 'Masuk' : 'Keluar',
                    textColor: amountColor,
                  ),
                  _pdfDataCell(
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

  /// Membangun footer halaman PDF dengan nomor halaman.
  pw.Widget _buildPdfFooter(pw.Context context) {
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
            'FinTrack - Laporan Keuangan Offline',
            style: const pw.TextStyle(color: PdfColors.grey, fontSize: 9),
          ),
          pw.Text(
            'Halaman ${context.pageNumber} dari ${context.pagesCount}',
            style: const pw.TextStyle(color: PdfColors.grey, fontSize: 9),
          ),
        ],
      ),
    );
  }

  /// Cell header tabel PDF.
  pw.Widget _pdfHeaderCell(String text) {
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

  /// Cell data tabel PDF.
  pw.Widget _pdfDataCell(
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

  // ============================================================
  // PUBLIC: EXCEL EXPORT
  // ============================================================

  /// Mengekspor data transaksi ke format Excel (.xlsx).
  ///
  /// Struktur workbook:
  /// - Sheet **"Transaksi"** : Semua data transaksi dengan format
  /// - Sheet **"Ringkasan"**  : Agregasi per kategori & overview
  ///
  /// [transactions] : Daftar transaksi
  /// [summary]      : Ringkasan keuangan
  /// [period]       : Label periode laporan
  Future<void> exportToExcel({
    required List<TransactionEntity> transactions,
    required FinancialSummary summary,
    required String period,
  }) async {
    final excel = Excel.createExcel();

    // Hapus sheet default yang dibuat otomatis
    excel.delete('Sheet1');

    // ── Buat sheet-sheet ──
    _buildTransactionSheet(
      excel: excel,
      transactions: transactions,
      summary: summary, // ✅ Passing summary
    );
    _buildSummarySheet(
      excel: excel,
      summary: summary, // ✅ Passing summary
      period: period,
    );

    // Simpan ke file
    final tempDir = await getTemporaryDirectory();
    final safePeriod = period.replaceAll(' ', '_');
    final fileName = 'FinTrack_Laporan_$safePeriod.xlsx';
    final file = File('${tempDir.path}/$fileName');

    final bytes = excel.save();
    if (bytes == null) {
      throw Exception('Gagal menyimpan file Excel');
    }
    await file.writeAsBytes(bytes);

    // Bagikan file
    await Share.shareXFiles(
      [XFile(file.path)],
      subject: 'Laporan Keuangan FinTrack - $period',
      text: 'Data transaksi FinTrack periode $period.',
    );
  }

  // ============================================================
  // PRIVATE: EXCEL BUILDERS
  // ============================================================

  /// Membangun sheet "Transaksi" berisi semua data transaksi.
  ///
  /// Menerima [summary] sebagai parameter eksplisit untuk
  /// menghitung baris total di bagian bawah tabel.
  void _buildTransactionSheet({
    required Excel excel,
    required List<TransactionEntity> transactions,
    required FinancialSummary summary, // ✅ Parameter eksplisit
  }) {
    final sheet = excel['Transaksi'];

    // ── Cell Styles ──
    final headerStyle = CellStyle(
      bold: true,
      horizontalAlign: HorizontalAlign.Center,
      backgroundColorHex: ExcelColor.fromHexString('#2563EB'),
      fontColorHex: ExcelColor.fromHexString('#FFFFFF'),
    );
    final totalLabelStyle = CellStyle(
      bold: true,
      backgroundColorHex: ExcelColor.fromHexString('#F1F5F9'),
    );
    final incomeTotalStyle = CellStyle(
      bold: true,
      fontColorHex: ExcelColor.fromHexString('#10B981'),
    );
    final expenseTotalStyle = CellStyle(
      bold: true,
      fontColorHex: ExcelColor.fromHexString('#EF4444'),
    );
    final incomeRowStyle = CellStyle(
      fontColorHex: ExcelColor.fromHexString('#10B981'),
    );
    final expenseRowStyle = CellStyle(
      fontColorHex: ExcelColor.fromHexString('#EF4444'),
    );

    // ── Header Row (Row 0) ──
    const headers = [
      'No',
      'Tanggal',
      'Kategori',
      'Jenis',
      'Catatan',
      'Jumlah (Rp)'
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
        TextCellValue(isIncome ? 'Pemasukan' : 'Pengeluaran'),
        style: rowStyle,
      );
      _setCellValue(
        sheet,
        4,
        row,
        TextCellValue(tx.note.isEmpty ? '-' : tx.note),
      );
      _setCellValue(
        sheet, 5, row,
        // Income positif, expense negatif untuk kalkulasi Excel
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
      TextCellValue('TOTAL PEMASUKAN'),
      style: totalLabelStyle,
    );
    _setCellValue(
      sheet, 5, totalRow,
      DoubleCellValue(summary.totalIncome.toDouble()), // ✅ Gunakan parameter summary
      style: incomeTotalStyle,
    );

    _setCellValue(
      sheet,
      4,
      totalRow + 1,
      TextCellValue('TOTAL PENGELUARAN'),
      style: totalLabelStyle,
    );
    _setCellValue(
      sheet, 5, totalRow + 1,
      DoubleCellValue(summary.totalExpense.toDouble()), // ✅ Gunakan parameter summary
      style: expenseTotalStyle,
    );

    _setCellValue(
      sheet,
      4,
      totalRow + 2,
      TextCellValue('SALDO BERSIH'),
      style: totalLabelStyle,
    );

    final balanceStyle = CellStyle(
      bold: true,
      fontColorHex: ExcelColor.fromHexString(
        summary.balance >= 0 ? '#10B981' : '#EF4444',
      ),
    );
    _setCellValue(
      sheet, 5, totalRow + 2,
      DoubleCellValue(summary.balance.toDouble()), // ✅ Gunakan parameter summary
      style: balanceStyle,
    );
  }

  /// Membangun sheet "Ringkasan" berisi agregasi keuangan.
  ///
  /// [summary] diterima sebagai parameter eksplisit,
  /// bukan diakses dari scope luar (clean code).
  void _buildSummarySheet({
    required Excel excel,
    required FinancialSummary summary, // ✅ FIX: Parameter eksplisit
    required String period,
  }) {
    final sheet = excel['Ringkasan'];

    // ── Styles ──
    final titleStyle = CellStyle(
      bold: true,
      fontSize: 16,
      fontColorHex: ExcelColor.fromHexString('#1E293B'),
    );
    final sectionHeaderStyle = CellStyle(
      bold: true,
      backgroundColorHex: ExcelColor.fromHexString('#2563EB'),
      fontColorHex: ExcelColor.fromHexString('#FFFFFF'),
    );
    final labelStyle = CellStyle(bold: true);
    final incomeStyle = CellStyle(
      fontColorHex: ExcelColor.fromHexString('#10B981'),
      bold: true,
    );
    final expenseStyle = CellStyle(
      fontColorHex: ExcelColor.fromHexString('#EF4444'),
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
      TextCellValue('LAPORAN KEUANGAN FINTRACK'),
      style: titleStyle,
    );
    _setCellValue(sheet, 0, 1, TextCellValue('Periode: $period'));
    _setCellValue(
      sheet,
      0,
      2,
      TextCellValue('Dibuat: ${_dateTimeFormat.format(DateTime.now())}'),
    );

    // ── Section: Ringkasan Utama (baris 4-7) ──
    _setCellValue(sheet, 0, 4, TextCellValue('KETERANGAN'),
        style: sectionHeaderStyle);
    _setCellValue(sheet, 1, 4, TextCellValue('NOMINAL (Rp)'),
        style: sectionHeaderStyle);

    _setCellValue(sheet, 0, 5, TextCellValue('Total Pemasukan'),
        style: labelStyle);
    _setCellValue(
      sheet, 1, 5,
      DoubleCellValue(summary.totalIncome.toDouble()), // ✅ Gunakan parameter
      style: incomeStyle,
    );

    _setCellValue(sheet, 0, 6, TextCellValue('Total Pengeluaran'),
        style: labelStyle);
    _setCellValue(
      sheet, 1, 6,
      DoubleCellValue(summary.totalExpense.toDouble()), // ✅ Gunakan parameter
      style: expenseStyle,
    );

    _setCellValue(sheet, 0, 7, TextCellValue('Saldo Bersih'),
        style: labelStyle);
    final balanceStyle = CellStyle(
      bold: true,
      fontColorHex: ExcelColor.fromHexString(
        summary.balance >= 0 ? '#10B981' : '#EF4444',
      ),
    );
    _setCellValue(
      sheet, 1, 7,
      DoubleCellValue(summary.balance.toDouble()), // ✅ Gunakan parameter
      style: balanceStyle,
    );

    // ── Section: Pengeluaran per Kategori (mulai baris 9) ──
    _setCellValue(
      sheet,
      0,
      9,
      TextCellValue('KATEGORI PENGELUARAN'),
      style: sectionHeaderStyle,
    );
    _setCellValue(
      sheet,
      1,
      9,
      TextCellValue('NOMINAL (Rp)'),
      style: sectionHeaderStyle,
    );
    _setCellValue(
      sheet,
      2,
      9,
      TextCellValue('PERSENTASE'),
      style: sectionHeaderStyle,
    );

    // ── Data per Kategori ──
    int currentRow = 10;
    for (final entry in summary.expenseByCategory.entries) {
      final percentage = summary.totalExpense > 0 // ✅ Gunakan parameter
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
        TextCellValue('TOTAL'),
        style: CellStyle(bold: true),
      );
      _setCellValue(
        sheet, 1, currentRow + 1,
        DoubleCellValue(summary.totalExpense.toDouble()), // ✅ Gunakan parameter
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

  /// Helper untuk mengisi nilai cell Excel.
  ///
  /// Memisahkan logika set value & style agar tidak berulang.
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
