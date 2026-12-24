import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_localizations/flutter_localizations.dart' as fl;

import 'package:tea_ledger_mobile/features/farmer/dashboard/farmer_dashboard_controller.dart';
import 'package:tea_ledger_mobile/features/farmer/dashboard/farmer_dashboard_model.dart';
import 'package:tea_ledger_mobile/features/farmer/dashboard/farmer_dashboard_screen.dart';
import 'package:tea_ledger_mobile/features/collector/dashboard/collector_dashboard_screen.dart';
import 'package:tea_ledger_mobile/features/collector/dashboard/collector_today_provider.dart';
import 'package:tea_ledger_mobile/shared/widgets/dashboard_bottom_nav.dart';

void main() {
  group('Farmer dashboard', () {
    testWidgets('displays farmer dashboard content', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            farmerDashboardProvider.overrideWith(
              (ref) async => FarmerDashboard(
                fullName: 'Test Farmer',
                farmerId: 'F001',
                farmerCode: 'F001',
                collectorName: 'Test Collector',
                isActive: true,
                fromUtc: DateTime.utc(2024),
                toUtc: DateTime.utc(2024, 2),
                monthlyCollectedWeightKg: 0,
                monthlyCollectionCount: 0,
                monthlyEarnings: 0,
                outstandingLoanBalance: 0,
              ),
            ),
          ],
          child: const MaterialApp(home: FarmerDashboardScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Is your tea ready?'), findsOneWidget);
      expect(find.textContaining('THIS MONTH'), findsOneWidget);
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
        ProviderScope(
          overrides: [
            collectorTodayProvider.overrideWith(
              (ref) async => const CollectorTodayData(requests: []),
            ),
          ],
          child: MaterialApp(
            // The collector dashboard uses Flutter's own Material widgets.
            // ignore: deprecated_member_use
            localizationsDelegates: [fl.GlobalMaterialLocalizations.delegate],
            supportedLocales: const [Locale('en')],
            home: CollectorDashboardScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Today’s collection list'), findsOneWidget);
      expect(find.text('Pending'), findsWidgets);
      expect(find.text('Collected'), findsWidgets);
      expect(find.text('Not collected'), findsWidgets);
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
