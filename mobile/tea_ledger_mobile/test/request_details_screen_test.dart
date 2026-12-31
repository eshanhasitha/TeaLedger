import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tea_ledger_mobile/features/collector/collection_requests/collection_request_model.dart';
import 'package:tea_ledger_mobile/features/collector/collection_requests/request_details_screen.dart';
import 'package:tea_ledger_mobile/features/collector/collections/record_collection_screen.dart';
import 'package:tea_ledger_mobile/shared/widgets/dashboard_bottom_nav.dart';
import 'package:tea_ledger_mobile/shared/widgets/dashboard_header.dart';

import 'support/collection_request_fakes.dart';

void main() {
  late FakeRequestRepository requests;
  late FakeFarmerRepository farmers;
  late int dashboardReads;

  setUp(() {
    requests = FakeRequestRepository();
    farmers = FakeFarmerRepository();
    dashboardReads = 0;
  });

  Future<void> openDetails(
    WidgetTester tester, {
    String farmer = 'Kamal Perera',
  }) async {
    await openCollectionRequests(
      tester,
      requests: requests,
      farmers: farmers,
      onDashboardRead: () => dashboardReads++,
    );
    await tester.tap(find.text('All'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(farmer));
    await tester.pumpAndSettle();
  }

  testWidgets('shows a pending request inside the collector shell', (
    tester,
  ) async {
    await openDetails(tester);

    expect(find.text('Request Details'), findsOneWidget);
    expect(find.byType(DashboardHeader), findsNothing);
    expect(
      tester
          .widget<DashboardBottomNav>(find.byType(DashboardBottomNav))
          .selectedIndex,
      0,
    );

    expect(find.text('Kamal Perera'), findsOneWidget);
    expect(find.text('F001 · Highland Block 03'), findsOneWidget);
    expect(find.text('Request #TR-E3721042'), findsOneWidget);
    expect(find.text('30 kg · 3 bags'), findsOneWidget);
    expect(find.text('Today 07:00'), findsNWidgets(2));
    expect(find.text('Waiting for you'), findsOneWidget);
    expect(find.text('Not yet'), findsOneWidget);
    expect(find.text('Accept & record collection'), findsOneWidget);
    expect(find.text('Decline request'), findsOneWidget);
  });

  testWidgets('shows only the farmer code when the address fails to load', (
    tester,
  ) async {
    farmers.fail = true;
    await openDetails(tester);

    expect(find.text('F001'), findsOneWidget);
    expect(find.text('Accept & record collection'), findsOneWidget);
  });

  testWidgets('accepts a request and opens Record Collection', (tester) async {
    await openDetails(tester);
    await tester.tap(find.text('Accept & record collection'));
    await tester.pumpAndSettle();

    expect(requests.decisions, ['e3721042 accept "null"']);
    final record = tester.widget<RecordCollectionScreen>(
      find.byType(RecordCollectionScreen),
    );
    expect(record.request.status, CollectionRequestStatus.accepted);

    // Leaving without saving keeps the request accepted.
    requests.requests = [
      testRequest('e3721042', 'Kamal Perera', CollectionRequestStatus.accepted),
    ];
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.text('Record collection'), findsOneWidget);
    expect(find.text('Decline request'), findsNothing);

    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.text('0 pending requests in your area'), findsOneWidget);
  });

  testWidgets('does not open Record Collection when accepting fails', (
    tester,
  ) async {
    await openDetails(tester);
    requests.error = Exception();
    await tester.tap(find.text('Accept & record collection'));
    await tester.pumpAndSettle();

    expect(find.byType(RecordCollectionScreen), findsNothing);
    expect(find.text('Cannot connect to TeaLedger.'), findsWidgets);
    expect(find.text('Accept & record collection'), findsOneWidget);
    expect(dashboardReads, 1);
  });

  testWidgets('declines a request with a reason', (tester) async {
    await openDetails(tester);
    await tester.tap(find.text('Decline request'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Heavy rain');
    await tester.tap(find.text('Decline'));
    await tester.pumpAndSettle();

    expect(requests.decisions, ['e3721042 reject "Heavy rain"']);
    expect(find.byType(RequestDetailsScreen), findsNothing);
    expect(find.text('Collection Requests'), findsOneWidget);
    expect(find.text('Request declined successfully.'), findsOneWidget);

    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(dashboardReads, 2);
  });

  testWidgets('Cancel does not decline the request', (tester) async {
    await openDetails(tester);
    await tester.tap(find.text('Decline request'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(requests.decisions, isEmpty);
    expect(find.text('Decline request'), findsOneWidget);
  });

  testWidgets('shows the accepted and collected times of a finished request', (
    tester,
  ) async {
    requests.requests = [
      testRequest(
        'e3721042',
        'Kamal Perera',
        CollectionRequestStatus.collected,
        daysAgo: 1,
        acceptedAt: morning(1).add(const Duration(hours: 1)),
        // The backend changes the response time when the tea is weighed.
        respondedAt: morning(0),
        collectedAt: morning(0),
        finalWeightKg: 27.5,
      ),
    ];
    await openDetails(tester);

    expect(find.text('Yesterday 08:00'), findsOneWidget);
    expect(find.text('Today 07:00'), findsOneWidget);
    expect(find.text('27.5 kg'), findsOneWidget);
    expect(find.text('Accept & record collection'), findsNothing);
    expect(find.text('Record collection'), findsNothing);
    expect(find.text('Back to requests'), findsOneWidget);
  });

  testWidgets('shows why a request was rejected', (tester) async {
    requests.requests = [
      testRequest(
        'e3721042',
        'Kamal Perera',
        CollectionRequestStatus.rejected,
        note: 'Heavy rain',
        respondedAt: morning(0),
      ),
    ];
    await openDetails(tester);

    expect(find.text('Heavy rain'), findsOneWidget);
    expect(find.text('This request has been declined.'), findsOneWidget);
    expect(find.text('Collected & weighed'), findsNothing);

    await tester.tap(find.text('Back to requests'));
    await tester.pumpAndSettle();
    expect(find.text('Collection Requests'), findsOneWidget);
  });

  testWidgets('does not show a request that is not assigned', (tester) async {
    await openCollectionRequests(tester, requests: requests);
    tester
        .element(find.text('Collection Requests'))
        .go('/collector/requests/another-request');
    await tester.pumpAndSettle();

    expect(find.text('Request unavailable'), findsOneWidget);

    await tester.tap(find.text('Back to requests'));
    await tester.pumpAndSettle();
    expect(find.text('2 pending requests in your area'), findsOneWidget);
  });

  testWidgets('fits a small phone with large text', (tester) async {
    await openDetails(tester);
    tester.view.physicalSize = const Size(340, 900);
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
  });
}
