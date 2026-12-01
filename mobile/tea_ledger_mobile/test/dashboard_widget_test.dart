import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tea_ledger_mobile/features/farmer/dashboard/farmer_dashboard_screen.dart';
import 'package:tea_ledger_mobile/features/collector/dashboard/collector_dashboard_screen.dart';
import 'package:tea_ledger_mobile/shared/widgets/dashboard_bottom_nav.dart';

void main() {
  group('Farmer dashboard', () {
    testWidgets('displays farmer dashboard content', (tester) async {
      await tester.pumpWidget(
        const ProviderScope(child: MaterialApp(home: FarmerDashboardScreen())),
      );

      expect(find.text('Is your tea ready?'), findsOneWidget);
      expect(find.text('THIS MONTH'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Latest passbook entry'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Latest passbook entry'), findsOneWidget);
    });

    testWidgets('displays farmer bottom navigation', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            bottomNavigationBar: DashboardBottomNav(
              items: FarmerDashboardScreen.navItems,
              selectedIndex: 0,
              onTap: (_) {},
            ),
          ),
        ),
      );

      for (final item in FarmerDashboardScreen.navItems) {
        expect(find.text(item.label), findsOneWidget);
      }
    });
  });

  group('Collector dashboard', () {
    testWidgets('displays collector dashboard content', (tester) async {
      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(home: CollectorDashboardScreen()),
        ),
      );

      expect(find.text('TODAY AT A GLANCE'), findsOneWidget);
      expect(find.text('Collection requests'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Quick actions'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Quick actions'), findsOneWidget);
    });

    testWidgets('displays collector bottom navigation', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            bottomNavigationBar: DashboardBottomNav(
              items: CollectorDashboardScreen.navItems,
              selectedIndex: 0,
              onTap: (_) {},
            ),
          ),
        ),
      );

      for (final item in CollectorDashboardScreen.navItems) {
        expect(find.text(item.label), findsOneWidget);
      }
    });
  });
}
