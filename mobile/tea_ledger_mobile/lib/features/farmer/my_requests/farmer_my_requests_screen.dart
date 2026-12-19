import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/localization/app_strings.dart';

import '../tea_ready/tea_ready_controller.dart';
import '../tea_ready/tea_ready_model.dart';

import 'my_requests_utils.dart';

class FarmerMyRequestsScreen extends ConsumerStatefulWidget {
  const FarmerMyRequestsScreen({super.key});

  @override
  ConsumerState<FarmerMyRequestsScreen> createState() =>
      _FarmerMyRequestsScreenState();
}

class _FarmerMyRequestsScreenState extends ConsumerState<FarmerMyRequestsScreen>
    with WidgetsBindingObserver {
  static const navy = Color(0xFF193458);
  static const background = Color(0xFFF5F7FA);
  static const border = Color(0xFFE1E5E9);
  static const dark = Color(0xFF20252A);
  static const secondary = Color(0xFF737B85);
  static const green = Color(0xFF19764C);
  static const red = Color(0xFFB42318);
  static const amber = Color(0xFFA66A13);

  MyRequestsFilter _filter = MyRequestsFilter.all;

  String? _selectedRequestId;

  String tr(String value) => AppStrings.of(context, value);

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addObserver(this);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      ref.invalidate(teaReadyRequestsProvider);
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);

    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      ref.invalidate(teaReadyRequestsProvider);
    }
  }

  Future<void> _refresh() async {
    try {
      ref.invalidate(teaReadyRequestsProvider);
      await ref.read(teaReadyRequestsProvider.future);
    } catch (_) {
      // The provider error state is displayed.
    }
  }

  void _changeFilter(MyRequestsFilter filter) {
    setState(() {
      _filter = filter;

      _selectedRequestId = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final requests = ref.watch(teaReadyRequestsProvider);

    return ColoredBox(
      color: background,

      child: RefreshIndicator(
        color: navy,

        onRefresh: _refresh,

        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),

          padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),

          children: [
            _buildFilters(),

            const SizedBox(height: 12),

            requests.when(
              loading: _buildLoading,

              error: (error, stackTrace) => _buildError(),

              data: _buildRequests,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilters() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,

      child: Row(
        children: [
          for (final filter in MyRequestsFilter.values)
            Padding(
              padding: const EdgeInsets.only(right: 8),

              child: _filterChip(filter),
            ),
        ],
      ),
    );
  }

  Widget _filterChip(MyRequestsFilter filter) {
    final selected = _filter == filter;

    return Semantics(
      button: true,
      selected: selected,

      child: Material(
        color: selected ? navy : const Color(0xFFF0F2F5),

        borderRadius: BorderRadius.circular(22),

        child: InkWell(
          borderRadius: BorderRadius.circular(22),

          onTap: () => _changeFilter(filter),

          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 9),

            child: Text(
              tr(filter.label),

              style: TextStyle(
                fontSize: 12,

                color: selected ? Colors.white : secondary,

                fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildRequests(List<TeaReadyRequest> requests) {
    final filtered = filterMyRequests(requests, _filter);

    if (filtered.isEmpty) {
      return _buildEmpty(hasRequests: requests.isNotEmpty);
    }

    TeaReadyRequest? selected;

    for (final request in filtered) {
      if (request.id == _selectedRequestId) {
        selected = request;
        break;
      }
    }

    final featured = selected ?? selectFeaturedRequest(filtered)!;

    final earlier = filtered
        .where((request) => request.id != featured.id)
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,

      children: [
        _buildRequestCard(featured),

        if (earlier.isNotEmpty) ...[
          const SizedBox(height: 14),

          Text(
            tr(
              _selectedRequestId == null
                  ? 'Earlier requests'
                  : 'Other requests',
            ).toUpperCase(),

            style: const TextStyle(
              color: secondary,
              fontSize: 12,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.3,
            ),
          ),

          const SizedBox(height: 10),

          _buildHistoryCard(earlier),
        ],
      ],
    );
  }

  Widget _buildRequestCard(TeaReadyRequest request) {
    final quantity = formatRequestWeight(request.estimatedQuantityKg);

    final bags = request.numberOfBags;

    final quantityText = bags == null
        ? '$quantity kg'
        : '$quantity kg · $bags ${tr(bags == 1 ? 'bag' : 'bags')}';

    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,

            children: [
              Expanded(
                child: Text(
                  '${tr('Request')} '
                  '#${request.requestNumber}',

                  style: const TextStyle(
                    color: dark,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),

              const SizedBox(width: 8),

              _statusBadge(request.status),
            ],
          ),

          const SizedBox(height: 12),

          _detailRow(tr('Estimated quantity'), quantityText),

          const SizedBox(height: 8),

          _detailRow(
            tr('Submitted'),

            formatSubmittedDate(request.requestedAt, todayLabel: tr('Today')),
          ),

          const Divider(height: 22),

          _buildTimeline(request),

          if (request.isCollected && request.finalWeightKg != null) ...[
            const Divider(height: 22),

            _detailRow(
              tr('Final weight'),

              '${formatRequestWeight(request.finalWeightKg!)} kg',

              valueColor: navy,
            ),
          ],

          if (request.collectorNote != null &&
              request.collectorNote!.trim().isNotEmpty) ...[
            const Divider(height: 22),

            Text(
              tr('Collector note'),

              style: const TextStyle(
                color: secondary,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),

            const SizedBox(height: 5),

            Text(
              request.collectorNote!,

              style: const TextStyle(color: dark, fontSize: 13),
            ),
          ],
          _buildCollectionDetailButton(request),
        ],
      ),
    );
  }

  Widget _buildCollectionDetailButton(TeaReadyRequest request) {
    final collectionId = request.collectionId;
    if (!request.isCollected || collectionId == null || collectionId.isEmpty) {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: SizedBox(
        width: double.infinity,
        child: OutlinedButton.icon(
          onPressed: () =>
              context.push('/farmer/collection-detail/$collectionId'),
          icon: const Icon(Icons.receipt_long_outlined, size: 18),
          label: Text(tr('View collection details')),
          style: OutlinedButton.styleFrom(
            foregroundColor: navy,
            side: const BorderSide(color: navy),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTimeline(TeaReadyRequest request) {
    final status = request.status;

    final failed =
        status == CollectionRequestStatus.rejected ||
        status == CollectionRequestStatus.cancelled ||
        status == CollectionRequestStatus.notCollected;

    final collectorName = request.acceptedByCollectorName?.trim();

    final acceptedTitle = collectorName != null && collectorName.isNotEmpty
        ? '${tr('Accepted by')} $collectorName'
        : tr('Accepted');

    final accepted = request.wasAccepted;

    final collected = request.isCollected;

    return Column(
      children: [
        _timelineStep(
          title: tr('Submitted'),

          subtitle: formatRequestTime(request.requestedAt),

          completed: true,

          isLast: false,
        ),

        if (accepted)
          _timelineStep(
            title: acceptedTitle,

            subtitle: request.acceptanceTime == null
                ? tr('Time unavailable')
                : formatSubmittedDate(
                    request.acceptanceTime!,
                    todayLabel: tr('Today'),
                  ),

            completed: true,

            isLast: false,
          )
        else if (!failed)
          _timelineStep(
            title: collected
                ? tr('Acceptance details unavailable')
                : tr('Accepted'),

            subtitle: collected
                ? tr('Not available')
                : tr('Waiting for acceptance'),

            completed: false,

            isLast: false,
          ),

        if (failed)
          _timelineStep(
            title: tr(status.displayName),

            subtitle:
                status == CollectionRequestStatus.cancelled ||
                    request.respondedAt == null
                ? tr('Time unavailable')
                : formatSubmittedDate(
                    request.respondedAt!,
                    todayLabel: tr('Today'),
                  ),

            completed: false,

            failed: true,

            isLast: true,
          )
        else
          _timelineStep(
            title: tr('Collected & weighed'),

            subtitle: collected
                ? request.collectedAt == null
                      ? tr('Time unavailable')
                      : formatSubmittedDate(
                          request.collectedAt!,
                          todayLabel: tr('Today'),
                        )
                : tr('Waiting for collector'),

            completed: collected,

            isLast: true,
          ),
      ],
    );
  }

  Widget _timelineStep({
    required String title,
    required String subtitle,
    required bool completed,
    required bool isLast,
    bool failed = false,
  }) {
    final color = failed
        ? red
        : completed
        ? green
        : const Color(0xFF929AA5);

    final icon = failed
        ? Icons.cancel_rounded
        : completed
        ? Icons.check_circle_rounded
        : Icons.radio_button_unchecked_rounded;

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,

        children: [
          SizedBox(
            width: 20,

            child: Column(
              children: [
                const SizedBox(height: 2),

                Icon(icon, size: 20, color: color),

                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 1,

                      margin: const EdgeInsets.symmetric(vertical: 3),

                      color: border,
                    ),
                  ),
              ],
            ),
          ),

          const SizedBox(width: 12),

          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 0 : 12),

              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,

                children: [
                  Text(
                    title,

                    style: TextStyle(
                      color: failed
                          ? red
                          : completed
                          ? dark
                          : secondary,

                      fontSize: 13,

                      fontWeight: completed || failed
                          ? FontWeight.w600
                          : FontWeight.w400,
                    ),
                  ),

                  const SizedBox(height: 2),

                  Text(
                    subtitle,

                    style: const TextStyle(color: secondary, fontSize: 11),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHistoryCard(List<TeaReadyRequest> requests) {
    return _card(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),

      child: Column(
        children: [
          for (var i = 0; i < requests.length; i++) ...[
            _historyRow(requests[i]),

            if (i != requests.length - 1) const Divider(height: 1),
          ],
        ],
      ),
    );
  }

  Widget _historyRow(TeaReadyRequest request) {
    return InkWell(
      onTap: () {
        setState(() {
          _selectedRequestId = request.id;
        });
      },

      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),

        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,

                children: [
                  Text(
                    formatRequestDate(request.requestedAt),

                    style: const TextStyle(
                      color: dark,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),

                  const SizedBox(height: 3),

                  Text(
                    '${tr('Estimated')} '
                    '${formatRequestWeight(request.estimatedQuantityKg)} kg',

                    style: const TextStyle(color: secondary, fontSize: 12),
                  ),
                ],
              ),
            ),

            const SizedBox(width: 8),

            _statusBadge(request.status),
          ],
        ),
      ),
    );
  }

  Widget _statusBadge(CollectionRequestStatus status) {
    final Color color;
    final Color fill;
    final IconData icon;

    switch (status) {
      case CollectionRequestStatus.pending:
        color = amber;
        fill = const Color(0xFFFFF3DB);
        icon = Icons.schedule_rounded;

      case CollectionRequestStatus.accepted:
        color = green;
        fill = const Color(0xFFDDF2E8);
        icon = Icons.circle;

      case CollectionRequestStatus.collected:
        color = green;
        fill = const Color(0xFFDDF2E8);
        icon = Icons.check_rounded;

      case CollectionRequestStatus.rejected:
      case CollectionRequestStatus.cancelled:
      case CollectionRequestStatus.notCollected:
        color = red;
        fill = const Color(0xFFFDE8E7);
        icon = Icons.close_rounded;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),

      decoration: BoxDecoration(
        color: fill,

        borderRadius: BorderRadius.circular(20),
      ),

      child: Row(
        mainAxisSize: MainAxisSize.min,

        children: [
          Icon(
            icon,

            color: color,

            size: status == CollectionRequestStatus.accepted ? 8 : 12,
          ),

          const SizedBox(width: 4),

          Text(
            tr(status.displayName),

            style: TextStyle(
              color: color,
              fontSize: 10,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _detailRow(String label, String value, {Color valueColor = dark}) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,

      children: [
        Expanded(
          child: Text(
            label,

            style: const TextStyle(color: secondary, fontSize: 13),
          ),
        ),

        const SizedBox(width: 10),

        Flexible(
          child: Text(
            value,

            textAlign: TextAlign.right,

            style: TextStyle(
              color: valueColor,
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }

  Widget _card({
    required Widget child,

    EdgeInsetsGeometry padding = const EdgeInsets.all(16),
  }) {
    return Container(
      width: double.infinity,

      padding: padding,

      decoration: BoxDecoration(
        color: Colors.white,

        borderRadius: BorderRadius.circular(12),

        border: Border.all(color: border),
      ),

      child: child,
    );
  }

  Widget _buildLoading() {
    return _card(
      child: Column(
        children: [
          const SizedBox(height: 12),

          const CircularProgressIndicator(color: navy),

          const SizedBox(height: 14),

          Text(tr('Loading requests...')),

          const SizedBox(height: 12),
        ],
      ),
    );
  }

  Widget _buildError() {
    return _card(
      child: Column(
        children: [
          const Icon(Icons.cloud_off_outlined, size: 36, color: secondary),

          const SizedBox(height: 12),

          Text(
            tr('Unable to load your requests.'),

            textAlign: TextAlign.center,
          ),

          const SizedBox(height: 12),

          OutlinedButton.icon(
            onPressed: _refresh,

            icon: const Icon(Icons.refresh),

            label: Text(tr('Try again')),
          ),
        ],
      ),
    );
  }

  Widget _buildEmpty({required bool hasRequests}) {
    return _card(
      child: Column(
        children: [
          const SizedBox(height: 12),

          const Icon(Icons.assignment_outlined, color: secondary, size: 40),

          const SizedBox(height: 12),

          Text(
            tr('No requests found'),

            style: const TextStyle(
              color: dark,
              fontSize: 15,
              fontWeight: FontWeight.w600,
            ),
          ),

          const SizedBox(height: 8),

          Text(
            tr(
              hasRequests
                  ? 'No requests match this filter.'
                  : 'Your tea-ready requests will appear here.',
            ),

            textAlign: TextAlign.center,

            style: const TextStyle(color: secondary, fontSize: 13),
          ),

          if (hasRequests) ...[
            const SizedBox(height: 12),

            TextButton(
              onPressed: () => _changeFilter(MyRequestsFilter.all),

              child: Text(tr('View all requests')),
            ),
          ],

          const SizedBox(height: 12),
        ],
      ),
    );
  }
}
