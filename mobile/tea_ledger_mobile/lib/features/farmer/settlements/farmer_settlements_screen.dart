// This screen still uses Flutter's own Material widgets (see app.dart).
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/localization/app_strings.dart';

import 'settlements_controller.dart';
import 'settlement_model.dart';

class FarmerSettlementScreen extends ConsumerStatefulWidget {
  const FarmerSettlementScreen({super.key});

  @override
  ConsumerState<FarmerSettlementScreen> createState() =>
      _FarmerSettlementScreenState();
}

class _FarmerSettlementScreenState
    extends ConsumerState<FarmerSettlementScreen> {
  static const navy = Color(0xFF193358);
  static const background = Color(0xFFF5F7FA);
  static const border = Color(0xFFE1E5E9);

  static const dark = Color(0xFF20252A);
  static const secondary = Color(0xFF737B85);

  static const green = Color(0xFF19764C);
  static const greenLight = Color(0xFFDDF3E7);

  static const red = Color(0xFFB42318);
  static const redLight = Color(0xFFFEE4E2);

  static const amber = Color(0xFF91600F);
  static const amberLight = Color(0xFFFFF3DB);

  String? _selectedSettlementId;

  String tr(String value) {
    return AppStrings.of(context, value);
  }

  String _money(double value) {
    return 'Rs. ${NumberFormat('#,##0.##', 'en').format(value)}';
  }

  String _number(double value) {
    return NumberFormat('#,##0.##', 'en').format(value);
  }

  String _month(FarmerSettlement settlement) {
    return DateFormat('MMMM yyyy', 'en').format(settlement.settlementMonth);
  }

  Future<void> _refresh() async {
    try {
      ref.invalidate(farmerSettlementsProvider);
      await ref.read(farmerSettlementsProvider.future);
    } catch (_) {
      // Riverpod displays the error state.
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(farmerSettlementsProvider);

    return ColoredBox(
      color: background,

      child: RefreshIndicator(
        color: navy,

        onRefresh: _refresh,

        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),

          padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),

          children: [
            state.when(
              skipLoadingOnReload: false,

              loading: _buildLoading,

              error: (error, stackTrace) {
                final repository = ref.read(farmerSettlementRepositoryProvider);

                return _buildError(repository.getErrorMessage(error));
              },

              data: _buildContent,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContent(List<FarmerSettlement> settlements) {
    if (settlements.isEmpty) {
      return _buildEmptyState();
    }

    final selected = settlements.firstWhere(
      (item) => item.id == _selectedSettlementId,

      orElse: () => settlements.first,
    );

    final previous = settlements
        .where((item) => item.id != selected.id)
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,

      children: [
        _buildMonthCard(selected),

        const SizedBox(height: 12),

        _buildBreakdownCard(selected),

        const SizedBox(height: 12),

        _buildPreviousSettlements(
          previous,
          isLatest: selected.id == settlements.first.id,
        ),
      ],
    );
  }

  Widget _buildMonthCard(FarmerSettlement settlement) {
    return _card(
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,

          children: [
            Expanded(
              child: Text(
                _month(settlement),

                style: const TextStyle(
                  color: navy,
                  fontSize: 21,
                  fontWeight: FontWeight.w700,
                  height: 1.2,
                ),
              ),
            ),

            const SizedBox(width: 8),

            _buildStatusBadge(settlement.status),
          ],
        ),

        const SizedBox(height: 6),

        Text(
          '${_number(settlement.totalTeaQuantityKg)} '
          '${tr('kg verified')} × '
          '${_money(settlement.averageTeaPricePerKg)} '
          '${tr('per kg')}',

          style: const TextStyle(color: secondary, fontSize: 13, height: 1.4),
        ),
      ],
    );
  }

  Widget _buildStatusBadge(FarmerSettlementStatus status) {
    late final Color foreground;
    late final Color fill;

    switch (status) {
      case FarmerSettlementStatus.draft:
        foreground = amber;
        fill = amberLight;
        break;

      case FarmerSettlementStatus.paid:
        foreground = green;
        fill = greenLight;
        break;

      case FarmerSettlementStatus.cancelled:
        foreground = red;
        fill = redLight;
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),

      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(20),
      ),

      child: Text(
        tr(status.displayName),

        style: TextStyle(
          color: foreground,
          fontSize: 11,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }

  Widget _buildBreakdownCard(FarmerSettlement settlement) {
    final grouped = settlement.groupedDeductions;

    const preferredOrder = ['Fertilizer', 'Dolomite', 'Tea bags', 'Transport'];

    final categories = [
      ...preferredOrder.where(grouped.containsKey),

      ...grouped.keys.where((key) => !preferredOrder.contains(key)),
    ];

    return _card(
      children: [
        _amountRow(
          tr('Gross tea income'),
          _money(settlement.grossTeaIncome),
          bold: true,
        ),

        const SizedBox(height: 8),

        _divider(),

        const SizedBox(height: 8),

        _deductionRow(tr('Loan installment'), settlement.loanRepayments),

        for (final category in categories)
          _deductionRow(tr(category), grouped[category]!),

        if (settlement.unitemizedDeductions > 0)
          _deductionRow(
            tr('Other recorded deductions'),
            settlement.unitemizedDeductions,
          ),

        const SizedBox(height: 2),

        _divider(),

        const SizedBox(height: 9),

        _amountRow(
          tr('Total deductions'),

          '− ${_money(settlement.totalDeductions)}',

          labelColor: dark,
          valueColor: red,
          bold: true,
        ),

        const SizedBox(height: 10),

        _buildNetPayment(settlement),

        if (settlement.status == FarmerSettlementStatus.draft) ...[
          const SizedBox(height: 10),

          _information(
            tr(
              'This settlement is provisional '
              'and has not been paid.',
            ),
            amber,
          ),
        ],

        if (settlement.status == FarmerSettlementStatus.cancelled) ...[
          const SizedBox(height: 10),

          _information(
            tr(
              'This settlement was cancelled '
              'and is not payable.',
            ),
            red,
          ),
        ],

        if (settlement.isPaid) ...[
          const SizedBox(height: 10),

          _information(tr('Payment recorded'), green),
        ],
      ],
    );
  }

  Widget _deductionRow(String label, double amount) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 7),

      child: _amountRow(
        label,

        amount == 0 ? _money(0) : '− ${_money(amount)}',

        valueColor: amount == 0 ? secondary : red,
      ),
    );
  }

  Widget _buildNetPayment(FarmerSettlement settlement) {
    final isCancelled = settlement.status == FarmerSettlementStatus.cancelled;

    final isDraft = settlement.status == FarmerSettlementStatus.draft;

    final isNegative = settlement.netSettlementAmount < 0;

    final foreground = isCancelled
        ? secondary
        : isNegative
        ? red
        : isDraft
        ? amber
        : green;

    final fill = isCancelled
        ? const Color(0xFFF0F1F3)
        : isNegative
        ? redLight
        : isDraft
        ? amberLight
        : greenLight;

    final label = isCancelled
        ? 'Cancelled amount'
        : isDraft
        ? 'Provisional net payment'
        : 'Net payment';

    return Container(
      width: double.infinity,

      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),

      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(10),
      ),

      child: Row(
        children: [
          Expanded(
            child: Text(
              tr(label),

              style: TextStyle(
                color: foreground,
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),

          const SizedBox(width: 8),

          Flexible(
            child: Text(
              _money(settlement.netSettlementAmount),

              textAlign: TextAlign.right,

              style: TextStyle(
                color: foreground,
                fontSize: 23,
                fontWeight: FontWeight.w700,
                height: 1.2,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPreviousSettlements(
    List<FarmerSettlement> settlements, {
    required bool isLatest,
  }) {
    return _card(
      children: [
        Text(
          tr(isLatest ? 'Previous settlements' : 'Other settlements'),

          style: const TextStyle(
            color: dark,
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
        ),

        const SizedBox(height: 8),

        if (settlements.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),

            child: Text(
              tr('No previous settlements.'),

              style: const TextStyle(color: secondary, fontSize: 13),
            ),
          )
        else
          for (final settlement in settlements) _buildHistoryRow(settlement),
      ],
    );
  }

  Widget _buildHistoryRow(FarmerSettlement settlement) {
    final isCancelled = settlement.status == FarmerSettlementStatus.cancelled;

    final isDraft = settlement.status == FarmerSettlementStatus.draft;

    final label = isCancelled
        ? 'Cancelled'
        : isDraft
        ? 'Draft'
        : 'Net';

    return Material(
      color: Colors.transparent,

      child: InkWell(
        borderRadius: BorderRadius.circular(6),

        onTap: () {
          setState(() {
            _selectedSettlementId = settlement.id;
          });
        },

        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 7),

          child: Row(
            children: [
              Expanded(
                child: Text(
                  _month(settlement),

                  style: const TextStyle(color: secondary, fontSize: 13),
                ),
              ),

              const SizedBox(width: 8),

              Flexible(
                child: Text(
                  isCancelled
                      ? tr(label)
                      : '${tr(label)} '
                            '${_money(settlement.netSettlementAmount)}',

                  textAlign: TextAlign.right,

                  style: TextStyle(
                    color: isCancelled
                        ? red
                        : isDraft
                        ? amber
                        : navy,

                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _amountRow(
    String label,
    String value, {
    Color labelColor = secondary,
    Color valueColor = dark,
    bool bold = false,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,

      children: [
        Expanded(
          child: Text(label, style: TextStyle(color: labelColor, fontSize: 13)),
        ),

        const SizedBox(width: 12),

        Flexible(
          child: Text(
            value,

            textAlign: TextAlign.right,

            style: TextStyle(
              color: valueColor,
              fontSize: 14,
              fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }

  Widget _information(String message, Color color) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,

      children: [
        Icon(Icons.info_outline, color: color, size: 16),

        const SizedBox(width: 6),

        Expanded(
          child: Text(
            message,

            style: TextStyle(color: color, fontSize: 11, height: 1.4),
          ),
        ),
      ],
    );
  }

  Widget _divider() {
    return const Divider(height: 1, thickness: 1, color: border);
  }

  Widget _card({required List<Widget> children}) {
    return Container(
      width: double.infinity,

      padding: const EdgeInsets.all(16),

      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: border),
      ),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: children,
      ),
    );
  }

  Widget _buildLoading() {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 80),

      child: Center(child: CircularProgressIndicator(color: navy)),
    );
  }

  Widget _buildEmptyState() {
    return _card(
      children: [
        Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 24),

            child: Column(
              children: [
                const Icon(
                  Icons.receipt_long_outlined,
                  size: 48,
                  color: secondary,
                ),

                const SizedBox(height: 14),

                Text(
                  tr('No settlements yet'),

                  style: const TextStyle(
                    color: navy,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),

                const SizedBox(height: 8),

                Text(
                  tr(
                    'Your monthly tea settlements '
                    'will appear here once created.',
                  ),

                  textAlign: TextAlign.center,

                  style: const TextStyle(
                    color: secondary,
                    fontSize: 13,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildError(String message) {
    return _card(
      children: [
        Center(
          child: Column(
            children: [
              const SizedBox(height: 16),

              const Icon(Icons.cloud_off_outlined, color: secondary, size: 42),

              const SizedBox(height: 12),

              Text(
                tr('Unable to load settlements'),

                style: const TextStyle(
                  color: navy,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),

              const SizedBox(height: 8),

              Text(
                tr(message),

                textAlign: TextAlign.center,

                style: const TextStyle(color: secondary, fontSize: 13),
              ),

              const SizedBox(height: 16),

              OutlinedButton.icon(
                onPressed: _refresh,

                icon: const Icon(Icons.refresh),

                label: Text(tr('Try again')),

                style: OutlinedButton.styleFrom(
                  foregroundColor: navy,

                  side: const BorderSide(color: navy),
                ),
              ),

              const SizedBox(height: 12),
            ],
          ),
        ),
      ],
    );
  }
}
