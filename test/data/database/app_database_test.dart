import 'dart:io';

import 'package:fintrack/data/database/app_database.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Helper: ambil nama tabel yang ada di database.
Future<Set<String>> _tableNames(Database db) async {
  final rows = await db.rawQuery(
    "SELECT name FROM sqlite_master WHERE type = 'table'",
  );
  return rows.map((row) => row['name'] as String).toSet();
}

/// Helper: ambil nama index yang ada di database.
Future<Set<String>> _indexNames(Database db) async {
  final rows = await db.rawQuery(
    "SELECT name FROM sqlite_master WHERE type = 'index'",
  );
  return rows.map((row) => row['name'] as String).toSet();
}

/// Helper: tipe kolom hasil `PRAGMA table_info`.
Future<String?> _columnType(Database db, String table, String column) async {
  final rows = await db.rawQuery('PRAGMA table_info($table)');
  for (final row in rows) {
    if (row['name'] == column) return row['type'] as String?;
  }
  return null;
}

/// Helper: buat database versi 3 (uang masih REAL) berisi data contoh.
///
/// Dipakai untuk menguji migrasi v3 → v4 tanpa harus menginstal app versi lama.
Future<void> _createLegacyV3Database(String path) async {
  final db = await databaseFactory.openDatabase(
    path,
    options: OpenDatabaseOptions(
      version: 3,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE categories (
            id TEXT PRIMARY KEY,
            name TEXT NOT NULL,
            icon TEXT NOT NULL,
            type TEXT NOT NULL CHECK(type IN ('income', 'expense')),
            created_at TEXT NOT NULL
          )
        ''');
        await db.execute('''
          CREATE TABLE transactions (
            id TEXT PRIMARY KEY,
            amount REAL NOT NULL CHECK(amount > 0),
            type TEXT NOT NULL CHECK(type IN ('income', 'expense')),
            category_id TEXT NOT NULL,
            note TEXT DEFAULT '',
            date TEXT NOT NULL,
            created_at TEXT NOT NULL,
            FOREIGN KEY (category_id) REFERENCES categories(id)
              ON DELETE RESTRICT
          )
        ''');
        await db.execute('''
          CREATE TABLE budgets (
            id TEXT PRIMARY KEY,
            category_id TEXT NOT NULL,
            limit_amount REAL NOT NULL CHECK(limit_amount > 0),
            start_date TEXT NOT NULL,
            end_date TEXT NOT NULL,
            is_archived INTEGER NOT NULL DEFAULT 0,
            created_at TEXT NOT NULL,
            FOREIGN KEY (category_id) REFERENCES categories(id)
              ON DELETE CASCADE
          )
        ''');
      },
    ),
  );

  await db.insert('categories', {
    'id': 'cat-food',
    'name': 'Makanan',
    'icon': 'restaurant',
    'type': 'expense',
    'created_at': '2024-01-01T00:00:00.000',
  });

  // t1 & t3 dibulatkan, t2 (0.4) dibuang karena jadi 0.
  for (final row in [
    {'id': 't1', 'amount': 1000.4, 'date': '2024-05-01T08:00:00.000'},
    {'id': 't2', 'amount': 0.4, 'date': '2024-05-02T08:00:00.000'},
    {'id': 't3', 'amount': 25000.6, 'date': '2024-05-03T08:00:00.000'},
  ]) {
    await db.insert('transactions', {
      'id': row['id'],
      'amount': row['amount'],
      'type': 'expense',
      'category_id': 'cat-food',
      'note': '',
      'date': row['date'],
      'created_at': row['date'],
    });
  }

  for (final row in [
    {'id': 'b1', 'limit_amount': 500000.5},
    {'id': 'b2', 'limit_amount': 0.2},
  ]) {
    await db.insert('budgets', {
      'id': row['id'],
      'category_id': 'cat-food',
      'limit_amount': row['limit_amount'],
      'start_date': '2024-05-01T00:00:00.000',
      'end_date': '2024-05-31T23:59:59.000',
      'is_archived': 0,
      'created_at': '2024-05-01T00:00:00.000',
    });
  }

  await db.close();
}

/// Helper: buat database versi 4 (uang INTEGER) berisi data anggaran dengan
/// bentuk lama — `end_date` di 00:00 hari terakhir dan sebagian sudah
/// terarsip terlalu awal.
///
/// Dipakai untuk menguji migrasi v4 -> v5.
Future<void> _createLegacyV4Database(
  String path, {
  required List<Map<String, Object?>> budgets,
}) async {
  final db = await databaseFactory.openDatabase(
    path,
    options: OpenDatabaseOptions(
      version: 4,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE categories (
            id TEXT PRIMARY KEY,
            name TEXT NOT NULL,
            icon TEXT NOT NULL,
            type TEXT NOT NULL CHECK(type IN ('income', 'expense')),
            created_at TEXT NOT NULL
          )
        ''');
        await db.execute('''
          CREATE TABLE transactions (
            id TEXT PRIMARY KEY,
            amount INTEGER NOT NULL CHECK(amount > 0),
            type TEXT NOT NULL CHECK(type IN ('income', 'expense')),
            category_id TEXT NOT NULL,
            note TEXT DEFAULT '',
            date TEXT NOT NULL,
            created_at TEXT NOT NULL,
            FOREIGN KEY (category_id) REFERENCES categories(id)
              ON DELETE RESTRICT
          )
        ''');
        await db.execute('''
          CREATE TABLE budgets (
            id TEXT PRIMARY KEY,
            category_id TEXT NOT NULL,
            limit_amount INTEGER NOT NULL CHECK(limit_amount > 0),
            start_date TEXT NOT NULL,
            end_date TEXT NOT NULL,
            is_archived INTEGER NOT NULL DEFAULT 0,
            created_at TEXT NOT NULL,
            FOREIGN KEY (category_id) REFERENCES categories(id)
              ON DELETE CASCADE
          )
        ''');
      },
    ),
  );

  await db.insert('categories', {
    'id': 'cat-food',
    'name': 'Makanan',
    'icon': 'restaurant',
    'type': 'expense',
    'created_at': '2024-01-01T00:00:00.000',
  });

  for (final row in budgets) {
    await db.insert('budgets', row);
  }

  await db.close();
}

void main() {
  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;

    // File database khusus isolate test ini supaya tidak bertabrakan dengan
    // file test DAO yang berjalan paralel.
    final dir = await Directory.systemTemp.createTemp('fintrack_db_test');
    AppDatabase.overrideDatabasePath(p.join(dir.path, 'fintrack_test.db'));
  });

  setUp(() async {
    await AppDatabase().deleteDatabase();
  });

  tearDown(() async {
    await AppDatabase().close();
  });

  group('koneksi', () {
    test('dua pemanggilan bersamaan berbagi satu instance', () async {
      // Proses buka disimpan sebagai Future: pemanggil kedua menunggu
      // proses yang sama, bukan membuka handle kedua.
      final hasil = await Future.wait([
        AppDatabase().database,
        AppDatabase().database,
      ]);

      expect(identical(hasil[0], hasil[1]), isTrue);
    });

    test('database versi lebih baru ditolak tanpa menghapus data', () async {
      final path = await AppDatabase.resolvePath();

      // File dari aplikasi versi lebih baru (skema v6).
      final newer = await databaseFactory.openDatabase(
        path,
        options: OpenDatabaseOptions(
          version: 6,
          onCreate: (db, _) async {
            await db.execute('CREATE TABLE penanda (id TEXT PRIMARY KEY)');
          },
        ),
      );
      await newer.close();

      // Aplikasi ini hanya mengenal v5 → harus menolak (bukan membuat
      // ulang database kosong).
      await expectLater(AppDatabase().database, throwsA(anything));

      final cek = await databaseFactory.openDatabase(
        path,
        options: OpenDatabaseOptions(
          readOnly: true,
          singleInstance: false,
        ),
      );
      final versi = await cek.rawQuery('PRAGMA user_version');
      expect(versi.first.values.first, 6);
      expect(
        await cek.rawQuery(
          "SELECT name FROM sqlite_master "
          "WHERE type = 'table' AND name = 'penanda'",
        ),
        hasLength(1),
        reason: 'isi database lama tidak boleh dihapus',
      );
      await cek.close();
    });
  });

  group('fresh install', () {
    test('membuat semua tabel dan index versi 5', () async {
      final db = await AppDatabase().database;

      final tables = await _tableNames(db);
      expect(
        tables,
        containsAll(['categories', 'transactions', 'budgets']),
      );

      final indexes = await _indexNames(db);
      expect(
        indexes,
        containsAll([
          'idx_transactions_date',
          'idx_transactions_type',
          'idx_transactions_category',
          'idx_budgets_dates',
          'idx_budgets_archived',
        ]),
      );

      final version = await db.rawQuery('PRAGMA user_version');
      expect(version.first.values.first, 5);
    });

    test('mode jurnal dipaku ke rollback journal (bukan WAL)', () async {
      final db = await AppDatabase().database;

      // Backup menyalin satu file `.db` dan validator restore membukanya
      // read-only; keduanya hanya aman pada rollback journal. Test ini
      // memastikan asumsi itu, bukan sekadar mengandalkan bawaan platform.
      final mode = await db.rawQuery('PRAGMA journal_mode');
      expect(mode.first.values.first, 'delete');
    });

    test('kolom uang bertipe INTEGER', () async {
      final db = await AppDatabase().database;

      expect(await _columnType(db, 'transactions', 'amount'), 'INTEGER');
      expect(await _columnType(db, 'budgets', 'limit_amount'), 'INTEGER');
    });

    test('foreign key aktif dan menolak kategori yang tidak ada', () async {
      final db = await AppDatabase().database;

      expect(
        () => db.insert('transactions', {
          'id': 'x',
          'amount': 1000,
          'type': 'expense',
          'category_id': 'cat-hantu',
          'note': '',
          'date': '2024-05-01T08:00:00.000',
          'created_at': '2024-05-01T08:00:00.000',
        }),
        throwsA(isA<DatabaseException>()),
      );
    });

    test('CHECK amount > 0 berlaku', () async {
      final db = await AppDatabase().database;
      await db.insert('categories', {
        'id': 'cat-food',
        'name': 'Makanan',
        'icon': 'restaurant',
        'type': 'expense',
        'created_at': '2024-01-01T00:00:00.000',
      });

      expect(
        () => db.insert('transactions', {
          'id': 'x',
          'amount': 0,
          'type': 'expense',
          'category_id': 'cat-food',
          'note': '',
          'date': '2024-05-01T08:00:00.000',
          'created_at': '2024-05-01T08:00:00.000',
        }),
        throwsA(isA<DatabaseException>()),
      );
    });

    test('close aman dipanggil walau database belum dibuka', () async {
      await AppDatabase().close();
      await AppDatabase().close();
    });
  });

  group('migrasi v3 -> v4', () {
    test('uang dibulatkan ke INTEGER dan tabel lama disimpan', () async {
      // Siapkan database versi 3 di path yang dipakai AppDatabase.
      final probe = await AppDatabase().database;
      final path = probe.path;
      await AppDatabase().close();
      await databaseFactory.deleteDatabase(path);

      await _createLegacyV3Database(path);

      final db = await AppDatabase().database;

      expect(await _columnType(db, 'transactions', 'amount'), 'INTEGER');
      expect(await _columnType(db, 'budgets', 'limit_amount'), 'INTEGER');

      final transactions = await db.rawQuery(
        'SELECT id, amount FROM transactions ORDER BY id',
      );
      expect(
        transactions.map((row) => row['id']),
        ['t1', 't3'],
        reason: 'baris yang dibulatkan jadi 0 harus dibuang',
      );
      expect(transactions[0]['amount'], 1000);
      expect(transactions[1]['amount'], 25001);

      final budgets = await db.rawQuery(
        'SELECT id, limit_amount FROM budgets ORDER BY id',
      );
      expect(budgets.map((row) => row['id']), ['b1']);
      expect(budgets.first['limit_amount'], 500001);

      // Tabel lama tetap ada sebagai cadangan.
      final tables = await _tableNames(db);
      expect(tables, containsAll(['transactions_v3', 'budgets_v3']));

      final backupCount = await db.rawQuery(
        'SELECT COUNT(*) AS total FROM transactions_v3',
      );
      expect(backupCount.first['total'], 3);

      final version = await db.rawQuery('PRAGMA user_version');
      expect(version.first.values.first, 5);

      final foreignKeyProblems = await db.rawQuery('PRAGMA foreign_key_check');
      expect(foreignKeyProblems, isEmpty);
    });

    test('budget & transaksi masih bisa dipakai setelah migrasi', () async {
      final probe = await AppDatabase().database;
      final path = probe.path;
      await AppDatabase().close();
      await databaseFactory.deleteDatabase(path);

      await _createLegacyV3Database(path);

      final db = await AppDatabase().database;

      await db.insert('transactions', {
        'id': 'baru',
        'amount': 15000,
        'type': 'expense',
        'category_id': 'cat-food',
        'note': '',
        'date': '2024-06-01T08:00:00.000',
        'created_at': '2024-06-01T08:00:00.000',
      });

      final total = await db.rawQuery(
        "SELECT COALESCE(SUM(amount), 0) AS total FROM transactions "
        "WHERE type = 'expense'",
      );
      expect(total.first['total'], 1000 + 25001 + 15000);
    });
  });

  group('migrasi v4 -> v5', () {
    /// Siapkan database v4 kosong di path yang dipakai [AppDatabase].
    Future<String> prepareV4(List<Map<String, Object?>> budgets) async {
      final probe = await AppDatabase().database;
      final path = probe.path;
      await AppDatabase().close();
      await databaseFactory.deleteDatabase(path);

      await _createLegacyV4Database(path, budgets: budgets);
      return path;
    }

    test('end_date 00:00 digeser ke akhir hari', () async {
      await prepareV4([
        {
          'id': 'b1',
          'category_id': 'cat-food',
          'limit_amount': 500000,
          'start_date': '2026-12-01T00:00:00.000',
          'end_date': '2026-12-31T00:00:00.000',
          'is_archived': 0,
          'created_at': '2026-12-01T00:00:00.000',
        },
        {
          'id': 'b2',
          'category_id': 'cat-food',
          'limit_amount': 250000,
          'start_date': '2026-11-01T00:00:00.000',
          'end_date': '2026-11-30T23:59:59.999',
          'is_archived': 0,
          'created_at': '2026-11-01T00:00:00.000',
        },
      ]);

      final db = await AppDatabase().database;
      final rows = await db.query('budgets', orderBy: 'id');

      expect(rows[0]['end_date'], '2026-12-31T23:59:59.999');
      // Baris yang sudah benar tidak disentuh.
      expect(rows[1]['end_date'], '2026-11-30T23:59:59.999');
    });

    test('budget yang terarsip terlalu awal dikembalikan ke daftar aktif',
        () async {
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      String iso(DateTime value) => value.toIso8601String();

      await prepareV4([
        {
          'id': 'masih-berjalan',
          'category_id': 'cat-food',
          'limit_amount': 500000,
          'start_date': iso(today),
          'end_date': iso(today),
          'is_archived': 1,
          'created_at': iso(today),
        },
        {
          'id': 'sudah-lewat',
          'category_id': 'cat-food',
          'limit_amount': 500000,
          'start_date': iso(today.subtract(const Duration(days: 40))),
          'end_date': iso(today.subtract(const Duration(days: 10))),
          'is_archived': 1,
          'created_at': iso(today.subtract(const Duration(days: 40))),
        },
      ]);

      final db = await AppDatabase().database;
      final rows = await db.query('budgets', orderBy: 'id');

      final endOfToday = DateTime(
        today.year,
        today.month,
        today.day,
        23,
        59,
        59,
        999,
      );

      final aktif = rows.firstWhere((row) => row['id'] == 'masih-berjalan');
      expect(aktif['is_archived'], 0);
      expect(aktif['end_date'], endOfToday.toIso8601String());

      // Yang benar-benar sudah lewat tetap terarsip.
      final lewat = rows.firstWhere((row) => row['id'] == 'sudah-lewat');
      expect(lewat['is_archived'], 1);
    });
  });
}
