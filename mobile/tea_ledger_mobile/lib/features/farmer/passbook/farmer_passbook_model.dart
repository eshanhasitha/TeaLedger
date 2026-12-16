class FarmerPassbookEntry {
  const FarmerPassbookEntry({
    required this.id,
    required this.collectionId,
    required this.grossWeight,
    required this.totalReduction,
    required this.finalWeight,
    required this.pricePerKg,
    required this.totalAmount,
    required this.recordedAt,
  });

  final String id;
  final String collectionId;

  final double grossWeight;
  final double totalReduction;
  final double finalWeight;

  final double pricePerKg;
  final double totalAmount;

  final DateTime recordedAt;

  factory FarmerPassbookEntry.fromJson(Map<String, dynamic> json) {
    return FarmerPassbookEntry(
      id: json['id'] as String,

      collectionId: json['collectionId'] as String,

      grossWeight: _number(json['grossWeight']),

      totalReduction: _number(json['totalReduction']),

      finalWeight: _number(json['finalWeight']),

      pricePerKg: _number(json['pricePerKg']),

      totalAmount: _number(json['totalAmount']),

      recordedAt: DateTime.parse(json['recordedAt'] as String).toUtc(),
    );
  }

  DateTime get sriLankaRecordedAt =>
      recordedAt.toUtc().add(const Duration(hours: 5, minutes: 30));

  static double _number(Object? value) {
    if (value is! num || !value.isFinite) {
      throw const FormatException('Invalid passbook numeric value.');
    }

    return value.toDouble();
  }
}

class FarmerPassbookSummary {
  const FarmerPassbookSummary({
    required this.entries,
    required this.totalGrossWeight,
    required this.totalReductions,
    required this.totalFinalWeight,
    required this.totalEarnings,
  });

  final List<FarmerPassbookEntry> entries;

  final double totalGrossWeight;
  final double totalReductions;
  final double totalFinalWeight;
  final double totalEarnings;

  int get collectionCount => entries.length;

  factory FarmerPassbookSummary.fromEntries(List<FarmerPassbookEntry> entries) {
    final sortedEntries = [...entries];

    sortedEntries.sort((a, b) {
      final comparison = a.recordedAt.compareTo(b.recordedAt);

      return comparison != 0 ? comparison : a.id.compareTo(b.id);
    });

    return FarmerPassbookSummary(
      entries: List.unmodifiable(sortedEntries),

      totalGrossWeight: sortedEntries.fold<double>(
        0,
        (total, entry) => total + entry.grossWeight,
      ),

      totalReductions: sortedEntries.fold<double>(
        0,
        (total, entry) => total + entry.totalReduction,
      ),

      totalFinalWeight: sortedEntries.fold<double>(
        0,
        (total, entry) => total + entry.finalWeight,
      ),

      totalEarnings: sortedEntries.fold<double>(
        0,
        (total, entry) => total + entry.totalAmount,
      ),
    );
  }
}

DateTime currentSriLankaMonth({DateTime? now}) {
  final local = (now ?? DateTime.now()).toUtc().add(
    const Duration(hours: 5, minutes: 30),
  );

  return DateTime.utc(local.year, local.month);
}

class PassbookMonthRange {
  const PassbookMonthRange({required this.from, required this.to});

  final DateTime from;
  final DateTime to;

  factory PassbookMonthRange.forMonth(DateTime month) {
    const offset = Duration(hours: 5, minutes: 30);

    final start = DateTime.utc(month.year, month.month, 1).subtract(offset);

    final nextMonth = DateTime.utc(
      month.year,
      month.month + 1,
      1,
    ).subtract(offset);

    // The backend adds one day to "to".
    final inclusiveTo = nextMonth.subtract(const Duration(days: 1));

    return PassbookMonthRange(from: start, to: inclusiveTo);
  }
}
