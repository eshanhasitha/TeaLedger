import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tea_ledger_mobile/app/app.dart';
import 'package:tea_ledger_mobile/core/api/api_client.dart';
import 'package:tea_ledger_mobile/core/auth/auth_providers.dart';
import 'package:tea_ledger_mobile/core/localization/locale_controller.dart';
import 'package:tea_ledger_mobile/features/authentication/data/auth_models.dart';
import 'package:tea_ledger_mobile/features/authentication/data/auth_repository.dart';
import 'package:tea_ledger_mobile/features/collector/dashboard/collector_today_provider.dart';
import 'package:tea_ledger_mobile/features/collector/dashboard/widgets/dashboard_tea_price_card.dart';
import 'package:tea_ledger_mobile/features/collector/reports/collector_report_model.dart';
import 'package:tea_ledger_mobile/features/collector/reports/collector_report_provider.dart';
import 'package:tea_ledger_mobile/features/collector/reports/collector_report_repository.dart';
import 'package:tea_ledger_mobile/features/collector/reports/collector_reports_screen.dart';
import 'package:tea_ledger_mobile/shared/widgets/dashboard_bottom_nav.dart';
import 'package:tea_ledger_mobile/shared/widgets/dashboard_header.dart';

class _AuthRepository extends Fake implements AuthRepository {
  @override
  Future<CurrentUser> getCurrentUser() async => const CurrentUser(
    userId: '1',
    fullName: 'Test Collector',
    phoneNumber: '0771234567',
    role: 'Collector',
    isActive: true,
  );
}

class _LocaleController extends Notifier<Locale> implements LocaleController {
  _LocaleController(this.languageCode);

  final String languageCode;

  @override
  Locale build() => Locale(languageCode);

  @override
  Future<void> restoreLanguage() async {}

  @override
  Future<void> setLanguage(String languageCode) async {}
}

class _ReportRepository extends Fake implements CollectorReportRepository {
  CollectorReportSummary report = _report();
  Object? error;
  int reads = 0;

  @override
  Future<CollectorReportSummary> getSummary() async {
    reads++;
    if (error case final error?) throw error;
    return report;
  }

  @override
  String getErrorMessage(Object error) =>
      CollectorReportRepository(_NoApiClient()).getErrorMessage(error);
}

class _NoApiClient extends Fake implements ApiClient {}

CollectorReportSummary _report({
  double today = 612,
  int farmers = 4,
  int loans = 2,
}) => CollectorReportSummary(
  reportDate: DateTime(2027, 1, 9),
  collectedTodayKg: today,
  collectedThisMonthKg: 7420,
  collectedPreviousMonthKg: 7140,
  dailyCollections: [
    for (var day = 3; day <= 9; day++)
      DailyCollectionSummary(
        date: DateTime(2027, 1, day),
        totalWeightKg: day == 5 ? 0 : day * 100,
      ),
  ],
  monthlyCollections: [
    for (var index = 0; index < 6; index++)
      MonthlyCollectionSummary(
        year: index == 5 ? 2027 : 2026,
        month: index == 5 ? 1 : 8 + index,
        totalWeightKg: 1000.0 * (index + 1),
      ),
  ],
  farmerCollections: [
    for (var index = 1; index <= farmers; index++)
      FarmerCollectionSummary(
        farmerId: 'farmer-$index',
        farmerName: 'Farmer $index',
        totalWeightKg: 150.5 - index,
        collectionCount: 1,
      ),
  ],
  outstandingLoans: [
    for (var index = 1; index <= loans; index++)
      FarmerOutstandingLoan(
        farmerId: 'farmer-$index',
        farmerName: 'Borrower $index',
        outstandingBalance: 15000.0 * index,
        activeLoanCount: 1,
      ),
  ],
);

void main() {
  late _ReportRepository repository;

  setUp(() => repository = _ReportRepository());

  Finder navItem(String label) => find.descendant(
    of: find.byType(DashboardBottomNav),
    matching: find.text(label),
  );

  // Opens the real app as a collector and goes to the Reports tab.
  Future<void> openReports(
    WidgetTester tester, {
    String languageCode = 'en',
  }) async {
    tester.view
      ..physicalSize = const Size(412, 1400)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(_AuthRepository()),
          localeControllerProvider.overrideWith(
            () => _LocaleController(languageCode),
          ),
          collectorTodayProvider.overrideWith(
            (ref) async => const CollectorTodayData(requests: []),
          ),
          dashboardCurrentTeaPriceProvider.overrideWith((ref) async => null),
          collectorReportRepositoryProvider.overrideWithValue(repository),
        ],
        child: const TeaLedgerApp(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.description_outlined));
    await tester.pumpAndSettle();
  }

  testWidgets('shows the daily report inside the collector shell', (
    tester,
  ) async {
    await openReports(tester);

    expect(find.byType(DashboardHeader), findsOneWidget);
    expect(find.byType(DashboardBottomNav), findsOneWidget);
    expect(find.text('Collected today'), findsOneWidget);
    expect(find.text('612 kg'), findsOneWidget);
    expect(find.text('January so far'), findsOneWidget);
    expect(find.text('7,420 kg'), findsOneWidget);
    expect(find.text('Daily collection (kg) · last 7 days'), findsOneWidget);
    expect(find.text('Farmer-wise collection · January'), findsOneWidget);
    expect(find.text('Rs. 15,000'), findsOneWidget);
    expect(find.text('Total outstanding'), findsNothing);
  });

  testWidgets('switches to the monthly report', (tester) async {
    await openReports(tester);
    await tester.tap(find.text('Monthly'));
    await tester.pumpAndSettle();

    // The month before January belongs to the previous year.
    expect(find.text('December 2026'), findsOneWidget);
    expect(find.text('7,140 kg'), findsOneWidget);
    expect(
      find.text('Monthly collection (kg) · last 6 months'),
      findsOneWidget,
    );
    expect(find.text('Total outstanding'), findsOneWidget);
    expect(find.text('Rs. 45,000'), findsOneWidget);
    expect(repository.reads, 1);
  });

  testWidgets('expands and collapses the farmer list', (tester) async {
    await openReports(tester);

    expect(find.text('Farmer 3'), findsOneWidget);
    expect(find.text('Farmer 4'), findsNothing);

    await tester.tap(find.text('View all 4 farmers'));
    await tester.pumpAndSettle();
    expect(find.text('Farmer 4'), findsOneWidget);

    await tester.tap(find.text('Show less'));
    await tester.pumpAndSettle();
    expect(find.text('Farmer 4'), findsNothing);
  });

  testWidgets('lines up the values on the right edge', (tester) async {
    await openReports(tester);

    // 412 wide, minus the page padding, card border and card padding.
    for (final value in ['149.5 kg', 'Rs. 15,000']) {
      expect(tester.getTopRight(find.text(value)).dx, 412 - 16 - 1 - 16);
    }
  });

  testWidgets('expands the outstanding loan list', (tester) async {
    repository.report = _report(farmers: 1, loans: 5);
    await openReports(tester);

    expect(find.text('Borrower 5'), findsNothing);

    await tester.tap(find.text('View all 5 balances'));
    await tester.pumpAndSettle();
    expect(find.text('Borrower 5'), findsOneWidget);
  });

  testWidgets('shows empty messages without collections or loans', (
    tester,
  ) async {
    repository.report = _report(today: 0, farmers: 0, loans: 0);
    await openReports(tester);

    expect(find.text('0 kg'), findsOneWidget);
    expect(find.text('No collections recorded this month.'), findsOneWidget);
    expect(find.text('No outstanding loan balances.'), findsOneWidget);
  });

  testWidgets('shows an error and loads again on Try again', (tester) async {
    repository.error = DioException(requestOptions: RequestOptions());
    await openReports(tester);

    expect(find.text('Unable to load reports'), findsOneWidget);
    expect(
      find.text('Check your internet connection and try again.'),
      findsOneWidget,
    );

    // It must wait for the collector instead of retrying on its own.
    await tester.pump(const Duration(seconds: 30));
    expect(repository.reads, 1);

    repository.error = null;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text('612 kg'), findsOneWidget);
  });

  testWidgets('does not blame the connection for a server error', (
    tester,
  ) async {
    final options = RequestOptions();
    repository.error = DioException(
      requestOptions: options,
      response: Response(requestOptions: options, statusCode: 500),
    );
    await openReports(tester);

    expect(
      find.text(
        'The server could not load your reports. Please try again later.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('pulling down loads the report again', (tester) async {
    await openReports(tester);
    repository.report = _report(today: 700);

    await tester.fling(
      find.text('Collected today'),
      const Offset(0, 500),
      1000,
    );
    await tester.pumpAndSettle();

    expect(repository.reads, 2);
    expect(find.text('700 kg'), findsOneWidget);
  });

  testWidgets('loads the report again when returning to the tab', (
    tester,
  ) async {
    await openReports(tester);

    await tester.tap(navItem('Today'));
    await tester.pumpAndSettle();
    expect(repository.reads, 1);

    repository.report = _report(today: 650);
    await tester.tap(find.byIcon(Icons.description_outlined));
    await tester.pumpAndSettle();

    expect(repository.reads, 2);
    expect(find.text('650 kg'), findsOneWidget);
  });

  testWidgets('works when the app language is Sinhala', (tester) async {
    await openReports(tester, languageCode: 'si');

    expect(find.text('612 kg'), findsOneWidget);
    expect(find.text('January so far'), findsOneWidget);
  });

  testWidgets('fits a small phone with large text', (tester) async {
    tester.view
      ..physicalSize = const Size(320, 640)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          collectorReportProvider.overrideWith((ref) async => _report()),
        ],
        child: MaterialApp(
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: const [Locale('en')],
          home: const Scaffold(body: CollectorReportsScreen()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Monthly'));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView), const Offset(0, -2000));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
