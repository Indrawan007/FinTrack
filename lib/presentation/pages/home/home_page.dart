import 'package:fintrack/core/constants/app_strings.dart';
import 'package:fintrack/core/di/injection.dart';
import 'package:fintrack/core/utils/date_formatter.dart';
import 'package:fintrack/presentation/cubits/transaction/transaction_cubit.dart';
import 'package:fintrack/presentation/cubits/transaction/transaction_state.dart';
import 'package:fintrack/presentation/widgets/confirm_dialog.dart';
import 'package:fintrack/presentation/widgets/empty_state.dart';
import 'package:fintrack/presentation/widgets/summary_card.dart';
import 'package:fintrack/presentation/widgets/transaction_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'add_transaction/add_transaction_page.dart';
import 'history/history_page.dart';
import 'summary/summary_page.dart';

/// Halaman utama aplikasi FinTrack.
///
/// Menampilkan:
/// - Card ringkasan saldo bulan ini
/// - Daftar transaksi terbaru
/// - Bottom navigation untuk navigasi antar fitur
/// - FAB untuk menambah transaksi baru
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
          ],
        ),

        // === Bottom Navigation ===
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
          ],
        ),

        // === FAB: Tambah Transaksi ===
        floatingActionButton: FloatingActionButton(
          onPressed: () => _navigateToAddTransaction(context),
          child: const Icon(Icons.add_rounded, size: 28),
        ),
        floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      ),
    );
  }

  /// Navigasi ke halaman tambah transaksi.
  void _navigateToAddTransaction(BuildContext context) async {
    final result = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const AddTransactionPage()),
    );

    // Refresh data jika ada transaksi baru
    if (result == true) {
      _transactionCubit.loadTransactions();
    }
  }
}

/// Konten utama halaman Home.
class _HomeContent extends StatelessWidget {
  final TransactionCubit transactionCubit;

  const _HomeContent({required this.transactionCubit});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: BlocBuilder<TransactionCubit, TransactionState>(
        builder: (context, state) {
          return CustomScrollView(
            slivers: [
              // === Header ===
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                  child: Row(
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
                    ],
                  ),
                ),
              ),

              // === Summary Card ===
              SliverToBoxAdapter(
                child: _buildSummaryCard(state),
              ),

              // === Section Title: Transaksi Terakhir ===
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Transaksi Terakhir',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      if (state is TransactionLoaded &&
                          state.transactions.isNotEmpty)
                        TextButton(
                          onPressed: () {
                            // Bisa navigasi ke tab History
                          },
                          child: const Text('Lihat Semua'),
                        ),
                    ],
                  ),
                ),
              ),

              // === Daftar Transaksi ===
              _buildTransactionList(context, state),
            ],
          );
        },
      ),
    );
  }

  /// Membangun Summary Card berdasarkan state.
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

  /// Membangun daftar transaksi berdasarkan state.
  Widget _buildTransactionList(BuildContext context, TransactionState state) {
    // Loading
    if (state is TransactionLoading) {
      return const SliverFillRemaining(
        child: Center(child: CircularProgressIndicator()),
      );
    }

    // Error
    if (state is TransactionError) {
      return SliverFillRemaining(
        child: EmptyState(
          icon: Icons.error_outline_rounded,
          title: 'Terjadi Kesalahan',
          subtitle: state.message,
        ),
      );
    }

    // Loaded
    if (state is TransactionLoaded) {
      if (state.transactions.isEmpty) {
        return const SliverFillRemaining(
          child: EmptyState(
            title: AppStrings.emptyTransaction,
            subtitle: AppStrings.emptyTransactionSub,
          ),
        );
      }

      // Tampilkan maks 10 transaksi terbaru di home
      final recentTransactions = state.transactions.take(10).toList();

      return SliverPadding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        sliver: SliverList.separated(
          itemCount: recentTransactions.length,
          separatorBuilder: (_, __) => const SizedBox(height: 8),
          itemBuilder: (context, index) {
            final tx = recentTransactions[index];
            return TransactionCard(
              transaction: tx,
              onDelete: () => _confirmDelete(context, tx.id),
            );
          },
        ),
      );
    }

    return const SliverToBoxAdapter(child: SizedBox.shrink());
  }

  /// Menampilkan dialog konfirmasi hapus.
  void _confirmDelete(BuildContext context, String transactionId) async {
    final confirmed = await ConfirmDialog.show(
      context,
      title: AppStrings.deleteTransaction,
      message: AppStrings.confirmDelete,
    );

    if (confirmed) {
      transactionCubit.removeTransaction(transactionId);

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(AppStrings.transactionDeleted),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }
}
