import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import 'farmer_passbook_controller.dart';
import 'farmer_passbook_model.dart';
import 'package:go_router/go_router.dart';

class FarmerPassbookScreen extends ConsumerStatefulWidget {
  const FarmerPassbookScreen({super.key, this.initialMonth});

  final String? initialMonth;

  @override
  ConsumerState<FarmerPassbookScreen> createState() =>
      _FarmerPassbookScreenState();
}

class _FarmerPassbookScreenState extends ConsumerState<FarmerPassbookScreen> {
  static const navy = Color(0xFF193458);
  static const background = Color(0xFFF5F7FA);
  static const border = Color(0xFFE1E5E9);
  static const secondary = Color(0xFF737B85);
  static const dark = Color(0xFF20252A);
  static const red = Color(0xFFB42318);

  late DateTime _selectedMonth;

  final _weightFormatter = NumberFormat('#,##0.##', 'en');

  @override
  @override
  void initState() {
    super.initState();

    _selectedMonth = _resolveInitialMonth();
  }

  DateTime _resolveInitialMonth() {
    final currentMonth = currentSriLankaMonth();

    final value = widget.initialMonth;

    if (value == null) {
      return currentMonth;
    }

    final validMonth = RegExp(r'^\d{4}-(0[1-9]|1[0-2])$');

    if (!validMonth.hasMatch(value)) {
      return currentMonth;
    }

    final parsed = DateTime.tryParse('$value-01T00:00:00Z');

    if (parsed == null || parsed.isAfter(currentMonth)) {
      return currentMonth;
    }

    return DateTime.utc(parsed.year, parsed.month);
  }

  bool get _canGoNext {
    return _selectedMonth.isBefore(currentSriLankaMonth());
  }

  void _previousMonth() {
    setState(() {
      _selectedMonth = DateTime.utc(
        _selectedMonth.year,
        _selectedMonth.month - 1,
      );
    });
  }

  void _nextMonth() {
    if (!_canGoNext) return;

    setState(() {
      _selectedMonth = DateTime.utc(
        _selectedMonth.year,
        _selectedMonth.month + 1,
      );
    });
  }

  void _openCollectionDetail(FarmerPassbookEntry entry) {
    context.push(
      '/farmer/collection-detail/'
      '${entry.collectionId}',
    );
  }

  Future<void> _refresh() async {
    try {
      await ref
          .refresh(farmerPassbookProvider(_selectedMonth).future)
          .then<void>((_) {});
    } catch (_) {
      // The provider displays the error state.
    }
  }

  @override
  Widget build(BuildContext context) {
    final passbook = ref.watch(farmerPassbookProvider(_selectedMonth));

    return ColoredBox(
      color: background,

      child: RefreshIndicator(
        color: navy,
        onRefresh: _refresh,

        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),

          padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),

          children: [
            _buildMonthSelector(),

            const SizedBox(height: 12),

            passbook.when(
              skipLoadingOnRefresh: false,
              skipLoadingOnReload: false,

              loading: _buildLoadingCard,

              error: (error, stackTrace) {
                final repository = ref.read(farmerPassbookRepositoryProvider);

                return _buildErrorCard(repository.getErrorMessage(error));
              },

              data: _buildPassbookCard,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMonthSelector() {
    return Container(
      decoration: _cardDecoration(),

      child: Row(
        children: [
          IconButton(
            tooltip: 'Previous month',

            onPressed: _previousMonth,

            icon: const Icon(Icons.chevron_left_rounded, color: navy, size: 26),
          ),

          Expanded(
            child: Text(
              DateFormat('MMMM yyyy', 'en').format(_selectedMonth),

              textAlign: TextAlign.center,

              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: dark,
              ),
            ),
          ),

          IconButton(
            tooltip: 'Next month',

            onPressed: _canGoNext ? _nextMonth : null,

            icon: Icon(
              Icons.chevron_right_rounded,

              color: _canGoNext ? navy : secondary.withValues(alpha: 0.5),

              size: 26,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPassbookCard(FarmerPassbookSummary summary) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _cardDecoration(),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          const Text(
            'Date-wise collections',

            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: dark,
            ),
          ),

          const SizedBox(height: 6),

          _buildTableHeader(),

          const Divider(height: 10, thickness: 1, color: border),

          if (summary.entries.isEmpty)
            _buildEmptyState()
          else
            for (final entry in summary.entries) ...[
              _buildEntryRow(entry),

              const Divider(height: 1, thickness: 1, color: border),
            ],

          _buildTotalRow(summary),
        ],
      ),
    );
  }

  Widget _buildTableHeader() {
    return Row(
      children: [
        _tableCell('DATE', flex: 3, alignment: TextAlign.left, header: true),

        _tableCell('GROSS (kg)', flex: 3, header: true),

        _tableCell('REDUCTIONS', flex: 3, header: true),

        _tableCell('FINAL (kg)', flex: 3, header: true),
      ],
    );
  }

  Widget _buildEntryRow(FarmerPassbookEntry entry) {
    final date = DateFormat('dd/MM', 'en').format(entry.sriLankaRecordedAt);

    return Material(
      color: Colors.transparent,

      child: InkWell(
        onTap: () => _openCollectionDetail(entry),

        borderRadius: BorderRadius.circular(6),

        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),

          child: Row(
            children: [
              _tableCell(
                date,
                flex: 3,
                alignment: TextAlign.left,
                color: secondary,
              ),

              _tableCell(_formatWeight(entry.grossWeight), flex: 3),

              _tableCell(
                _formatWeight(entry.totalReduction),
                flex: 3,
                color: red,
              ),

              _tableCell(
                _formatWeight(entry.finalWeight),
                flex: 3,
                color: navy,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTotalRow(FarmerPassbookSummary summary) {
    return Padding(
      padding: const EdgeInsets.only(top: 12, bottom: 8),

      child: Row(
        children: [
          _tableCell('Total', flex: 3, alignment: TextAlign.left, bold: true),

          _tableCell(
            _formatWeight(summary.totalGrossWeight),
            flex: 3,
            bold: true,
          ),

          _tableCell(
            _formatWeight(summary.totalReductions),
            flex: 3,
            color: red,
            bold: true,
          ),

          _tableCell(
            _formatWeight(summary.totalFinalWeight),
            flex: 3,
            color: navy,
            bold: true,
          ),
        ],
      ),
    );
  }

  Widget _tableCell(
    String value, {
    required int flex,
    TextAlign alignment = TextAlign.right,
    Color color = dark,
    bool bold = false,
    bool header = false,
  }) {
    return Expanded(
      flex: flex,

      child: Padding(
        padding: const EdgeInsets.only(left: 2),

        child: Text(
          value,
          textAlign: alignment,

          style: TextStyle(
            color: header ? secondary : color,

            fontSize: header ? 9 : 13,

            letterSpacing: header ? 0.3 : 0,

            fontWeight: bold ? FontWeight.w700 : FontWeight.w400,
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 28),

      child: Center(
        child: Column(
          children: [
            Icon(Icons.menu_book_outlined, color: secondary, size: 38),

            SizedBox(height: 12),

            Text(
              'No collections this month',

              textAlign: TextAlign.center,

              style: TextStyle(
                color: dark,
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),

            SizedBox(height: 6),

            Text(
              'Verified collection records '
              'will appear here.',

              textAlign: TextAlign.center,

              style: TextStyle(color: secondary, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLoadingCard() {
    return Container(
      decoration: _cardDecoration(),

      padding: const EdgeInsets.symmetric(vertical: 48),

      child: const Center(
        child: Column(
          children: [
            CircularProgressIndicator(color: navy),

            SizedBox(height: 16),

            Text(
              'Loading passbook...',

              style: TextStyle(color: secondary, fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorCard(String message) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: _cardDecoration(),

      child: Column(
        children: [
          const Icon(Icons.cloud_off_outlined, size: 42, color: secondary),

          const SizedBox(height: 12),

          const Text(
            'Unable to load passbook',

            style: TextStyle(
              color: navy,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),

          const SizedBox(height: 8),

          Text(
            message,
            textAlign: TextAlign.center,

            style: const TextStyle(color: secondary, fontSize: 13),
          ),

          const SizedBox(height: 16),

          OutlinedButton.icon(
            onPressed: _refresh,

            icon: const Icon(Icons.refresh),

            label: const Text('Try again'),

            style: OutlinedButton.styleFrom(foregroundColor: navy),
          ),
        ],
      ),
    );
  }

  String _formatWeight(double value) {
    return _weightFormatter.format(value);
  }

  BoxDecoration _cardDecoration() {
    return BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: border),
    );
  }
}
