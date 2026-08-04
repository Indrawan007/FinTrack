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
  late final TransactionCubit _transactionCubit;
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    _transactionCubit = sl<TransactionCubit>();
    _transactionCubit.loadTransactions();
  }

  @override
  void dispose() {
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
          children: [
            _HomeContent(transactionCubit: _transactionCubit),
            const HistoryPage(),
            const SummaryPage(),
            const AnalyticsPage(),
            const BudgetPage(),
          ],
        ),
        bottomNavigationBar: BottomNavigationBar(
          currentIndex: _currentIndex,
          onTap: (index) => setState(() => _currentIndex = index),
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
              label: 'Analitik',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.savings_rounded),
              label: 'Anggaran',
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

  Future<void> _navigateToAddTransaction(BuildContext context) async {
    final result = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const AddTransactionPage()),
    );

    if (result == true) {
      _transactionCubit.loadTransactions();
    }
  }
}

// ============================================================
// _HomeContent - Konten Tab Beranda
// ============================================================

class _HomeContent extends StatelessWidget {
  final TransactionCubit transactionCubit;

  const _HomeContent({required this.transactionCubit});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: RefreshIndicator(
        onRefresh: () async => transactionCubit.loadTransactions(),
        child: BlocBuilder<TransactionCubit, TransactionState>(
          builder: (context, state) {
            // ✅ SIMPLIFIED: Return single scrollable list
            return ListView(
              // ✅ Wajib untuk RefreshIndicator selalu bisa di-pull
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.zero,
              children: [
                // ═══ HEADER ═══
                _buildHeader(context),

                // ═══ SUMMARY CARD ═══
                _buildSummaryCard(state),

                // ═══ SECTION HEADER ═══
                _buildSectionHeader(context, state),

                // ═══ TRANSACTION LIST ═══
                _buildTransactionSection(context, state),

                // Bottom padding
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
    final hasData = state is TransactionLoaded && state.transactions.isNotEmpty;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 16, 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            'Transaksi Terakhir',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
          ),
          if (hasData)
            TextButton.icon(
              onPressed: () {
                // Navigate ke tab History
                // Tidak bisa akses parent state dari sini,
                // jadi cukup info visual
              },
              icon: const Icon(Icons.arrow_forward_rounded, size: 16),
              label: Text('${state.transactions.length} total'),
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 4,
                ),
                foregroundColor: AppColors.primary,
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

      // Ada data - tampilkan max 10 transaksi
      final recentTransactions = state.transactions.take(10).toList();

      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Column(
          children: [
            for (int i = 0; i < recentTransactions.length; i++) ...[
              TransactionCard(
                transaction: recentTransactions[i],
                onDelete: () => _confirmDelete(
                  context,
                  recentTransactions[i].id,
                ),
              ),
              if (i < recentTransactions.length - 1) const SizedBox(height: 8),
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
                'Tap tombol + untuk menambahkan',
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
            'Terjadi Kesalahan',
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
            label: const Text('Coba Lagi'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.expense,
            ),
          ),
        ],
      ),
    );
  }
}
