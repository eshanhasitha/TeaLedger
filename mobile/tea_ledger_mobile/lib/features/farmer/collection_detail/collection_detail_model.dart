enum FarmerCollectionStatus {
  pending,
  collected,
  cancelled,
  synced;

  static FarmerCollectionStatus fromJson(Object? value) {
    final numeric = int.tryParse(value.toString());

    if (numeric != null && numeric >= 0 && numeric < values.length) {
      return values[numeric];
    }

    return switch (value.toString().toLowerCase()) {
      'pending' => pending,
      'collected' => collected,
      'cancelled' => cancelled,
      'synced' => synced,
      _ => throw FormatException('Unknown collection status: $value'),
    };
  }

  String get displayName => switch (this) {
    pending => 'Pending',
    collected => 'Collected',
    cancelled => 'Cancelled',
    synced => 'Synced',
  };
}

class FarmerCollectionDetail {
  const FarmerCollectionDetail({
    required this.id,
    required this.farmerId,
    required this.farmerName,
    required this.farmerCode,
    required this.requestId,
    required this.grossWeight,
    required this.waterReduction,
    required this.bagWeight,
    required this.otherReduction,
    required this.finalWeight,
    required this.pricePerKg,
    required this.totalAmount,
    required this.status,
    required this.collectedAt,
    this.collectorId,
    this.collectorName,
    this.hasWeightVerification,
    this.isPostedToPassbook,
  });

  final String id;

  final String farmerId;
  final String farmerName;
  final String farmerCode;

  final String requestId;

  final String? collectorId;
  final String? collectorName;

  final double grossWeight;
  final double waterReduction;
  final double bagWeight;
  final double otherReduction;
  final double finalWeight;

  final double pricePerKg;
  final double totalAmount;

  final FarmerCollectionStatus status;

  final DateTime collectedAt;

  final bool? hasWeightVerification;
  final bool? isPostedToPassbook;

  bool get isVerified =>
      hasWeightVerification == true &&
      (status == FarmerCollectionStatus.collected ||
          status == FarmerCollectionStatus.synced);

  bool get isPending => status == FarmerCollectionStatus.pending;

  bool get isCancelled => status == FarmerCollectionStatus.cancelled;

  bool get hasFinalValues =>
      status == FarmerCollectionStatus.collected ||
      status == FarmerCollectionStatus.synced;

  bool get isPosted => isPostedToPassbook == true;

  DateTime get sriLankaCollectedAt =>
      collectedAt.toUtc().add(const Duration(hours: 5, minutes: 30));

  factory FarmerCollectionDetail.fromJson(Map<String, dynamic> json) {
    return FarmerCollectionDetail(
      id: json['id'] as String,

      farmerId: json['farmerId'] as String,

      farmerName: json['farmerName']?.toString() ?? '',

      farmerCode: json['farmerCode']?.toString() ?? '',

      requestId: json['requestId'] as String,

      collectorId: json['collectorId']?.toString(),

      collectorName: json['collectorName']?.toString(),

      grossWeight: _number(json['grossWeight']),

      waterReduction: _number(json['waterReduction']),

      bagWeight: _number(json['bagWeight']),

      otherReduction: _number(json['otherReduction']),

      finalWeight: _number(json['finalWeight']),

      pricePerKg: _number(json['pricePerKg']),

      totalAmount: _number(json['totalAmount']),

      status: FarmerCollectionStatus.fromJson(json['status']),

      collectedAt: DateTime.parse(json['collectedAt'] as String).toUtc(),

      hasWeightVerification: json['hasWeightVerification'] as bool?,

      isPostedToPassbook: json['isPostedToPassbook'] as bool?,
    );
  }

  static double _number(Object? value) {
    if (value is! num || !value.isFinite) {
      throw const FormatException('Invalid collection numeric value.');
    }

    return value.toDouble();
  }
}
