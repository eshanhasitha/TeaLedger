class DailyCollectionSummary {
  const DailyCollectionSummary({
    required this.date,
    required this.totalWeightKg,
  });

  final DateTime date;
  final double totalWeightKg;

  factory DailyCollectionSummary.fromJson(Map<String, dynamic> json) {
    return DailyCollectionSummary(
      date: DateTime.parse(json['date'] as String),
      totalWeightKg: _number(json['totalWeightKg']),
    );
  }
}

class MonthlyCollectionSummary {
  const MonthlyCollectionSummary({
    required this.year,
    required this.month,
    required this.totalWeightKg,
  });

  final int year;
  final int month;
  final double totalWeightKg;

  DateTime get date => DateTime(year, month);

  factory MonthlyCollectionSummary.fromJson(Map<String, dynamic> json) {
    return MonthlyCollectionSummary(
      year: (json['year'] as num).toInt(),
      month: (json['month'] as num).toInt(),
      totalWeightKg: _number(json['totalWeightKg']),
    );
  }
}

class FarmerCollectionSummary {
  const FarmerCollectionSummary({
    required this.farmerId,
    required this.farmerName,
    required this.totalWeightKg,
    required this.collectionCount,
  });

  final String farmerId;
  final String farmerName;
  final double totalWeightKg;
  final int collectionCount;

  factory FarmerCollectionSummary.fromJson(Map<String, dynamic> json) {
    return FarmerCollectionSummary(
      farmerId: json['farmerId'] as String,
      farmerName: json['farmerName'] as String,
      totalWeightKg: _number(json['totalWeightKg']),
      collectionCount: (json['collectionCount'] as num).toInt(),
    );
  }
}

class FarmerOutstandingLoan {
  const FarmerOutstandingLoan({
    required this.farmerId,
    required this.farmerName,
    required this.outstandingBalance,
    required this.activeLoanCount,
  });

  final String farmerId;
  final String farmerName;
  final double outstandingBalance;
  final int activeLoanCount;

  factory FarmerOutstandingLoan.fromJson(Map<String, dynamic> json) {
    return FarmerOutstandingLoan(
      farmerId: json['farmerId'] as String,
      farmerName: json['farmerName'] as String,
      outstandingBalance: _number(json['outstandingBalance']),
      activeLoanCount: (json['activeLoanCount'] as num).toInt(),
    );
  }
}

class CollectorReportSummary {
  const CollectorReportSummary({
    required this.reportDate,
    required this.collectedTodayKg,
    required this.collectedThisMonthKg,
    required this.collectedPreviousMonthKg,
    required this.dailyCollections,
    required this.monthlyCollections,
    required this.farmerCollections,
    required this.outstandingLoans,
  });

  final DateTime reportDate;

  final double collectedTodayKg;
  final double collectedThisMonthKg;
  final double collectedPreviousMonthKg;

  final List<DailyCollectionSummary> dailyCollections;
  final List<MonthlyCollectionSummary> monthlyCollections;
  final List<FarmerCollectionSummary> farmerCollections;
  final List<FarmerOutstandingLoan> outstandingLoans;

  double get totalOutstandingBalance => outstandingLoans.fold(
    0.0,
    (total, loan) => total + loan.outstandingBalance,
  );

  factory CollectorReportSummary.fromJson(Map<String, dynamic> json) {
    return CollectorReportSummary(
      reportDate: DateTime.parse(json['reportDate'] as String),
      collectedTodayKg: _number(json['collectedTodayKg']),
      collectedThisMonthKg: _number(json['collectedThisMonthKg']),
      collectedPreviousMonthKg: _number(json['collectedPreviousMonthKg']),
      dailyCollections: _list(
        json['dailyCollections'],
        DailyCollectionSummary.fromJson,
      ),
      monthlyCollections: _list(
        json['monthlyCollections'],
        MonthlyCollectionSummary.fromJson,
      ),
      farmerCollections: _list(
        json['farmerCollections'],
        FarmerCollectionSummary.fromJson,
      ),
      outstandingLoans: _list(
        json['outstandingLoans'],
        FarmerOutstandingLoan.fromJson,
      ),
    );
  }
}

List<T> _list<T>(dynamic value, T Function(Map<String, dynamic>) fromJson) {
  return (value as List)
      .map((item) => fromJson(Map<String, dynamic>.from(item as Map)))
      .toList();
}

double _number(dynamic value) {
  if (value is num) {
    return value.toDouble();
  }

  if (value is String) {
    return double.parse(value);
  }

  throw const FormatException('Invalid report amount received from server.');
}
