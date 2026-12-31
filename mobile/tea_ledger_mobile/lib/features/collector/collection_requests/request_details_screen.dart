import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../dashboard/collector_today_provider.dart';
import '../farmers/farmer_controller.dart';

import 'collection_request_controller.dart';
import 'collection_request_model.dart';
import 'collection_request_widgets.dart';

// The request itself has no address, so it is loaded from the farmer.
final requestFarmerAddressProvider = FutureProvider.autoDispose
    .family<String, String>((ref, farmerId) async {
      final farmer = await ref
          .watch(farmerRepositoryProvider)
          .getFarmerDetails(farmerId);

      return farmer.address.trim();
    }, retry: (retryCount, error) => null);

// Opened from Collection Requests. The collector shell already provides the
// header and bottom navigation, so this screen must not add its own Scaffold.
class RequestDetailsScreen extends ConsumerStatefulWidget {
  const RequestDetailsScreen({super.key, required this.requestId});

  final String requestId;

  @override
  ConsumerState<RequestDetailsScreen> createState() =>
      _RequestDetailsScreenState();
}

class _RequestDetailsScreenState extends ConsumerState<RequestDetailsScreen> {
  bool _initializing = true;
  bool _dialogOpen = false;
  bool _openingCollection = false;

  @override
  void initState() {
    super.initState();

    Future.microtask(() async {
      if (!mounted) return;

      await _refresh();

      if (mounted) setState(() => _initializing = false);
    });
  }

  Future<void> _refresh() =>
      ref.read(collectionRequestControllerProvider).refresh();

  void _backToRequests() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/collector/requests');
    }
  }

  void _showMessage(String message, {bool error = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: error ? requestRed : requestGreen,
      ),
    );
  }

  Future<void> _acceptRequest(CollectionRequest request) async {
    final controller = ref.read(collectionRequestControllerProvider);

    final success = await controller.decideRequest(
      request: request,
      accept: true,
    );

    if (!mounted) return;

    if (!success) {
      _showMessage(
        controller.errorMessage ?? 'Request could not be accepted.',
        error: true,
      );
      return;
    }

    ref.invalidate(collectorTodayProvider);

    _showMessage('Request accepted successfully.');

    // Record Collection needs the accepted request from the server.
    final accepted = controller.findRequestById(request.id);

    if (accepted != null) await _openRecordCollection(accepted);
  }

  Future<void> _openRecordCollection(CollectionRequest request) async {
    if (_openingCollection ||
        request.status != CollectionRequestStatus.accepted) {
      return;
    }

    setState(() => _openingCollection = true);

    await context.push('/collector/record-collection', extra: request);

    if (!mounted) return;

    setState(() => _openingCollection = false);

    ref.invalidate(collectorTodayProvider);

    await _refresh();
  }

  Future<void> _declineRequest(CollectionRequest request) async {
    if (_dialogOpen) return;

    setState(() => _dialogOpen = true);

    var reason = '';

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => _buildDeclineDialog(
        dialogContext,
        request,
        onReasonChanged: (value) => reason = value,
      ),
    );

    if (!mounted) return;

    setState(() => _dialogOpen = false);

    if (confirmed != true) return;

    final controller = ref.read(collectionRequestControllerProvider);

    final success = await controller.decideRequest(
      request: request,
      accept: false,
      note: reason,
    );

    if (!mounted) return;

    if (!success) {
      _showMessage(
        controller.errorMessage ?? 'Request could not be declined.',
        error: true,
      );
      return;
    }

    ref.invalidate(collectorTodayProvider);

    _showMessage('Request declined successfully.');

    _backToRequests();
  }

  @override
  Widget build(BuildContext context) {
    final controller = ref.watch(collectionRequestControllerProvider);

    final request = controller.findRequestById(widget.requestId);

    if (request == null) {
      return ColoredBox(
        color: requestBackground,
        child: _initializing || controller.isLoading
            ? const Center(child: CircularProgressIndicator(color: requestNavy))
            : _buildUnavailable(controller),
      );
    }

    return ColoredBox(
      color: requestBackground,
      child: RefreshIndicator(
        color: requestNavy,
        onRefresh: _refresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
          children: [
            _buildFarmerCard(request),

            const SizedBox(height: 12),

            _buildRequestCard(request),

            const SizedBox(height: 12),

            if (controller.errorMessage != null) ...[
              _buildMessagePanel(
                controller.errorMessage!,
                foreground: requestRed,
                background: const Color(0xFFFDECEA),
              ),

              const SizedBox(height: 12),
            ],

            _buildMessagePanel(
              _information(request.status),
              foreground: requestNavy,
              background: const Color(0xFFE8EDF9),
            ),

            const SizedBox(height: 12),

            ..._buildActions(request, controller),
          ],
        ),
      ),
    );
  }

  Widget _buildCard({required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: requestBorder),
      ),
      child: child,
    );
  }

  Widget _buildFarmerCard(CollectionRequest request) {
    final address = ref
        .watch(requestFarmerAddressProvider(request.farmerId))
        .value;

    final details = [
      request.farmerCode.isEmpty
          ? 'Farmer code unavailable'
          : request.farmerCode,
      if (address != null && address.isNotEmpty) address,
    ].join(' · ');

    return _buildCard(
      child: Row(
        children: [
          RequestAvatar(request: request, radius: 24),

          const SizedBox(width: 12),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  request.farmerName.isEmpty ? 'Farmer' : request.farmerName,
                  style: const TextStyle(
                    color: requestText,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),

                const SizedBox(height: 4),

                Text(
                  details,
                  style: const TextStyle(color: requestMuted, fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRequestCard(CollectionRequest request) {
    final bags = request.numberOfBags;

    final quantity = [
      requestWeight(request.estimatedQuantityKg),
      if (bags != null) '$bags ${bags == 1 ? 'bag' : 'bags'}',
    ].join(' · ');

    final note = request.collectorNote?.trim() ?? '';

    return _buildCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Request ${requestReference(request)}',
                  style: const TextStyle(
                    color: requestText,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),

              const SizedBox(width: 8),

              RequestStatusBadge(status: request.status),
            ],
          ),

          const SizedBox(height: 10),

          _detailRow('Estimated quantity', quantity),

          const SizedBox(height: 8),

          _detailRow('Submitted', requestDate(request.requestedAt)),

          if (request.finalWeightKg != null) ...[
            const SizedBox(height: 8),

            _detailRow('Final weight', requestWeight(request.finalWeightKg!)),
          ],

          const Divider(height: 24, color: requestBorder),

          ..._buildTimeline(request),

          if (note.isNotEmpty) ...[
            const Divider(height: 24, color: requestBorder),

            const Text(
              'Collector note',
              style: TextStyle(
                color: requestText,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),

            const SizedBox(height: 5),

            Text(
              note,
              style: const TextStyle(color: requestMuted, fontSize: 12),
            ),
          ],
        ],
      ),
    );
  }

  Widget _detailRow(String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Text(
            label,
            style: const TextStyle(color: requestMuted, fontSize: 13),
          ),
        ),

        const SizedBox(width: 12),

        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: const TextStyle(
              color: requestText,
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }

  List<Widget> _buildTimeline(CollectionRequest request) {
    final submitted = _timelineItem(
      title: 'Submitted by farmer',
      subtitle: requestDate(request.requestedAt),
      state: _StepState.done,
    );

    final collected = request.isCollected;
    final accepted =
        collected || request.status == CollectionRequestStatus.accepted;

    // Rejected, cancelled and not collected requests end here.
    if (!accepted && request.status != CollectionRequestStatus.pending) {
      return [
        submitted,

        const SizedBox(height: 12),

        _timelineItem(
          title: request.status.displayName,
          subtitle: request.respondedAt == null
              ? 'Time unavailable'
              : requestDate(request.respondedAt!),
          state: _StepState.failed,
        ),
      ];
    }

    return [
      submitted,

      const SizedBox(height: 12),

      _timelineItem(
        title: 'Accepted',
        // The response time changes again when the tea is weighed, so only the
        // accepted time is reliable here.
        subtitle: !accepted
            ? 'Waiting for you'
            : request.acceptedAt == null
            ? 'Accepted by collector'
            : requestDate(request.acceptedAt!),
        state: accepted ? _StepState.done : _StepState.waiting,
      ),

      const SizedBox(height: 12),

      _timelineItem(
        title: 'Collected & weighed',
        subtitle: !collected
            ? 'Not yet'
            : request.collectedAt == null
            ? 'Collection recorded'
            : requestDate(request.collectedAt!),
        state: collected ? _StepState.done : _StepState.waiting,
      ),
    ];
  }

  Widget _timelineItem({
    required String title,
    required String subtitle,
    required _StepState state,
  }) {
    const waitingColor = Color(0xFF929BA5);

    final (icon, iconColor, titleColor) = switch (state) {
      _StepState.done => (Icons.check_circle, requestGreen, requestText),
      _StepState.failed => (Icons.cancel, requestRed, requestRed),
      _StepState.waiting => (
        Icons.radio_button_unchecked,
        waitingColor,
        waitingColor,
      ),
    };

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 3),
          child: Icon(icon, size: 20, color: iconColor),
        ),

        const SizedBox(width: 10),

        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  color: titleColor,
                  fontSize: 13,
                  fontWeight: state == _StepState.waiting
                      ? FontWeight.w400
                      : FontWeight.w600,
                ),
              ),

              const SizedBox(height: 2),

              Text(
                subtitle,
                style: const TextStyle(color: requestMuted, fontSize: 11),
              ),
            ],
          ),
        ),
      ],
    );
  }

  String _information(CollectionRequestStatus status) => switch (status) {
    CollectionRequestStatus.pending =>
      'Accepting updates the farmer’s request. '
          'You can then record the weights.',
    CollectionRequestStatus.accepted =>
      'This request has been accepted. '
          'You can now record the collection weights.',
    CollectionRequestStatus.collected =>
      'This request has already been collected.',
    CollectionRequestStatus.rejected => 'This request has been declined.',
    CollectionRequestStatus.cancelled => 'This request has been cancelled.',
    CollectionRequestStatus.notCollected =>
      'This request was marked as not collected.',
  };

  Widget _buildMessagePanel(
    String message, {
    required Color foreground,
    required Color background,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        message,
        style: TextStyle(color: foreground, fontSize: 13, height: 1.3),
      ),
    );
  }

  List<Widget> _buildActions(
    CollectionRequest request,
    CollectionRequestController controller,
  ) {
    final busy =
        controller.isLoading ||
        controller.isProcessing ||
        _dialogOpen ||
        _openingCollection;

    return switch (request.status) {
      CollectionRequestStatus.pending => [
        _primaryButton(
          label: 'Accept & record collection',
          loading: controller.processingRequestId == request.id,
          onPressed: busy ? null : () => _acceptRequest(request),
        ),

        const SizedBox(height: 12),

        _secondaryButton(
          label: 'Decline request',
          onPressed: busy ? null : () => _declineRequest(request),
        ),
      ],
      CollectionRequestStatus.accepted => [
        _primaryButton(
          label: 'Record collection',
          onPressed: busy ? null : () => _openRecordCollection(request),
        ),

        const SizedBox(height: 12),

        _secondaryButton(label: 'Back to requests', onPressed: _backToRequests),
      ],
      _ => [
        _secondaryButton(label: 'Back to requests', onPressed: _backToRequests),
      ],
    };
  }

  Widget _primaryButton({
    required String label,
    required VoidCallback? onPressed,
    bool loading = false,
  }) {
    return ElevatedButton(
      onPressed: onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: requestNavy,
        foregroundColor: Colors.white,
        disabledBackgroundColor: const Color(0xFF91A0B5),
        disabledForegroundColor: Colors.white,
        elevation: 0,
        minimumSize: const Size.fromHeight(48),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      child: loading
          ? const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(
                color: Colors.white,
                strokeWidth: 2,
              ),
            )
          : Text(
              label,
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
            ),
    );
  }

  Widget _secondaryButton({
    required String label,
    required VoidCallback? onPressed,
  }) {
    return OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        foregroundColor: requestNavy,
        backgroundColor: Colors.white,
        side: const BorderSide(color: requestNavy),
        minimumSize: const Size.fromHeight(48),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      child: Text(
        label,
        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
      ),
    );
  }

  Widget _buildDeclineDialog(
    BuildContext dialogContext,
    CollectionRequest request, {
    required ValueChanged<String> onReasonChanged,
  }) {
    final farmer = request.farmerName.isEmpty
        ? 'this farmer'
        : request.farmerName;

    return AlertDialog(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: const Text(
        'Decline request?',
        style: TextStyle(
          color: requestNavy,
          fontSize: 18,
          fontWeight: FontWeight.w700,
        ),
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Are you sure you want to decline the collection request from '
              '$farmer?',
            ),

            const SizedBox(height: 16),

            TextField(
              maxLines: 3,
              maxLength: 500,
              onChanged: onReasonChanged,
              decoration: InputDecoration(
                labelText: 'Reason (optional)',
                hintText: 'Explain why you cannot collect',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext, false),
          style: TextButton.styleFrom(foregroundColor: requestNavy),
          child: const Text('Cancel'),
        ),

        ElevatedButton(
          onPressed: () => Navigator.pop(dialogContext, true),
          style: ElevatedButton.styleFrom(
            backgroundColor: requestRed,
            foregroundColor: Colors.white,
            // The app theme makes buttons full width, which does not fit here.
            minimumSize: const Size(0, 40),
            padding: const EdgeInsets.symmetric(horizontal: 14),
          ),
          child: const Text('Decline'),
        ),
      ],
    );
  }

  Widget _buildUnavailable(CollectionRequestController controller) {
    return RefreshIndicator(
      color: requestNavy,
      onRefresh: _refresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 84, 16, 24),
        children: [
          const Icon(Icons.assignment_outlined, size: 48, color: requestMuted),

          const SizedBox(height: 16),

          const Text(
            'Request unavailable',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: requestNavy,
              fontSize: 18,
              fontWeight: FontWeight.w600,
            ),
          ),

          const SizedBox(height: 8),

          Text(
            controller.errorMessage ??
                'This request may no longer be assigned to your account.',
            textAlign: TextAlign.center,
            style: const TextStyle(color: requestMuted, fontSize: 13),
          ),

          const SizedBox(height: 20),

          _primaryButton(label: 'Try again', onPressed: _refresh),

          const SizedBox(height: 12),

          _secondaryButton(
            label: 'Back to requests',
            onPressed: _backToRequests,
          ),
        ],
      ),
    );
  }
}

enum _StepState { done, waiting, failed }
