enum CollectorDeductionCategory {
  fertilizer(1, 'Fertilizer', 'bag'),
  dolomite(2, 'Dolomite', 'bag'),
  teaBags(3, 'Tea bags', 'bag'),
  transport(4, 'Transport', 'trip'),
  other(5, 'Other', 'item');

  const CollectorDeductionCategory(this.value, this.label, this.unit);

  final int value;
  final String label;
  final String unit;
}

class CollectorDeduction {
  const CollectorDeduction({
    required this.id,
    required this.farmerId,
    required this.farmerName,
    required this.farmerCode,
    required this.collectorId,
    required this.category,
    required this.description,
    required this.quantity,
    required this.unit,
    required this.unitPrice,
    required this.amount,
    required this.occurredAt,
    required this.createdAt,
    this.notes,
  });

  final String id;
  final String farmerId;
  final String farmerName;
  final String farmerCode;
  final String collectorId;

  final String category;
  final String description;

  final double quantity;
  final String unit;
  final double unitPrice;
  final double amount;

  final DateTime occurredAt;
  final DateTime createdAt;

  final String? notes;

  String get categoryLabel {
    switch (category.toLowerCase()) {
      case '1':
      case 'fertilizer':
        return 'Fertilizer';

      case '2':
      case 'dolomite':
        return 'Dolomite';

      case '3':
      case 'teabags':
        return 'Tea bags';

      case '4':
      case 'transport':
        return 'Transport';

      case '5':
      case 'other':
        return 'Other';

      default:
        return category;
    }
  }

  factory CollectorDeduction.fromJson(Map<String, dynamic> json) {
    return CollectorDeduction(
      id: json['id'] as String,
      farmerId: json['farmerId'] as String,
      farmerName: json['farmerName']?.toString() ?? '',
      farmerCode: json['farmerCode']?.toString() ?? '',
      collectorId: json['collectorId'] as String,
      category: json['category'].toString(),
      description: json['description']?.toString() ?? '',
      quantity: (json['quantity'] as num).toDouble(),
      unit: json['unit'] as String,
      unitPrice: (json['unitPrice'] as num).toDouble(),
      amount: (json['amount'] as num).toDouble(),
      occurredAt: DateTime.parse(json['occurredAt'] as String),
      createdAt: DateTime.parse(json['createdAt'] as String),
      notes: json['notes']?.toString(),
    );
  }
}
