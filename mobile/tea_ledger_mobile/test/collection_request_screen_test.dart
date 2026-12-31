import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tea_ledger_mobile/app/app.dart';
import 'package:tea_ledger_mobile/core/auth/auth_providers.dart';
import 'package:tea_ledger_mobile/core/localization/locale_controller.dart';
import 'package:tea_ledger_mobile/features/authentication/data/auth_models.dart';
import 'package:tea_ledger_mobile/features/authentication/data/auth_repository.dart';
import 'package:tea_ledger_mobile/features/authentication/presentation/login_screen.dart';
import 'package:tea_ledger_mobile/features/collector/collection_requests/collection_request_controller.dart';
import 'package:tea_ledger_mobile/features/collector/collection_requests/collection_request_model.dart';
import 'package:tea_ledger_mobile/features/collector/collection_requests/collection_request_repository.dart';
import 'package:tea_ledger_mobile/features/collector/dashboard/collector_dashboard_screen.dart';
import 'package:tea_ledger_mobile/features/collector/dashboard/collector_today_provider.dart';
import 'package:tea_ledger_mobile/features/collector/dashboard/widgets/dashboard_tea_price_card.dart';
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

  @override
  Future<void> logout() async {}
}

class _LocaleController extends Notifier<Locale> implements LocaleController {
  @override
  Locale build() => const Locale('en');

  @override
  Future<void> restoreLanguage() async {}

  @override
  Future<void> setLanguage(String languageCode) async {}
}

// Seven in the morning in Sri Lanka, [daysAgo] days before today.
DateTime _morning(int daysAgo) {
  final now = DateTime.now().toUtc().add(const Duration(hours: 5, minutes: 30));
  return DateTime.utc(now.year, now.month, now.day - daysAgo, 1, 30);
}

CollectionRequest _request(
  String id,
  String name,
  CollectionRequestStatus status, {
  int daysAgo = 0,
  String? note,
}) => CollectionRequest(
  id: '$id-47b1-4b26-8a51-8712ac680001',
  farmerId: id,
  farmerName: name,
  farmerCode: 'F001',
  estimatedQuantityKg: 30,
  numberOfBags: 3,
  status: status,
  requestedAt: _morning(daysAgo),
  collectorNote: note,
);

class _Repository extends Fake implements CollectionRequestRepository {
  List<CollectionRequest> requests = [
    _request('e3721042', 'Kamal Perera', CollectionRequestStatus.pending),
    _request(
      'e3721044',
      'Sunil Jayasuriya',
      CollectionRequestStatus.pending,
      daysAgo: 1,
    ),
    _request(
      'e3721041',
      'Anura Bandara',
      CollectionRequestStatus.accepted,
      note: 'Coming at noon',
    ),
  ];
  Object? error;
  final decisions = <String>[];

  @override
  Future<List<CollectionRequest>> getRequests({
    CollectionRequestStatus? status,
    bool todayOnly = false,
  }) async {
    if (error case final error?) throw error;
    return requests;
  }

  @override
  Future<CollectionRequest> decideRequest({
    required String requestId,
    required String decision,
    String? note,
  }) async {
    decisions.add('${requestId.substring(0, 8)} $decision "$note"');
    if (error case final error?) throw error;
    return _request(
      requestId.substring(0, 8),
      'Kamal Perera',
      decision == 'accept'
          ? CollectionRequestStatus.accepted
          : CollectionRequestStatus.rejected,
    );
  }

  @override
  String getErrorMessage(Object error) => 'Cannot connect to TeaLedger.';
}

void main() {
  late _Repository repository;
  late int dashboardReads;

  setUp(() {
    repository = _Repository();
    dashboardReads = 0;
  });

  // Opens the real app as a collector and goes to Collection Requests.
  Future<void> openRequests(WidgetTester tester) async {
    tester.view
      ..physicalSize = const Size(412, 900)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(_AuthRepository()),
          localeControllerProvider.overrideWith(_LocaleController.new),
          collectorTodayProvider.overrideWith((ref) async {
            dashboardReads++;
            return const CollectorTodayData(requests: []);
          }),
          dashboardCurrentTeaPriceProvider.overrideWith((ref) async => null),
          collectionRequestRepositoryProvider.overrideWithValue(repository),
        ],
        child: const TeaLedgerApp(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('View all collection requests'));
    await tester.pumpAndSettle();
  }

  testWidgets('shows pending requests inside the collector shell', (
    tester,
  ) async {
    await openRequests(tester);

    expect(find.text('Collection Requests'), findsOneWidget);
    expect(find.byType(DashboardHeader), findsNothing);
    expect(
      tester
          .widget<DashboardBottomNav>(find.byType(DashboardBottomNav))
          .selectedIndex,
      0,
    );

    expect(find.text('2 pending requests in your area'), findsOneWidget);
    expect(find.text('#TR-E3721042 · Today 07:00'), findsOneWidget);
    expect(find.text('#TR-E3721044 · Yesterday 07:00'), findsOneWidget);
    expect(find.text('Estimated 30 kg · 3 bags'), findsNWidgets(2));
    expect(find.text('KP'), findsOneWidget);
    expect(find.text('Anura Bandara'), findsNothing);
  });

  testWidgets('filters by status', (tester) async {
    await openRequests(tester);

    // "Accepted" is only the filter until an accepted request is listed.
    await tester.tap(find.text('Accepted'));
    await tester.pumpAndSettle();
    expect(find.text('Anura Bandara'), findsOneWidget);
    expect(find.text('Kamal Perera'), findsNothing);
    expect(find.text('2 pending requests in your area'), findsOneWidget);

    await tester.tap(find.text('All'));
    await tester.pumpAndSettle();
    expect(find.text('Anura Bandara'), findsOneWidget);
    expect(find.text('Kamal Perera'), findsOneWidget);
  });

  testWidgets('accepts a request with a note and updates the dashboard', (
    tester,
  ) async {
    await openRequests(tester);
    await tester.tap(find.text('Kamal Perera'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Coming at noon');
    await tester.tap(find.text('Accept'));
    await tester.pumpAndSettle();

    expect(repository.decisions, ['e3721042 accept "Coming at noon"']);
    expect(find.text('Request accepted successfully.'), findsOneWidget);
    expect(find.text('Kamal Perera'), findsNothing);
    expect(find.text('1 pending request in your area'), findsOneWidget);

    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.byType(CollectorDashboardScreen), findsOneWidget);
    expect(dashboardReads, 2);
  });

  testWidgets('rejects a request', (tester) async {
    await openRequests(tester);
    await tester.tap(find.text('Kamal Perera'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Reject'));
    await tester.pumpAndSettle();

    expect(repository.decisions, ['e3721042 reject ""']);
    expect(find.text('Kamal Perera'), findsNothing);
  });

  testWidgets('Cancel does not send a decision', (tester) async {
    await openRequests(tester);
    await tester.tap(find.text('Kamal Perera'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(repository.decisions, isEmpty);
    expect(find.text('Kamal Perera'), findsOneWidget);
  });

  testWidgets('accepted requests open as read only', (tester) async {
    await openRequests(tester);
    await tester.tap(find.text('Accepted'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Anura Bandara'));
    await tester.pumpAndSettle();

    expect(find.text('Coming at noon'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
    expect(find.text('Accept'), findsNothing);
    expect(find.text('Reject'), findsNothing);
    expect(find.text('Close'), findsOneWidget);
  });

  testWidgets('keeps the request when a decision fails', (tester) async {
    await openRequests(tester);
    repository.error = Exception();
    await tester.tap(find.text('Kamal Perera'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Accept'));
    await tester.pumpAndSettle();

    expect(find.text('Cannot connect to TeaLedger.'), findsWidgets);
    expect(find.text('Kamal Perera'), findsOneWidget);
    expect(dashboardReads, 1);
  });

  testWidgets('shows an error and loads again on Try again', (tester) async {
    repository.error = Exception();
    await openRequests(tester);

    expect(find.text('Unable to load collection requests'), findsOneWidget);

    repository.error = null;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text('Kamal Perera'), findsOneWidget);
  });

  testWidgets('shows a message when nothing is pending', (tester) async {
    repository.requests = [];
    await openRequests(tester);

    expect(find.text('No pending collection requests'), findsOneWidget);
    expect(find.text('0 pending requests in your area'), findsOneWidget);
  });

  testWidgets('the Today tab goes back to the dashboard', (tester) async {
    await openRequests(tester);
    await tester.tap(find.text('Today'));
    await tester.pumpAndSettle();

    expect(find.text('Collection Requests'), findsNothing);
    expect(find.byType(DashboardHeader), findsOneWidget);
  });

  testWidgets('logging out while the screen is open does not crash', (
    tester,
  ) async {
    await openRequests(tester);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(DashboardBottomNav)),
    );

    await container.read(authControllerProvider).logout();
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.byType(LoginScreen), findsOneWidget);
  });
}
