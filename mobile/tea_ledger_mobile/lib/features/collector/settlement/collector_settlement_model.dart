class CollectorSettlement {
  const CollectorSettlement({
    required this.id,
    required this.farmerId,
    required this.farmerName,
    required this.farmerCode,
    required this.year,
    required this.month,
    required this.grossTeaIncome,
    required this.materialDeductions,
    required this.loanRepayments,
    required this.netSettlementAmount,
    required this.totalTeaQuantityKg,
    required this.averageTeaPricePerKg,
    required this.remainingLoanBalance,
    required this.status,
    required this.deductionBreakdown,
  });

  final String id;
  final String farmerId;
  final String farmerName;
  final String farmerCode;

  final int year;
  final int month;

  final double grossTeaIncome;
  final double materialDeductions;
  final double loanRepayments;
  final double netSettlementAmount;
  final double totalTeaQuantityKg;
  final double averageTeaPricePerKg;
  final double remainingLoanBalance;

  final String status;

  final List<SettlementDeductionItem> deductionBreakdown;

  double get totalDeductions => materialDeductions + loanRepayments;

  bool get isPaid => status.toLowerCase() == 'paid';

  bool get isDraft => status.toLowerCase() == 'draft';

  factory CollectorSettlement.fromJson(Map<String, dynamic> json) {
    return CollectorSettlement(
      id: json['id'] as String,
      farmerId: json['farmerId'] as String,
      farmerName: json['farmerName'] as String,
      farmerCode: json['farmerCode'].toString(),
      year: json['year'] as int,
      month: json['month'] as int,
      grossTeaIncome: _number(json['grossTeaIncome']),
      materialDeductions: _number(json['materialDeductions']),
      loanRepayments: _number(json['loanRepayments']),
      netSettlementAmount: _number(json['netSettlementAmount']),
      totalTeaQuantityKg: _number(json['totalTeaQuantityKg']),
      averageTeaPricePerKg: _number(json['averageTeaPricePerKg']),
      remainingLoanBalance: _number(json['remainingLoanBalance']),
      status: json['status'].toString(),
      deductionBreakdown: (json['deductionBreakdown'] as List? ?? [])
          .map(
            (item) => SettlementDeductionItem.fromJson(
              Map<String, dynamic>.from(item as Map),
            ),
          )
          .toList(),
    );
  }
}

class SettlementDeductionItem {
  const SettlementDeductionItem({
    required this.category,
    required this.quantity,
    required this.unit,
    required this.unitPrice,
    required this.amount,
  });

  final String category;
  final double quantity;
  final String unit;
  final double unitPrice;
  final double amount;

  factory SettlementDeductionItem.fromJson(Map<String, dynamic> json) {
    return SettlementDeductionItem(
      category: json['category'].toString(),
      quantity: _number(json['quantity']),
      unit: json['unit'].toString(),
      unitPrice: _number(json['unitPrice']),
      amount: _number(json['amount']),
    );
  }
}

class SettlementGenerationResult {
  const SettlementGenerationResult({
    required this.generatedCount,
    required this.skippedCount,
    required this.failedCount,
    required this.errors,
  });

  final int generatedCount;
  final int skippedCount;
  final int failedCount;
  final List<String> errors;

  factory SettlementGenerationResult.fromJson(Map<String, dynamic> json) {
    return SettlementGenerationResult(
      generatedCount: json['generatedCount'] as int,
      skippedCount: json['skippedCount'] as int,
      failedCount: json['failedCount'] as int,
      errors: (json['errors'] as List? ?? []).map((item) {
        final error = item as Map;
        return '${error['farmerName']}: ${error['message']}';
      }).toList(),
    );
  }
}

double _number(dynamic value) {
  if (value is num) {
    return value.toDouble();
  }

  if (value is String) {
    return double.parse(value);
  }

  throw const FormatException('Invalid financial amount received from server.');
}
