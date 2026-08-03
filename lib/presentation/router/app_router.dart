import 'package:fintrack/presentation/pages/home/home_page.dart';
import 'package:go_router/go_router.dart';

import '../pages/home/add_transaction/add_transaction_page.dart';

/// Konfigurasi routing aplikasi menggunakan GoRouter.
///
/// Route structure:
/// /          → HomePage (dengan bottom nav)
/// /add       → AddTransactionPage
class AppRouter {
  static final GoRouter router = GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(
        path: '/',
        builder: (context, state) => const HomePage(),
      ),
      GoRoute(
        path: '/add',
        builder: (context, state) => const AddTransactionPage(),
      ),
    ],
  );
}
