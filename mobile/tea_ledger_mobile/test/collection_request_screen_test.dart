import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tea_ledger_mobile/core/auth/auth_providers.dart';
import 'package:tea_ledger_mobile/features/authentication/presentation/login_screen.dart';
import 'package:tea_ledger_mobile/shared/widgets/dashboard_bottom_nav.dart';
import 'package:tea_ledger_mobile/shared/widgets/dashboard_header.dart';

import 'support/collection_request_fakes.dart';

void main() {
  late FakeRequestRepository repository;

  setUp(() => repository = FakeRequestRepository());

  Future<void> openRequests(WidgetTester tester) =>
      openCollectionRequests(tester, requests: repository);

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
