import 'dart:io';

import 'package:fintrack/core/constants/backup_strings.dart';
import 'package:fintrack/core/services/backup_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Test alur backup/restore (`BackupService`).
///
/// Semua akses platform diganti lewat konstruktor: folder database, folder
/// sementara, file picker, dan share sheet. File SQLite dibuat sungguhan
/// lewat `sqflite_common_ffi`, jadi tidak butuh device.
void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  late Directory dbDir;
  late Directory tempDir;

  setUp(() async {
    dbDir = await Directory.systemTemp.createTemp('fintrack_backup_db');
    tempDir = await Directory.systemTemp.createTemp('fintrack_backup_tmp');
  });

  tearDown(() async {
    for (final dir in [dbDir, tempDir]) {
      if (dir.existsSync()) await dir.delete(recursive: true);
    }
  });

  /// Membuat file SQLite valid (tabel wajib + versi skema) di [dir].
  Future<File> createDatabaseFile(
    Directory dir, {
    String name = 'fintrack.db',
    int version = 4,
    List<String> tables = const ['categories', 'transactions', 'budgets'],
  }) async {
    final path = p.join(dir.path, name);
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

  BackupService buildService({
    String? pickedFile,
    Future<void> Function()? closeDatabase,
    void Function(String path, String? subject, String? text)? onShare,
    bool pickerThrows = false,
    bool shareThrows = false,
  }) {
    return BackupService(
      closeDatabase: closeDatabase,
      databasesPath: () async => dbDir.path,
      temporaryDirectory: () async => tempDir,
      pickBackupFile: () async {
        if (pickerThrows) throw Exception('picker rusak');
        return pickedFile;
      },
      shareFile: (path, {subject, text}) async {
        if (shareThrows) throw Exception('share sheet gagal');
        onShare?.call(path, subject, text);
      },
    );
  }

  group('createBackup', () {
    test('gagal bila database belum ada', () async {
      final result = await buildService().createBackup();

      expect(result.success, isFalse);
      expect(result.message, BackupStrings.databaseNotFound);
    });

    test('menyalin database sehat lalu membagikannya', () async {
      await createDatabaseFile(dbDir);

      String? sharedPath;
      String? sharedSubject;
      final result = await buildService(
        onShare: (path, subject, _) {
          sharedPath = path;
          sharedSubject = subject;
        },
      ).createBackup();

      expect(result.success, isTrue);
      expect(sharedPath, isNotNull);

      // Nama file: FinTrack_Backup_YYYY-MM-DD_HHmmss.db di folder sementara.
      final fileName = p.basename(sharedPath!);
      expect(
        RegExp(r'^FinTrack_Backup_\d{4}-\d{2}-\d{2}_\d{6}\.db$')
            .hasMatch(fileName),
        isTrue,
        reason: 'nama file backup: $fileName',
      );
      expect(p.dirname(sharedPath!), tempDir.path);
      expect(File(sharedPath!).existsSync(), isTrue);
      expect(sharedSubject, BackupStrings.shareSubject(fileName));
    });

    test('menyalin file database lalu membagikannya', () async {
      final source = await createDatabaseFile(dbDir);

      String? sharedPath;
      final result = await buildService(
        onShare: (path, _, __) => sharedPath = path,
      ).createBackup();

      expect(result.success, isTrue);
      expect(sharedPath, isNotNull);
      // Salinan harus berisi file database apa adanya (mode rollback journal:
      // semua transaksi yang sudah commit ada di file utama, tanpa perlu
      // checkpoint WAL).
      expect(await File(sharedPath!).length(), await source.length());
    });

    test('menyimpan maksimal 5 backup di folder sementara', () async {
      await createDatabaseFile(dbDir);

      // Enam backup lama dengan urutan waktu yang jelas.
      for (var i = 0; i < 6; i++) {
        final file = File(
          p.join(tempDir.path, 'FinTrack_Backup_2026-01-0${i + 1}_0800$i.db'),
        )..writeAsStringSync('lama');
        file.setLastModifiedSync(DateTime(2026, 1, i + 1));
      }

      final result = await buildService().createBackup();
      expect(result.success, isTrue);

      final tersisa = tempDir
          .listSync()
          .whereType<File>()
          .where((f) => p.basename(f.path).startsWith('FinTrack_Backup_'))
          .toList();
      expect(tersisa, hasLength(5), reason: 'backup lama harus dipangkas');
      // Yang dipangkas adalah file paling lama (1 Januari).
      expect(
        tersisa.map((f) => p.basename(f.path)),
        isNot(contains('FinTrack_Backup_2026-01-01_08000.db')),
      );
    });

    test('share sheet gagal → hasil gagal, bukan exception', () async {
      await createDatabaseFile(dbDir);

      final result = await buildService(shareThrows: true).createBackup();

      expect(result.success, isFalse);
      expect(result.message, BackupStrings.backupFailed);
    });

    test('menolak bila salinan database tidak sehat', () async {
      // File < 100 byte: bukan SQLite valid, jadi `isHealthyFile` gagal.
      await File(p.join(dbDir.path, 'fintrack.db')).writeAsString('rusak');

      var shared = false;
      final result = await buildService(
        onShare: (_, __, ___) => shared = true,
      ).createBackup();

      expect(result.success, isFalse);
      expect(result.message, BackupStrings.copyUnhealthy);
      expect(shared, isFalse, reason: 'file rusak tidak boleh dibagikan');
    });
  });

  group('restoreBackup', () {
    test('gagal bila user membatalkan dialog', () async {
      final result = await buildService().restoreBackup();

      expect(result.success, isFalse);
      expect(result.message, BackupStrings.noFilePicked);
    });

    test('menolak file yang bukan database valid tanpa menimpa data', () async {
      final target = await createDatabaseFile(dbDir);
      final invalid = File(p.join(tempDir.path, 'salah.db'));
      await invalid.writeAsString('bukan database');

      var closed = false;
      final result = await buildService(
        pickedFile: invalid.path,
        closeDatabase: () async => closed = true,
      ).restoreBackup();

      expect(result.success, isFalse);
      expect(closed, isFalse, reason: 'database tidak perlu ditutup');
      // File lama tetap utuh.
      expect(await target.length() > 0, isTrue);
    });

    test('menimpa database aktif dengan file backup valid', () async {
      final backupDir = await Directory.systemTemp.createTemp('fintrack_src');
      addTearDown(() async {
        if (backupDir.existsSync()) await backupDir.delete(recursive: true);
      });
      final backup = await createDatabaseFile(backupDir, name: 'backup.db');

      var closed = false;
      final result = await buildService(
        pickedFile: backup.path,
        closeDatabase: () async => closed = true,
      ).restoreBackup();

      expect(result.success, isTrue);
      expect(result.message, BackupStrings.restoreSuccess);
      expect(closed, isTrue, reason: 'database harus ditutup sebelum ditimpa');

      final target = File(p.join(dbDir.path, 'fintrack.db'));
      expect(target.existsSync(), isTrue);
      expect(await target.length(), await backup.length());
    });

    test('file picker rusak → hasil gagal tanpa menyentuh database', () async {
      final target = await createDatabaseFile(dbDir);
      final panjangAwal = await target.length();

      final result = await buildService(pickerThrows: true).restoreBackup();

      expect(result.success, isFalse);
      expect(result.message, BackupStrings.restoreFailed);
      expect(await target.length(), panjangAwal);
    });

    test('tanpa callback DI, database dibuka lalu ditutup sendiri', () async {
      await createDatabaseFile(dbDir);

      final backupDir = await Directory.systemTemp.createTemp('fintrack_src');
      addTearDown(() async {
        if (backupDir.existsSync()) await backupDir.delete(recursive: true);
      });
      final backup = await createDatabaseFile(backupDir, name: 'backup.db');

      // closeDatabase sengaja tidak diisi: jalur fallback membuka handle
      // lewat sqflite lalu menutupnya agar file tidak terkunci.
      final service = buildService(pickedFile: backup.path);
      final result = await service.restoreBackup();

      expect(result.success, isTrue);

      final target = File(p.join(dbDir.path, 'fintrack.db'));
      expect(await target.length(), await backup.length());
    });

    test('membersihkan -wal/-shm database lama', () async {
      await createDatabaseFile(dbDir);
      final wal = File(p.join(dbDir.path, 'fintrack.db-wal'))
        ..writeAsStringSync('wal lama');
      final shm = File(p.join(dbDir.path, 'fintrack.db-shm'))
        ..writeAsStringSync('shm lama');

      final backupDir = await Directory.systemTemp.createTemp('fintrack_src');
      addTearDown(() async {
        if (backupDir.existsSync()) await backupDir.delete(recursive: true);
      });
      final backup = await createDatabaseFile(backupDir, name: 'backup.db');

      final result = await buildService(
        pickedFile: backup.path,
        closeDatabase: () async {},
      ).restoreBackup();

      expect(result.success, isTrue);
      // Sisa WAL database lama tidak boleh menempel ke database baru:
      // SQLite akan menerapkannya dan datanya jadi campur/rusak.
      expect(wal.existsSync(), isFalse, reason: '-wal lama harus dihapus');
      expect(shm.existsSync(), isFalse, reason: '-shm lama harus dihapus');
    });

    test('membersihkan -journal database lama', () async {
      await createDatabaseFile(dbDir);
      // Mode rollback journal (yang dipakai aplikasi) meninggalkan `-journal`,
      // bukan `-wal`. Sisa jurnal lama bisa diputar balik ke file hasil
      // restore sehingga datanya campur.
      final journal = File(p.join(dbDir.path, 'fintrack.db-journal'))
        ..writeAsStringSync('journal lama');

      final backupDir = await Directory.systemTemp.createTemp('fintrack_src');
      addTearDown(() async {
        if (backupDir.existsSync()) await backupDir.delete(recursive: true);
      });
      final backup = await createDatabaseFile(backupDir, name: 'backup.db');

      final result = await buildService(
        pickedFile: backup.path,
        closeDatabase: () async {},
      ).restoreBackup();

      expect(result.success, isTrue);
      expect(
        journal.existsSync(),
        isFalse,
        reason: '-journal lama harus dihapus',
      );
    });
  });
}
