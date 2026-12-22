import 'package:equatable/equatable.dart';

/// Enum status budget berdasarkan waktu.
enum BudgetStatus {
  /// Budget sedang aktif (dalam rentang waktu)
  active,

  /// Budget sudah berakhir (past endDate)
  expired,

  /// Budget akan dimulai (belum sampai startDate)
  upcoming,
}

/// Entity budget dengan rentang waktu custom.
///
/// Perubahan dari versi sebelumnya:
/// - Ganti `month` & `year` → `startDate` & `endDate`
/// - Tambah `status` untuk tracking
/// - Tambah `isArchived` untuk soft delete
class BudgetEntity extends Equatable {
  final String id;
  final String categoryId;
  final String? categoryName;

  /// Limit anggaran dalam rupiah utuh.
  final int limitAmount;

  /// Pemakaian berjalan dalam rupiah utuh.
  final int spentAmount;

  /// Tanggal mulai berlaku budget
  final DateTime startDate;

  /// Tanggal berakhir budget
  final DateTime endDate;

  /// Apakah budget sudah diarsipkan (soft delete)
  final bool isArchived;

  final DateTime createdAt;

  const BudgetEntity({
    required this.id,
    required this.categoryId,
    this.categoryName,
    required this.limitAmount,
    this.spentAmount = 0,
    required this.startDate,
    required this.endDate,
    this.isArchived = false,
    required this.createdAt,
  });

  // ── Computed Properties ─────────────────────────────────

  int get remainingAmount => limitAmount - spentAmount;

  double get usagePercentage {
    if (limitAmount <= 0) return 0.0;
    // int / int tetap menghasilkan double di Dart.
    return spentAmount / limitAmount;
  }

  bool get isOverBudget => spentAmount > limitAmount;

  bool get isNearLimit => usagePercentage >= 0.8 && !isOverBudget;

  /// Status berdasarkan waktu saat ini.
  BudgetStatus get status {
    final now = DateTime.now();
    if (now.isBefore(startDate)) return BudgetStatus.upcoming;
    if (now.isAfter(endDate)) return BudgetStatus.expired;
    return BudgetStatus.active;
  }

  bool get isActive => status == BudgetStatus.active;
  bool get isExpired => status == BudgetStatus.expired;

  /// Sisa hari budget, **termasuk hari ini**.
  ///
  /// Dihitung per tanggal (bukan per jam) supaya hari terakhir tetap terbaca
  /// "1 hari lagi" sepanjang hari, bukan 0 seperti versi sebelumnya
  /// (`endDate.difference(now).inDays` selalu dibulatkan ke bawah sehingga
  /// pagi hari terakhir sudah tampil "Berakhir").
  int get daysRemaining {
    if (isExpired) return 0;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final lastDay = DateTime(endDate.year, endDate.month, endDate.day);
    return lastDay.difference(today).inDays + 1;
  }

  /// Total durasi budget dalam hari.
  int get totalDays => endDate.difference(startDate).inDays + 1;

  @override
  List<Object?> get props => [
        id,
        categoryId,
        categoryName,
        limitAmount,
        spentAmount,
        startDate,
        endDate,
        isArchived,
        createdAt,
      ];

  BudgetEntity copyWith({
    String? id,
    String? categoryId,
    String? categoryName,
    int? limitAmount,
    int? spentAmount,
    DateTime? startDate,
    DateTime? endDate,
    bool? isArchived,
    DateTime? createdAt,
  }) {
    return BudgetEntity(
      id: id ?? this.id,
      categoryId: categoryId ?? this.categoryId,
      categoryName: categoryName ?? this.categoryName,
      limitAmount: limitAmount ?? this.limitAmount,
      spentAmount: spentAmount ?? this.spentAmount,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      isArchived: isArchived ?? this.isArchived,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
