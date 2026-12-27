class TeaPrice {
  const TeaPrice({
    required this.id,
    required this.collectorId,
    required this.year,
    required this.month,
    required this.pricePerKg,
    required this.effectiveFrom,
    required this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String collectorId;

  final int year;
  final int month;

  final double pricePerKg;

  final DateTime effectiveFrom;
  final DateTime createdAt;
  final DateTime? updatedAt;

  DateTime get monthDate => DateTime(year, month);

  bool matchesMonth(DateTime date) {
    return year == date.year && month == date.month;
  }

  factory TeaPrice.fromJson(Map<String, dynamic> json) {
    return TeaPrice(
      id: json['id'] as String,

      collectorId: json['collectorId'] as String,

      year: (json['year'] as num).toInt(),

      month: (json['month'] as num).toInt(),

      pricePerKg: (json['pricePerKg'] as num).toDouble(),

      effectiveFrom: DateTime.parse(json['effectiveFrom'] as String),

      createdAt: DateTime.parse(json['createdAt'] as String),

      updatedAt: json['updatedAt'] == null
          ? null
          : DateTime.parse(json['updatedAt'] as String),
    );
  }
}
