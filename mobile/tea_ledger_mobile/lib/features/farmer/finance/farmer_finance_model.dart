enum FarmerLoanStatus { active, closed, cancelled }

FarmerLoanStatus parseLoanStatus(Object? value) {
  switch (value.toString().toLowerCase()) {
    case '1':
    case 'active':
      return FarmerLoanStatus.active;

    case '2':
    case 'closed':
      return FarmerLoanStatus.closed;

    case '3':
    case 'cancelled':
      return FarmerLoanStatus.cancelled;

    default:
      throw const FormatException('Invalid loan status.');
  }
}

Map<String, dynamic> financeObject(Object? value) {
  if (value is! Map) {
    throw const FormatException('Invalid finance response.');
  }

  return Map<String, dynamic>.from(value);
}

List<dynamic> financeList(Object? value) {
  if (value is! List) {
    throw const FormatException('Invalid finance list.');
  }

  return value;
}

String financeString(Object? value) {
  if (value is! String || value.trim().isEmpty) {
    throw const FormatException('Invalid finance text.');
  }

  return value;
}

double financeAmount(Object? value) {
  if (value is! num || !value.isFinite || value < 0) {
    throw const FormatException('Invalid financial amount.');
  }

  return value.toDouble();
}

DateTime financeDate(Object? value) {
  return DateTime.parse(financeString(value)).toUtc();
}

DateTime sriLankaFinanceDate(DateTime value) {
  return value.toUtc().add(const Duration(hours: 5, minutes: 30));
}

class FarmerLoanRepayment {
  const FarmerLoanRepayment({
    required this.id,
    required this.amount,
    required this.paidAt,
    required this.paymentMethod,
  });

  final String id;
  final double amount;
  final DateTime paidAt;
  final String paymentMethod;

  factory FarmerLoanRepayment.fromJson(Map<String, dynamic> json) {
    return FarmerLoanRepayment(
      id: financeString(json['id']),

      amount: financeAmount(json['amount']),

      paidAt: financeDate(json['paidAt']),

      paymentMethod: financeString(json['paymentMethod']),
    );
  }
}

class FarmerLoan {
  FarmerLoan({
    required this.id,
    required this.principalAmount,
    required this.totalRepaid,
    required this.outstandingBalance,
    required this.issuedAt,
    required this.status,
    required List<FarmerLoanRepayment> repayments,
  }) : repayments = List.unmodifiable(
         [...repayments]..sort((a, b) => b.paidAt.compareTo(a.paidAt)),
       );

  final String id;

  final double principalAmount;
  final double totalRepaid;
  final double outstandingBalance;

  final DateTime issuedAt;

  final FarmerLoanStatus status;

  final List<FarmerLoanRepayment> repayments;

  bool get isActive => status == FarmerLoanStatus.active;

  double get repaymentProgress {
    if (principalAmount <= 0) return 0;

    return (totalRepaid / principalAmount).clamp(0.0, 1.0).toDouble();
  }

  bool get hasEqualInstallments {
    if (repayments.isEmpty) return false;

    final firstAmount = (repayments.first.amount * 100).round();

    return repayments.every(
      (item) => (item.amount * 100).round() == firstAmount,
    );
  }

  factory FarmerLoan.fromJson(Map<String, dynamic> json) {
    final principal = financeAmount(json['principalAmount']);

    final repaid = financeAmount(json['totalRepaid']);

    final outstanding = financeAmount(json['outstandingBalance']);

    if (principal <= 0 || repaid > principal) {
      throw const FormatException('Invalid loan balances.');
    }

    final repayments = financeList(
      json['repayments'],
    ).map((item) => FarmerLoanRepayment.fromJson(financeObject(item))).toList();

    return FarmerLoan(
      id: financeString(json['id']),

      principalAmount: principal,

      totalRepaid: repaid,

      outstandingBalance: outstanding,

      issuedAt: financeDate(json['issuedAt']),

      status: parseLoanStatus(json['status']),

      repayments: repayments,
    );
  }
}

class FarmerDeduction {
  const FarmerDeduction({
    required this.id,
    required this.category,
    required this.description,
    required this.amount,
    required this.occurredAt,
  });

  final String id;
  final String category;
  final String description;

  final double amount;

  final DateTime occurredAt;

  String get displayCategory {
    switch (category.toLowerCase()) {
      case 'fertilizer':
        return 'Fertilizer';

      case 'dolomite':
        return 'Dolomite';

      case 'teabags':
        return 'Tea bags';

      case 'transport':
        return 'Transport';

      case 'other':
        return description.trim().isEmpty ? 'Other' : description;

      default:
        return category;
    }
  }

  factory FarmerDeduction.fromJson(Map<String, dynamic> json) {
    return FarmerDeduction(
      id: financeString(json['id']),

      category: financeString(json['category']),

      description: financeString(json['description']),

      amount: financeAmount(json['amount']),

      occurredAt: financeDate(json['occurredAt']),
    );
  }
}

class FarmerFinanceData {
  FarmerFinanceData({
    required this.reportingMonth,
    required List<FarmerLoan> loans,
    required List<FarmerDeduction> deductions,
  }) : loans = List.unmodifiable(
         [...loans]..sort((a, b) {
           if (a.isActive != b.isActive) {
             return a.isActive ? -1 : 1;
           }

           return b.issuedAt.compareTo(a.issuedAt);
         }),
       ),

       deductions = List.unmodifiable(
         [...deductions]..sort((a, b) => a.occurredAt.compareTo(b.occurredAt)),
       );

  final DateTime reportingMonth;

  final List<FarmerLoan> loans;

  final List<FarmerDeduction> deductions;

  double get totalDeductions {
    // Sum integer cents to avoid accumulated
    // floating-point rounding errors.

    final cents = deductions.fold<int>(
      0,

      (sum, item) => sum + (item.amount * 100).round(),
    );

    return cents / 100;
  }

  bool get hasLoans => loans.isNotEmpty;

  bool get hasDeductions => deductions.isNotEmpty;
}
