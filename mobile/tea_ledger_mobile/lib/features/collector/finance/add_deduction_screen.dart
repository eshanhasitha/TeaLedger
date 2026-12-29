import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import '../farmers/farmer_model.dart';

import 'collector_deduction_model.dart';
import 'collector_deduction_repository.dart';
import 'finance_widgets.dart';

class AddDeductionScreen extends ConsumerStatefulWidget {
  const AddDeductionScreen({
    super.key,
    required this.farmer,
    required this.farmers,
  });

  final Farmer farmer;
  final List<Farmer> farmers;

  @override
  ConsumerState<AddDeductionScreen> createState() =>
      _AddDeductionScreenState();
}

class _AddDeductionScreenState
    extends ConsumerState<AddDeductionScreen> {
  final _formKey = GlobalKey<FormState>();

  final _quantityController =
      TextEditingController(text: '1');

  final _amountController =
      TextEditingController();

  final _descriptionController =
      TextEditingController();

  late Farmer _selectedFarmer;

  CollectorDeductionCategory _category =
      CollectorDeductionCategory.fertilizer;

  // The backend filters deduction dates using UTC.
  DateTime _issuedAt = DateTime.now().toUtc();

  List<CollectorDeduction> _deductions = [];

  bool _loading = true;
  bool _saving = false;
  bool _confirming = false;
  bool _requiresReview = false;

  bool _hasChanges = false;

  String? _historyError;
  String? _saveError;

  int _historyRequestId = 0;

  bool get _disabled =>
      _saving || _confirming || _requiresReview;

  @override
  void initState() {
    super.initState();

    _selectedFarmer = widget.farmer;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _loadDeductions();
      }
    });
  }

  @override
  void dispose() {
    _quantityController.dispose();
    _amountController.dispose();
    _descriptionController.dispose();

    super.dispose();
  }

  Future<void> _loadDeductions() async {
    if (!mounted) return;

    final requestId = ++_historyRequestId;

    final farmerId = _selectedFarmer.farmerId;
    final month = _issuedAt;

    setState(() {
      _loading = true;
      _historyError = null;
      _deductions = [];
    });

    try {
      final repository = ref.read(
        collectorDeductionRepositoryProvider,
      );

      final result = await repository.getDeductions(
        farmerId: farmerId,
        month: month,
      );

      if (!mounted ||
          requestId != _historyRequestId) {
        return;
      }

      setState(() {
        _deductions = result;
      });
    } catch (error) {
      if (!mounted ||
          requestId != _historyRequestId) {
        return;
      }

      setState(() {
        _historyError = ref
            .read(collectorDeductionRepositoryProvider)
            .getErrorMessage(error);
      });
    } finally {
      if (mounted &&
          requestId == _historyRequestId) {
        setState(() {
          _loading = false;
        });
      }
    }
  }

  Future<void> _selectFarmer(String? farmerId) async {
    if (farmerId == null || _disabled) return;

    final farmer = widget.farmers.firstWhere(
      (item) => item.farmerId == farmerId,
    );

    setState(() {
      _selectedFarmer = farmer;
      _saveError = null;
    });

    await _loadDeductions();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now().toUtc();

    final result = await showDatePicker(
      context: context,

      initialDate: DateTime(
        _issuedAt.year,
        _issuedAt.month,
        _issuedAt.day,
      ),

      firstDate: DateTime(2000),

      lastDate: DateTime(
        now.year,
        now.month,
        now.day,
      ),
    );

    if (!mounted || result == null) return;

    setState(() {
      _issuedAt = DateTime.utc(
        result.year,
        result.month,
        result.day,
      );
    });

    await _loadDeductions();
  }

  String? _validateQuantity(String? value) {
    final text = value?.trim() ?? '';

    if (!RegExp(
      r'^\d+(\.\d{1,3})?$',
    ).hasMatch(text)) {
      return 'Enter a valid quantity.';
    }

    final quantity = double.tryParse(text);

    if (quantity == null ||
        !quantity.isFinite ||
        quantity <= 0 ||
        quantity > 100000000) {
      return 'Invalid quantity.';
    }

    return null;
  }

  String? _validateAmount(String? value) {
    final normalized =
        value?.replaceAll(',', '').trim();

    return validateFinanceAmount(
      normalized,
      maximum: 1000000000,
    );
  }

  Future<void> _saveDeduction() async {
    if (_disabled || _loading) return;

    if (!_selectedFarmer.isActive) return;

    FocusScope.of(context).unfocus();

    if (!_formKey.currentState!.validate()) {
      return;
    }

    final quantity = double.parse(
      _quantityController.text.trim(),
    );

    final amount = double.parse(
      _amountController.text
          .replaceAll(',', '')
          .trim(),
    );

    // Calculate using integer cents and thousandths.
    // This avoids floating-point rounding differences
    // when validating the backend's decimal calculation.
    final quantityMilli = (quantity * 1000).round();
    final amountCents = (amount * 100).round();

    final unitPriceCents =
        (amountCents * 1000 + quantityMilli ~/ 2) ~/
            quantityMilli;

    final calculatedAmountCents =
        (quantityMilli * unitPriceCents + 500) ~/ 1000;

    if (unitPriceCents <= 0 ||
        unitPriceCents > 10000000000 ||
        calculatedAmountCents != amountCents) {
      setState(() {
        _saveError =
            'The entered amount cannot be represented '
            'using this quantity and a unit price '
            'with two decimal places. '
            'Adjust the quantity or amount.';
      });

      return;
    }

    final unitPrice = unitPriceCents / 100;

    final farmerId = _selectedFarmer.farmerId;
    final farmerName = _selectedFarmer.fullName;
    final category = _category;
    final issuedAt = _issuedAt;

    final description =
        category == CollectorDeductionCategory.other
            ? _descriptionController.text.trim()
            : category.label;

    setState(() {
      _confirming = true;
      _saveError = null;
    });

    bool? confirmed;

    try {
      confirmed = await showDialog<bool>(
        context: context,

        builder: (dialogContext) {
          return AlertDialog(
            title: const Text('Confirm deduction'),

            content: Text(
              'Record ${financeMoney(amount)} '
              'as a ${category.label} deduction '
              'for $farmerName?\n\n'
              'Quantity: $quantity ${category.unit}\n'
              'Unit price: ${financeMoney(unitPrice)}\n\n'
              'This creates a financial debit '
              'for the selected farmer.',
            ),

            actions: [
              TextButton(
                onPressed: () =>
                    Navigator.pop(dialogContext, false),

                child: const Text('Cancel'),
              ),

              FilledButton(
                onPressed: () =>
                    Navigator.pop(dialogContext, true),

                child: const Text('Confirm'),
              ),
            ],
          );
        },
      );
    } finally {
      if (mounted) {
        setState(() {
          _confirming = false;
        });
      }
    }

    if (!mounted || confirmed != true) return;

    setState(() {
      _saving = true;
      _saveError = null;
    });

    final repository = ref.read(
      collectorDeductionRepositoryProvider,
    );

    try {
      await repository.createDeduction(
        farmerId: farmerId,

        category: category,

        description: description,

        quantity: quantity,

        unit: category.unit,

        unitPrice: unitPrice,

        occurredAt: issuedAt,
      );

      if (!mounted) return;

      setState(() {
        _hasChanges = true;
        _saving = false;

        _quantityController.text = '1';
        _amountController.clear();
        _descriptionController.clear();
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Deduction saved successfully.',
          ),

          backgroundColor: financeGreen,
        ),
      );

      await _loadDeductions();
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _saving = false;
        _requiresReview = true;

        _saveError =
            '${repository.getErrorMessage(error)}\n\n'
            'The request may have been saved. '
            'Check the deduction history before '
            'submitting another deduction.';
      });

      await _loadDeductions();
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_saving && !_confirming,

      child: Scaffold(
        backgroundColor: financeBackground,

        appBar: AppBar(
          title: const Text(
            'Add Deduction',

            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
            ),
          ),

          backgroundColor: Colors.white,

          foregroundColor: financeNavy,

          surfaceTintColor: Colors.transparent,

          elevation: 0,
        ),

        body: SafeArea(
          child: RefreshIndicator(
            color: financeNavy,

            onRefresh: _loadDeductions,

            child: Form(
              key: _formKey,

              child: ListView(
                physics:
                    const AlwaysScrollableScrollPhysics(),

                padding:
                    const EdgeInsets.fromLTRB(
                  16, 14, 16, 24,
                ),

                children: [
                  _buildFarmerSelector(),

                  const SizedBox(height: 12),

                  _buildCategorySelector(),

                  const SizedBox(height: 12),

                  if (_category ==
                      CollectorDeductionCategory.other) ...[
                    FinanceFormField(
                      label: 'Description',

                      controller:
                          _descriptionController,

                      hint: 'Enter deduction description',

                      maxLength: 200,

                      enabled: !_disabled,

                      validator: (value) {
                        final text =
                            value?.trim() ?? '';

                        if (text.length < 2) {
                          return 'Enter a description.';
                        }

                        return null;
                      },
                    ),

                    const SizedBox(height: 12),
                  ],

                  Row(
                    crossAxisAlignment:
                        CrossAxisAlignment.start,

                    children: [
                      Expanded(
                        child: FinanceFormField(
                          label: 'Quantity',

                          controller:
                              _quantityController,

                          hint: '1',

                          suffix:
                              _category.unit.toUpperCase(),

                          keyboardType:
                              const TextInputType
                                  .numberWithOptions(
                            decimal: true,
                          ),

                          validator: _validateQuantity,

                          enabled: !_disabled,
                        ),
                      ),

                      const SizedBox(width: 12),

                      Expanded(
                        child: FinanceFormField(
                          label: 'Amount',

                          controller:
                              _amountController,

                          hint: '0.00',

                          suffix: 'RS.',

                          keyboardType:
                              const TextInputType
                                  .numberWithOptions(
                            decimal: true,
                          ),

                          validator: _validateAmount,

                          enabled: !_disabled,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 12),

                  _buildDateField(),

                  const SizedBox(height: 12),

                  FinanceInformation(
                    message:
                        'This amount is recorded against '
                        '${_selectedFarmer.fullName} '
                        'for monthly settlement and '
                        'financial records.',
                  ),

                  const SizedBox(height: 12),

                  if (!_selectedFarmer.isActive) ...[
                    const FinanceInformation(
                      message:
                          'Deductions cannot be recorded '
                          'for an inactive farmer.',

                      error: true,
                    ),

                    const SizedBox(height: 12),
                  ],

                  if (_saveError != null) ...[
                    FinanceInformation(
                      message: _saveError!,
                      error: true,
                    ),

                    const SizedBox(height: 12),
                  ],

                  FinancePrimaryButton(
                    label: _saving
                        ? 'Saving deduction...'
                        : 'Save deduction',

                    icon: Icons.check_rounded,

                    loading: _saving,

                    onPressed:
                        _disabled ||
                        _loading ||
                        _historyError != null ||
                        !_selectedFarmer.isActive
                            ? null
                            : _saveDeduction,
                  ),

                  const SizedBox(height: 12),

                  _buildRecentDeductions(),

                  const SizedBox(height: 12),

                  TextButton(
                    onPressed:
                        _saving || _confirming
                            ? null
                            : () {
                                Navigator.of(context).pop(
                                  _hasChanges ||
                                      _requiresReview,
                                );
                              },

                    child: const Text(
                      'Back to Finance',

                      style: TextStyle(
                        color: financeNavy,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFarmerSelector() {
    return FinanceCard(
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: _selectedFarmer.farmerId,

          isExpanded: true,

          icon: const Icon(
            Icons.keyboard_arrow_down_rounded,
            color: financeSecondary,
          ),

          items: widget.farmers.map((farmer) {
            return DropdownMenuItem<String>(
              value: farmer.farmerId,

              enabled: farmer.isActive,

              child: Row(
                children: [
                  CircleAvatar(
                    radius: 20,

                    backgroundColor:
                        const Color(0xFFD8E4FC),

                    child: Text(
                      financeInitials(farmer.fullName),

                      style: const TextStyle(
                        color: financeNavy,
                        fontSize: 14,
                      ),
                    ),
                  ),

                  const SizedBox(width: 12),

                  Expanded(
                    child: Column(
                      mainAxisAlignment:
                          MainAxisAlignment.center,

                      crossAxisAlignment:
                          CrossAxisAlignment.start,

                      children: [
                        Text(
                          farmer.fullName,

                          overflow:
                              TextOverflow.ellipsis,

                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                          ),
                        ),

                        Text(
                          '#${farmer.farmerCode}',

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
            );
          }).toList(),

          onChanged:
              _disabled ? null : _selectFarmer,
        ),
      ),
    );
  }

  Widget _buildCategorySelector() {
    return Column(
      crossAxisAlignment:
          CrossAxisAlignment.start,

      children: [
        const Text(
          'Type',

          style: TextStyle(
            fontSize: 12,
            color: financeSecondary,
          ),
        ),

        const SizedBox(height: 6),

        SingleChildScrollView(
          scrollDirection: Axis.horizontal,

          child: Row(
            children:
                CollectorDeductionCategory.values.map(
              (category) {
                final selected = category == _category;

                return Padding(
                  padding:
                      const EdgeInsets.only(right: 6),

                  child: ChoiceChip(
                    label: Text(category.label),

                    selected: selected,

                    showCheckmark: false,

                    selectedColor: financeNavy,

                    backgroundColor:
                        const Color(0xFFEDF0F3),

                    side: BorderSide.none,

                    shape: RoundedRectangleBorder(
                      borderRadius:
                          BorderRadius.circular(20),
                    ),

                    labelStyle: TextStyle(
                      fontSize: 12,

                      color: selected
                          ? Colors.white
                          : financeSecondary,
                    ),

                    onSelected: _disabled
                        ? null
                        : (value) {
                            if (!value) return;

                            setState(() {
                              _category = category;
                              _saveError = null;
                            });
                          },
                  ),
                );
              },
            ).toList(),
          ),
        ),
      ],
    );
  }

  Widget _buildDateField() {
    return Column(
      crossAxisAlignment:
          CrossAxisAlignment.start,

      children: [
        const Text(
          'Date issued',

          style: TextStyle(
            fontSize: 12,
            color: financeSecondary,
          ),
        ),

        const SizedBox(height: 6),

        InkWell(
          onTap: _disabled ? null : _pickDate,

          borderRadius: BorderRadius.circular(10),

          child: Container(
            height: 48,

            padding: const EdgeInsets.symmetric(
              horizontal: 14,
            ),

            decoration: BoxDecoration(
              color: Colors.white,

              borderRadius:
                  BorderRadius.circular(10),

              border: Border.all(
                color: financeBorder,
              ),
            ),

            child: Row(
              children: [
                Expanded(
                  child: Text(
                    DateFormat('dd/MM/yyyy')
                        .format(_issuedAt),

                    style: const TextStyle(
                      fontSize: 14,
                    ),
                  ),
                ),

                const Text(
                  'DATE',

                  style: TextStyle(
                    fontSize: 11,
                    color: financeSecondary,
                    letterSpacing: 1,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildRecentDeductions() {
    final month = DateFormat(
      'MMMM yyyy',
      'en',
    ).format(_issuedAt);

    final total = _deductions.fold<double>(
      0,
      (sum, item) => sum + item.amount,
    );

    return FinanceCard(
      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,

        children: [
          Text(
            'Recent deductions · $month',

            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),

          const SizedBox(height: 8),

          if (_loading)
            const Padding(
              padding: EdgeInsets.all(16),

              child: Center(
                child: CircularProgressIndicator(
                  color: financeNavy,
                ),
              ),
            )
          else if (_historyError != null) ...[
            Text(
              _historyError!,

              style: const TextStyle(
                color: financeRed,
                fontSize: 13,
              ),
            ),

            TextButton(
              onPressed: _loadDeductions,

              child: const Text('Retry'),
            ),
          ] else if (_deductions.isEmpty)
            const Text(
              'No deductions recorded for this month.',

              style: TextStyle(
                color: financeSecondary,
                fontSize: 13,
              ),
            )
          else ...[
            ..._deductions.map(
              (deduction) => FinanceValueRow(
                label:
                    '${deduction.categoryLabel} · '
                    '${DateFormat('dd/MM').format(
                      deduction.occurredAt.toUtc(),
                    )}',

                value:
                    financeMoney(deduction.amount),
              ),
            ),

            const Divider(color: financeBorder),

            FinanceValueRow(
              label: 'Total deductions',

              value: financeMoney(total),

              bold: true,

              valueColor: financeNavy,
            ),
          ],
        ],
      ),
    );
  }
}