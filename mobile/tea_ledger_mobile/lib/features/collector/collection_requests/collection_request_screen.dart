import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../dashboard/collector_today_provider.dart';

import 'collection_request_controller.dart';
import 'collection_request_model.dart';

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
  static const _navy = Color(0xFF193358);
  static const _background = Color(0xFFF5F7FA);
  static const _border = Color(0xFFE1E5EB);
  static const _muted = Color(0xFF68717D);
  static const _darkText = Color(0xFF17212C);
  static const _green = Color(0xFF19764C);
  static const _red = Color(0xFFB42318);
  static const _amber = Color(0xFF965700);

  final _numberFormat = NumberFormat('#,##0.##', 'en');

  bool _dialogOpen = false;

  @override
  void initState() {
    super.initState();

    Future.microtask(() {
      if (mounted) _refresh();
    });
  }

  Future<void> _refresh() =>
      ref.read(collectionRequestControllerProvider).refresh();

  String _weight(double value) => '${_numberFormat.format(value)} kg';

  // The same short reference the farmer sees for this request.
  String _requestReference(CollectionRequest request) {
    final id = request.id.replaceAll('-', '').toUpperCase();

    return '#TR-${id.length > 8 ? id.substring(0, 8) : id}';
  }

  // Dates are shown in Sri Lanka time, whatever the phone is set to.
  String _formatDate(DateTime date) {
    const offset = Duration(hours: 5, minutes: 30);

    final local = date.toUtc().add(offset);
    final now = DateTime.now().toUtc().add(offset);

    final today = DateTime.utc(now.year, now.month, now.day);
    final requestDay = DateTime.utc(local.year, local.month, local.day);

    final time = DateFormat('HH:mm', 'en').format(local);

    if (requestDay == today) return 'Today $time';

    if (requestDay == today.subtract(const Duration(days: 1))) {
      return 'Yesterday $time';
    }

    return DateFormat('dd/MM/yyyy HH:mm', 'en').format(local);
  }

  @override
  Widget build(BuildContext context) {
    final controller = ref.watch(collectionRequestControllerProvider);

    final requests = controller.requests;

    return ColoredBox(
      color: _background,
      child: RefreshIndicator(
        color: _navy,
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
        color: selected ? _navy : const Color(0xFFEDF0F4),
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
                color: selected ? Colors.white : _muted,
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
        color: _muted,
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
        !controller.isProcessing && !controller.isLoading && !_dialogOpen;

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
            side: const BorderSide(color: _border),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: canTap ? () => _showRequestDetails(request) : null,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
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
                              request.farmerName.isEmpty
                                  ? 'Farmer'
                                  : request.farmerName,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: _darkText,
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                              ),
                            ),

                            const SizedBox(height: 3),

                            Text(
                              '${_requestReference(request)} · '
                              '${_formatDate(request.requestedAt)}',
                              style: const TextStyle(
                                color: _muted,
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
                          'Estimated ${_weight(request.estimatedQuantityKg)}'
                          ' · $bagLabel',
                          style: const TextStyle(
                            color: _darkText,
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
                            color: _navy,
                            strokeWidth: 2,
                          ),
                        )
                      else
                        _statusBadge(request.status),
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

  Widget _statusBadge(CollectionRequestStatus status) {
    final (foreground, background) = switch (status) {
      CollectionRequestStatus.pending => (_amber, const Color(0xFFFFF1D8)),
      CollectionRequestStatus.accepted => (_green, const Color(0xFFDCF2E7)),
      CollectionRequestStatus.collected => (
        const Color(0xFF176B87),
        const Color(0xFFE1F3F8),
      ),
      CollectionRequestStatus.rejected ||
      CollectionRequestStatus.cancelled ||
      CollectionRequestStatus.notCollected => (_red, const Color(0xFFFDECEA)),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: foreground,
              shape: BoxShape.circle,
            ),
          ),

          const SizedBox(width: 4),

          Text(
            status.displayName,
            style: TextStyle(
              color: foreground,
              fontSize: 10,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showRequestDetails(CollectionRequest request) async {
    if (_dialogOpen) return;

    setState(() => _dialogOpen = true);

    var note = '';

    // True to accept, false to reject and null when it is only closed.
    final accept = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => _buildDetailsDialog(
        dialogContext,
        request,
        onNoteChanged: (value) => note = value,
      ),
    );

    if (!mounted) return;

    setState(() => _dialogOpen = false);

    if (accept != null) {
      await _submitDecision(request, accept: accept, note: note);
    }
  }

  // The app theme makes buttons full width, which does not fit a dialog.
  static const _dialogButtonSize = Size(0, 40);
  static const _dialogButtonPadding = EdgeInsets.symmetric(horizontal: 14);

  Widget _buildDetailsDialog(
    BuildContext dialogContext,
    CollectionRequest request, {
    required ValueChanged<String> onNoteChanged,
  }) {
    final isPending = request.status == CollectionRequestStatus.pending;

    return AlertDialog(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Text(
        request.farmerName.isEmpty ? 'Collection request' : request.farmerName,
        style: const TextStyle(
          color: _navy,
          fontSize: 18,
          fontWeight: FontWeight.w700,
        ),
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _detailRow('Request', _requestReference(request)),
            _detailRow(
              'Farmer code',
              request.farmerCode.isEmpty ? '—' : request.farmerCode,
            ),
            _detailRow('Requested', _formatDate(request.requestedAt)),
            _detailRow(
              'Estimated weight',
              _weight(request.estimatedQuantityKg),
            ),
            _detailRow(
              'Number of bags',
              request.numberOfBags?.toString() ?? '—',
            ),
            _detailRow('Status', request.status.displayName),

            if (request.collectorNote?.trim().isNotEmpty == true)
              _detailRow('Collector note', request.collectorNote!.trim()),

            if (isPending) ...[
              const SizedBox(height: 16),

              TextField(
                maxLines: 3,
                maxLength: 500,
                onChanged: onNoteChanged,
                decoration: InputDecoration(
                  labelText: 'Collector note (optional)',
                  hintText: 'Add a note for the farmer',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
      actionsOverflowButtonSpacing: 8,
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext),
          style: TextButton.styleFrom(foregroundColor: _navy),
          child: Text(isPending ? 'Cancel' : 'Close'),
        ),

        if (isPending) ...[
          OutlinedButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            style: OutlinedButton.styleFrom(
              foregroundColor: _red,
              side: const BorderSide(color: _red),
              minimumSize: _dialogButtonSize,
              padding: _dialogButtonPadding,
            ),
            child: const Text('Reject'),
          ),

          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: _navy,
              foregroundColor: Colors.white,
              minimumSize: _dialogButtonSize,
              padding: _dialogButtonPadding,
            ),
            child: const Text('Accept'),
          ),
        ],
      ],
    );
  }

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(color: _muted, fontSize: 12),
            ),
          ),

          const SizedBox(width: 12),

          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: const TextStyle(
                color: _darkText,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _submitDecision(
    CollectionRequest request, {
    required bool accept,
    required String note,
  }) async {
    final controller = ref.read(collectionRequestControllerProvider);

    final success = await controller.decideRequest(
      request: request,
      accept: accept,
      note: note,
    );

    if (!mounted) return;

    if (success) {
      // Accepted requests become available for weighing on the dashboard.
      ref.invalidate(collectorTodayProvider);
    }

    final message = success
        ? controller.successMessage ?? 'Request updated.'
        : controller.errorMessage ?? 'Request could not be updated.';

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: success ? _green : _red,
      ),
    );
  }

  Widget _buildLoading() {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 80),
      child: Center(child: CircularProgressIndicator(color: _navy)),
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
              color: _navy,
              fontSize: 15,
              fontWeight: FontWeight.w600,
            ),
          ),

          const SizedBox(height: 6),

          const Text(
            'Pull down to refresh requests.',
            textAlign: TextAlign.center,
            style: TextStyle(color: _muted, fontSize: 12),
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
          const Icon(Icons.cloud_off_outlined, color: _muted, size: 44),

          const SizedBox(height: 14),

          const Text(
            'Unable to load collection requests',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: _navy,
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),

          const SizedBox(height: 8),

          Text(
            controller.errorMessage!,
            textAlign: TextAlign.center,
            style: const TextStyle(color: _muted, fontSize: 13),
          ),

          const SizedBox(height: 16),

          OutlinedButton.icon(
            onPressed: _refresh,
            icon: const Icon(Icons.refresh),
            label: const Text('Try again'),
            style: OutlinedButton.styleFrom(foregroundColor: _navy),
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
        style: const TextStyle(color: _amber, fontSize: 12),
      ),
    );
  }
}
