import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:tea_ledger_mobile/features/farmer/tea_ready/tea_ready_model.dart';

import 'package:tea_ledger_mobile/features/farmer/tea_ready/request_submitted_args.dart';

import 'package:tea_ledger_mobile/features/farmer/tea_ready/request_submitted_screen.dart';

TeaReadyRequest createRequest({
  int? bags = 3,
  CollectionRequestStatus status = CollectionRequestStatus.pending,
}) {
  return TeaReadyRequest(
    id: 'a53d1043-9b13-4b10-98f5-012345678901',

    farmerId: 'farmer-001',

    farmerName: 'Test Farmer',

    farmerCode: '8492',

    estimatedQuantityKg: 30,

    numberOfBags: bags,

    status: status,

    requestedAt: DateTime.utc(2026, 12, 20, 3, 42),
  );
}

Future<void> pumpSubmittedScreen(
  WidgetTester tester, {
  TeaReadyRequest? request,
  String? collectorName = 'Nimal Silva',
}) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: RequestSubmittedScreen(
          args: RequestSubmittedArgs(
            request: request ?? createRequest(),
            collectorName: collectorName,
          ),
        ),
      ),
    ),
  );

  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Displays successful request details', (tester) async {
    await pumpSubmittedScreen(tester);

    expect(find.text('Request sent'), findsOneWidget);

    expect(find.text('#TR-A53D1043'), findsOneWidget);

    expect(find.text('30 kg'), findsOneWidget);

    expect(find.text('3'), findsOneWidget);

    expect(find.text('Pending'), findsOneWidget);

    expect(find.textContaining('Nimal Silva'), findsOneWidget);

    expect(find.textContaining('09:12'), findsOneWidget);
  });

  testWidgets('Handles missing collector name', (tester) async {
    await pumpSubmittedScreen(tester, collectorName: null);

    expect(
      find.text('Your collector has been notified about your request.'),
      findsOneWidget,
    );

    expect(find.textContaining('null'), findsNothing);
  });

  testWidgets('Handles nullable bag count', (tester) async {
    await pumpSubmittedScreen(tester, request: createRequest(bags: null));

    expect(find.text('—'), findsOneWidget);
  });

  testWidgets('Uses actual request status', (tester) async {
    await pumpSubmittedScreen(
      tester,
      request: createRequest(status: CollectionRequestStatus.accepted),
    );

    expect(find.text('Accepted'), findsOneWidget);

    expect(find.text('Pending'), findsNothing);
  });

  for (final destination in ['/farmer/my-requests', '/farmer']) {
    testWidgets('Navigates to $destination', (tester) async {
      final router = GoRouter(
        initialLocation: '/farmer/request-submitted',

        routes: [
          GoRoute(
            path: '/farmer/request-submitted',

            builder: (context, state) => Scaffold(
              body: RequestSubmittedScreen(
                args: RequestSubmittedArgs(
                  request: createRequest(),
                  collectorName: 'Nimal Silva',
                ),
              ),
            ),
          ),

          GoRoute(
            path: '/farmer/my-requests',

            builder: (context, state) =>
                const Scaffold(body: Text('My Requests destination')),
          ),

          GoRoute(
            path: '/farmer',

            builder: (context, state) =>
                const Scaffold(body: Text('Farmer Home destination')),
          ),
        ],
      );

      addTearDown(router.dispose);

      await tester.pumpWidget(MaterialApp.router(routerConfig: router));

      await tester.pumpAndSettle();

      final isRequests = destination == '/farmer/my-requests';

      final button = find.text(
        isRequests ? 'View my requests' : 'Back to home',
      );

      await tester.ensureVisible(button);

      await tester.tap(button);

      await tester.pumpAndSettle();

      expect(
        find.text(
          isRequests ? 'My Requests destination' : 'Farmer Home destination',
        ),
        findsOneWidget,
      );
    });
  }
}
