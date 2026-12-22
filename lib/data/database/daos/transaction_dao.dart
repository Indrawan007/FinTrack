import 'package:fintrack/data/database/app_database.dart';
import 'package:fintrack/data/models/transaction_model.dart';
import 'package:fintrack/domain/entities/transaction_totals.dart';

/// Data Access Object untuk operasi CRUD tabel `transactions`.
///
/// Menggunakan JOIN query dengan tabel `categories` untuk
/// mendapatkan nama dan ikon kategori dalam satu query.
class TransactionDao {
  final AppDatabase _appDatabase;

  TransactionDao(this._appDatabase);

  /// Query dasar dengan JOIN ke tabel categories.
  static const String _baseSelectQuery = '''
    SELECT
      t.id,
      t.amount,
      t.type,
      t.category_id,
      c.name as category_name,
      c.icon as category_icon,
      t.note,
      t.date,
      t.created_at
    FROM transactions t
    LEFT JOIN categories c ON t.category_id = c.id
  ''';

  /// Mengambil transaksi dengan filter opsional.
  ///
  /// [startDate] dan [endDate] dalam format ISO 8601.
  /// [type] bisa 'income' atau 'expense'.
  Future<List<TransactionModel>> getAll({
    String? startDate,
    String? endDate,
    String? type,
    int? limit,
    int? offset,
  }) async {
    final db = await _appDatabase.database;

    final conditions = <String>[];
    final args = <dynamic>[];

    if (startDate != null) {
      conditions.add('t.date >= ?');
      args.add(startDate);
    }
    if (endDate != null) {
      conditions.add('t.date <= ?');
      args.add(endDate);
    }
    if (type != null) {
      conditions.add('t.type = ?');
      args.add(type);
    }

    String query = _baseSelectQuery;
    if (conditions.isNotEmpty) {
      query += ' WHERE ${conditions.join(' AND ')}';
    }
    // `id` jadi tiebreaker: `created_at` bisa sama persis untuk beberapa baris
    // (impor/restore cepat), dan tanpa kolom unik urutan antar query tidak
    // stabil sehingga LIMIT/OFFSET bisa menduplikasi atau melewatkan baris.
    query += ' ORDER BY t.date DESC, t.created_at DESC, t.id DESC';

    // SQLite hanya menerima OFFSET bila ada LIMIT.
    if (limit != null) {
      query += ' LIMIT ?';
      args.add(limit);

      if (offset != null && offset > 0) {
        query += ' OFFSET ?';
        args.add(offset);
      }
    }

    final result = await db.rawQuery(query, args);
    return result.map((map) => TransactionModel.fromMap(map)).toList();
  }

  /// Menyimpan transaksi baru.
  Future<void> insert(TransactionModel transaction) async {
    final db = await _appDatabase.database;
    await db.insert('transactions', transaction.toMap());
  }

  /// Memperbarui transaksi.
  Future<void> update(TransactionModel transaction) async {
    final db = await _appDatabase.database;
    await db.update(
      'transactions',
      transaction.toMap(),
      where: 'id = ?',
      whereArgs: [transaction.id],
    );
  }

  /// Menghapus transaksi berdasarkan [id].
  Future<void> delete(String id) async {
    final db = await _appDatabase.database;
    await db.delete('transactions', where: 'id = ?', whereArgs: [id]);
  }

  /// Menghitung total amount berdasarkan [type] dalam rentang waktu.
  Future<int> getTotal({
    required String type,
    required String startDate,
    required String endDate,
  }) async {
    final db = await _appDatabase.database;
    final result = await db.rawQuery(
      '''
      SELECT COALESCE(SUM(amount), 0) as total
      FROM transactions
      WHERE type = ? AND date >= ? AND date <= ?
      ''',
      [type, startDate, endDate],
    );

    return (result.first['total'] as num).toInt();
  }

  /// Total pemasukan **dan** pengeluaran dalam satu query.
  ///
  /// Dipakai daftar transaksi yang butuh keduanya: dua query `getTotal`
  /// terpisah berarti dua kali menyusuri rentang tanggal yang sama.
  Future<TransactionTotals> getTotals({
    required String startDate,
    required String endDate,
  }) async {
    final db = await _appDatabase.database;
    final result = await db.rawQuery(
      '''
      SELECT
        COALESCE(SUM(CASE WHEN type = 'income' THEN amount ELSE 0 END), 0)
          AS income,
        COALESCE(SUM(CASE WHEN type = 'expense' THEN amount ELSE 0 END), 0)
          AS expense
      FROM transactions
      WHERE date >= ? AND date <= ?
      ''',
      [startDate, endDate],
    );

    final row = result.first;
    return TransactionTotals(
      income: (row['income'] as num).toInt(),
      expense: (row['expense'] as num).toInt(),
    );
  }

  /// Total pemasukan & pengeluaran **per kategori** dalam rentang.
  ///
  /// Satu query untuk seluruh ringkasan: total income/expense dijumlahkan
  /// dari hasil ini di layer usecase, sehingga tidak perlu dua query
  /// agregasi terpisah lagi.
  ///
  /// Key = nama kategori (`'Lainnya'` bila kategori sudah terhapus),
  /// diurutkan dari pengeluaran terbesar.
  Future<Map<String, TransactionTotals>> getTotalsByCategory({
    required String startDate,
    required String endDate,
  }) async {
    final db = await _appDatabase.database;
    final result = await db.rawQuery(
      '''
      SELECT
        COALESCE(c.name, 'Lainnya') AS category_name,
        SUM(CASE WHEN t.type = 'income' THEN t.amount ELSE 0 END) AS income,
        SUM(CASE WHEN t.type = 'expense' THEN t.amount ELSE 0 END) AS expense
      FROM transactions t
      LEFT JOIN categories c ON t.category_id = c.id
      WHERE t.date >= ? AND t.date <= ?
      GROUP BY COALESCE(c.name, 'Lainnya')
      ORDER BY expense DESC, income DESC
      ''',
      [startDate, endDate],
    );

    return {
      for (final row in result)
        row['category_name'] as String: TransactionTotals(
          income: (row['income'] as num).toInt(),
          expense: (row['expense'] as num).toInt(),
        ),
    };
  }

  /// Total pemasukan & pengeluaran per hari.
  ///
  /// Key = `YYYY-MM-DD` (prefix ISO 8601 dari kolom `date`).
  /// Satu query untuk seluruh rentang — dipakai membangun trend.
  Future<Map<String, TransactionTotals>> getTotalsByDay({
    required String startDate,
    required String endDate,
  }) {
    return _getTotalsBucketed(
      bucketExpression: 'substr(t.date, 1, 10)',
      startDate: startDate,
      endDate: endDate,
    );
  }

  /// Total pemasukan & pengeluaran per bulan.
  ///
  /// Key = `YYYY-MM`.
  Future<Map<String, TransactionTotals>> getTotalsByMonth({
    required String startDate,
    required String endDate,
  }) {
    return _getTotalsBucketed(
      bucketExpression: 'substr(t.date, 1, 7)',
      startDate: startDate,
      endDate: endDate,
    );
  }

  Future<Map<String, TransactionTotals>> _getTotalsBucketed({
    required String bucketExpression,
    required String startDate,
    required String endDate,
  }) async {
    final db = await _appDatabase.database;
    final result = await db.rawQuery(
      '''
      SELECT
        $bucketExpression AS bucket,
        SUM(CASE WHEN t.type = 'income' THEN t.amount ELSE 0 END) AS income,
        SUM(CASE WHEN t.type = 'expense' THEN t.amount ELSE 0 END) AS expense
      FROM transactions t
      WHERE t.date >= ? AND t.date <= ?
      GROUP BY bucket
      ''',
      [startDate, endDate],
    );

    final totals = <String, TransactionTotals>{};
    for (final row in result) {
      final bucket = row['bucket'] as String?;
      if (bucket == null) continue;

      totals[bucket] = TransactionTotals(
        income: (row['income'] as num?)?.toInt() ?? 0,
        expense: (row['expense'] as num?)?.toInt() ?? 0,
      );
    }
    return totals;
  }

  /// Pengeluaran per kategori per hari.
  ///
  /// Hasilnya dipakai untuk menghitung pemakaian beberapa budget sekaligus
  /// tanpa query per budget. `category_id` ikut diambil karena anggaran
  /// harus dicocokkan lewat ID (nama kategori bisa kembar).
  Future<List<CategoryDailyExpense>> getExpenseByCategoryPerDay({
    required String startDate,
    required String endDate,
  }) async {
    final db = await _appDatabase.database;
    final result = await db.rawQuery(
      '''
      SELECT
        substr(t.date, 1, 10) AS bucket,
        t.category_id AS category_id,
        COALESCE(c.name, 'Lainnya') AS category_name,
        SUM(t.amount) AS total
      FROM transactions t
      LEFT JOIN categories c ON t.category_id = c.id
      WHERE t.type = 'expense' AND t.date >= ? AND t.date <= ?
      GROUP BY bucket, t.category_id
      ''',
      [startDate, endDate],
    );

    final expenses = <CategoryDailyExpense>[];
    for (final row in result) {
      final bucket = row['bucket'] as String?;
      final categoryName = row['category_name'] as String?;
      if (bucket == null || categoryName == null) continue;

      final day = DateTime.tryParse(bucket);
      if (day == null) continue;

      expenses.add(CategoryDailyExpense(
        categoryId: row['category_id'] as String?,
        categoryName: categoryName,
        day: day,
        amount: (row['total'] as num?)?.toInt() ?? 0,
      ));
    }
    return expenses;
  }
}
