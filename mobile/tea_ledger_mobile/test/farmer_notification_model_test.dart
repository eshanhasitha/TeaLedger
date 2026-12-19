import 'package:flutter_test/flutter_test.dart';

import 'package:tea_ledger_mobile/features/farmer/notifications/farmer_notification_model.dart';

Map<String, dynamic> notificationJson({
  String type = 'Collection',
  String? readAt,
}) {
  return {
    'id': 'notification-001',
    'title': 'Tea collection confirmed',
    'message': 'Final weight 33 kg recorded.',
    'entityType': type,
    'entityId': 'entity-001',
    'createdAt': '2026-09-09T08:30:00Z',
    'readAt': readAt,
  };
}

void main() {
  group('FarmerNotification', () {
    test('parses backend notification fields', () {
      final item = FarmerNotification.fromJson(notificationJson());

      expect(item.id, 'notification-001');
      expect(item.entityId, 'entity-001');
      expect(item.isCollection, isTrue);
      expect(item.isSettlement, isFalse);
    });

    test('null readAt means unread', () {
      final item = FarmerNotification.fromJson(notificationJson());

      expect(item.isUnread, isTrue);
    });

    test('non-null readAt means read', () {
      final item = FarmerNotification.fromJson(
        notificationJson(readAt: '2026-09-09T09:00:00Z'),
      );

      expect(item.isUnread, isFalse);
    });

    test('recognizes collection notifications', () {
      final item = FarmerNotification.fromJson(notificationJson());

      expect(item.matches(FarmerNotificationFilter.all), isTrue);

      expect(item.matches(FarmerNotificationFilter.collections), isTrue);

      expect(item.matches(FarmerNotificationFilter.settlements), isFalse);
    });

    test('recognizes settlement notifications', () {
      final item = FarmerNotification.fromJson(
        notificationJson(type: 'Settlement'),
      );

      expect(item.isSettlement, isTrue);

      expect(item.matches(FarmerNotificationFilter.settlements), isTrue);

      expect(item.matches(FarmerNotificationFilter.collections), isFalse);
    });

    test('supports case insensitive categories', () {
      final item = FarmerNotification.fromJson(
        notificationJson(type: 'COLLECTION'),
      );

      expect(item.isCollection, isTrue);
    });

    test('other categories remain in All filter', () {
      final item = FarmerNotification.fromJson(
        notificationJson(type: 'Announcement'),
      );

      expect(item.matches(FarmerNotificationFilter.all), isTrue);

      expect(item.isCollection, isFalse);
      expect(item.isSettlement, isFalse);
    });

    test('converts timestamp to Sri Lankan time', () {
      final item = FarmerNotification.fromJson(notificationJson());

      expect(item.sriLankaCreatedAt.hour, 14);
      expect(item.sriLankaCreatedAt.minute, 0);
    });

    test('uses collection title matching Figma', () {
      final item = FarmerNotification.fromJson(notificationJson());

      expect(item.displayTitle, 'Collection recorded');
    });
  });
}
