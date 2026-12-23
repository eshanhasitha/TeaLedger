import 'package:flutter_test/flutter_test.dart';

import 'package:tea_ledger_mobile/features/farmer/settlements/settlement_model.dart';

void main() {
  Map<String, dynamic> sampleSettlement() {
    return {
      'id': 'settlement-1',
      'farmerId': 'farmer-1',
      'year': 2026,
      'month': 8,
      'grossTeaIncome': 100000,
      'totalTeaQuantityKg': 1000,
      'averageTeaPricePerKg': 100,
      'materialDeductions': 10000,
      'loanRepayments': 10000,
      'remainingLoanBalance': 30000,
      'netSettlementAmount': 80000,
      'status': 2,
      'deductionBreakdown': [
        {
          'category': 'Fertilizer',
          'unit': 'kg',
          'quantity': 20,
          'unitPrice': 100,
          'amount': 2000,
        },
        {
          'category': 'Fertilizer',
          'unit': 'kg',
          'quantity': 30,
          'unitPrice': 100,
          'amount': 3000,
        },
        {
          'category': 'Dolomite',
          'unit': 'kg',
          'quantity': 20,
          'unitPrice': 100,
          'amount': 2000,
        },
        {
          'category': 'TeaBags',
          'unit': 'bag',
          'quantity': 10,
          'unitPrice': 100,
          'amount': 1000,
        },
        {
          'category': 'Transport',
          'unit': 'trip',
          'quantity': 1,
          'unitPrice': 2000,
          'amount': 2000,
        },
      ],
    };
  }

  test('Parses backend settlement response', () {
    final settlement = FarmerSettlement.fromJson(sampleSettlement());

    expect(settlement.year, 2026);
    expect(settlement.month, 8);
    expect(settlement.isPaid, isTrue);
    expect(settlement.netSettlementAmount, 80000);
  });

  test('Groups repeated deduction categories', () {
    final settlement = FarmerSettlement.fromJson(sampleSettlement());

    expect(settlement.groupedDeductions['Fertilizer'], 5000);

    expect(settlement.groupedDeductions['Tea bags'], 1000);
  });

  test('Displays total recorded deductions', () {
    final settlement = FarmerSettlement.fromJson(sampleSettlement());

    expect(settlement.totalDeductions, 20000);
    expect(settlement.unitemizedDeductions, 0);
  });

  test('Supports string settlement status', () {
    expect(
      FarmerSettlementStatus.fromJson('Paid'),
      FarmerSettlementStatus.paid,
    );
  });

  test('Supports numeric settlement status', () {
    expect(FarmerSettlementStatus.fromJson(1), FarmerSettlementStatus.draft);

    expect(
      FarmerSettlementStatus.fromJson(3),
      FarmerSettlementStatus.cancelled,
    );
  });

  test('Rejects unknown settlement status', () {
    expect(() => FarmerSettlementStatus.fromJson(99), throwsFormatException);
  });

  test('Rejects invalid settlement month', () {
    final json = sampleSettlement();
    json['month'] = 13;

    expect(() => FarmerSettlement.fromJson(json), throwsFormatException);
  });

  test('Preserves backend net settlement amount', () {
    final json = sampleSettlement();

    json['netSettlementAmount'] = 79999.75;

    final settlement = FarmerSettlement.fromJson(json);

    expect(settlement.netSettlementAmount, 79999.75);
  });
}
