import 'package:fintrack/data/database/migrations/budgets_v3_migration.dart';
import 'package:fintrack/data/database/schema.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../../daos/dao_test_helper.dart';

/// Skema `budgets` versi v2 (month/year) seperti di database lama.
const String _legacyBudgetsTable = '''
  CREATE TABLE budgets (
    id TEXT PRIMARY KEY,
    category_id TEXT NOT NULL,
    limit_amount INTEGER NOT NULL,
    month INTEGER,
    year INTEGER,
    created_at TEXT
  )
''';

Future<Database> openDatabase() =>
    databaseFactoryFfi.openDatabase(inMemoryDatabasePath);

Future<Set<String>> columnsOf(Database db, String table) async {
  final rows = await db.rawQuery('PRAGMA table_info($table)');
  return rows.map((row) => row['name'] as String).toSet();
}

Future<Set<String>> indexNames(Database db) async {
  final rows = await db.rawQuery(
    "SELECT name FROM sqlite_master WHERE type='index'",
  );
  return rows.map((row) => row['name'] as String).toSet();
}

Future<bool> tableExists(Database db, String table) async {
  final rows = await db.rawQuery(
    "SELECT name FROM sqlite_master WHERE type='table' AND name=?",
    [table],
  );
  return rows.isNotEmpty;
}

void main() {
  late Database db;

  setUpAll(initDaoTestDatabase);

  setUp(() async {
    db = await openDatabase();
  });

  tearDown(() async {
    await db.close();
  });

  test('tabel budgets belum ada → dibuatkan skema v3', () async {
    await BudgetsV3Migration.run(db);

    expect(await columnsOf(db, 'budgets'), contains('start_date'));
    expect(await columnsOf(db, 'budgets'), contains('end_date'));
    expect(await db.query('budgets'), isEmpty);
  });

  test('tabel yang sudah v3 tidak diubah', () async {
    await DatabaseSchema.createBudgetsTableV3(db);
    await db.insert('budgets', {
      'id': 'b1',
      'category_id': 'cat-food',
      'limit_amount': 500000,
      'start_date': '2024-05-01T00:00:00.000',
      'end_date': '2024-05-31T23:59:59.000',
      'created_at': '2024-05-01T00:00:00.000',
    });

    await BudgetsV3Migration.run(db);

    final rows = await db.query('budgets');
    expect(rows, hasLength(1));
    expect(rows.single['id'], 'b1');
    expect(await tableExists(db, BudgetsV3Migration.backupTable), isFalse);
  });

  test('data v2 dikonversi jadi rentang tanggal sebulan', () async {
    await db.execute(_legacyBudgetsTable);
    await db.insert('budgets', {
      'id': 'b1',
      'category_id': 'cat-food',
      'limit_amount': 500000,
      'month': 5,
      'year': 2024,
      'created_at': '2024-05-01T07:00:00.000',
    });
    // Baris tanpa month/year dilewati.
    await db.insert('budgets', {
      'id': 'b2',
      'category_id': 'cat-food',
      'limit_amount': 100000,
    });

    await BudgetsV3Migration.run(db);

    final rows = await db.query('budgets');
    expect(rows, hasLength(1));

    final migrated = rows.single;
    expect(migrated['id'], 'b1');
    expect(migrated['category_id'], 'cat-food');
    expect(migrated['limit_amount'], 500000);
    expect(migrated['start_date'], '2024-05-01T00:00:00.000');
    expect(migrated['end_date'], '2024-05-31T23:59:59.000');
    expect(migrated['is_archived'], 0);
    expect(migrated['created_at'], '2024-05-01T07:00:00.000');

    // Cadangan dihapus setelah data benar-benar pindah.
    expect(await tableExists(db, BudgetsV3Migration.backupTable), isFalse);
  });

  test('membuat index tanggal dan arsip', () async {
    await db.execute(_legacyBudgetsTable);

    await BudgetsV3Migration.run(db);

    expect(
      await indexNames(db),
      containsAll(['idx_budgets_dates', 'idx_budgets_archived']),
    );
  });

  test('migrasi gagal menyisakan data lama di tabel cadangan', () async {
    await db.execute(_legacyBudgetsTable);
    // `limit_amount` v3 punya CHECK(limit_amount > 0), jadi baris ini
    // menggagalkan langkah penyalinan.
    await db.insert('budgets', {
      'id': 'b1',
      'category_id': 'cat-food',
      'limit_amount': -5000,
      'month': 5,
      'year': 2024,
      'created_at': '2024-05-01T07:00:00.000',
    });

    await BudgetsV3Migration.run(db);

    // Data lama tetap ada dan bisa diselamatkan manual.
    expect(await tableExists(db, BudgetsV3Migration.backupTable), isTrue);
    final backup = await db.query(BudgetsV3Migration.backupTable);
    expect(backup, hasLength(1));
    expect(backup.single['id'], 'b1');
    expect(backup.single['limit_amount'], -5000);
    expect(backup.single['month'], 5);
    expect(backup.single['year'], 2024);

    // Aplikasi tetap bisa jalan: tabel v3 kosong plus index lengkap.
    expect(await columnsOf(db, 'budgets'), contains('start_date'));
    expect(await db.query('budgets'), isEmpty);
    expect(
      await indexNames(db),
      containsAll(['idx_budgets_dates', 'idx_budgets_archived']),
    );
  });

  test('migrasi gagal dengan cadangan lama tidak membuang data v2', () async {
    // Kasus terburuk audit E15: nama cadangan sudah dipakai (rename pertama
    // gagal) DAN penyalinan data gagal. Dulu tabel v2 langsung di-DROP,
    // sehingga satu-satunya salinan data user hilang.
    await db.execute(
      'CREATE TABLE ${BudgetsV3Migration.backupTable} '
      '(id TEXT, category_id TEXT, limit_amount INTEGER, month INTEGER, '
      'year INTEGER, created_at TEXT)',
    );
    await db.insert(BudgetsV3Migration.backupTable, {
      'id': 'lama',
      'category_id': 'cat-food',
      'limit_amount': 100000,
      'month': 4,
      'year': 2024,
    });
    await db.execute(_legacyBudgetsTable);
    await db.insert('budgets', {
      'id': 'b1',
      'category_id': 'cat-food',
      // CHECK(limit_amount > 0) di tabel v3 menggagalkan penyalinan.
      'limit_amount': -5000,
      'month': 5,
      'year': 2024,
      'created_at': '2024-05-01T07:00:00.000',
    });

    await BudgetsV3Migration.run(db);

    // Aplikasi tetap terbuka dengan tabel v3 kosong…
    expect(await columnsOf(db, 'budgets'), contains('start_date'));
    expect(await db.query('budgets'), isEmpty);
    // …cadangan lama tidak tersentuh…
    final backup = await db.query(BudgetsV3Migration.backupTable);
    expect(backup.single['id'], 'lama');
    // …dan data v2 diselamatkan di cadangan bercap waktu, bukan dibuang.
    final tables = await db.rawQuery(
      "SELECT name FROM sqlite_master WHERE type='table' "
      "AND name LIKE '${BudgetsV3Migration.backupTable}_%'",
    );
    expect(tables, hasLength(1));

    final rescued = await db.query(tables.single['name'] as String);
    expect(rescued.single['id'], 'b1');
    expect(rescued.single['month'], 5);
  });

  test('cadangan dari percobaan sebelumnya tidak menimpa alur', () async {
    // Simulasi migrasi gagal sebelumnya: cadangan sudah ada, tabel v2 masih
    // utuh karena belum pernah diproses.
    await db.execute(
      'CREATE TABLE ${BudgetsV3Migration.backupTable} '
      '(id TEXT, category_id TEXT, limit_amount INTEGER, month INTEGER, '
      'year INTEGER, created_at TEXT)',
    );
    await db.insert(BudgetsV3Migration.backupTable, {
      'id': 'lama',
      'category_id': 'cat-food',
      'limit_amount': 100000,
      'month': 4,
      'year': 2024,
    });
    await db.execute(_legacyBudgetsTable);
    await db.insert('budgets', {
      'id': 'b1',
      'category_id': 'cat-food',
      'limit_amount': 200000,
      'month': 5,
      'year': 2024,
      'created_at': '2024-05-01T07:00:00.000',
    });

    // Rename gagal karena nama cadangan sudah dipakai: data tabel v2 tetap
    // termigrasi (dibaca sebelum tabel disentuh) dan cadangan lama tidak
    // ditimpa maupun dihapus.
    await BudgetsV3Migration.run(db);

    final rows = await db.query('budgets');
    expect(rows, hasLength(1));
    expect(rows.single['id'], 'b1');
    expect(rows.single['start_date'], '2024-05-01T00:00:00.000');

    final backup = await db.query(BudgetsV3Migration.backupTable);
    expect(backup.single['id'], 'lama');
  });

  test('dipanggil dua kali tetap aman', () async {
    await db.execute(_legacyBudgetsTable);
    await db.insert('budgets', {
      'id': 'b1',
      'category_id': 'cat-food',
      'limit_amount': 500000,
      'month': 5,
      'year': 2024,
      'created_at': '2024-05-01T07:00:00.000',
    });

    await BudgetsV3Migration.run(db);
    await BudgetsV3Migration.run(db);

    expect(await db.query('budgets'), hasLength(1));
  });
}
