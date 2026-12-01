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
    this.respondedAt,
    this.collectorNote,
  });

  final String id;
  final String farmerId;
  final String farmerName;
  final String farmerCode;
  final double estimatedQuantityKg;
  final CollectionRequestStatus status;
  final DateTime requestedAt;
  final DateTime? respondedAt;
  final String? collectorNote;

  factory CollectionRequest.fromJson(Map<String, dynamic> json) {
    final quantity = json['estimatedQuantityKg'];

    if (quantity is! num) {
      throw const FormatException(
        'Invalid estimated quantity in collection request.',
      );
    }

    return CollectionRequest(
      id: json['id'].toString(),
      farmerId: json['farmerId'].toString(),
      farmerName: json['farmerName']?.toString() ?? '',
      farmerCode: json['farmerCode']?.toString() ?? '',
      estimatedQuantityKg: quantity.toDouble(),
      status: CollectionRequestStatus.fromJson(json['status']),
      requestedAt: DateTime.parse(json['requestedAt'].toString()),
      respondedAt: json['respondedAt'] == null
          ? null
          : DateTime.parse(json['respondedAt'].toString()),
      collectorNote: json['collectorNote']?.toString(),
    );
  }
}
