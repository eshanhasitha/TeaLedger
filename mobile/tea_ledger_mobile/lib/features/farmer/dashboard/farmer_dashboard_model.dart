class FarmerDashboard {
  const FarmerDashboard({
    required this.farmerId,
    required this.farmerCode,
    required this.fullName,
    required this.collectorName,
    required this.isActive,
    required this.fromUtc,
    required this.toUtc,
    required this.monthlyCollectedWeightKg,
    required this.monthlyCollectionCount,
    required this.monthlyEarnings,
    required this.outstandingLoanBalance,
    this.teaPricePerKg,
    this.originalLoanAmount,
    this.lastCollection,
    this.latestPassbookEntry,
  });

  final String farmerId;
  final String farmerCode;
  final String fullName;
  final String? collectorName;
  final bool isActive;

  final DateTime fromUtc;
  final DateTime toUtc;

  final double monthlyCollectedWeightKg;
  final int monthlyCollectionCount;
  final double monthlyEarnings;
  final double outstandingLoanBalance;

  final double? teaPricePerKg;
  final double? originalLoanAmount;

  final DashboardCollection? lastCollection;
  final DashboardCollection? latestPassbookEntry;

  factory FarmerDashboard.fromJson(Map<String, dynamic> json) {
    final summary = _object(json['summary']);
    final profile = _object(json['farmerProfile']);

    return FarmerDashboard(
      farmerId: profile['farmerId'] as String,
      farmerCode: profile['farmerCode'] as String,
      fullName: profile['fullName'] as String,
      collectorName: profile['collectorName'] as String?,
      isActive: profile['isActive'] as bool,

      fromUtc: DateTime.parse(summary['fromUtc'] as String),
      toUtc: DateTime.parse(summary['toUtc'] as String),

      monthlyCollectedWeightKg: _number(summary['totalFinalWeightKg']),

      monthlyCollectionCount: (summary['collectedCollectionCount'] as num)
          .toInt(),

      monthlyEarnings: _number(summary['collectionEarnings']),

      outstandingLoanBalance: _number(summary['outstandingLoanBalance']),

      teaPricePerKg: _nullableNumber(json['teaPricePerKg']),

      originalLoanAmount: _nullableNumber(json['originalLoanAmount']),

      lastCollection: json['lastCollection'] == null
          ? null
          : DashboardCollection.fromJson(_object(json['lastCollection'])),

      latestPassbookEntry: json['latestPassbookEntry'] == null
          ? null
          : DashboardCollection.fromJson(_object(json['latestPassbookEntry'])),
    );
  }
}

class DashboardCollection {
  const DashboardCollection({
    required this.id,
    required this.collectionDate,
    required this.grossWeightKg,
    required this.reductionsKg,
    required this.finalWeightKg,
  });

  final String id;
  final DateTime collectionDate;
  final double grossWeightKg;
  final double reductionsKg;
  final double finalWeightKg;

  factory DashboardCollection.fromJson(Map<String, dynamic> json) {
    return DashboardCollection(
      id: json['id'] as String,

      collectionDate: DateTime.parse(json['collectionDate'] as String),

      grossWeightKg: _number(json['grossWeightKg']),

      reductionsKg: _number(json['reductionsKg']),

      finalWeightKg: _number(json['finalWeightKg']),
    );
  }
}

Map<String, dynamic> _object(dynamic value) {
  if (value is! Map) {
    throw const FormatException('Expected a dashboard JSON object.');
  }

  return Map<String, dynamic>.from(value);
}

double _number(dynamic value) {
  if (value is! num || !value.isFinite) {
    throw const FormatException('Invalid dashboard numeric value.');
  }

  return value.toDouble();
}

double? _nullableNumber(dynamic value) {
  return value == null ? null : _number(value);
}
