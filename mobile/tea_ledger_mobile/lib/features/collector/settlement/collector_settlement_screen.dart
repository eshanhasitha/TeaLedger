import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import 'collector_settlement_model.dart';
import 'collector_settlement_repository.dart';
import 'collector_settlement_detail_screen.dart';

typedef MonthlyPriceLoader = Future<double?> Function(
  int year,
  int month,
);

class CollectorSettlementScreen extends StatefulWidget {
  const CollectorSettlementScreen({
    super.key,
    required this.repository,
    required this.loadMonthlyPrice,
    required this.openMonthlyPriceScreen,
  });

  final CollectorSettlementRepository repository;
  final MonthlyPriceLoader loadMonthlyPrice;

  final Future<void> Function(BuildContext context)
      openMonthlyPriceScreen;

  @override
  State<CollectorSettlementScreen> createState() =>
      _CollectorSettlementScreenState();
}

class _CollectorSettlementScreenState
    extends State<CollectorSettlementScreen> {
  static const navy = Color(0xFF193358);
  static const background = Color(0xFFF5F7FA);
  static const border = Color(0xFFE1E5EB);
  static const muted = Color(0xFF68717D);
  static const red = Color(0xFFB42318);

  final _money = NumberFormat('#,##0.##');

  late DateTime _selectedMonth;

  List<CollectorSettlement> _settlements = [];

  double? _teaPrice;

  bool _loading = true;
  bool _generating = false;

  String? _error;
  String? _priceError;

  int _loadVersion = 0;

  @override
  void initState() {
    super.initState();

    final now = DateTime.now().toUtc();

    _selectedMonth = DateTime.utc(
      now.year,
      now.month - 1,
      1,
    );

    _load();
  }

  String _rs(double value) =>
      'Rs. ${_money.format(value)}';

  Future<void> _load() async {
    final version = ++_loadVersion;
    final month = _selectedMonth;

    setState(() {
      _loading = true;
      _error = null;
      _priceError = null;
      _teaPrice = null;
      _settlements = [];
    });

    try {
      final settlements =
          await widget.repository.getSettlements(
        year: month.year,
        month: month.month,
      );

      if (!mounted || version != _loadVersion) return;

      setState(() {
        _settlements = settlements;
        _loading = false;
      });
    } catch (error) {
      if (!mounted || version != _loadVersion) return;

      setState(() {
        _error = _message(error);
        _loading = false;
      });
    }

    try {
      final price = await widget.loadMonthlyPrice(
        month.year,
        month.month,
      );

      if (!mounted || version != _loadVersion) return;

      setState(() {
        _teaPrice = price;
      });
    } catch (_) {
      if (!mounted || version != _loadVersion) return;

      setState(() {
        _priceError = 'Price unavailable';
      });
    }
  }

  String _message(Object error) {
    if (error is DioException) {
      final data = error.response?.data;

      if (data is Map && data['message'] is String) {
        return data['message'] as String;
      }

      if (error.response?.statusCode == 403) {
        return 'You do not have permission for this action.';
      }
    }

    return 'Unable to complete the request. Please try again.';
  }

  Future<void> _selectMonth() async {
    if (_generating) return;

    final selected = await showDialog<DateTime>(
      context: context,
      builder: (context) => _MonthPickerDialog(
        initialMonth: _selectedMonth,
      ),
    );

    if (!mounted || selected == null) return;

    setState(() {
      _selectedMonth = selected;
    });

    await _load();
  }

  bool get _isCompletedMonth {
    final now = DateTime.now().toUtc();

    final end = DateTime.utc(
      _selectedMonth.year,
      _selectedMonth.month + 1,
      1,
    );

    return !end.isAfter(now);
  }

  Future<void> _generate() async {
    if (_generating || !_isCompletedMonth) return;

    final month = _selectedMonth;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Generate settlements?'),
        content: Text(
          'Generate missing draft settlements for '
          '${DateFormat('MMMM yyyy').format(month)}?\n\n'
          'Existing settlements will not be replaced.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Generate'),
          ),
        ],
      ),
    );

    if (!mounted || confirmed != true || _generating) {
      return;
    }

    setState(() => _generating = true);

    try {
      final result =
          await widget.repository.generateSettlements(
        year: month.year,
        month: month.month,
      );

      if (!mounted) return;

      await _load();

      if (!mounted) return;

      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Generation completed'),
          content: SingleChildScrollView(
            child: Text(
              'Generated: ${result.generatedCount}\n'
              'Skipped: ${result.skippedCount}\n'
              'Failed: ${result.failedCount}'
              '${result.errors.isEmpty ? '' : '\n\n${result.errors.join('\n\n')}'}',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Done'),
            ),
          ],
        ),
      );
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_message(error)),
        ),
      );

      // Some farmers may have been processed before
      // an interrupted bulk request.
      await _load();
    } finally {
      if (mounted) {
        setState(() => _generating = false);
      }
    }
  }

  Future<void> _openPrice() async {
    await widget.openMonthlyPriceScreen(context);

    if (mounted) {
      await _load();
    }
  }

  Future<void> _openDetails(
    CollectorSettlement settlement,
  ) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => CollectorSettlementDetailScreen(
          settlementId: settlement.id,
          repository: widget.repository,
        ),
      ),
    );

    if (mounted) {
      await _load();
    }
  }

  BoxDecoration get _cardDecoration => BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: border),
      );

  Widget _monthSelector() {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: _generating ? null : _selectMonth,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: 13,
            vertical: 13,
          ),
          decoration: _cardDecoration,
          child: Row(
            children: [
              Expanded(
                child: Text(
                  DateFormat('MMMM yyyy')
                      .format(_selectedMonth),
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Text(
                _priceError ??
                    (_teaPrice == null
                        ? 'Price not available'
                        : '${_rs(_teaPrice!)} / kg'),
                style: const TextStyle(
                  fontSize: 12,
                  color: muted,
                ),
              ),
              const SizedBox(width: 8),
              const Icon(
                Icons.keyboard_arrow_down,
                color: muted,
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _statusBadge(CollectorSettlement settlement) {
    final Color color;
    final Color fill;

    if (settlement.isPaid) {
      color = const Color(0xFF19764C);
      fill = const Color(0xFFDDF1E6);
    } else if (settlement.isDraft) {
      color = const Color(0xFFA56817);
      fill = const Color(0xFFFCF0D8);
    } else {
      color = muted;
      fill = const Color(0xFFF0F1F3);
    }

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 9,
        vertical: 3,
      ),
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        settlement.isPaid
            ? 'Paid'
            : settlement.isDraft
                ? 'Draft'
                : settlement.status,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }

  Widget _settlementCard(CollectorSettlement settlement) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => _openDetails(settlement),
        borderRadius: BorderRadius.circular(12),
        child: Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(14),
          decoration: _cardDecoration,
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      settlement.farmerName,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  _statusBadge(settlement),
                ],
              ),
              const SizedBox(height: 7),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      'Gross ${_rs(settlement.grossTeaIncome)}',
                      style: const TextStyle(
                        color: muted,
                        fontSize: 12,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      'Deductions − ${_rs(settlement.totalDeductions)}',
                      textAlign: TextAlign.right,
                      style: const TextStyle(
                        color: red,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 7),
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Net payment',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  Flexible(
                    child: Text(
                      _rs(settlement.netSettlementAmount),
                      textAlign: TextAlign.right,
                      style: const TextStyle(
                        color: navy,
                        fontSize: 19,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _emptyState() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: _cardDecoration,
      child: const Column(
        children: [
          Icon(
            Icons.bar_chart_outlined,
            size: 40,
            color: muted,
          ),
          SizedBox(height: 12),
          Text(
            'No settlements yet',
            style: TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 16,
            ),
          ),
          SizedBox(height: 6),
          Text(
            'Generate settlements for eligible farmers '
            'in the selected completed month.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: muted,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }

  Widget _errorState() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _cardDecoration,
      child: Column(
        children: [
          Text(
            _error!,
            textAlign: TextAlign.center,
          ),
          TextButton(
            onPressed: _load,
            child: const Text('Retry'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: background,
      child: RefreshIndicator(
        onRefresh: _load,
        color: navy,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          children: [
            _monthSelector(),
            const SizedBox(height: 12),

            if (_loading)
              const Padding(
                padding: EdgeInsets.all(32),
                child: Center(
                  child: CircularProgressIndicator(
                    color: navy,
                  ),
                ),
              )
            else if (_error != null)
              _errorState()
            else if (_settlements.isEmpty)
              _emptyState()
            else
              ..._settlements.map(_settlementCard),

            const SizedBox(height: 4),

            SizedBox(
              height: 48,
              child: FilledButton.icon(
                onPressed: _generating ||
                        _loading ||
                        _error != null ||
                        !_isCompletedMonth
                    ? null
                    : _generate,
                style: FilledButton.styleFrom(
                  backgroundColor: navy,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                icon: _generating
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(
                        Icons.bar_chart,
                        size: 20,
                      ),
                label: Text(
                  _generating
                      ? 'Generating...'
                      : 'Generate settlements',
                ),
              ),
            ),

            if (!_isCompletedMonth)
              const Padding(
                padding: EdgeInsets.only(top: 8),
                child: Text(
                  'Settlement generation is available '
                  'after the month ends.',
                  style: TextStyle(
                    fontSize: 12,
                    color: muted,
                  ),
                ),
              ),

            const SizedBox(height: 12),

            SizedBox(
              height: 48,
              child: OutlinedButton.icon(
                onPressed: _generating ? null : _openPrice,
                style: OutlinedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: navy,
                  side: const BorderSide(color: border),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                icon: const Icon(
                  Icons.currency_exchange,
                  size: 18,
                ),
                label: const Text('Set monthly price'),
              ),
            ),

            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}

class _MonthPickerDialog extends StatefulWidget {
  const _MonthPickerDialog({
    required this.initialMonth,
  });

  final DateTime initialMonth;

  @override
  State<_MonthPickerDialog> createState() =>
      _MonthPickerDialogState();
}

class _MonthPickerDialogState
    extends State<_MonthPickerDialog> {
  late int _year;
  late int _month;

  @override
  void initState() {
    super.initState();

    _year = widget.initialMonth.year;
    _month = widget.initialMonth.month;
  }

  @override
  Widget build(BuildContext context) {
    final currentYear = DateTime.now().year;

    return AlertDialog(
      title: const Text('Select settlement month'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          DropdownButtonFormField<int>(
            initialValue: _year,
            decoration: const InputDecoration(
              labelText: 'Year',
            ),
            items: List.generate(
              currentYear - 2020 + 1,
              (index) => 2020 + index,
            ).reversed.map((year) {
              return DropdownMenuItem(
                value: year,
                child: Text('$year'),
              );
            }).toList(),
            onChanged: (value) {
              if (value != null) {
                setState(() => _year = value);
              }
            },
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<int>(
            initialValue: _month,
            decoration: const InputDecoration(
              labelText: 'Month',
            ),
            items: List.generate(12, (index) {
              final month = index + 1;

              return DropdownMenuItem(
                value: month,
                child: Text(
                  DateFormat('MMMM').format(
                    DateTime(2026, month),
                  ),
                ),
              );
            }),
            onChanged: (value) {
              if (value != null) {
                setState(() => _month = value);
              }
            },
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () {
            Navigator.pop(
              context,
              DateTime.utc(_year, _month, 1),
            );
          },
          child: const Text('Apply'),
        ),
      ],
    );
  }
}