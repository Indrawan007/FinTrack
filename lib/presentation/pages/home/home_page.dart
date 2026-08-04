import 'package:fintrack/core/constants/app_strings.dart';
import 'package:fintrack/core/di/injection.dart';
import 'package:fintrack/core/utils/date_formatter.dart';
import 'package:fintrack/presentation/cubits/transaction/transaction_cubit.dart';
import 'package:fintrack/presentation/cubits/transaction/transaction_state.dart';
import 'package:fintrack/presentation/pages/budget/budget_page.dart';
import 'package:fintrack/presentation/pages/settings/settings_page.dart';
import 'package:fintrack/presentation/widgets/confirm_dialog.dart';
import 'package:fintrack/presentation/widgets/empty_state.dart';
import 'package:fintrack/presentation/widgets/summary_card.dart';
import 'package:fintrack/presentation/widgets/transaction_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../analytics/analytics_page.dart';
import 'add_transaction/add_transaction_page.dart';
import 'history/history_page.dart';
import 'summary/summary_page.dart';

/// Halaman utama dengan Bottom Navigation.
///
/// Tab yang tersedia:
/// 0. Beranda - Ringkasan & transaksi terakhir
/// 1. Riwayat - Semua transaksi
/// 2. Ringkasan - Grafik & laporan
/// 3. Anggaran - Budget per kategori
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

        // === FAB ===
        floatingActionButton: _currentIndex == 0
            ? FloatingActionButton(
                onPressed: () => _navigateToAddTransaction(context),
                child: const Icon(Icons.add_rounded, size: 28),
              )
            : null,
      ),
    );
  }

  void _navigateToAddTransaction(BuildContext context) async {
    final result = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const AddTransactionPage()),
    );

    if (result == true) {
      _transactionCubit.loadTransactions();
    }
  }
}

/// Konten tab Beranda.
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
              // === App Bar Custom ===
              SliverToBoxAdapter(
                child: Padding(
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
                      // Settings Button
                      IconButton(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const SettingsPage(),
                            ),
                          );
                        },
                        icon: const Icon(Icons.settings_rounded),
                      ),
                    ],
                  ),
                ),
              ),

              // === Summary Card ===
              SliverToBoxAdapter(child: _buildSummaryCard(state)),

              // === Section Label ===
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                  child: Text(
                    'Transaksi Terakhir',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
              ),

              // === Transaction List ===
              _buildTransactionList(context, state),

              // Bottom padding
              const SliverToBoxAdapter(child: SizedBox(height: 80)),
            ],
          );
        },
      ),
    );
  }

  Widget _buildSummaryCard(TransactionState state) {
    if (state is TransactionLoaded) {
      return SummaryCard(
        balance: state.balance,
        totalIncome: state.totalIncome,
        totalExpense: state.totalExpense,
      );
    }
    return const SummaryCard(balance: 0, totalIncome: 0, totalExpense: 0);
  }

  Widget _buildTransactionList(BuildContext context, TransactionState state) {
    if (state is TransactionLoading) {
      return const SliverFillRemaining(
        child: Center(child: CircularProgressIndicator()),
      );
    }

    if (state is TransactionError) {
      return SliverFillRemaining(
        child: EmptyState(
          icon: Icons.error_outline_rounded,
          title: 'Terjadi Kesalahan',
          subtitle: state.message,
        ),
      );
    }

    if (state is TransactionLoaded) {
      if (state.transactions.isEmpty) {
        return const SliverFillRemaining(
          child: EmptyState(
            title: AppStrings.emptyTransaction,
            subtitle: AppStrings.emptyTransactionSub,
          ),
        );
      }

      final recent = state.transactions.take(10).toList();

      return SliverPadding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        sliver: SliverList.separated(
          itemCount: recent.length,
          separatorBuilder: (_, __) => const SizedBox(height: 8),
          itemBuilder: (context, index) {
            final tx = recent[index];
            return TransactionCard(
              transaction: tx,
              onDelete: () async {
                final confirmed = await ConfirmDialog.show(
                  context,
                  title: AppStrings.deleteTransaction,
                  message: AppStrings.confirmDelete,
                );
                if (confirmed) {
                  transactionCubit.removeTransaction(tx.id);
                }
              },
            );
          },
        ),
      );
    }

    return const SliverToBoxAdapter(child: SizedBox.shrink());
  }
}
