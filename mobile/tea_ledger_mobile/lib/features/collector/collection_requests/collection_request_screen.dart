import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'collection_request_controller.dart';
import 'collection_request_model.dart';
import 'collection_request_widgets.dart';

// Opened from the Today tab. The collector shell already provides the header
// and bottom navigation, so this screen must not add its own Scaffold.
class CollectionRequestScreen extends ConsumerStatefulWidget {
  const CollectionRequestScreen({super.key});

  @override
  ConsumerState<CollectionRequestScreen> createState() =>
      _CollectionRequestScreenState();
}

class _CollectionRequestScreenState
    extends ConsumerState<CollectionRequestScreen> {
  bool _openingDetails = false;

  @override
  void initState() {
    super.initState();

    Future.microtask(() {
      if (mounted) _refresh();
    });
  }

  Future<void> _refresh() =>
      ref.read(collectionRequestControllerProvider).refresh();

  @override
  Widget build(BuildContext context) {
    final controller = ref.watch(collectionRequestControllerProvider);

    final requests = controller.requests;

    return ColoredBox(
      color: requestBackground,
      child: RefreshIndicator(
        color: requestNavy,
        onRefresh: _refresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
          children: [
            _buildFilters(controller),

            const SizedBox(height: 10),

            _buildSummary(controller),

            const SizedBox(height: 12),

            if (controller.isLoading && requests.isEmpty)
              _buildLoading()
            else if (controller.errorMessage != null &&
                controller.totalCount == 0)
              _buildError(controller)
            else ...[
              if (controller.errorMessage != null)
                _buildErrorBanner(controller),

              if (requests.isEmpty)
                _buildEmptyState(controller)
              else
                for (final request in requests)
                  _buildRequestCard(request, controller),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildFilters(CollectionRequestController controller) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        _filterChip('Pending', CollectionRequestStatus.pending, controller),
        _filterChip('Accepted', CollectionRequestStatus.accepted, controller),
        _filterChip('All', null, controller),
      ],
    );
  }

  Widget _filterChip(
    String label,
    CollectionRequestStatus? status,
    CollectionRequestController controller,
  ) {
    final selected = controller.selectedStatus == status;

    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: selected ? requestNavy : const Color(0xFFEDF0F4),
        borderRadius: BorderRadius.circular(24),
        child: InkWell(
          borderRadius: BorderRadius.circular(24),
          onTap: () => controller.setFilter(status),
          child: Container(
            constraints: const BoxConstraints(minHeight: 34),
            padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 8),
            child: Text(
              label,
              style: TextStyle(
                color: selected ? Colors.white : requestMuted,
                fontSize: 12,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSummary(CollectionRequestController controller) {
    final String message;

    if (controller.isLoading && controller.totalCount == 0) {
      message = 'Loading collection requests...';
    } else if (controller.errorMessage != null && controller.totalCount == 0) {
      message = 'Collection requests unavailable';
    } else {
      final count = controller.pendingCount;

      message =
          '$count pending ${count == 1 ? 'request' : 'requests'} in your area';
    }

    return Text(
      message,
      style: const TextStyle(
        color: requestMuted,
        fontSize: 13,
        fontWeight: FontWeight.w500,
      ),
    );
  }

  Widget _buildRequestCard(
    CollectionRequest request,
    CollectionRequestController controller,
  ) {
    final canTap =
        !controller.isProcessing && !controller.isLoading && !_openingDetails;

    final bags = request.numberOfBags;

    final bagLabel = bags == null
        ? 'Bags not specified'
        : '$bags ${bags == 1 ? 'bag' : 'bags'}';

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Semantics(
        button: true,
        hint: request.status == CollectionRequestStatus.pending
            ? 'Review and respond to this request'
            : 'View request details',
        child: Material(
          color: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: const BorderSide(color: requestBorder),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: canTap ? () => _openRequestDetails(request) : null,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      RequestAvatar(request: request),

                      const SizedBox(width: 12),

                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              request.farmerName.isEmpty
                                  ? 'Farmer'
                                  : request.farmerName,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: requestText,
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                              ),
                            ),

                            const SizedBox(height: 3),

                            Text(
                              '${requestReference(request)} · '
                              '${requestDate(request.requestedAt)}',
                              style: const TextStyle(
                                color: requestMuted,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 12),

                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Estimated ${requestWeight(request.estimatedQuantityKg)}'
                          ' · $bagLabel',
                          style: const TextStyle(
                            color: requestText,
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),

                      const SizedBox(width: 8),

                      if (controller.processingRequestId == request.id)
                        const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            color: requestNavy,
                            strokeWidth: 2,
                          ),
                        )
                      else
                        RequestStatusBadge(status: request.status),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _openRequestDetails(CollectionRequest request) async {
    if (_openingDetails) return;

    setState(() => _openingDetails = true);

    await context.push('/collector/requests/${request.id}');

    if (!mounted) return;

    setState(() => _openingDetails = false);

    await _refresh();
  }

  Widget _buildLoading() {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 80),
      child: Center(child: CircularProgressIndicator(color: requestNavy)),
    );
  }

  Widget _buildEmptyState(CollectionRequestController controller) {
    final message = switch (controller.selectedStatus) {
      CollectionRequestStatus.pending => 'No pending collection requests',
      CollectionRequestStatus.accepted => 'No accepted collection requests',
      _ => 'No collection requests found',
    };

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 60, horizontal: 16),
      child: Column(
        children: [
          const Icon(Icons.inbox_outlined, size: 46, color: Color(0xFF94A3B8)),

          const SizedBox(height: 14),

          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: requestNavy,
              fontSize: 15,
              fontWeight: FontWeight.w600,
            ),
          ),

          const SizedBox(height: 6),

          const Text(
            'Pull down to refresh requests.',
            textAlign: TextAlign.center,
            style: TextStyle(color: requestMuted, fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _buildError(CollectionRequestController controller) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 50, horizontal: 16),
      child: Column(
        children: [
          const Icon(Icons.cloud_off_outlined, color: requestMuted, size: 44),

          const SizedBox(height: 14),

          const Text(
            'Unable to load collection requests',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: requestNavy,
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),

          const SizedBox(height: 8),

          Text(
            controller.errorMessage!,
            textAlign: TextAlign.center,
            style: const TextStyle(color: requestMuted, fontSize: 13),
          ),

          const SizedBox(height: 16),

          OutlinedButton.icon(
            onPressed: _refresh,
            icon: const Icon(Icons.refresh),
            label: const Text('Try again'),
            style: OutlinedButton.styleFrom(foregroundColor: requestNavy),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorBanner(CollectionRequestController controller) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF1D8),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        controller.errorMessage!,
        style: const TextStyle(color: requestAmber, fontSize: 12),
      ),
    );
  }
}
