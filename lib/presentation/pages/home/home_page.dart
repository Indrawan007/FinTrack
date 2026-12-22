import 'package:fintrack/core/constants/app_strings.dart';
import 'package:fintrack/core/di/injection.dart';
import 'package:fintrack/presentation/cubits/transaction/transaction_cubit.dart';
import 'package:fintrack/presentation/navigation/tab_navigation_controller.dart';
import 'package:fintrack/presentation/pages/analytics/analytics_page.dart';
import 'package:fintrack/presentation/pages/budget/budget_page.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import 'add_transaction/add_transaction_page.dart';
import 'history/history_page.dart';
import 'summary/summary_page.dart';
import 'widgets/home_content.dart';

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

  /// Pengendali tab bersama (dipakai notifikasi anggaran untuk membuka tab
  /// Anggaran). Bila tidak terdaftar — mis. pada test widget yang hanya
  /// menyiapkan cubit — halaman ini memakai controller sendiri.
  late final TabNavigationController _tabController;
  late final bool _ownsTabController;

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

    final registered = sl.isRegistered<TabNavigationController>();
    _ownsTabController = !registered;
    _tabController =
        registered ? sl<TabNavigationController>() : TabNavigationController();
    _tabController.addListener(_onTabRequested);
    _currentIndex = _tabController.tab.index;
    _visitedTabs.add(_currentIndex);

    _transactionCubit = sl<TransactionCubit>();
    _transactionCubit.loadTransactions();
  }

  @override
  void dispose() {
    _tabController.removeListener(_onTabRequested);
    if (_ownsTabController) _tabController.dispose();
    // Cubit di-register sebagai factory → halaman ini pemiliknya.
    _transactionCubit.close();
    super.dispose();
  }

  /// Tab diminta dari luar (mis. payload notifikasi anggaran).
  void _onTabRequested() {
    if (!mounted) return;
    final index = _tabController.tab.index;
    if (index == _currentIndex) return;
    _applyTab(index);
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
  ///
  /// Ditulis juga ke [_tabController] supaya permintaan tab dari luar
  /// (notifikasi) selalu dibandingkan dengan tab yang benar-benar aktif.
  void _selectTab(int index) {
    _applyTab(index);
    // Sinkronkan controller **setelah** index lokal berubah: `_onTabRequested`
    // mengabaikan permintaan ke tab yang sudah aktif, jadi tidak ada
    // `setState` kedua.
    _tabController.select(HomeTab.values[index]);
  }

  void _applyTab(int index) {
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
        return HomeContent(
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
