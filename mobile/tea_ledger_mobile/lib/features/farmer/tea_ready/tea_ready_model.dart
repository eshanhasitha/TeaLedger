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

      respondedAt: json['respondedAt'] == null
          ? null
          : DateTime.parse(json['respondedAt'] as String),

      collectorNote: json['collectorNote']?.toString(),
    );
  }
}
