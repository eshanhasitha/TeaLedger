import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/localization/app_strings.dart';

import 'farmer_finance_controller.dart';
import 'farmer_finance_model.dart';

class FarmerFinanceScreen extends ConsumerWidget {
  const FarmerFinanceScreen({super.key});

  static const navy = Color(0xFF193458);
  static const green = Color(0xFF19764C);

  static const background = Color(0xFFF5F7FA);
  static const border = Color(0xFFE1E5E9);

  static const dark = Color(0xFF20252A);
  static const secondary = Color(0xFF737B85);

  static const greenLight = Color(0xFFDDF3E7);

  static const amber = Color(0xFF91600F);
  static const amberLight = Color(0xFFFFF3DB);

  static const red = Color(0xFFB42318);
  static const redLight = Color(0xFFFEE4E2);

  String tr(BuildContext context, String value) {
    return AppStrings.of(context, value);
  }

  String _money(double value) {
    return 'Rs. ${NumberFormat('#,##0.##', 'en').format(value)}';
  }

  String _date(DateTime value) {
    return DateFormat('dd/MM/yyyy', 'en').format(sriLankaFinanceDate(value));
  }

  String _shortDate(DateTime value) {
    // Deductions use the backend's UTC
    // reporting period.

    return DateFormat('dd/MM', 'en').format(value.toUtc());
  }

  Future<void> _refresh(WidgetRef ref) async {
    try {
      final future = ref.refresh(farmerFinanceProvider.future);
      await future;
    } catch (_) {
      // Riverpod renders the error state.
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final finance = ref.watch(farmerFinanceProvider);

    return ColoredBox(
      color: background,

      child: RefreshIndicator(
        color: navy,

        onRefresh: () => _refresh(ref),

        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),

          padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),

          children: [
            finance.when(
              skipLoadingOnRefresh: false,
              skipLoadingOnReload: false,

              loading: () => _buildLoading(context),

              error: (error, stackTrace) {
                final repository = ref.read(farmerFinanceRepositoryProvider);

                return _buildError(
                  context,

                  repository.getErrorMessage(error),

                  () => _refresh(ref),
                );
              },

              data: (data) => _buildContent(context, data),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContent(BuildContext context, FarmerFinanceData data) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,

      children: [
        if (data.loans.isEmpty)
          _buildNoLoans(context)
        else
          for (final loan in data.loans) ...[
            _buildLoanCard(context, loan),

            const SizedBox(height: 12),
          ],

        if (data.loans.isEmpty) const SizedBox(height: 12),

        _buildDeductionsCard(context, data),
      ],
    );
  }

  Widget _buildLoanCard(BuildContext context, FarmerLoan loan) {
    return _card(
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                tr(context, 'Loan'),

                style: const TextStyle(
                  color: dark,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),

            _buildLoanStatus(context, loan.status),
          ],
        ),

        const SizedBox(height: 10),

        _amountRow(
          tr(context, 'Loan amount'),

          _money(loan.principalAmount),

          labelColor: secondary,
        ),

        const SizedBox(height: 8),

        _amountRow(
          _repaidLabel(context, loan),

          _money(loan.totalRepaid),

          labelColor: secondary,

          valueColor: green,
        ),

        const SizedBox(height: 10),

        ClipRRect(
          borderRadius: BorderRadius.circular(20),

          child: LinearProgressIndicator(
            value: loan.repaymentProgress,

            minHeight: 8,

            backgroundColor: const Color(0xFFEFF1F3),

            valueColor: const AlwaysStoppedAnimation<Color>(green),
          ),
        ),

        const SizedBox(height: 10),

        const Divider(color: border, height: 1, thickness: 1),

        const SizedBox(height: 12),

        _amountRow(
          tr(context, 'Outstanding balance'),

          _money(loan.outstandingBalance),

          valueColor: navy,

          valueSize: 20,

          bold: true,
        ),

        const SizedBox(height: 12),

        Text(
          tr(context, 'INSTALLMENTS'),

          style: const TextStyle(
            color: secondary,
            fontSize: 10,
            letterSpacing: 0.7,
            fontWeight: FontWeight.w500,
          ),
        ),

        const SizedBox(height: 8),

        if (loan.repayments.isEmpty)
          Text(
            tr(context, 'No repayments recorded.'),

            style: const TextStyle(color: secondary, fontSize: 13),
          )
        else
          for (final repayment in loan.repayments)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),

              child: _amountRow(
                _date(repayment.paidAt),

                '− ${_money(repayment.amount)}',

                labelColor: secondary,
              ),
            ),
      ],
    );
  }

  String _repaidLabel(BuildContext context, FarmerLoan loan) {
    final repaid = tr(context, 'Repaid');

    final count = loan.repayments.length;

    if (count == 0) {
      return repaid;
    }

    if (loan.hasEqualInstallments) {
      final amount = _money(loan.repayments.first.amount);

      return '$repaid ($count × $amount)';
    }

    final installments = tr(
      context,
      '{count} installments',
    ).replaceAll('{count}', count.toString());

    return '$repaid ($installments)';
  }

  Widget _buildLoanStatus(BuildContext context, FarmerLoanStatus status) {
    late final String label;
    late final Color color;
    late final Color fill;

    switch (status) {
      case FarmerLoanStatus.active:
        label = 'Active';
        color = amber;
        fill = amberLight;
        break;

      case FarmerLoanStatus.closed:
        label = 'Closed';
        color = green;
        fill = greenLight;
        break;

      case FarmerLoanStatus.cancelled:
        label = 'Cancelled';
        color = red;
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
        tr(context, label),

        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }

  Widget _buildNoLoans(BuildContext context) {
    return _card(
      children: [
        Text(
          tr(context, 'Loan'),

          style: const TextStyle(
            color: dark,
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
        ),

        const SizedBox(height: 18),

        Center(
          child: Column(
            children: [
              const Icon(
                Icons.account_balance_wallet_outlined,
                color: secondary,
                size: 36,
              ),

              const SizedBox(height: 10),

              Text(
                tr(context, 'No loans recorded'),

                style: const TextStyle(
                  color: dark,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),

              const SizedBox(height: 6),

              Text(
                tr(context, 'Your loan information will appear here.'),

                textAlign: TextAlign.center,

                style: const TextStyle(color: secondary, fontSize: 12),
              ),
            ],
          ),
        ),

        const SizedBox(height: 12),
      ],
    );
  }

  Widget _buildDeductionsCard(BuildContext context, FarmerFinanceData data) {
    final month = DateFormat('MMMM yyyy', 'en').format(data.reportingMonth);

    return _card(
      children: [
        Text(
          '${tr(context, 'Deductions')} · $month',

          style: const TextStyle(
            color: dark,
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
        ),

        const SizedBox(height: 10),

        if (data.deductions.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 18),

            child: Center(
              child: Text(
                tr(context, 'No deductions for this month.'),

                textAlign: TextAlign.center,

                style: const TextStyle(color: secondary, fontSize: 13),
              ),
            ),
          )
        else
          for (final deduction in data.deductions)
            _buildDeductionRow(context, deduction),

        const SizedBox(height: 6),

        const Divider(height: 1, thickness: 1, color: border),

        const SizedBox(height: 12),

        _amountRow(
          tr(context, 'Total deductions'),

          _money(data.totalDeductions),

          bold: true,
        ),
      ],
    );
  }

  Widget _buildDeductionRow(BuildContext context, FarmerDeduction deduction) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),

      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,

              children: [
                Text(
                  tr(context, deduction.displayCategory),

                  style: const TextStyle(
                    color: dark,
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),

                const SizedBox(height: 2),

                Text(
                  _shortDate(deduction.occurredAt),

                  style: const TextStyle(color: secondary, fontSize: 11),
                ),
              ],
            ),
          ),

          const SizedBox(width: 12),

          Flexible(
            child: Text(
              _money(deduction.amount),

              textAlign: TextAlign.right,

              style: const TextStyle(
                color: dark,
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _amountRow(
    String label,
    String value, {
    Color labelColor = dark,
    Color valueColor = dark,
    double valueSize = 14,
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
              fontSize: valueSize,

              fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ),
      ],
    );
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

  Widget _buildLoading(BuildContext context) {
    return _card(
      children: [
        Center(
          child: Padding(
            padding: const EdgeInsets.all(24),

            child: Column(
              children: [
                const CircularProgressIndicator(color: navy),

                const SizedBox(height: 16),

                Text(
                  tr(context, 'Loading finance information...'),

                  style: const TextStyle(color: secondary, fontSize: 13),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildError(BuildContext context, String message, VoidCallback retry) {
    return _card(
      children: [
        Center(
          child: Column(
            children: [
              const Icon(Icons.cloud_off_outlined, color: secondary, size: 42),

              const SizedBox(height: 12),

              Text(
                tr(context, 'Unable to load finance information'),

                textAlign: TextAlign.center,

                style: const TextStyle(
                  color: dark,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),

              const SizedBox(height: 8),

              Text(
                tr(context, message),

                textAlign: TextAlign.center,

                style: const TextStyle(color: secondary, fontSize: 13),
              ),

              const SizedBox(height: 16),

              OutlinedButton.icon(
                onPressed: retry,

                icon: const Icon(Icons.refresh),

                label: Text(tr(context, 'Try again')),

                style: OutlinedButton.styleFrom(foregroundColor: navy),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
