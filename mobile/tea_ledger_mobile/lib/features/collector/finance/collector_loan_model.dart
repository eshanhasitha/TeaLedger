class CollectorLoan {
  const CollectorLoan({
    required this.id,
    required this.farmerId,
    required this.farmerName,
    required this.farmerCode,
    required this.collectorId,
    required this.principalAmount,
    required this.totalRepaid,
    required this.outstandingBalance,
    required this.issuedAt,
    required this.status,
    required this.repayments,
    this.notes,
  });

  final String id;
  final String farmerId;
  final String farmerName;
  final String farmerCode;
  final String collectorId;

  final double principalAmount;
  final double totalRepaid;
  final double outstandingBalance;

  final DateTime issuedAt;

  final String status;

  final String? notes;

  final List<CollectorLoanRepayment> repayments;

  bool get isActive => status.toLowerCase() == 'active';

  bool get isClosed => status.toLowerCase() == 'closed';

  bool get canRepay => isActive && outstandingBalance > 0;

  double get progress {
    if (principalAmount <= 0) return 0;

    return (totalRepaid / principalAmount).clamp(0.0, 1.0).toDouble();
  }

  factory CollectorLoan.fromJson(Map<String, dynamic> json) {
    final rawRepayments = json['repayments'];

    final repayments = rawRepayments is List
        ? rawRepayments
              .map(
                (item) => CollectorLoanRepayment.fromJson(
                  Map<String, dynamic>.from(item as Map),
                ),
              )
              .toList()
        : <CollectorLoanRepayment>[];

    repayments.sort((a, b) => b.paidAt.compareTo(a.paidAt));

    return CollectorLoan(
      id: json['id'] as String,

      farmerId: json['farmerId'] as String,

      farmerName: json['farmerName']?.toString() ?? '',

      farmerCode: json['farmerCode']?.toString() ?? '',

      collectorId: json['collectorId'] as String,

      principalAmount: (json['principalAmount'] as num).toDouble(),

      totalRepaid: (json['totalRepaid'] as num).toDouble(),

      outstandingBalance: (json['outstandingBalance'] as num).toDouble(),

      issuedAt: DateTime.parse(json['issuedAt'].toString()),

      status: _parseStatus(json['status']),

      notes: json['notes']?.toString(),

      repayments: repayments,
    );
  }

  // The API sends LoanStatus as a number (1, 2, 3) because LoanDto has no
  // string converter. Names are accepted too, in case that changes.
  static String _parseStatus(dynamic value) {
    final status = value.toString().toLowerCase();

    switch (status) {
      case '1':
      case 'active':
        return 'Active';

      case '2':
      case 'closed':
        return 'Closed';

      case '3':
      case 'cancelled':
      case 'canceled':
        return 'Cancelled';

      default:
        return value?.toString() ?? 'Unknown';
    }
  }
}

class CollectorLoanRepayment {
  const CollectorLoanRepayment({
    required this.id,
    required this.loanId,
    required this.amount,
    required this.paymentMethod,
    required this.isAppliedToSettlement,
    required this.paidAt,
    this.reference,
    this.notes,
  });

  final String id;
  final String loanId;

  final double amount;

  final String paymentMethod;

  final bool isAppliedToSettlement;

  final DateTime paidAt;

  final String? reference;
  final String? notes;

  // The backend has two methods: Cash and TeaProceeds (applied when the
  // month's settlement has enough earnings).
  String get paymentMethodLabel {
    final method = paymentMethod.toLowerCase();

    if (method == 'cash') {
      return 'Paid directly';
    }

    if (method == 'teaproceeds') {
      return isAppliedToSettlement
          ? 'Deducted at settlement'
          : 'Waiting for monthly earnings';
    }

    return paymentMethod;
  }

  factory CollectorLoanRepayment.fromJson(Map<String, dynamic> json) {
    return CollectorLoanRepayment(
      id: json['id'] as String,

      loanId: json['loanId'] as String,

      amount: (json['amount'] as num).toDouble(),

      paymentMethod: json['paymentMethod']?.toString() ?? 'Unknown',

      isAppliedToSettlement: json['isAppliedToSettlement'] as bool? ?? true,

      paidAt: DateTime.parse(json['paidAt'].toString()),

      reference: json['reference']?.toString(),

      notes: json['notes']?.toString(),
    );
  }
}
