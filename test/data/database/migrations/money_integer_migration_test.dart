import 'package:fintrack/data/database/migrations/money_integer_migration.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../../daos/dao_test_helper.dart';

/// Tabel `transactions` versi v3: `amount` masih REAL.
const String _legacyTransactions = '''
  CREATE TABLE transactions (
    id TEXT PRIMARY KEY,
    amount REAL NOT NULL CHECK(amount > 0),
    type TEXT NOT NULL CHECK(type IN ('income', 'expense')),
    category_id TEXT NOT NULL,
    note TEXT,
    date TEXT NOT NULL,
    created_at TEXT NOT NULL
  )
''';

/// Tabel `budgets` versi v3: `limit_amount` masih REAL.
const String _legacyBudgets = '''
  CREATE TABLE budgets (
    id TEXT PRIMARY KEY,
    category_id TEXT NOT NULL,
    limit_amount REAL NOT NULL CHECK(limit_amount > 0),
    start_date TEXT NOT NULL,
    end_date TEXT NOT NULL,
    is_archived INTEGER NOT NULL DEFAULT 0,
    created_at TEXT NOT NULL
  )
''';

Future<Database> openDatabase() =>
    databaseFactoryFfi.openDatabase(inMemoryDatabasePath);

Future<String> columnType(Database db, String table, String column) async {
  final rows = await db.rawQuery('PRAGMA table_info($table)');
  final match = rows.firstWhere((row) => row['name'] == column);
  return (match['type'] as String).toUpperCase();
}

Future<bool> tableExists(Database db, String table) async {
  final rows = await db.rawQuery(
    "SELECT name FROM sqlite_master WHERE type='table' AND name=?",
    [table],
  );
  return rows.isNotEmpty;
}

Future<Set<String>> indexNames(Database db) async {
  final rows = await db.rawQuery(
    "SELECT name FROM sqlite_master WHERE type='index' AND name NOT LIKE 'sqlite_%'",
  );
  return rows.map((row) => row['name'] as String).toSet();
}

void main() {
  late Database db;

  setUpAll(initDaoTestDatabase);

  setUp(() async {
    db = await openDatabase();
    await db.execute(_legacyTransactions);
    await db.execute(_legacyBudgets);
  });

  tearDown(() async {
    await db.close();
  });

  test('amount & limit_amount REAL dibulatkan ke INTEGER', () async {
    await db.insert('transactions', {
      'id': 'tx-1',
      'amount': 1500.6,
      'type': 'expense',
      'category_id': 'cat-1',
      'note': null,
      'date': '2026-12-01T00:00:00.000',
      'created_at': '2026-12-01T00:00:00.000',
    });
    await db.insert('budgets', {
      'id': 'bd-1',
      'category_id': 'cat-1',
      'limit_amount': 250000.75,
      'start_date': '2026-12-01T00:00:00.000',
      'end_date': '2026-12-31T00:00:00.000',
      'created_at': '2026-12-01T00:00:00.000',
    });

    await MoneyIntegerMigration.run(db);

    expect(await columnType(db, 'transactions', 'amount'), 'INTEGER');
    expect(await columnType(db, 'budgets', 'limit_amount'), 'INTEGER');

    final tx = await db.query('transactions');
    expect(tx, hasLength(1));
    expect(tx.first['amount'], 1501);
    // note NULL lama dinormalkan jadi string kosong.
    expect(tx.first['note'], '');

    final budget = await db.query('budgets');
    expect(budget.single['limit_amount'], 250001);

    // Indeks dibuat ulang setelah tabel dibangun ulang.
    final indexNamesAfter = await indexNames(db);
    expect(indexNamesAfter, contains('idx_transactions_date'));
    expect(indexNamesAfter, contains('idx_transactions_type'));
    expect(indexNamesAfter, contains('idx_transactions_category'));
    expect(indexNamesAfter, contains('idx_budgets_dates'));
    expect(indexNamesAfter, contains('idx_budgets_archived'));
  });

  test('baris yang dibulatkan jadi 0 dilewati dan tabel lama disimpan',
      () async {
    await db.insert('transactions', {
      'id': 'tx-kecil',
      'amount': 0.4,
      'type': 'expense',
      'category_id': 'cat-1',
      'date': '2026-12-01T00:00:00.000',
      'created_at': '2026-12-01T00:00:00.000',
    });

    await MoneyIntegerMigration.run(db);

    expect(await db.query('transactions'), isEmpty);
    // Data asli tetap bisa diperiksa manual di tabel arsip.
    expect(await tableExists(db, 'transactions_v3'), isTrue);
    final arsip = await db.query('transactions_v3');
    expect(arsip.single['note'], isNull);
  });

  test('kolom sudah INTEGER tidak dimigrasi ulang', () async {
    await db.execute('DROP TABLE transactions');
    await db.execute('DROP TABLE budgets');
    await db.execute(
      'CREATE TABLE transactions (id TEXT PRIMARY KEY, amount INTEGER NOT NULL,'
      " type TEXT NOT NULL, category_id TEXT NOT NULL, note TEXT DEFAULT '',"
      ' date TEXT NOT NULL, created_at TEXT NOT NULL)',
    );
    await db.execute(
      'CREATE TABLE budgets (id TEXT PRIMARY KEY, category_id TEXT NOT NULL,'
      ' limit_amount INTEGER NOT NULL, start_date TEXT NOT NULL,'
      ' end_date TEXT NOT NULL, is_archived INTEGER NOT NULL DEFAULT 0,'
      ' created_at TEXT NOT NULL)',
    );
    await db.insert('transactions', {
      'id': 'tx-1',
      'amount': 1000,
      'type': 'expense',
      'category_id': 'cat-1',
      'date': '2026-12-01T00:00:00.000',
      'created_at': '2026-12-01T00:00:00.000',
    });

    await MoneyIntegerMigration.run(db);

    expect(await tableExists(db, 'transactions_v3'), isFalse);
    expect(await db.query('transactions'), hasLength(1));
  });

  test('migrasi gagal meninggalkan tabel v4 kosong yang sehat', () async {
    // Kolom `type` tidak ada → penyalinan data gagal di tengah jalan.
    await db.execute('DROP TABLE transactions');
    await db.execute('''
      CREATE TABLE transactions (
        id TEXT PRIMARY KEY,
        amount REAL NOT NULL,
        category_id TEXT NOT NULL,
        note TEXT,
        date TEXT NOT NULL,
        created_at TEXT NOT NULL
      )
    ''');
    await db.insert('transactions', {
      'id': 'tx-1',
      'amount': 10.4,
      'category_id': 'cat-1',
      'date': '2026-12-01T00:00:00.000',
      'created_at': '2026-12-01T00:00:00.000',
    });

    await MoneyIntegerMigration.run(db);

    // Aplikasi tetap bisa dibuka: tabel v4 kosong dengan skema final.
    expect(await tableExists(db, 'transactions_v4'), isFalse);
    expect(await columnType(db, 'transactions', 'amount'), 'INTEGER');
    expect(await db.query('transactions'), isEmpty);
    expect(await columnType(db, 'budgets', 'limit_amount'), 'INTEGER');
  });
}
