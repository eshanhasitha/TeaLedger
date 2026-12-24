import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../shared/widgets/dashboard_bottom_nav.dart';

import '../collection_requests/collection_request_model.dart';

import 'collector_today_provider.dart';

class CollectorDashboardScreen extends ConsumerStatefulWidget {
  const CollectorDashboardScreen({super.key});

  static const List<DashboardNavItem> navItems = [
    DashboardNavItem(
      label: 'Today',
      icon: Icons.format_list_bulleted_rounded,
      route: '/collector',
    ),
    DashboardNavItem(
      label: 'Farmers',
      icon: Icons.people_outline,
      route: '/collector/farmers',
    ),
    DashboardNavItem(
      label: 'Finance',
      icon: Icons.currency_rupee,
      route: '/collector/finance',
    ),
    DashboardNavItem(
      label: 'Settlement',
      icon: Icons.bar_chart_outlined,
      route: '/collector/settlement',
    ),
    DashboardNavItem(
      label: 'Reports',
      icon: Icons.description_outlined,
      route: '/collector/reports',
    ),
  ];

  @override
  ConsumerState<CollectorDashboardScreen> createState() =>
      _CollectorDashboardScreenState();
}

class _CollectorDashboardScreenState
    extends ConsumerState<CollectorDashboardScreen> {
  static const _navy = Color(0xFF193358);
  static const _background = Color(0xFFF5F7FA);
  static const _secondary = Color(0xFF64748B);
  static const _border = Color(0xFFE1E5EB);

  TodayCollectionFilter _filter = TodayCollectionFilter.pending;
  StreamSubscription<List<ConnectivityResult>>? _connectivitySubscription;

  @override
  void initState() {
    super.initState();
    _connectivitySubscription = Connectivity().onConnectivityChanged.listen((
      states,
    ) {
      if (states.any((state) => state != ConnectivityResult.none)) {
        _refresh();
      }
    });
  }

  @override
  void dispose() {
    _connectivitySubscription?.cancel();
    super.dispose();
  }

  Future<void> _refresh() async {
    try {
      ref.invalidate(collectorTodayProvider);
      await ref.read(collectorTodayProvider.future);
    } catch (_) {
      // The provider displays the error state.
    }
  }

  String _todayLabel() {
    final today = DateTime.now().toUtc().add(
      const Duration(hours: 5, minutes: 30),
    );

    const weekdays = ['MON', 'TUE', 'WED', 'THU', 'FRI', 'SAT', 'SUN'];

    const months = [
      'JAN',
      'FEB',
      'MAR',
      'APR',
      'MAY',
      'JUN',
      'JUL',
      'AUG',
      'SEP',
      'OCT',
      'NOV',
      'DEC',
    ];

    final day = today.day.toString().padLeft(2, '0');

    return '${weekdays[today.weekday - 1]} '
        '$day ${months[today.month - 1]} '
        '${today.year}';
  }

  String _weight(double value) {
    return value.toStringAsFixed(2).replaceFirst(RegExp(r'\.?0+$'), '');
  }

  Future<void> _openWeighing(CollectionRequest request) async {
    await context.push('/collector/record-collection', extra: request);

    if (mounted) {
      await _refresh();
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(collectorTodayProvider);

    return ColoredBox(
      color: _background,
      child: RefreshIndicator(
        color: _navy,
        onRefresh: _refresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
          children: [
            const Text(
              'Today’s collection list',
              style: TextStyle(
                color: _navy,
                fontSize: 21,
                fontWeight: FontWeight.w700,
                height: 1.25,
              ),
            ),

            const SizedBox(height: 4),

            Text(
              _todayLabel(),
              style: const TextStyle(
                color: _secondary,
                fontSize: 11,
                letterSpacing: 0.6,
                fontFamily: 'monospace',
              ),
            ),

            const SizedBox(height: 14),

            state.when(
              loading: () => _buildLoading(),
              error: (error, stack) => _buildError(),
              data: (data) => _buildContent(data),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContent(CollectorTodayData data) {
    final requests = data.filtered(_filter);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildSummary(data),

        const SizedBox(height: 14),

        _buildReviewRequestsButton(
          data.requests
              .where(
                (request) => request.status == CollectionRequestStatus.pending,
              )
              .length,
        ),
        const SizedBox(height: 14),

        _buildTabs(),

        const SizedBox(height: 12),

        if (requests.isEmpty)
          _buildEmptyState()
        else
          ...requests.map(_buildRequestCard),
      ],
    );
  }

  Widget _buildReviewRequestsButton(int count) {
    return OutlinedButton.icon(
      onPressed: () => context.push('/collector/requests'),
      icon: const Icon(Icons.assignment_outlined, size: 19),
      label: Text(
        count > 0
            ? 'Review $count request${count == 1 ? '' : 's'} to accept'
            : 'View all collection requests',
      ),
      style: OutlinedButton.styleFrom(
        foregroundColor: _navy,
        backgroundColor: Colors.white,
        side: const BorderSide(color: _border),
        minimumSize: const Size.fromHeight(44),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12),
      ),
    );
  }

  Widget _buildSummary(CollectorTodayData data) {
    return Row(
      children: [
        Expanded(
          child: _summaryCard(
            count: data.pendingCount,
            label: 'Pending',
            background: const Color(0xFFFFF1D8),
            foreground: const Color(0xFFA65D08),
            filter: TodayCollectionFilter.pending,
          ),
        ),

        const SizedBox(width: 10),

        Expanded(
          child: _summaryCard(
            count: data.collectedCount,
            label: 'Collected',
            background: const Color(0xFFDCF2E7),
            foreground: const Color(0xFF19764C),
            filter: TodayCollectionFilter.collected,
          ),
        ),

        const SizedBox(width: 10),

        Expanded(
          child: _summaryCard(
            count: data.notCollectedCount,
            label: 'Not collected',
            background: const Color(0xFFFDE4E1),
            foreground: const Color(0xFFB42318),
            filter: TodayCollectionFilter.notCollected,
          ),
        ),
      ],
    );
  }

  Widget _summaryCard({
    required int count,
    required String label,
    required Color background,
    required Color foreground,
    required TodayCollectionFilter filter,
  }) {
    return Material(
      color: background,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () {
          setState(() => _filter = filter);
        },
        child: Container(
          constraints: const BoxConstraints(minHeight: 70),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '$count',
                style: TextStyle(
                  color: foreground,
                  fontSize: 25,
                  fontWeight: FontWeight.w700,
                  height: 1.1,
                ),
              ),

              const SizedBox(height: 4),

              Text(
                label,
                style: TextStyle(
                  color: foreground,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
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
          _tab('Pending', TodayCollectionFilter.pending),
          _tab('Collected', TodayCollectionFilter.collected),
          _tab('Not collected', TodayCollectionFilter.notCollected),
        ],
      ),
    );
  }

  Widget _tab(String label, TodayCollectionFilter filter) {
    final selected = _filter == filter;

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
              setState(() => _filter = filter);
            },
            child: Container(
              constraints: const BoxConstraints(minHeight: 40),
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 2),
              child: Text(
                label,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: selected ? _navy : _secondary,
                  fontSize: 12,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildRequestCard(CollectionRequest request) {
    final code = request.farmerCode.isEmpty ? '—' : request.farmerCode;

    final reference = code.startsWith('#') ? code : '#$code';

    final bags = request.numberOfBags == null
        ? 'Bags —'
        : '${request.numberOfBags} '
              '${request.numberOfBags == 1 ? 'bag' : 'bags'}';

    final weight = request.isCollected && request.finalWeightKg != null
        ? '${_weight(request.finalWeightKg!)} kg'
        : 'Est. ${_weight(request.estimatedQuantityKg)} kg';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _border),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 20,
            backgroundColor: const Color(0xFFD8E4FC),
            child: Text(
              request.initials,
              style: const TextStyle(
                color: _navy,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),

          const SizedBox(width: 12),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  request.farmerName.isEmpty ? 'Farmer' : request.farmerName,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFF17212C),
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),

                const SizedBox(height: 4),

                Text(
                  '$reference · $weight · $bags',
                  style: const TextStyle(
                    color: _secondary,
                    fontSize: 10.5,
                    height: 1.4,
                    fontFamily: 'monospace',
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(width: 8),

          if (request.isPending)
            _requestActionButton(request)
          else
            _statusIndicator(request),
        ],
      ),
    );
  }

  Widget _requestActionButton(CollectionRequest request) {
    final needsAcceptance = request.status == CollectionRequestStatus.pending;
    return ElevatedButton(
      onPressed: needsAcceptance
          ? () => context.push('/collector/requests')
          : () => _openWeighing(request),
      style: ElevatedButton.styleFrom(
        backgroundColor: _navy,
        foregroundColor: Colors.white,
        elevation: 0,
        minimumSize: const Size(66, 36),
        padding: const EdgeInsets.symmetric(horizontal: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
      child: Text(
        needsAcceptance ? 'Accept' : 'Weigh',
        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
      ),
    );
  }

  Widget _statusIndicator(CollectionRequest request) {
    return Icon(
      request.isCollected ? Icons.check_circle_outline : Icons.cancel_outlined,
      color: request.isCollected
          ? const Color(0xFF19764C)
          : const Color(0xFFB42318),
      size: 24,
      semanticLabel: request.isCollected ? 'Collected' : 'Not collected',
    );
  }

  Widget _buildLoading() {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 80),
      child: Center(child: CircularProgressIndicator(color: _navy)),
    );
  }

  Widget _buildError() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 12),
      child: Column(
        children: [
          const Icon(Icons.cloud_off_outlined, color: _secondary, size: 44),

          const SizedBox(height: 14),

          const Text(
            'Unable to load collections',
            style: TextStyle(
              color: _navy,
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),

          const SizedBox(height: 8),

          const Text(
            'Check your connection and try again.',
            textAlign: TextAlign.center,
            style: TextStyle(color: _secondary),
          ),

          const SizedBox(height: 16),

          OutlinedButton.icon(
            onPressed: _refresh,
            icon: const Icon(Icons.refresh),
            label: const Text('Try again'),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    final String message;

    switch (_filter) {
      case TodayCollectionFilter.pending:
        message = 'No pending collections';
        break;

      case TodayCollectionFilter.collected:
        message = 'No completed collections today';
        break;

      case TodayCollectionFilter.notCollected:
        message = 'No unsuccessful collections today';
        break;
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 56, horizontal: 16),
      child: Column(
        children: [
          const Icon(
            Icons.inventory_2_outlined,
            size: 44,
            color: Color(0xFF94A3B8),
          ),

          const SizedBox(height: 14),

          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: _navy,
              fontSize: 15,
              fontWeight: FontWeight.w600,
            ),
          ),

          const SizedBox(height: 6),

          const Text(
            'Pull down to refresh the collection list.',
            textAlign: TextAlign.center,
            style: TextStyle(color: _secondary, fontSize: 12),
          ),
        ],
      ),
    );
  }
}
