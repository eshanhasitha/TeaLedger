import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../finance/finance_widgets.dart';

import 'collector_report_model.dart';
import 'collector_report_provider.dart';
import 'widgets/report_bar_chart.dart';
import 'widgets/report_summary_card.dart';

enum CollectorReportMode { daily, monthly }

// Reports tab body. The collector shell already provides the header and
// bottom navigation, so this screen must not add its own Scaffold.
class CollectorReportsScreen extends ConsumerStatefulWidget {
  const CollectorReportsScreen({super.key});

  @override
  ConsumerState<CollectorReportsScreen> createState() =>
      _CollectorReportsScreenState();
}

class _CollectorReportsScreenState
    extends ConsumerState<CollectorReportsScreen> {
  // Farmers and loans shown before "View all" is pressed.
  static const _previewCount = 3;

  final _numberFormat = NumberFormat('#,##0.##', 'en');
  final _monthFormat = DateFormat('MMMM', 'en');
  final _monthYearFormat = DateFormat('MMMM yyyy', 'en');

  CollectorReportMode _mode = CollectorReportMode.daily;

  bool _showAllFarmers = false;
  bool _showAllLoans = false;

  bool _visible = true;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    // The shell keeps this tab alive in the background and turns its tickers
    // off. Load the report again when the collector comes back to it, because
    // a collection or loan may have been recorded in the meantime.
    final visible = TickerMode.valuesOf(context).enabled;
    final returned = visible && !_visible;
    _visible = visible;

    if (returned) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) ref.invalidate(collectorReportProvider);
      });
    }
  }

  String _weight(double value) => '${_numberFormat.format(value)} kg';

  Future<void> _refresh() async {
    try {
      ref.invalidate(collectorReportProvider);

      await ref.read(collectorReportProvider.future);
    } catch (_) {
      // The provider displays the error state.
    }
  }

  @override
  Widget build(BuildContext context) {
    final report = ref.watch(collectorReportProvider);

    return ColoredBox(
      color: financeBackground,
      child: RefreshIndicator(
        color: financeNavy,
        onRefresh: _refresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
          children: [
            _buildTabs(),

            const SizedBox(height: 12),

            report.when(
              // Show the loading indicator again after pressing Try again.
              skipLoadingOnRefresh: !report.hasError,
              loading: _buildLoading,
              error: (error, stackTrace) => _buildError(error),
              data: _buildReport,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTabs() {
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: const Color(0xFFEDF0F4),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          _buildTab('Daily', CollectorReportMode.daily),
          _buildTab('Monthly', CollectorReportMode.monthly),
        ],
      ),
    );
  }

  Widget _buildTab(String label, CollectorReportMode mode) {
    final selected = _mode == mode;

    return Expanded(
      child: Semantics(
        selected: selected,
        button: true,
        child: Material(
          color: selected ? Colors.white : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          child: InkWell(
            borderRadius: BorderRadius.circular(8),
            onTap: () {
              setState(() => _mode = mode);
            },
            child: Container(
              constraints: const BoxConstraints(minHeight: 40),
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text(
                label,
                style: TextStyle(
                  color: selected ? financeNavy : financeSecondary,
                  fontSize: 13,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildReport(CollectorReportSummary report) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildSummary(report),

        const SizedBox(height: 12),

        _buildChart(report),

        const SizedBox(height: 12),

        _buildFarmerCollections(report),

        const SizedBox(height: 12),

        _buildOutstandingLoans(report),
      ],
    );
  }

  Widget _buildSummary(CollectorReportSummary report) {
    final previousMonth = DateTime(
      report.reportDate.year,
      report.reportDate.month - 1,
    );

    final isDaily = _mode == CollectorReportMode.daily;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: ReportSummaryCard(
            label: isDaily
                ? 'Collected today'
                : _monthYearFormat.format(previousMonth),
            value: _weight(
              isDaily
                  ? report.collectedTodayKg
                  : report.collectedPreviousMonthKg,
            ),
          ),
        ),

        const SizedBox(width: 10),

        Expanded(
          child: ReportSummaryCard(
            label: '${_monthFormat.format(report.reportDate)} so far',
            value: _weight(report.collectedThisMonthKg),
          ),
        ),
      ],
    );
  }

  Widget _buildChart(CollectorReportSummary report) {
    if (_mode == CollectorReportMode.daily) {
      final weekday = DateFormat('EEE', 'en');
      final fullDate = DateFormat('dd MMM yyyy', 'en');

      return ReportBarChart(
        title: 'Daily collection (kg) · last 7 days',
        points: [
          for (final item in report.dailyCollections)
            ReportChartPoint(
              label: weekday.format(item.date).substring(0, 2),
              value: item.totalWeightKg,
              description: fullDate.format(item.date),
            ),
        ],
      );
    }

    final shortMonth = DateFormat('MMM', 'en');

    return ReportBarChart(
      title: 'Monthly collection (kg) · last 6 months',
      points: [
        for (final item in report.monthlyCollections)
          ReportChartPoint(
            label: shortMonth.format(item.date),
            value: item.totalWeightKg,
            description: _monthYearFormat.format(item.date),
          ),
      ],
    );
  }

  Widget _buildFarmerCollections(CollectorReportSummary report) {
    final farmers = report.farmerCollections;

    final visibleFarmers = _showAllFarmers
        ? farmers
        : farmers.take(_previewCount);

    return FinanceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildCardTitle(
            'Farmer-wise collection · '
            '${_monthFormat.format(report.reportDate)}',
          ),

          const SizedBox(height: 6),

          if (farmers.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 10),
              child: Text(
                'No collections recorded this month.',
                style: TextStyle(color: financeSecondary, fontSize: 13),
              ),
            )
          else
            for (final farmer in visibleFarmers)
              _buildValueRow(
                label: farmer.farmerName,
                value: _weight(farmer.totalWeightKg),
              ),

          if (farmers.length > _previewCount)
            _buildExpandButton(
              expanded: _showAllFarmers,
              collapsedLabel: 'View all ${farmers.length} farmers',
              onPressed: () {
                setState(() => _showAllFarmers = !_showAllFarmers);
              },
            ),
        ],
      ),
    );
  }

  Widget _buildOutstandingLoans(CollectorReportSummary report) {
    final loans = report.outstandingLoans;

    final visibleLoans = _showAllLoans ? loans : loans.take(_previewCount);

    return FinanceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildCardTitle('Outstanding loan balances'),

          const SizedBox(height: 6),

          if (loans.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 10),
              child: Row(
                children: [
                  Icon(
                    Icons.check_circle_outline,
                    size: 19,
                    color: financeGreen,
                  ),

                  SizedBox(width: 8),

                  Expanded(
                    child: Text(
                      'No outstanding loan balances.',
                      style: TextStyle(color: financeSecondary, fontSize: 13),
                    ),
                  ),
                ],
              ),
            )
          else
            for (final loan in visibleLoans)
              _buildValueRow(
                label: loan.farmerName,
                value: financeMoney(loan.outstandingBalance),
                valueColor: financeRed,
              ),

          if (loans.length > _previewCount)
            _buildExpandButton(
              expanded: _showAllLoans,
              collapsedLabel: 'View all ${loans.length} balances',
              onPressed: () {
                setState(() => _showAllLoans = !_showAllLoans);
              },
            ),

          if (_mode == CollectorReportMode.monthly && loans.isNotEmpty) ...[
            const Divider(height: 20),

            _buildValueRow(
              label: 'Total outstanding',
              value: financeMoney(report.totalOutstandingBalance),
              valueColor: financeRed,
              bold: true,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildCardTitle(String title) {
    return Text(
      title,
      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
    );
  }

  Widget _buildValueRow({
    required String label,
    required String value,
    Color valueColor = const Color(0xFF17212C),
    bool bold = false,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                color: bold ? financeNavy : financeSecondary,
                fontSize: 13,
                fontWeight: bold ? FontWeight.w600 : FontWeight.w400,
              ),
            ),
          ),

          const SizedBox(width: 12),

          // Expanded keeps the values lined up on the right edge of the card.
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: TextStyle(
                color: valueColor,
                fontSize: 14,
                fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildExpandButton({
    required bool expanded,
    required String collapsedLabel,
    required VoidCallback onPressed,
  }) {
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: SizedBox(
        width: double.infinity,
        child: TextButton(
          onPressed: onPressed,
          style: TextButton.styleFrom(foregroundColor: financeNavy),
          child: Text(
            expanded ? 'Show less' : collapsedLabel,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
          ),
        ),
      ),
    );
  }

  Widget _buildLoading() {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 80),
      child: Center(child: CircularProgressIndicator(color: financeNavy)),
    );
  }

  Widget _buildError(Object error) {
    final message = ref
        .read(collectorReportRepositoryProvider)
        .getErrorMessage(error);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 16),
      child: Column(
        children: [
          const Icon(
            Icons.cloud_off_outlined,
            size: 44,
            color: financeSecondary,
          ),

          const SizedBox(height: 14),

          const Text(
            'Unable to load reports',
            style: TextStyle(
              color: financeNavy,
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),

          const SizedBox(height: 8),

          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(color: financeSecondary, fontSize: 13),
          ),

          const SizedBox(height: 16),

          OutlinedButton.icon(
            onPressed: _refresh,
            icon: const Icon(Icons.refresh),
            label: const Text('Try again'),
            style: OutlinedButton.styleFrom(foregroundColor: financeNavy),
          ),
        ],
      ),
    );
  }
}
