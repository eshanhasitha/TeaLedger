import 'package:flutter_test/flutter_test.dart';

import 'package:tea_ledger_mobile/features/farmer/finance/farmer_finance_model.dart';

Map<String, dynamic> repaymentJson({
  String id = 'repayment-001',
  double amount = 10000,
  String paidAt = '2026-08-31T00:00:00Z',
}) {
  return {
    'id': id,
    'amount': amount,
    'paidAt': paidAt,
    'paymentMethod': 'TeaProceeds',
  };
}

Map<String, dynamic> loanJson({
  Object status = 1,
  double principal = 50000,
  double repaid = 20000,
  double outstanding = 30000,
  List<Map<String, dynamic>>? repayments,
}) {
  return {
    'id': 'loan-001',

    'principalAmount': principal,

    'totalRepaid': repaid,

    'outstandingBalance': outstanding,

    'issuedAt': '2026-07-01T00:00:00Z',

    'status': status,

    'repayments':
        repayments ??
        [
          repaymentJson(id: 'repayment-001', paidAt: '2026-07-31T00:00:00Z'),

          repaymentJson(id: 'repayment-002'),
        ],
  };
}

FarmerDeduction deduction({
  required String id,
  required double amount,
  String category = 'Fertilizer',
}) {
  return FarmerDeduction.fromJson({
    'id': id,

    'category': category,

    'description': category,

    'amount': amount,

    'occurredAt': '2026-08-12T00:00:00Z',
  });
}

void main() {
  test('Parses loan response', () {
    final loan = FarmerLoan.fromJson(loanJson());

    expect(loan.principalAmount, 50000);
    expect(loan.totalRepaid, 20000);
    expect(loan.outstandingBalance, 30000);
    expect(loan.isActive, isTrue);
  });

  test('Calculates 40 percent progress', () {
    final loan = FarmerLoan.fromJson(loanJson());

    expect(loan.repaymentProgress, closeTo(0.4, 0.00001));
  });

  test('Supports string loan status', () {
    final loan = FarmerLoan.fromJson(loanJson(status: 'Active'));

    expect(loan.status, FarmerLoanStatus.active);
  });

  test('Supports closed loans', () {
    final loan = FarmerLoan.fromJson(
      loanJson(
        status: 'Closed',
        repaid: 50000,
        outstanding: 0,
        repayments: List.generate(
          5,
          (index) => repaymentJson(id: 'repayment-$index'),
        ),
      ),
    );

    expect(loan.repaymentProgress, 1.0);
    expect(loan.outstandingBalance, 0);
    expect(loan.isActive, isFalse);
  });

  test('Supports cancelled loans', () {
    expect(parseLoanStatus(3), FarmerLoanStatus.cancelled);
  });

  test('Recognizes equal installments', () {
    final loan = FarmerLoan.fromJson(loanJson());

    expect(loan.hasEqualInstallments, isTrue);
  });

  test('Recognizes variable installments', () {
    final loan = FarmerLoan.fromJson(
      loanJson(
        repayments: [
          repaymentJson(id: 'repayment-001', amount: 5000),

          repaymentJson(id: 'repayment-002', amount: 15000),
        ],
      ),
    );

    expect(loan.hasEqualInstallments, isFalse);
  });

  test('Sorts repayments newest first', () {
    final loan = FarmerLoan.fromJson(loanJson());

    expect(loan.repayments.first.id, 'repayment-002');
  });

  test('Supports loans without repayments', () {
    final loan = FarmerLoan.fromJson(
      loanJson(repaid: 0, outstanding: 50000, repayments: []),
    );

    expect(loan.repaymentProgress, 0);
    expect(loan.repayments, isEmpty);
  });

  test('Rejects loan overpayments', () {
    expect(
      () => FarmerLoan.fromJson(loanJson(repaid: 60000)),

      throwsFormatException,
    );
  });

  test('Rejects negative financial amounts', () {
    expect(() => financeAmount(-100), throwsFormatException);
  });

  test('Calculates total monthly deductions', () {
    final data = FarmerFinanceData(
      reportingMonth: DateTime.utc(2026, 8),

      loans: [],

      deductions: [
        deduction(id: '1', amount: 5000),
        deduction(id: '2', amount: 2000),
        deduction(id: '3', amount: 1000),
        deduction(id: '4', amount: 2000),
      ],
    );

    expect(data.totalDeductions, 10000);
  });

  test('Sums decimal deduction amounts', () {
    final data = FarmerFinanceData(
      reportingMonth: DateTime.utc(2026, 8),

      loans: [],

      deductions: [
        deduction(id: '1', amount: 0.10),
        deduction(id: '2', amount: 0.20),
      ],
    );

    expect(data.totalDeductions, 0.30);
  });

  test('Formats TeaBags category', () {
    final item = deduction(id: '1', amount: 1000, category: 'TeaBags');

    expect(item.displayCategory, 'Tea bags');
  });

  test('Supports empty finance data', () {
    final data = FarmerFinanceData(
      reportingMonth: DateTime.utc(2026, 8),

      loans: [],

      deductions: [],
    );

    expect(data.hasLoans, isFalse);
    expect(data.hasDeductions, isFalse);
    expect(data.totalDeductions, 0);
  });
}
