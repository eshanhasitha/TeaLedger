import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tea_ledger_mobile/app/app.dart';
import 'package:tea_ledger_mobile/core/auth/auth_providers.dart';
import 'package:tea_ledger_mobile/core/localization/locale_controller.dart';
import 'package:tea_ledger_mobile/features/authentication/data/auth_models.dart';
import 'package:tea_ledger_mobile/features/authentication/data/auth_repository.dart';
import 'package:tea_ledger_mobile/features/farmer/dashboard/farmer_dashboard_controller.dart';
import 'package:tea_ledger_mobile/features/farmer/dashboard/farmer_dashboard_model.dart';
import 'package:tea_ledger_mobile/features/farmer/finance/farmer_finance_controller.dart';
import 'package:tea_ledger_mobile/features/farmer/finance/farmer_finance_model.dart';
import 'package:tea_ledger_mobile/features/farmer/notifications/farmer_notification_controller.dart';
import 'package:tea_ledger_mobile/features/farmer/profile/farmer_profile_screen.dart';
import 'package:tea_ledger_mobile/shared/widgets/dashboard_bottom_nav.dart';
import 'package:tea_ledger_mobile/shared/widgets/dashboard_header.dart';

class _FarmerRepository extends Fake implements AuthRepository {
  @override
  Future<CurrentUser> getCurrentUser() async => const CurrentUser(
    userId: '1',
    fullName: 'Test Farmer',
    phoneNumber: '0771234567',
    role: 'Farmer',
    isActive: true,
  );

  @override
  Future<UserProfile> getProfile() async => const UserProfile(
    userId: '1',
    fullName: 'Test Farmer',
    phoneNumber: '0771234567',
    role: 'Farmer',
    isActive: true,
    farmerCode: 'F001',
  );
}

class _TestLocaleController extends Notifier<Locale>
    implements LocaleController {
  @override
  Locale build() => const Locale('en');

  @override
  Future<void> restoreLanguage() async {}

  @override
  Future<void> setLanguage(String languageCode) async {
    state = Locale(languageCode);
  }
}

Future<void> _startApp(WidgetTester tester) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        authRepositoryProvider.overrideWithValue(_FarmerRepository()),
        localeControllerProvider.overrideWith(_TestLocaleController.new),
        farmerNotificationsProvider.overrideWith((ref) async => []),
        farmerFinanceProvider.overrideWith(
          (ref) async => FarmerFinanceData(
            reportingMonth: DateTime.utc(2026),
            loans: [],
            deductions: [],
          ),
        ),
        farmerDashboardProvider.overrideWith(
          (ref) async => FarmerDashboard(
            fullName: 'Test Farmer',
            farmerId: 'F001',
            farmerCode: 'F001',
            collectorName: 'Test Collector',
            isActive: true,
            fromUtc: DateTime.utc(2026),
            toUtc: DateTime.utc(2026, 2),
            monthlyCollectedWeightKg: 0,
            monthlyCollectionCount: 0,
            monthlyEarnings: 0,
            outstandingLoanBalance: 0,
          ),
        ),
      ],
      child: const TeaLedgerApp(),
    ),
  );
  await tester.pumpAndSettle();
}

DashboardBottomNav _nav(WidgetTester tester) =>
    tester.widget<DashboardBottomNav>(find.byType(DashboardBottomNav));

void main() {
  testWidgets('Profile is nested under Home and updates the shell language', (
    tester,
  ) async {
    await _startApp(tester);
    await tester.tap(find.byTooltip('Profile'));
    await tester.pumpAndSettle();

    expect(find.text('Profile'), findsOneWidget);
    expect(find.text('Farmer ID #F001'), findsOneWidget);
    expect(_nav(tester).items, hasLength(5));
    expect(_nav(tester).selectedIndex, 0);

    await tester.tap(find.byType(CircleAvatar).first);
    await tester.pumpAndSettle();
    expect(
      find.byType(FarmerProfileScreen, skipOffstage: false),
      findsOneWidget,
    );

    await tester.ensureVisible(find.text('Sinhala'));
    await tester.tap(find.text('Sinhala'));
    await tester.pumpAndSettle();
    for (final label in [
      'පැතිකඩ',
      'මුල් පිටුව',
      'පාස් පොත',
      'ආදායම',
      'මූල්‍ය',
      'පියවීම්',
    ]) {
      expect(find.text(label), findsOneWidget);
    }

    await tester.tap(find.byTooltip('දැනුම්දීම්'));
    await tester.pumpAndSettle();
    expect(find.text('දැනුම්දීම්'), findsOneWidget);
    await tester.tap(find.byTooltip('ආපසු'));
    await tester.pumpAndSettle();
    expect(find.text('පැතිකඩ'), findsOneWidget);
    await tester.tap(find.byTooltip('ආපසු'));
    await tester.pumpAndSettle();
    expect(find.byType(DashboardHeader), findsOneWidget);
  });

  testWidgets('Profile highlights Home without replacing Finance', (
    tester,
  ) async {
    await _startApp(tester);
    await tester.tap(find.text('Finance'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Profile'));
    await tester.pumpAndSettle();
    expect(find.text('Profile'), findsOneWidget);
    expect(_nav(tester).selectedIndex, 0);

    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(_nav(tester).selectedIndex, 3);

    await tester.tap(find.byTooltip('Profile'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Home'));
    await tester.pumpAndSettle();
    expect(find.text('Is your tea ready?'), findsOneWidget);

    await tester.tap(find.text('Finance'));
    await tester.pumpAndSettle();
    expect(_nav(tester).selectedIndex, 3);
    expect(find.byType(FarmerProfileScreen), findsNothing);
  });
}
