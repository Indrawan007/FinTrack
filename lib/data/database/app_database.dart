import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

/// Singleton class untuk mengelola koneksi database SQLite.
///
/// Menggunakan pattern Singleton untuk memastikan hanya ada
/// satu instance database di seluruh aplikasi.
///
/// Skema database:
/// - `categories`: Menyimpan kategori transaksi
/// - `transactions`: Menyimpan data transaksi keuangan
class AppDatabase {
  static final AppDatabase _instance = AppDatabase._internal();
  static Database? _database;

  AppDatabase._internal();

  factory AppDatabase() => _instance;

  /// Mendapatkan instance database.
  ///
  /// Jika database belum diinisialisasi, akan membuat database baru
  /// dengan skema tabel yang diperlukan.
  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  /// Inisialisasi database SQLite.
  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'fintrack.db');

    return await openDatabase(
      path,
      version: 1,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  /// Membuat tabel-tabel saat database pertama kali dibuat.
  Future<void> _onCreate(Database db, int version) async {
    // === Tabel Kategori ===
    await db.execute('''
      CREATE TABLE categories (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        icon TEXT NOT NULL,
        type TEXT NOT NULL CHECK(type IN ('income', 'expense')),
        created_at TEXT NOT NULL
      )
    ''');

    // === Tabel Transaksi ===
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

    // === Index untuk performa query ===
    await db.execute(
      'CREATE INDEX idx_transactions_date ON transactions(date)',
    );
    await db.execute(
      'CREATE INDEX idx_transactions_type ON transactions(type)',
    );
    await db.execute(
      'CREATE INDEX idx_transactions_category ON transactions(category_id)',
    );
  }

  /// Handler untuk migrasi skema database.
  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    // Implementasi migrasi untuk versi mendatang
    // if (oldVersion < 2) { ... }
  }

  /// Menutup koneksi database.
  Future<void> close() async {
    final db = await database;
    await db.close();
    _database = null;
  }
}
