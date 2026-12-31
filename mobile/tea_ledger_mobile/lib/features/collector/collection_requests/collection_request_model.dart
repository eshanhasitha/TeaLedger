enum CollectionRequestStatus {
  pending,
  accepted,
  rejected,
  cancelled,
  notCollected,
  collected;

  static CollectionRequestStatus fromJson(Object? value) {
    if (value is int) {
      if (value >= 0 && value < values.length) {
        return values[value];
      }
      throw FormatException('Unknown collection request status: $value');
    }

    final normalized = value
        .toString()
        .toLowerCase()
        .replaceAll('_', '')
        .replaceAll('-', '')
        .replaceAll(' ', '');

    switch (normalized) {
      case 'pending':
        return CollectionRequestStatus.pending;
      case 'accepted':
        return CollectionRequestStatus.accepted;
      case 'rejected':
        return CollectionRequestStatus.rejected;
      case 'cancelled':
        return CollectionRequestStatus.cancelled;
      case 'notcollected':
        return CollectionRequestStatus.notCollected;
      case 'collected':
        return CollectionRequestStatus.collected;
      default:
        throw FormatException('Unknown collection request status: $value');
    }
  }

  String get displayName {
    switch (this) {
      case CollectionRequestStatus.pending:
        return 'Pending';
      case CollectionRequestStatus.accepted:
        return 'Accepted';
      case CollectionRequestStatus.rejected:
        return 'Rejected';
      case CollectionRequestStatus.cancelled:
        return 'Cancelled';
      case CollectionRequestStatus.notCollected:
        return 'Not collected';
      case CollectionRequestStatus.collected:
        return 'Collected';
    }
  }

  String get apiValue {
    switch (this) {
      case CollectionRequestStatus.pending:
        return 'Pending';
      case CollectionRequestStatus.accepted:
        return 'Accepted';
      case CollectionRequestStatus.rejected:
        return 'Rejected';
      case CollectionRequestStatus.cancelled:
        return 'Cancelled';
      case CollectionRequestStatus.notCollected:
        return 'NotCollected';
      case CollectionRequestStatus.collected:
        return 'Collected';
    }
  }
}

class CollectionRequest {
  const CollectionRequest({
    required this.id,
    required this.farmerId,
    required this.farmerName,
    required this.farmerCode,
    required this.estimatedQuantityKg,
    required this.status,
    required this.requestedAt,
    this.numberOfBags,
    this.respondedAt,
    this.acceptedAt,
    this.collectorNote,
    this.collectionId,
    this.collectedAt,
    this.finalWeightKg,
  });

  final String id;
  final String farmerId;
  final String farmerName;
  final String farmerCode;

  final double estimatedQuantityKg;
  final int? numberOfBags;

  final CollectionRequestStatus status;

  final DateTime requestedAt;
  final DateTime? respondedAt;
  final DateTime? acceptedAt;

  final String? collectorNote;
  final String? collectionId;
  final DateTime? collectedAt;
  final double? finalWeightKg;

  String get initials {
    final parts = farmerName
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .toList();

    if (parts.isEmpty) return 'F';

    if (parts.length == 1) {
      return String.fromCharCode(parts.first.runes.first).toUpperCase();
    }

    return (String.fromCharCode(parts.first.runes.first) +
            String.fromCharCode(parts.last.runes.first))
        .toUpperCase();
  }

  bool get isPending =>
      status == CollectionRequestStatus.pending ||
      status == CollectionRequestStatus.accepted;

  // The request status is authoritative. Older API responses may omit the
  // related collection ID, but the dashboard still needs to show the item.
  bool get isCollected => status == CollectionRequestStatus.collected;

  bool get isNotCollected => status == CollectionRequestStatus.notCollected;

  // Same rule as the backend's todayOnly filter, using Sri Lanka days.
  // Unfinished requests stay on the list until they are collected, even when
  // the farmer sent them on an earlier day.
  bool belongsToToday(DateTime now) {
    if (isPending) return true;
    if (!isCollected && !isNotCollected) return false;

    const offset = Duration(hours: 5, minutes: 30);

    final finished = ((isCollected ? collectedAt : respondedAt) ?? requestedAt)
        .toUtc()
        .add(offset);
    final today = now.toUtc().add(offset);

    return finished.year == today.year &&
        finished.month == today.month &&
        finished.day == today.day;
  }

  factory CollectionRequest.fromJson(Map<String, dynamic> json) {
    final quantity = json['estimatedQuantityKg'];

    if (quantity is! num) {
      throw const FormatException('Invalid estimated collection quantity.');
    }

    return CollectionRequest(
      id: json['id'].toString(),
      farmerId: json['farmerId'].toString(),
      farmerName: json['farmerName']?.toString() ?? '',
      farmerCode: json['farmerCode']?.toString() ?? '',
      estimatedQuantityKg: quantity.toDouble(),
      numberOfBags: (json['numberOfBags'] as num?)?.toInt(),
      status: CollectionRequestStatus.fromJson(json['status']),
      requestedAt: DateTime.parse(json['requestedAt'].toString()),
      respondedAt: json['respondedAt'] == null
          ? null
          : DateTime.parse(json['respondedAt'].toString()),
      acceptedAt: json['acceptedAt'] == null
          ? null
          : DateTime.parse(json['acceptedAt'].toString()),
      collectorNote: json['collectorNote']?.toString(),
      collectionId: json['collectionId']?.toString(),
      collectedAt: json['collectedAt'] == null
          ? null
          : DateTime.parse(json['collectedAt'].toString()),
      finalWeightKg: (json['finalWeightKg'] as num?)?.toDouble(),
    );
  }
}
