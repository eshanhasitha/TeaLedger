enum FarmerNotificationFilter { all, collections, settlements }

class FarmerNotification {
  const FarmerNotification({
    required this.id,
    required this.title,
    required this.message,
    required this.entityType,
    required this.entityId,
    required this.createdAt,
    required this.readAt,
  });

  final String id;
  final String title;
  final String message;
  final String entityType;
  final String? entityId;
  final DateTime createdAt;
  final DateTime? readAt;

  bool get isUnread => readAt == null;

  bool get isCollection => entityType.toLowerCase() == 'collection';

  bool get isSettlement => entityType.toLowerCase() == 'settlement';

  String get displayTitle {
    if (isCollection) return 'Collection recorded';

    return title;
  }

  DateTime get sriLankaCreatedAt =>
      createdAt.toUtc().add(const Duration(hours: 5, minutes: 30));

  bool matches(FarmerNotificationFilter filter) {
    switch (filter) {
      case FarmerNotificationFilter.all:
        return true;

      case FarmerNotificationFilter.collections:
        return isCollection;

      case FarmerNotificationFilter.settlements:
        return isSettlement;
    }
  }

  factory FarmerNotification.fromJson(Map<String, dynamic> json) {
    return FarmerNotification(
      id: json['id'] as String,
      title: json['title'] as String,
      message: json['message'] as String,
      entityType: json['entityType'] as String,
      entityId: json['entityId'] as String?,

      createdAt: DateTime.parse(json['createdAt'] as String).toUtc(),

      readAt: json['readAt'] == null
          ? null
          : DateTime.parse(json['readAt'] as String).toUtc(),
    );
  }
}
