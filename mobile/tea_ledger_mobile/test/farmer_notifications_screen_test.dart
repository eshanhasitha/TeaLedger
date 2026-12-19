import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tea_ledger_mobile/features/farmer/notifications/farmer_notification_controller.dart';
import 'package:tea_ledger_mobile/features/farmer/notifications/farmer_notification_model.dart';
import 'package:tea_ledger_mobile/features/farmer/notifications/farmer_notifications_screen.dart';

void main() {
  testWidgets('pulling down on an empty inbox loads new notifications', (
    tester,
  ) async {
    var notifications = <FarmerNotification>[];
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          farmerNotificationsProvider.overrideWith(
            (ref) async => notifications,
          ),
        ],
        child: const MaterialApp(
          localizationsDelegates: [GlobalMaterialLocalizations.delegate],
          home: Scaffold(body: FarmerNotificationsScreen()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('No notifications yet'), findsOneWidget);

    notifications = [
      FarmerNotification(
        id: '1',
        title: 'Tea collection confirmed',
        message: 'Final weight 33 kg recorded.',
        entityType: 'Collection',
        entityId: 'collection-1',
        createdAt: DateTime.utc(2026, 9, 9),
        readAt: null,
      ),
    ];
    await tester.drag(find.byType(ListView), const Offset(0, 400));
    await tester.pumpAndSettle();

    expect(find.text('Final weight 33 kg recorded.'), findsOneWidget);
    expect(find.text('No notifications yet'), findsNothing);
  });
}
