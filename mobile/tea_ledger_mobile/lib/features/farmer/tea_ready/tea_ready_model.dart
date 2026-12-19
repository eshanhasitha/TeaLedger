enum CollectionRequestStatus {
  pending,
  accepted,
  rejected,
  cancelled,
  notCollected,
  collected;

  static CollectionRequestStatus fromJson(Object value) {
    final numeric = int.tryParse(value.toString());

    if (numeric != null && numeric >= 0 && numeric < values.length) {
      return values[numeric];
    }

    final normalized = value.toString().toLowerCase().replaceAll(
      RegExp(r'[\s_-]'),
      '',
    );

    return switch (normalized) {
      'pending' => pending,
      'accepted' => accepted,
      'rejected' => rejected,
      'cancelled' => cancelled,
      'notcollected' => notCollected,
      'collected' => collected,

      _ => throw FormatException('Unknown collection request status: $value'),
    };
  }

  String get displayName => switch (this) {
    pending => 'Pending',
    accepted => 'Accepted',
    rejected => 'Rejected',
    cancelled => 'Cancelled',
    notCollected => 'Not Collected',
    collected => 'Collected',
  };

  bool get isActive => this == pending || this == accepted;
}

class TeaReadyRequest {
  const TeaReadyRequest({
    required this.id,
    required this.farmerId,
    required this.farmerName,
    required this.farmerCode,
    required this.estimatedQuantityKg,
    required this.status,
    required this.requestedAt,
    this.numberOfBags,
    this.respondedAt,
    this.collectorNote,
    this.acceptedByCollectorId,
    this.acceptedByCollectorName,
    this.acceptedAt,
    this.collectedAt,
    this.finalWeightKg,
    this.collectionId,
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

  final String? collectorNote;

  final String? acceptedByCollectorId;
  final String? acceptedByCollectorName;

  final DateTime? acceptedAt;
  final DateTime? collectedAt;

  final double? finalWeightKg;
  final String? collectionId;

  String get requestNumber {
    final cleanId = id.replaceAll('-', '');

    final length = cleanId.length >= 8 ? 8 : cleanId.length;

    return 'TR-${cleanId.substring(0, length).toUpperCase()}';
  }

  bool get wasAccepted =>
      acceptedAt != null || status == CollectionRequestStatus.accepted;

  bool get isCollected => status == CollectionRequestStatus.collected;

  DateTime? get acceptanceTime {
    if (acceptedAt != null) {
      return acceptedAt;
    }

    if (status == CollectionRequestStatus.accepted) {
      return respondedAt;
    }

    return null;
  }

  static DateTime? _parseDate(Object? value) {
    if (value == null) return null;

    return DateTime.parse(value.toString());
  }

  factory TeaReadyRequest.fromJson(Map<String, dynamic> json) {
    return TeaReadyRequest(
      id: json['id'] as String,

      farmerId: json['farmerId'] as String,

      farmerName: json['farmerName']?.toString() ?? '',

      farmerCode: json['farmerCode']?.toString() ?? '',

      estimatedQuantityKg: (json['estimatedQuantityKg'] as num).toDouble(),

      numberOfBags: (json['numberOfBags'] as num?)?.toInt(),

      status: CollectionRequestStatus.fromJson(json['status'] as Object),

      requestedAt: DateTime.parse(json['requestedAt'] as String),

      respondedAt: _parseDate(json['respondedAt']),

      collectorNote: json['collectorNote']?.toString(),

      acceptedByCollectorId: json['acceptedByCollectorId']?.toString(),

      acceptedByCollectorName: json['acceptedByCollectorName']?.toString(),

      acceptedAt: _parseDate(json['acceptedAt']),

      collectedAt: _parseDate(json['collectedAt']),

      finalWeightKg: (json['finalWeightKg'] as num?)?.toDouble(),

      collectionId: json['collectionId']?.toString(),
    );
  }
}
