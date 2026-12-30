import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import 'collector_settlement_model.dart';
import 'collector_settlement_repository.dart';

class CollectorSettlementDetailScreen extends StatefulWidget {
  const CollectorSettlementDetailScreen({
    super.key,
    required this.settlementId,
    required this.repository,
  });

  final String settlementId;
  final CollectorSettlementRepository repository;

  @override
  State<CollectorSettlementDetailScreen> createState() =>
      _CollectorSettlementDetailScreenState();
}

class _CollectorSettlementDetailScreenState
    extends State<CollectorSettlementDetailScreen> {
  static const navy = Color(0xFF193358);
  static const green = Color(0xFF19764C);
  static const red = Color(0xFFB42318);

  final _format = NumberFormat('#,##0.##');

  late Future<CollectorSettlement> _future;

  @override
  void initState() {
    super.initState();
    _future = widget.repository.getSettlementDetail(
      widget.settlementId,
    );
  }

  String _rs(double amount) =>
      'Rs. ${_format.format(amount)}';

  Widget _line(
    String label,
    String value, {
    Color? color,
    bool bold = false,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                color: Color(0xFF68717D),
                fontSize: 13,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: TextStyle(
                color: color,
                fontWeight: bold
                    ? FontWeight.w700
                    : FontWeight.w500,
                fontSize: 14,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _card(List<Widget> children) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: const Color(0xFFE1E5EB),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: children,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: navy,
        title: const Text('Settlement Detail'),
      ),
      body: FutureBuilder<CollectorSettlement>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState ==
              ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          if (snapshot.hasError || !snapshot.hasData) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Unable to load settlement details.',
                  ),
                  TextButton(
                    onPressed: () {
                      setState(() {
                        _future = widget.repository
                            .getSettlementDetail(
                          widget.settlementId,
                        );
                      });
                    },
                    child: const Text('Retry'),
                  ),
                ],
              ),
            );
          }

          final settlement = snapshot.data!;

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _card([
                Text(
                  settlement.farmerName,
                  style: const TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.w700,
                    color: navy,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  DateFormat('MMMM yyyy').format(
                    DateTime(
                      settlement.year,
                      settlement.month,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  settlement.status,
                  style: TextStyle(
                    color: settlement.isPaid
                        ? green
                        : const Color(0xFFA56817),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ]),
              const SizedBox(height: 12),
              _card([
                _line(
                  'Verified tea quantity',
                  '${_format.format(settlement.totalTeaQuantityKg)} kg',
                ),
                _line(
                  'Average tea price',
                  '${_rs(settlement.averageTeaPricePerKg)} / kg',
                ),
                const Divider(),
                _line(
                  'Gross tea income',
                  _rs(settlement.grossTeaIncome),
                  bold: true,
                ),
                _line(
                  'Loan repayments',
                  '− ${_rs(settlement.loanRepayments)}',
                  color: red,
                ),
                ...settlement.deductionBreakdown.map(
                  (item) => _line(
                    item.category,
                    '− ${_rs(item.amount)}',
                    color: red,
                  ),
                ),
                _line(
                  'Material deductions',
                  _rs(settlement.materialDeductions),
                ),
                const Divider(),
                _line(
                  'Total deductions',
                  _rs(settlement.totalDeductions),
                  color: red,
                  bold: true,
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFDDF1E6),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Net payment',
                          style: TextStyle(
                            color: green,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      Flexible(
                        child: Text(
                          _rs(settlement.netSettlementAmount),
                          textAlign: TextAlign.right,
                          style: const TextStyle(
                            color: green,
                            fontSize: 23,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ]),
              const SizedBox(height: 12),
              _card([
                _line(
                  'Remaining loan balance',
                  _rs(settlement.remainingLoanBalance),
                  bold: true,
                ),
              ]),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFE9EEFA),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Text(
                  'Settlement payments are authorized '
                  'by the administrator.',
                  style: TextStyle(
                    color: navy,
                    fontSize: 13,
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}