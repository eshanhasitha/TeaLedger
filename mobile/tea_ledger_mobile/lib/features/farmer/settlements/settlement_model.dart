
enum FarmerSettlementStatus {
  draft,
  paid,
  cancelled;

  static FarmerSettlementStatus fromJson(Object? value) {
    switch (value.toString().trim().toLowerCase()) {
      case '1':
      case 'draft':
        return FarmerSettlementStatus.draft;

      case '2':
      case 'paid':
        return FarmerSettlementStatus.paid;

      case '3':
      case 'cancelled':
        return FarmerSettlementStatus.cancelled;

      default:
        throw FormatException(
          'Unknown settlement status: $value',
        );
    }
  }

  String get displayName {
    switch (this) {
      case FarmerSettlementStatus.draft:
        return 'Draft';

      case FarmerSettlementStatus.paid:
        return 'Finalized';

      case FarmerSettlementStatus.cancelled:
        return 'Cancelled';
    }
  }
}

double _requiredNumber(
  Map<String, dynamic> json,
  String key,
) {
  final value = json[key];

  if (value is! num || !value.isFinite) {
    throw FormatException(
      'Invalid settlement field: $key',
    );
  }

  return value.toDouble();
}

class SettlementDeduction {
  const SettlementDeduction({
    required this.category,
    required this.unit,
    required this.quantity,
    required this.unitPrice,
    required this.amount,
  });

  final String category;
  final String unit;

  final double quantity;
  final double unitPrice;
  final double amount;

  String get displayCategory {
    final normalized = category
        .toLowerCase()
        .replaceAll(RegExp(r'[\s_-]'), '');

    switch (normalized) {
      case 'fertilizer':
      case 'fertiliser':
        return 'Fertilizer';

      case 'dolomite':
        return 'Dolomite';

      case 'teabag':
      case 'teabags':
        return 'Tea bags';

      case 'transport':
        return 'Transport';

      case 'other':
        return 'Other deductions';

      default:
        return category.replaceAllMapped(
          RegExp(r'([a-z])([A-Z])'),
          (match) =>
              '${match.group(1)} ${match.group(2)}',
        );
    }
  }

  factory SettlementDeduction.fromJson(
    Map<String, dynamic> json,
  ) {
    return SettlementDeduction(
      category: json['category']?.toString() ?? 'Other',
      unit: json['unit']?.toString() ?? '',
      quantity: _requiredNumber(json, 'quantity'),
      unitPrice: _requiredNumber(json, 'unitPrice'),
      amount: _requiredNumber(json, 'amount'),
    );
  }
}

class FarmerSettlement {
  const FarmerSettlement({
    required this.id,
    required this.farmerId,
    required this.year,
    required this.month,
    required this.grossTeaIncome,
    required this.totalTeaQuantityKg,
    required this.averageTeaPricePerKg,
    required this.materialDeductions,
    required this.loanRepayments,
    required this.remainingLoanBalance,
    required this.netSettlementAmount,
    required this.status,
    required this.deductionBreakdown,
    this.paidAt,
  });

  final String id;
  final String farmerId;

  final int year;
  final int month;

  final double grossTeaIncome;
  final double totalTeaQuantityKg;
  final double averageTeaPricePerKg;

  final double materialDeductions;
  final double loanRepayments;
  final double remainingLoanBalance;
  final double netSettlementAmount;

  final FarmerSettlementStatus status;

  final List<SettlementDeduction> deductionBreakdown;

  final DateTime? paidAt;

  DateTime get settlementMonth =>
      DateTime(year, month);

  bool get isPaid =>
      status == FarmerSettlementStatus.paid;

  // Presentation total using recorded backend amounts.
  double get totalDeductions =>
      materialDeductions + loanRepayments;

  Map<String, double> get groupedDeductions {
    final result = <String, double>{};

    for (final deduction in deductionBreakdown) {
      final label = deduction.displayCategory;

      result.update(
        label,
        (value) => value + deduction.amount,
        ifAbsent: () => deduction.amount,
      );
    }

    return result;
  }

  double get unitemizedDeductions {
    final itemized = deductionBreakdown.fold<double>(
      0,
      (sum, item) => sum + item.amount,
    );

    final difference = materialDeductions - itemized;

    return difference > 0.005 ? difference : 0;
  }

  factory FarmerSettlement.fromJson(
    Map<String, dynamic> json,
  ) {
    final year = json['year'];
    final month = json['month'];

    if (year is! int ||
        month is! int ||
        month < 1 ||
        month > 12) {
      throw const FormatException(
        'Invalid settlement period.',
      );
    }

    final breakdown = json['deductionBreakdown'];

    if (breakdown is! List) {
      throw const FormatException(
        'Invalid settlement deduction breakdown.',
      );
    }

    return FarmerSettlement(
      id: json['id'].toString(),

      farmerId: json['farmerId'].toString(),

      year: year,
      month: month,

      grossTeaIncome:
          _requiredNumber(json, 'grossTeaIncome'),

      totalTeaQuantityKg:
          _requiredNumber(json, 'totalTeaQuantityKg'),

      averageTeaPricePerKg:
          _requiredNumber(json, 'averageTeaPricePerKg'),

      materialDeductions:
          _requiredNumber(json, 'materialDeductions'),

      loanRepayments:
          _requiredNumber(json, 'loanRepayments'),

      remainingLoanBalance:
          _requiredNumber(json, 'remainingLoanBalance'),

      netSettlementAmount:
          _requiredNumber(json, 'netSettlementAmount'),

      status: FarmerSettlementStatus.fromJson(
        json['status'],
      ),

      deductionBreakdown: List.unmodifiable(
        breakdown.map(
          (item) => SettlementDeduction.fromJson(
            Map<String, dynamic>.from(item as Map),
          ),
        ),
      ),

      paidAt: json['paidAt'] == null
          ? null
          : DateTime.parse(json['paidAt'].toString()),
    );
  }
}
