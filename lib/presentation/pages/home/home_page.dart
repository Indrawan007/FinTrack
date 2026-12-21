import 'package:fintrack/core/constants/app_colors.dart';
import 'package:fintrack/core/constants/app_strings.dart';
import 'package:fintrack/core/di/injection.dart';
import 'package:fintrack/core/utils/date_formatter.dart';
import 'package:fintrack/presentation/cubits/transaction/transaction_cubit.dart';
import 'package:fintrack/presentation/cubits/transaction/transaction_state.dart';
import 'package:fintrack/presentation/pages/analytics/analytics_page.dart';
import 'package:fintrack/presentation/pages/budget/budget_page.dart';
import 'package:fintrack/presentation/pages/settings/settings_page.dart';
import 'package:fintrack/presentation/widgets/confirm_dialog.dart';
import 'package:fintrack/presentation/widgets/summary_card.dart';
import 'package:fintrack/presentation/widgets/transaction_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'add_transaction/add_transaction_page.dart';
import 'history/history_page.dart';
import 'summary/summary_page.dart';

/// Halaman utama aplikasi dengan bottom navigation.
class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  /// Konstanta jumlah maksimum transaksi yang ditampilkan di Home.
  ///
  /// Sisanya bisa dilihat di halaman Riwayat.
  static const int _maxRecentTransactions = 5;

  late final TransactionCubit _transactionCubit;
  int _currentIndex = 0;

  /// Tab yang sudah pernah dibuka.
  ///
  /// IndexedStack membangun semua child sekaligus; tanpa daftar ini,
  /// kelima tab langsung menjalankan `initState` (6+ query database)
  /// sebelum layar pertama selesai. Tab baru dibangun saat pertama dibuka,
  /// lalu state-nya tetap hidup seperti biasa.
  final Set<int> _visitedTabs = {0};

  @override
  void initState() {
    super.initState();
    _transactionCubit = sl<TransactionCubit>();
    _transactionCubit.loadTransactions();
  }

  @override
  void dispose() {
    // Cubit di-register sebagai factory → halaman ini pemiliknya.
    _transactionCubit.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider.value(
      value: _transactionCubit,
      child: Scaffold(
        body: IndexedStack(
          index: _currentIndex,
          children: List<Widget>.generate(_tabCount, _buildTab),
        ),
        bottomNavigationBar: BottomNavigationBar(
          currentIndex: _currentIndex,
          onTap: _selectTab,
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.home_rounded),
              label: AppStrings.navHome,
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.history_rounded),
              label: AppStrings.navHistory,
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.pie_chart_rounded),
              label: AppStrings.navSummary,
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.analytics_rounded),
              label: AppStrings.navAnalytics,
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.savings_rounded),
              label: AppStrings.navBudget,
            ),
          ],
        ),
        floatingActionButton: _currentIndex == 0
            ? FloatingActionButton(
                onPressed: () => _navigateToAddTransaction(context),
                child: const Icon(Icons.add_rounded, size: 28),
              )
            : null,
      ),
    );
  }

  static const int _tabCount = 5;

  /// Pindah tab sambil menandainya sebagai "sudah dibuka".
  void _selectTab(int index) {
    setState(() {
      _visitedTabs.add(index);
      _currentIndex = index;
    });
  }

  /// Bangun isi tab; tab yang belum pernah dibuka dibiarkan kosong.
  Widget _buildTab(int index) {
    if (!_visitedTabs.contains(index)) {
      return const SizedBox.shrink();
    }

    switch (index) {
      case 0:
        return _HomeContent(
          transactionCubit: _transactionCubit,
          maxTransactions: _maxRecentTransactions,
          onSeeAllTap: () => _selectTab(1),
        );
      case 1:
        return const HistoryPage();
      case 2:
        return const SummaryPage();
      case 3:
        return const AnalyticsPage();
      case 4:
        return const BudgetPage();
      default:
        return const SizedBox.shrink();
    }
  }

  /// Membuka halaman tambah transaksi.
  ///
  /// Tidak perlu reload manual setelah halaman ditutup: cubit halaman
  /// tambah mem-broadcast `transactionAdded` lewat DataChangeNotifier,
  /// lalu TransactionCubit di Beranda memuat ulang datanya sendiri.
  void _navigateToAddTransaction(BuildContext context) {
    // Helper yang sama dipakai untuk mode edit dari kartu transaksi.
    openTransactionEditor(context);
  }
}

// ============================================================
// _HomeContent - Konten Tab Beranda
// ============================================================

class _HomeContent extends StatelessWidget {
  final TransactionCubit transactionCubit;
  final int maxTransactions;
  final VoidCallback onSeeAllTap;

  const _HomeContent({
    required this.transactionCubit,
    required this.maxTransactions,
    required this.onSeeAllTap,
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: RefreshIndicator(
        onRefresh: () async => transactionCubit.loadTransactions(),
        child: BlocBuilder<TransactionCubit, TransactionState>(
          builder: (context, state) {
            return ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.zero,
              children: [
                _buildHeader(context),
                _buildSummaryCard(state),
                _buildSectionHeader(context, state),
                _buildTransactionSection(context, state),
                const SizedBox(height: 100),
              ],
            );
          },
        ),
      ),
    );
  }

  // ── Header ────────────────────────────────────────────────

  Widget _buildHeader(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                AppStrings.appName,
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(height: 2),
              Text(
                DateFormatter.formatMonthYear(DateTime.now()),
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ],
          ),
          IconButton(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const SettingsPage()),
              );
            },
            icon: const Icon(Icons.settings_rounded),
          ),
        ],
      ),
    );
  }

  // ── Summary Card ──────────────────────────────────────────

  Widget _buildSummaryCard(TransactionState state) {
    if (state is TransactionLoaded) {
      return SummaryCard(
        balance: state.balance,
        totalIncome: state.totalIncome,
        totalExpense: state.totalExpense,
      );
    }
    return const SummaryCard(
      balance: 0,
      totalIncome: 0,
      totalExpense: 0,
    );
  }

  // ── Section Header ────────────────────────────────────────

  Widget _buildSectionHeader(BuildContext context, TransactionState state) {
    // Hanya tampil jika ada data
    final hasData = state is TransactionLoaded && state.transactions.isNotEmpty;
    final loadedCount = hasData ? state.transactions.length : 0;

    // `hasMore` berasal dari pagination (query mengambil limit+1 baris),
    // jadi tidak perlu menebak dari jumlah yang sudah dimuat.
    final hasMore = state is TransactionLoaded && state.hasMore;
    final hasMoreThanLimit = hasMore || loadedCount > maxTransactions;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 12, 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Title kiri
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppStrings.recentTransactions,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                ),
                // ✅ Info jumlah transaksi
                if (hasData)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(
                      hasMoreThanLimit
                          ? AppStrings.showingRecentTransactions(
                              maxTransactions,
                            )
                          : AppStrings.transactionsThisMonth(loadedCount),
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            fontSize: 11,
                          ),
                    ),
                  ),
              ],
            ),
          ),

          // ✅ Tombol "Lihat Semua" hanya jika ada lebih dari batas
          if (hasMoreThanLimit)
            TextButton.icon(
              onPressed: onSeeAllTap,
              icon: const Icon(Icons.arrow_forward_rounded, size: 16),
              label: const Text(AppStrings.seeAll),
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 4,
                ),
                foregroundColor: AppColors.primary,
                textStyle: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
        ],
      ),
    );
  }

  // ── Transaction List ──────────────────────────────────────

  Widget _buildTransactionSection(
    BuildContext context,
    TransactionState state,
  ) {
    // ═══ INITIAL / LOADING ═══
    if (state is TransactionInitial || state is TransactionLoading) {
      return Container(
        height: 200,
        alignment: Alignment.center,
        child: const CircularProgressIndicator(),
      );
    }

    // ═══ ERROR ═══
    if (state is TransactionError) {
      return _ErrorPlaceholder(
        message: state.message,
        onRetry: () => transactionCubit.loadTransactions(),
      );
    }

    // ═══ LOADED ═══
    if (state is TransactionLoaded) {
      // Kosong
      if (state.transactions.isEmpty) {
        return _EmptyTransactionPlaceholder();
      }

      // ✅ FIX: Ambil hanya maxTransactions (5) transaksi terbaru
      final recentTransactions =
          state.transactions.take(maxTransactions).toList();

      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Column(
          children: [
            // Daftar transaksi
            for (int i = 0; i < recentTransactions.length; i++) ...[
              TransactionCard(
                transaction: recentTransactions[i],
                onTap: () => openTransactionEditor(
                  context,
                  initial: recentTransactions[i],
                ),
                onDelete: () => _confirmDelete(
                  context,
                  recentTransactions[i].id,
                ),
              ),
              if (i < recentTransactions.length - 1) const SizedBox(height: 8),
            ],

            // ✅ Card "Lihat Semua" jika ada transaksi lebih
            if (state.transactions.length > maxTransactions) ...[
              const SizedBox(height: 12),
              _SeeAllTransactionsCard(
                remainingCount: state.transactions.length - maxTransactions,
                onTap: onSeeAllTap,
              ),
            ],
          ],
        ),
      );
    }

    return const SizedBox.shrink();
  }

  // ── Actions ───────────────────────────────────────────────

  Future<void> _confirmDelete(
    BuildContext context,
    String transactionId,
  ) async {
    final confirmed = await ConfirmDialog.show(
      context,
      title: AppStrings.deleteTransaction,
      message: AppStrings.confirmDelete,
    );

    if (confirmed && context.mounted) {
      transactionCubit.removeTransaction(transactionId);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text(AppStrings.transactionDeleted),
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.income,
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }
}

// ============================================================
// _SeeAllTransactionsCard - Card untuk navigasi ke Riwayat
// ============================================================

/// Card menarik yang muncul di bawah list transaksi
/// jika masih ada transaksi lain yang belum ditampilkan.
class _SeeAllTransactionsCard extends StatelessWidget {
  final int remainingCount;
  final VoidCallback onTap;

  const _SeeAllTransactionsCard({
    required this.remainingCount,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 14,
          ),
          decoration: BoxDecoration(
            color: AppColors.primary.withOpacity(0.08),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: AppColors.primary.withOpacity(0.2),
              width: 1,
            ),
          ),
          child: Row(
            children: [
              // Icon
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColors.primary.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.history_rounded,
                  color: AppColors.primary,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),

              // Text
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      AppStrings.seeOtherTransactions(remainingCount),
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      AppStrings.seeAllHint,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontSize: 11,
                        color: isDark
                            ? AppColors.darkTextSecondary
                            : AppColors.lightTextSecondary,
                      ),
                    ),
                  ],
                ),
              ),

              // Arrow
              Icon(
                Icons.arrow_forward_ios_rounded,
                color: AppColors.primary,
                size: 14,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ============================================================
// _EmptyTransactionPlaceholder
// ============================================================

class _EmptyTransactionPlaceholder extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: theme.cardTheme.color,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
        ),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.primary.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.receipt_long_rounded,
              size: 40,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            AppStrings.emptyTransaction,
            style: theme.textTheme.titleMedium,
          ),
          const SizedBox(height: 4),
          Text(
            AppStrings.emptyTransactionSub,
            style: theme.textTheme.bodyMedium,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.arrow_downward_rounded,
                size: 16,
                color: AppColors.primary.withOpacity(0.6),
              ),
              const SizedBox(width: 6),
              Text(
                AppStrings.tapPlusToAdd,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: AppColors.primary,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ============================================================
// _ErrorPlaceholder
// ============================================================

class _ErrorPlaceholder extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _ErrorPlaceholder({
    required this.message,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.expense.withOpacity(0.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.expense.withOpacity(0.3)),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.error_outline_rounded,
            size: 40,
            color: AppColors.expense,
          ),
          const SizedBox(height: 12),
          Text(
            AppStrings.errorTitle,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: AppColors.expense,
                ),
          ),
          const SizedBox(height: 4),
          Text(
            message,
            style: Theme.of(context).textTheme.bodyMedium,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh_rounded, size: 18),
            label: const Text(AppStrings.retry),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.expense,
            ),
          ),
        ],
      ),
    );
  }
}
