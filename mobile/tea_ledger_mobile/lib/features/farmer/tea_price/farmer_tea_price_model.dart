class FarmerTeaPrice {
  const FarmerTeaPrice({
    required this.id,
    required this.collectorId,
    required this.year,
    required this.month,
    required this.pricePerKg,
    required this.effectiveFrom,
  });

  final String id;
  final String collectorId;

  final int year;
  final int month;

  final double pricePerKg;
  final DateTime effectiveFrom;

  DateTime get priceMonth => DateTime.utc(year, month);

  DateTime get sriLankaEffectiveFrom =>
      effectiveFrom.toUtc().add(const Duration(hours: 5, minutes: 30));

  bool isScheduledAt(DateTime now) {
    final utc = now.toUtc();

    final recordMonth = year * 12 + month;
    final currentMonth = utc.year * 12 + utc.month;

    return recordMonth > currentMonth || effectiveFrom.isAfter(utc);
  }

  factory FarmerTeaPrice.fromJson(Map<String, dynamic> json) {
    final year = json['year'];
    final month = json['month'];
    final price = json['pricePerKg'];

    if (year is! int || year < 2020 || year > 2100) {
      throw const FormatException('Invalid tea price year.');
    }

    if (month is! int || month < 1 || month > 12) {
      throw const FormatException('Invalid tea price month.');
    }

    if (price is! num || !price.isFinite || price <= 0) {
      throw const FormatException('Invalid tea price amount.');
    }

    return FarmerTeaPrice(
      id: json['id'] as String,

      collectorId: json['collectorId'] as String,

      year: year,

      month: month,

      pricePerKg: price.toDouble(),

      effectiveFrom: DateTime.parse(json['effectiveFrom'] as String).toUtc(),
    );
  }
}

class FarmerTeaPriceData {
  FarmerTeaPriceData({
    required this.current,
    required List<FarmerTeaPrice> history,
    required this.fetchedAt,
  }) : history = List.unmodifiable(
         [...history]..sort((a, b) {
           final year = b.year.compareTo(a.year);

           if (year != 0) return year;

           final month = b.month.compareTo(a.month);

           if (month != 0) return month;

           return b.effectiveFrom.compareTo(a.effectiveFrom);
         }),
       );

  final FarmerTeaPrice? current;

  final List<FarmerTeaPrice> history;

  final DateTime fetchedAt;

  bool get hasCurrentPrice => current != null;

  bool get hasHistory => history.isNotEmpty;

  bool isCurrent(FarmerTeaPrice price) {
    return current?.id == price.id;
  }

  bool isScheduled(FarmerTeaPrice price) {
    return !isCurrent(price) && price.isScheduledAt(fetchedAt);
  }
}
