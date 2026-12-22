import 'dart:io';

import 'package:fintrack/core/constants/app_enums.dart';
import 'package:fintrack/core/constants/export_strings.dart';
import 'package:fintrack/core/services/export_service.dart';
import 'package:fintrack/domain/entities/transaction_entity.dart';
import 'package:fintrack/domain/usecases/get_summary.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

/// Test alur ekspor: dokumen dibuat, ditulis ke folder sementara, lalu
/// dibagikan lewat share sheet.
///
/// Folder sementara dan share sheet diganti lewat konstruktor, jadi test ini
/// tidak menyentuh platform channel.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDir;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('fintrack_export');
  });

  tearDown(() async {
    if (tempDir.existsSync()) await tempDir.delete(recursive: true);
  });

  final when = DateTime(2026, 12, 20, 10, 30);
  final transactions = [
    TransactionEntity(
      id: 't1',
      amount: 1500000,
      type: TransactionType.income,
      categoryId: 'gaji',
      categoryName: 'Gaji',
      note: 'Gaji Desember',
      date: when,
      createdAt: when,
    ),
    TransactionEntity(
      id: 't2',
      amount: 500000,
      type: TransactionType.expense,
      categoryId: 'makanan',
      categoryName: 'Makanan',
      note: 'Belanja',
      date: when,
      createdAt: when,
    ),
  ];

  const summary = FinancialSummary(
    totalIncome: 1500000,
    totalExpense: 500000,
    balance: 1000000,
    expenseByCategory: {'Makanan': 500000},
  );

  /// Service dengan folder sementara & share sheet palsu.
  ///
  /// [shared] mengumpulkan `(path, subject, text)` tiap pemanggilan.
  ExportService buildService(List<(String, String?, String?)> shared) {
    return ExportService(
      temporaryDirectory: () async => tempDir,
      shareFile: (path, {subject, text}) async {
        shared.add((path, subject, text));
      },
    );
  }

  test('exportToExcel menulis .xlsx dan membagikannya', () async {
    final shared = <(String, String?, String?)>[];

    await buildService(shared).exportToExcel(
      transactions: transactions,
      summary: summary,
      period: 'Desember 2026',
    );

    expect(shared, hasLength(1));
    final (path, subject, text) = shared.single;

    // Spasi pada periode diganti `_`, ekstensi sesuai format.
    expect(p.basename(path), 'FinTrack_Laporan_Desember_2026.xlsx');
    expect(p.dirname(path), tempDir.path);
    expect(subject, ExportStrings.shareExcelSubject('Desember 2026'));
    expect(text, ExportStrings.shareExcelText('Desember 2026'));

    final file = File(path);
    expect(file.existsSync(), isTrue);
    // File .xlsx adalah arsip ZIP: diawali "PK".
    final header = await file.openRead(0, 2).first;
    expect(String.fromCharCodes(header), 'PK');
  });

  test('exportToPdf menulis .pdf dan membagikannya', () async {
    final shared = <(String, String?, String?)>[];

    await buildService(shared).exportToPdf(
      transactions: transactions,
      summary: summary,
      period: 'Desember 2026',
    );

    expect(shared, hasLength(1));
    final (path, subject, text) = shared.single;

    expect(p.basename(path), 'FinTrack_Laporan_Desember_2026.pdf');
    expect(subject, ExportStrings.sharePdfSubject('Desember 2026'));
    expect(text, ExportStrings.sharePdfText('Desember 2026'));

    final file = File(path);
    expect(file.existsSync(), isTrue);
    final header = await file.openRead(0, 5).first;
    expect(String.fromCharCodes(header), '%PDF-');
  });
}
