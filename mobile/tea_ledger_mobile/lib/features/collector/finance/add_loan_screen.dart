import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../farmers/farmer_model.dart';

import 'collector_loan_controller.dart';
import 'finance_widgets.dart';
import '../../../../shared/widgets/tea_ledger_confirm_dialog.dart';

class AddLoanScreen extends ConsumerStatefulWidget {
  const AddLoanScreen({super.key, required this.farmer});

  final Farmer farmer;

  @override
  ConsumerState<AddLoanScreen> createState() => _AddLoanScreenState();
}

class _AddLoanScreenState extends ConsumerState<AddLoanScreen> {
  final _formKey = GlobalKey<FormState>();

  final _amountController = TextEditingController();

  final _notesController = TextEditingController();

  DateTime _issuedAt = DateTime.now();

  bool _saving = false;

  // After an uncertain failure the loan may already exist, so the form is
  // locked until the collector goes back and refreshes the records.
  bool _requiresReview = false;

  String? _error;

  @override
  void dispose() {
    _amountController.dispose();
    _notesController.dispose();

    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();

    final selected = await showDatePicker(
      context: context,

      initialDate: _issuedAt,

      firstDate: DateTime(2000),

      lastDate: now,
    );

    if (!mounted || selected == null) return;

    setState(() {
      _issuedAt = DateUtils.isSameDay(selected, now) ? now : selected;
    });
  }

  Future<void> _save() async {
    if (_saving || _requiresReview) return;

    FocusScope.of(context).unfocus();

    if (!_formKey.currentState!.validate()) {
      return;
    }

    final amount = double.parse(_amountController.text.trim());

    final confirmed = await showTeaLedgerConfirmDialog(
      context: context,
      title: 'Confirm loan',
      message: 'Issue ${financeMoney(amount)} to ${widget.farmer.fullName}?',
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
      await repository.createLoan(
        farmerId: widget.farmer.farmerId,

        principalAmount: amount,

        issuedAt: _issuedAt,

        notes: _notesController.text,
      );

      if (!mounted) return;

      setState(() {
        _saving = false;
      });

      showTeaLedgerMessage(
        context,
        'Loan created successfully.',
        type: TeaLedgerMessageType.success,
      );

      Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _saving = false;

        _requiresReview = true;

        _error =
            '${repository.getErrorMessage(error)}\n'
            'Return to Finance and verify whether '
            'the loan was created before submitting again.';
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
            'Add loan or advance',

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
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 22,

                        backgroundColor: const Color(0xFFD8E4FC),

                        child: Text(
                          financeInitials(widget.farmer.fullName),

                          style: const TextStyle(color: financeNavy),
                        ),
                      ),

                      const SizedBox(width: 12),

                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,

                          children: [
                            Text(
                              widget.farmer.fullName,

                              style: const TextStyle(
                                fontSize: 15,

                                fontWeight: FontWeight.w600,
                              ),
                            ),

                            Text(
                              '#${widget.farmer.farmerCode}',

                              style: const TextStyle(
                                fontSize: 12,

                                color: financeSecondary,
                              ),
                            ),
                          ],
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
                  label: 'Loan amount',

                  controller: _amountController,

                  hint: 'Enter amount',

                  suffix: 'LKR',

                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),

                  validator: (value) => validateFinanceAmount(value),

                  enabled: !_saving && !_requiresReview,
                ),

                const SizedBox(height: 14),

                FinanceDateField(
                  label: 'Issue date',

                  date: _issuedAt,

                  onPressed: _saving || _requiresReview ? null : _pickDate,
                ),

                const SizedBox(height: 14),

                FinanceFormField(
                  label: 'Notes (optional)',

                  controller: _notesController,

                  hint: 'Purpose of loan or advance',

                  maxLines: 3,

                  maxLength: 500,

                  enabled: !_saving && !_requiresReview,
                ),

                const SizedBox(height: 14),

                const FinanceInformation(
                  message:
                      'This loan will be added to '
                      'the farmer’s financial records. '
                      'The outstanding balance will '
                      'be updated when repayments '
                      'are recorded.',
                ),

                const SizedBox(height: 16),

                FinancePrimaryButton(
                  label: _saving ? 'Creating loan...' : 'Create loan',

                  icon: Icons.check_rounded,

                  loading: _saving,

                  onPressed: _saving || _requiresReview ? null : _save,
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
