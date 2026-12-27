import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import 'tea_price_controller.dart';

class MonthlyTeaPriceScreen extends ConsumerStatefulWidget {
  const MonthlyTeaPriceScreen({super.key});

  @override
  ConsumerState<MonthlyTeaPriceScreen> createState() =>
      _MonthlyTeaPriceScreenState();
}

class _MonthlyTeaPriceScreenState extends ConsumerState<MonthlyTeaPriceScreen> {
  static const _navy = Color(0xFF193358);

  static const _background = Color(0xFFF5F7FA);

  static const _border = Color(0xFFE1E5EB);

  static const _secondary = Color(0xFF64748B);

  static const _lightBlue = Color(0xFFE9EEFA);

  final _formKey = GlobalKey<FormState>();

  final _priceController = TextEditingController();

  bool _confirming = false;

  final _monthFormat = DateFormat('MMMM yyyy', 'en');

  final _moneyFormat = NumberFormat('#,##0.##', 'en');

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    _priceController.dispose();
    super.dispose();
  }

  void _populatePrice() {
    final controller = ref.read(teaPriceControllerProvider);

    final price = controller.selectedMonthPrice;

    _priceController.text = price?.pricePerKg.toStringAsFixed(2) ?? '';
  }

  Future<void> _load() async {
    if (!mounted) return;

    await ref.read(teaPriceControllerProvider).load();

    if (!mounted) return;

    final controller = ref.read(teaPriceControllerProvider);

    if (controller.error == null) {
      _populatePrice();
    }
  }

  String? _validatePrice(String? value) {
    final text = value?.trim() ?? '';

    if (!RegExp(r'^\d+(\.\d{1,2})?$').hasMatch(text)) {
      return 'Enter a price with up to 2 decimals.';
    }

    final amount = double.tryParse(text);

    if (amount == null || !amount.isFinite || amount <= 0) {
      return 'Price must be greater than zero.';
    }

    if (amount > 1000000) {
      return 'Price cannot exceed Rs. 1,000,000.';
    }

    return null;
  }

  Future<void> _pickMonth() async {
    final controller = ref.read(teaPriceControllerProvider);

    if (controller.loading || controller.saving) {
      return;
    }

    int selectedYear = controller.selectedMonth.year;

    int selectedMonth = controller.selectedMonth.month;

    final result = await showDialog<DateTime>(
      context: context,

      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Select month'),

              content: SizedBox(
                width: 300,

                child: Column(
                  mainAxisSize: MainAxisSize.min,

                  children: [
                    DropdownButtonFormField<int>(
                      initialValue: selectedYear,

                      decoration: const InputDecoration(labelText: 'Year'),

                      items: List.generate(81, (index) => 2020 + index)
                          .map(
                            (year) => DropdownMenuItem<int>(
                              value: year,
                              child: Text('$year'),
                            ),
                          )
                          .toList(),

                      onChanged: (value) {
                        if (value == null) return;

                        setDialogState(() {
                          selectedYear = value;
                        });
                      },
                    ),

                    const SizedBox(height: 12),

                    DropdownButtonFormField<int>(
                      initialValue: selectedMonth,

                      decoration: const InputDecoration(labelText: 'Month'),

                      items: List.generate(12, (index) => index + 1)
                          .map(
                            (month) => DropdownMenuItem<int>(
                              value: month,

                              child: Text(
                                DateFormat(
                                  'MMMM',
                                  'en',
                                ).format(DateTime(2026, month)),
                              ),
                            ),
                          )
                          .toList(),

                      onChanged: (value) {
                        if (value == null) return;

                        setDialogState(() {
                          selectedMonth = value;
                        });
                      },
                    ),
                  ],
                ),
              ),

              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),

                  child: const Text('Cancel'),
                ),

                FilledButton(
                  onPressed: () {
                    Navigator.pop(
                      dialogContext,

                      DateTime(selectedYear, selectedMonth),
                    );
                  },

                  child: const Text('Select'),
                ),
              ],
            );
          },
        );
      },
    );

    if (!mounted || result == null) return;

    controller.selectMonth(result);

    _populatePrice();
  }

  Future<void> _savePrice() async {
    if (_confirming) return;

    final controller = ref.read(teaPriceControllerProvider);

    if (controller.saving || controller.loading || controller.requiresRefresh) {
      return;
    }

    FocusScope.of(context).unfocus();

    if (!_formKey.currentState!.validate()) {
      return;
    }

    final amount = double.parse(_priceController.text.trim());

    final month = _monthFormat.format(controller.selectedMonth);

    final existing = controller.selectedMonthPrice;

    _confirming = true;

    bool? confirmed;

    try {
      confirmed = await showDialog<bool>(
        context: context,

        builder: (dialogContext) {
          return AlertDialog(
            title: Text(
              existing == null
                  ? 'Confirm monthly price'
                  : 'Confirm price update',
            ),

            content: Text(
              'Set the tea price for $month '
              'to Rs. ${_moneyFormat.format(amount)} '
              'per kg?\n\n'
              'This may recalculate eligible '
              'collection earnings and financial '
              'ledger records.',
            ),

            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, false),

                child: const Text('Cancel'),
              ),

              FilledButton(
                onPressed: () => Navigator.pop(dialogContext, true),

                child: const Text('Confirm'),
              ),
            ],
          );
        },
      );
    } finally {
      _confirming = false;
    }

    if (!mounted || confirmed != true) {
      return;
    }

    final saved = await controller.savePrice(amount);

    if (!mounted) return;

    if (saved) {
      if (!controller.requiresRefresh) {
        _populatePrice();
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            controller.requiresRefresh
                ? 'Price saved. Refresh records '
                      'to retrieve the latest values.'
                : 'Monthly tea price saved successfully.',
          ),

          backgroundColor: const Color(0xFF19764C),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = ref.watch(teaPriceControllerProvider);

    final disabled = controller.loading || controller.saving;

    return PopScope(
      canPop: !controller.saving,

      child: ColoredBox(
        color: _background,

        child: RefreshIndicator(
          color: _navy,

          onRefresh: _load,

          child: Form(
            key: _formKey,

            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),

              padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),

              children: [
                _buildCurrentPrice(controller),

                const SizedBox(height: 12),

                if (controller.error != null) ...[
                  _buildError(controller.error!),

                  TextButton(
                    onPressed: disabled ? null : _load,

                    child: const Text('Refresh records'),
                  ),

                  const SizedBox(height: 8),
                ],

                _buildLabel('Month'),

                const SizedBox(height: 6),

                _buildMonthSelector(controller, disabled),

                const SizedBox(height: 12),

                _buildLabel('Price per kg'),

                const SizedBox(height: 6),

                TextFormField(
                  controller: _priceController,

                  enabled: !disabled && !controller.requiresRefresh,

                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),

                  validator: _validatePrice,

                  decoration: _inputDecoration(
                    hint: 'Enter price',
                    suffix: 'RS. / KG',
                  ),

                  style: const TextStyle(fontSize: 14),
                ),

                const SizedBox(height: 12),

                _buildInformation(),

                const SizedBox(height: 12),

                _buildSaveButton(controller),

                const SizedBox(height: 12),

                _buildPriceHistory(controller),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCurrentPrice(TeaPriceController controller) {
    final price = controller.currentPrice;

    final now = DateTime.now().toUtc();

    final month = price == null
        ? _monthFormat.format(now)
        : _monthFormat.format(price.monthDate);

    return Container(
      width: double.infinity,

      padding: const EdgeInsets.all(18),

      decoration: BoxDecoration(
        color: _navy,

        borderRadius: BorderRadius.circular(12),
      ),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          Text(
            '$month · current price',

            style: const TextStyle(
              color: Color(0xFFCBD9EF),
              fontSize: 12,
              letterSpacing: 0.4,
            ),
          ),

          const SizedBox(height: 6),

          if (controller.loading && price == null)
            const SizedBox(
              height: 36,
              width: 36,

              child: CircularProgressIndicator(
                color: Colors.white,
                strokeWidth: 2,
              ),
            )
          else if (price == null)
            Text(
              controller.requiresRefresh ? 'Price unavailable' : 'No price set',

              style: const TextStyle(
                color: Colors.white,
                fontSize: 24,
                fontWeight: FontWeight.w700,
              ),
            )
          else
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.end,

              spacing: 6,

              children: [
                Text(
                  'Rs. ${_moneyFormat.format(price.pricePerKg)}',

                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 34,
                    fontWeight: FontWeight.w700,
                  ),
                ),

                const Padding(
                  padding: EdgeInsets.only(bottom: 5),

                  child: Text(
                    'per kg',

                    style: TextStyle(color: Color(0xFFCBD9EF), fontSize: 14),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _buildLabel(String label) {
    return Text(label, style: const TextStyle(fontSize: 12, color: _secondary));
  }

  Widget _buildMonthSelector(TeaPriceController controller, bool disabled) {
    return InkWell(
      onTap: disabled ? null : _pickMonth,

      borderRadius: BorderRadius.circular(10),

      child: Container(
        height: 48,

        padding: const EdgeInsets.symmetric(horizontal: 14),

        decoration: BoxDecoration(
          color: Colors.white,

          borderRadius: BorderRadius.circular(10),

          border: Border.all(color: _border),
        ),

        child: Row(
          children: [
            Expanded(
              child: Text(
                _monthFormat.format(controller.selectedMonth),

                style: const TextStyle(fontSize: 14),
              ),
            ),

            const Text(
              'MONTH',

              style: TextStyle(
                fontSize: 11,
                color: _secondary,
                letterSpacing: 0.8,
              ),
            ),
          ],
        ),
      ),
    );
  }

  InputDecoration _inputDecoration({
    required String hint,
    required String suffix,
  }) {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),

      borderSide: const BorderSide(color: _border),
    );

    return InputDecoration(
      hintText: hint,

      suffixText: suffix,

      suffixStyle: const TextStyle(
        color: _secondary,
        fontSize: 11,
        letterSpacing: 0.6,
      ),

      filled: true,
      fillColor: Colors.white,

      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),

      border: border,
      enabledBorder: border,

      focusedBorder: border.copyWith(
        borderSide: const BorderSide(color: _navy),
      ),

      errorMaxLines: 3,
    );
  }

  Widget _buildInformation() {
    return Container(
      padding: const EdgeInsets.all(14),

      decoration: BoxDecoration(
        color: _lightBlue,

        borderRadius: BorderRadius.circular(12),
      ),

      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          Icon(Icons.currency_rupee_rounded, color: _navy, size: 20),

          SizedBox(width: 10),

          Expanded(
            child: Text(
              'Earnings = final weight × price per kg. '
              'Farmers see the new price in their app.',

              style: TextStyle(fontSize: 12, color: _navy, height: 1.4),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSaveButton(TeaPriceController controller) {
    return SizedBox(
      width: double.infinity,
      height: 48,

      child: ElevatedButton.icon(
        onPressed:
            controller.loading ||
                controller.saving ||
                controller.requiresRefresh
            ? null
            : _savePrice,

        icon: controller.saving
            ? const SizedBox(
                width: 18,
                height: 18,

                child: CircularProgressIndicator(
                  color: Colors.white,
                  strokeWidth: 2,
                ),
              )
            : const Icon(Icons.check_rounded, size: 20),

        label: Text(
          controller.saving ? 'Saving price...' : 'Save price',

          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        ),

        style: ElevatedButton.styleFrom(
          backgroundColor: _navy,
          foregroundColor: Colors.white,

          disabledBackgroundColor: const Color(0xFF91A0B5),

          disabledForegroundColor: Colors.white,

          elevation: 0,

          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      ),
    );
  }

  Widget _buildPriceHistory(TeaPriceController controller) {
    final history = controller.previousPrices;

    return Container(
      width: double.infinity,

      padding: const EdgeInsets.all(16),

      decoration: BoxDecoration(
        color: Colors.white,

        borderRadius: BorderRadius.circular(12),

        border: Border.all(color: _border),
      ),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          const Text(
            'Price history',

            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
          ),

          const SizedBox(height: 8),

          if (controller.loading && history.isEmpty)
            const Center(child: CircularProgressIndicator(color: _navy))
          else if (history.isEmpty)
            Text(
              controller.requiresRefresh
                  ? 'Price history unavailable.'
                  : 'No previous monthly prices.',

              style: const TextStyle(color: _secondary, fontSize: 13),
            )
          else
            ...history.map(
              (price) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),

                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        _monthFormat.format(price.monthDate),

                        style: const TextStyle(color: _secondary, fontSize: 13),
                      ),
                    ),

                    const SizedBox(width: 8),

                    Flexible(
                      child: Text(
                        'Rs. ${_moneyFormat.format(price.pricePerKg)} / kg',

                        textAlign: TextAlign.end,

                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildError(String message) {
    return Container(
      padding: const EdgeInsets.all(14),

      decoration: BoxDecoration(
        color: const Color(0xFFFDE4E1),

        borderRadius: BorderRadius.circular(10),
      ),

      child: Text(
        message,

        style: const TextStyle(color: Color(0xFFB42318), fontSize: 13),
      ),
    );
  }
}
