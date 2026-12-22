import 'package:fintrack/presentation/navigation/tab_navigation_controller.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('TabNavigationController', () {
    test('mulai dari tab Beranda', () {
      expect(TabNavigationController().tab, HomeTab.home);
    });

    test('select memberi tahu pendengar', () {
      final controller = TabNavigationController();
      var notifications = 0;
      controller.addListener(() => notifications++);

      controller.select(HomeTab.budget);

      expect(controller.tab, HomeTab.budget);
      expect(notifications, 1);
    });

    test('select ke tab yang sama tidak memicu notifikasi', () {
      final controller = TabNavigationController();
      controller.select(HomeTab.history);

      var notifications = 0;
      controller.addListener(() => notifications++);
      controller.select(HomeTab.history);

      expect(notifications, 0, reason: 'hindari setState berulang');
      expect(controller.tab, HomeTab.history);
    });
  });
}
