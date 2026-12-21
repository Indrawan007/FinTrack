import 'dart:io';

import 'package:fintrack/core/services/backup/backup_validator.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Test aturan validasi file backup.
///
/// Memakai SQLite in-memory-less (ffi) untuk membuat file `.db` sungguhan di
/// direktori sementara, jadi tidak butuh device/emulator.
void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  late Directory tempDir;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('fintrack_backup_test');
  });

  tearDown(() async {
    if (tempDir.existsSync()) {
      await tempDir.delete(recursive: true);
    }
  });

  /// Membuat file database SQLite valid dengan tabel & versi tertentu.
  Future<File> createDatabaseFile({
    String name = 'backup.db',
    int version = 4,
    List<String> tables = const ['categories', 'transactions', 'budgets'],
  }) async {
    final path = p.join(tempDir.path, name);
    final db = await databaseFactory.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: version,
        onCreate: (db, _) async {
          for (final table in tables) {
            await db.execute('CREATE TABLE $table (id TEXT PRIMARY KEY)');
          }
        },
      ),
    );
    await db.close();
    return File(path);
  }

  group('BackupValidator.validate', () {
    test('file database lengkap dianggap valid', () async {
      final file = await createDatabaseFile();

      final result = await const BackupValidator(
        expectedSchemaVersion: 4,
      ).validate(file);

      expect(result.success, isTrue);
      expect(result.message, 'File valid');
    });

    test('menolak file dengan ekstensi selain .db', () async {
      final file = File(p.join(tempDir.path, 'backup.txt'))
        ..writeAsBytesSync(List<int>.filled(200, 0x41));

      final result = await const BackupValidator().validate(file);

      expect(result.success, isFalse);
      expect(result.message, contains('.db'));
    });

    test('menolak file yang terlalu kecil', () async {
      final file = File(p.join(tempDir.path, 'kecil.db'))
        ..writeAsBytesSync(List<int>.filled(10, 0x41));

      final result = await const BackupValidator().validate(file);

      expect(result.success, isFalse);
      expect(result.message, contains('terlalu kecil'));
    });

    test('menolak file yang bukan SQLite (magic header salah)', () async {
      final file = File(p.join(tempDir.path, 'bukan-sqlite.db'))
        ..writeAsBytesSync(List<int>.filled(200, 0x41));

      final result = await const BackupValidator().validate(file);

      expect(result.success, isFalse);
      expect(result.message, contains('bukan merupakan database SQLite'));
    });

    test('menolak backup dari skema yang lebih baru', () async {
      final file = await createDatabaseFile(version: 9);

      final result = await const BackupValidator(
        expectedSchemaVersion: 4,
      ).validate(file);

      expect(result.success, isFalse);
      expect(result.message, contains('skema v9'));
    });

    test('menolak database tanpa versi skema', () async {
      final path = p.join(tempDir.path, 'tanpa-versi.db');
      final db = await databaseFactory.openDatabase(
        path,
        options: OpenDatabaseOptions(
          version: 4,
          onCreate: (db, _) async {
            for (final table in ['categories', 'transactions', 'budgets']) {
              await db.execute('CREATE TABLE $table (id TEXT PRIMARY KEY)');
            }
          },
        ),
      );
      // Turunkan user_version ke 0 (SQLite tidak menerima versi < 1 saat buka).
      await db.execute('PRAGMA user_version = 0');
      await db.close();

      final result = await const BackupValidator().validate(File(path));

      expect(result.success, isFalse);
      expect(result.message, contains('versi skema'));
    });

    test('menolak backup yang tabel wajibnya kurang', () async {
      final file = await createDatabaseFile(tables: ['categories']);

      final result = await const BackupValidator().validate(file);

      expect(result.success, isFalse);
      expect(result.message, contains('transactions'));
      expect(result.message, contains('budgets'));
    });

    test('menolak file yang header-nya SQLite tapi isinya rusak', () async {
      final header = 'SQLite format 3\u0000'.codeUnits;
      final file = File(p.join(tempDir.path, 'rusak.db'))
        ..writeAsBytesSync([...header, ...List<int>.filled(300, 0x7F)]);

      final result = await const BackupValidator().validate(file);

      expect(result.success, isFalse);
      expect(result.message, contains('tidak dapat dibaca'));
    });
  });

  group('BackupValidator.isHealthyFile', () {
    test('true untuk database yang bisa dibuka', () async {
      final file = await createDatabaseFile();

      expect(await BackupValidator.isHealthyFile(file), isTrue);
    });

    test('false untuk file yang bukan database', () async {
      final file = File(p.join(tempDir.path, 'sampah.db'))
        ..writeAsBytesSync(List<int>.filled(200, 0x7F));

      expect(await BackupValidator.isHealthyFile(file), isFalse);
    });
  });
}
