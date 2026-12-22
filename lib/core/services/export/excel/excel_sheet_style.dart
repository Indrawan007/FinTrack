import 'package:excel/excel.dart';

/// Palet warna & helper cell yang dipakai bersama kedua sheet Excel.
///
/// Warnanya sengaja sama dengan palet PDF (`pdf_report_builder.dart`) supaya
/// dokumen ekspor terlihat satu keluarga.
abstract class ExcelSheetStyle {
  static final primary = ExcelColor.fromHexString('#2563EB');
  static final income = ExcelColor.fromHexString('#10B981');
  static final expense = ExcelColor.fromHexString('#EF4444');
  static final dark = ExcelColor.fromHexString('#1E293B');
  static final white = ExcelColor.fromHexString('#FFFFFF');
  static final labelBackground = ExcelColor.fromHexString('#F1F5F9');

  /// Header tabel: teks putih tebal di atas warna primary.
  static CellStyle header() => CellStyle(
        bold: true,
        horizontalAlign: HorizontalAlign.Center,
        backgroundColorHex: primary,
        fontColorHex: white,
      );

  /// Judul besar (dipakai sheet ringkasan).
  static CellStyle title() => CellStyle(
        bold: true,
        fontSize: 16,
        fontColorHex: dark,
      );

  /// Label tebal tanpa warna.
  static CellStyle label() => CellStyle(bold: true);

  /// Angka tebal berwarna (pemasukan/pengeluaran).
  static CellStyle amount(ExcelColor color) => CellStyle(
        bold: true,
        fontColorHex: color,
      );

  /// Mengisi nilai (dan opsional style) satu cell.
  static void set(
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
