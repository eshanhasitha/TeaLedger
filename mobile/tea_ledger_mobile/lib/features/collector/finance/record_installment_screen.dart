import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'collector_loan_model.dart';
import 'collector_loan_controller.dart';

import 'finance_widgets.dart';
import '../../../../shared/widgets/tea_ledger_confirm_dialog.dart';

class RecordInstallmentScreen extends ConsumerStatefulWidget {
  const RecordInstallmentScreen({super.key, required this.loan});

  final CollectorLoan loan;

  @override
  ConsumerState<RecordInstallmentScreen> createState() =>
      _RecordInstallmentScreenState();
}

class _RecordInstallmentScreenState
    extends ConsumerState<RecordInstallmentScreen> {
  final _formKey = GlobalKey<FormState>();

  final _amountController = TextEditingController();

  final _referenceController = TextEditingController();

  final _notesController = TextEditingController();

  DateTime _paidAt = DateTime.now();

  bool _saving = false;

  bool _requiresReview = false;

  String? _error;

  String _paymentMethod = 'Cash';

  double get _remainingBalance {
    final amount = double.tryParse(_amountController.text.trim());

    if (amount == null || !amount.isFinite || amount <= 0) {
      return widget.loan.outstandingBalance;
    }

    return (widget.loan.outstandingBalance - amount)
        .clamp(0.0, widget.loan.outstandingBalance)
        .toDouble();
  }

  @override
  void dispose() {
    _amountController.dispose();
    _referenceController.dispose();
    _notesController.dispose();

    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();

    final issuedAt = widget.loan.issuedAt.toLocal();

    final selected = await showDatePicker(
      context: context,

      initialDate: _paidAt,

      firstDate: DateUtils.dateOnly(issuedAt),

      lastDate: now,
    );

    if (!mounted || selected == null) return;

    setState(() {
      if (DateUtils.isSameDay(selected, now)) {
        _paidAt = now;
      } else if (DateUtils.isSameDay(selected, issuedAt)) {
        _paidAt = issuedAt;
      } else {
        _paidAt = selected;
      }
    });
  }

  Future<void> _save() async {
    if (_saving || _requiresReview || !widget.loan.canRepay) {
      return;
    }

    FocusScope.of(context).unfocus();

    if (!_formKey.currentState!.validate()) {
      return;
    }

    final amount = double.parse(_amountController.text.trim());

    final confirmed = await showTeaLedgerConfirmDialog(
      context: context,
      title: 'Confirm installment',
      message:
          'Record a ${_paymentMethod == 'Cash' ? 'direct payment' : 'repayment from monthly tea earnings'} '
          'of ${financeMoney(amount)} for '
          '${widget.loan.farmerName}?',
    );

    if (!mounted || confirmed != true || _saving) {
      return;
    }

    final repository = ref.read(collectorLoanRepositoryProvider);

    setState(() {
      _saving = true;
      _error = null;
    });

    try {
      // Verify the latest server-side balance.
      final latest = await repository.getLoanDetails(widget.loan.id);

      if (!latest.canRepay) {
        throw StateError('This loan is no longer active.');
      }

      if (amount > latest.outstandingBalance) {
        throw StateError(
          'The outstanding balance has changed. '
          'Refresh the loan before recording repayment.',
        );
      }

      await repository.recordRepayment(
        loanId: latest.id,

        amount: amount,

        paymentMethod: _paymentMethod,

        paidAt: _paidAt,

        reference: _referenceController.text,

        notes: _notesController.text,
      );

      if (!mounted) return;

      setState(() {
        _saving = false;
      });

      showTeaLedgerMessage(
        context,
        _paymentMethod == 'TeaProceeds'
            ? 'Installment is waiting for the monthly settlement. The loan balance updates when the settlement is generated.'
            : 'Installment recorded successfully.',
        type: TeaLedgerMessageType.success,
      );

      Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _saving = false;

        _requiresReview = true;

        final message = error is StateError
            ? error.message.toString()
            : repository.getErrorMessage(error);

        _error =
            '$message\n'
            'Refresh financial records before retrying.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_saving,

      child: Scaffold(
        backgroundColor: financeBackground,

        appBar: AppBar(
          title: const Text(
            'Record installment',

            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
          ),

          backgroundColor: Colors.white,
          foregroundColor: financeNavy,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
        ),

        body: SafeArea(
          child: Form(
            key: _formKey,

            child: ListView(
              padding: const EdgeInsets.all(16),

              children: [
                FinanceCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,

                    children: [
                      Text(
                        widget.loan.farmerName,

                        style: const TextStyle(
                          fontSize: 15,

                          fontWeight: FontWeight.w600,
                        ),
                      ),

                      Text(
                        'Loan issued '
                        '${financeDate(widget.loan.issuedAt)}',

                        style: const TextStyle(
                          fontSize: 12,

                          color: financeSecondary,
                        ),
                      ),

                      const SizedBox(height: 12),

                      const Text(
                        'Outstanding balance',

                        style: TextStyle(fontSize: 12, color: financeSecondary),
                      ),

                      const SizedBox(height: 4),

                      Text(
                        financeMoney(widget.loan.outstandingBalance),

                        style: const TextStyle(
                          fontSize: 26,

                          color: financeNavy,

                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 16),

                if (_error != null) ...[
                  FinanceInformation(message: _error!, error: true),

                  const SizedBox(height: 12),
                ],

                FinanceFormField(
                  label: 'Repayment amount',

                  controller: _amountController,

                  hint: 'Enter amount',

                  suffix: 'LKR',

                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),

                  validator: (value) => validateFinanceAmount(
                    value,

                    maximum: widget.loan.outstandingBalance,
                  ),

                  enabled: !_saving && !_requiresReview,

                  onChanged: (_) {
                    setState(() {});
                  },
                ),

                const SizedBox(height: 14),

                const Text(
                  'Payment method',

                  style: TextStyle(fontSize: 12, color: financeSecondary),
                ),

                const SizedBox(height: 6),

                DropdownButtonHideUnderline(
                  child: DropdownButtonFormField<String>(
                    initialValue: _paymentMethod,
                    decoration: financeInputDecoration(hint: ''),
                    items: const [
                      DropdownMenuItem(
                        value: 'Cash',
                        child: Text('Pay directly'),
                      ),
                      DropdownMenuItem(
                        value: 'TeaProceeds',
                        child: Text('Pay from monthly tea earnings'),
                      ),
                    ],
                    onChanged: _saving || _requiresReview
                        ? null
                        : (value) {
                            if (value != null) {
                              setState(() => _paymentMethod = value);
                            }
                          },
                  ),
                ),

                const SizedBox(height: 14),

                FinanceDateField(
                  label: 'Payment date',

                  date: _paidAt,

                  onPressed: _saving || _requiresReview ? null : _pickDate,
                ),

                if (_paymentMethod == 'TeaProceeds') ...[
                  const SizedBox(height: 6),
                  const Text(
                    'This date determines which monthly tea settlement includes the installment.',
                    style: TextStyle(fontSize: 11, color: financeSecondary),
                  ),
                ],

                const SizedBox(height: 14),

                FinanceFormField(
                  label: 'Reference (optional)',

                  controller: _referenceController,

                  hint: 'Receipt or payment reference',

                  maxLength: 100,

                  enabled: !_saving && !_requiresReview,
                ),

                const SizedBox(height: 14),

                FinanceFormField(
                  label: 'Notes (optional)',

                  controller: _notesController,

                  hint: 'Enter repayment notes',

                  maxLines: 2,

                  maxLength: 500,

                  enabled: !_saving && !_requiresReview,
                ),

                const SizedBox(height: 12),

                Container(
                  padding: const EdgeInsets.all(14),

                  decoration: BoxDecoration(
                    color: const Color(0xFFDCF2E7),

                    borderRadius: BorderRadius.circular(10),
                  ),

                  child: FinanceValueRow(
                    label: 'Estimated remaining balance',

                    value: financeMoney(_remainingBalance),

                    valueColor: financeGreen,

                    bold: true,
                    large: true,
                  ),
                ),

                const SizedBox(height: 16),

                FinancePrimaryButton(
                  label: _saving
                      ? 'Recording installment...'
                      : 'Record installment',

                  icon: Icons.check_rounded,

                  loading: _saving,

                  onPressed: _saving || _requiresReview || !widget.loan.canRepay
                      ? null
                      : _save,
                ),

                TextButton(
                  onPressed: _saving
                      ? null
                      : () => Navigator.of(context).pop(_requiresReview),

                  child: Text(
                    _requiresReview ? 'Return and refresh records' : 'Cancel',

                    style: const TextStyle(color: financeNavy),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
