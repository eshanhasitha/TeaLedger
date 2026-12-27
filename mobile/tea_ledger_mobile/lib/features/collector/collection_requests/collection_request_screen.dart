import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'collection_request_controller.dart';
import 'collection_request_model.dart';

class CollectionRequestScreen extends ConsumerStatefulWidget {
  const CollectionRequestScreen({super.key});

  @override
  ConsumerState<CollectionRequestScreen> createState() =>
      _CollectionRequestScreenState();
}

class _CollectionRequestScreenState
    extends ConsumerState<CollectionRequestScreen> {
  @override
  void initState() {
    super.initState();

    Future.microtask(() {
      if (mounted) {
        ref.read(collectionRequestControllerProvider).loadRequests();
      }
    });
  }

  Future<void> _changeFilter(CollectionRequestStatus? status) async {
    await ref
        .read(collectionRequestControllerProvider)
        .loadRequests(status: status);
  }

  Future<void> _showDecisionDialog(
    CollectionRequest request, {
    required bool accept,
  }) async {
    final noteController = TextEditingController();

    final note = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: Text(accept ? 'Accept request' : 'Reject request'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                accept
                    ? 'Confirm that you want to accept this tea collection request.'
                    : 'Confirm that you want to reject this tea collection request.',
              ),
              const SizedBox(height: 16),
              TextField(
                controller: noteController,
                maxLines: 3,
                maxLength: 500,
                decoration: const InputDecoration(
                  labelText: 'Collector note (optional)',
                  hintText: 'Add a note for the farmer',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () =>
                  Navigator.pop(dialogContext, noteController.text),
              style: ElevatedButton.styleFrom(
                backgroundColor: accept
                    ? const Color(0xFF2E7D32)
                    : const Color(0xFFB42318),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: Text(accept ? 'Accept' : 'Reject'),
            ),
          ],
        );
      },
    );

    noteController.dispose();

    if (note == null || !mounted) return;

    final controller = ref.read(collectionRequestControllerProvider);

    final success = await controller.decideRequest(
      request: request,
      accept: accept,
      note: note,
    );

    if (!mounted) return;

    final message = success
        ? controller.successMessage ?? 'Request updated.'
        : controller.errorMessage ?? 'Request could not be updated.';

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: success
            ? const Color(0xFF28683A)
            : Colors.red.shade700,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = ref.watch(collectionRequestControllerProvider);

    return Scaffold(
      backgroundColor: const Color(0xFFF7F9F7),
      appBar: AppBar(
        title: const Text(
          'Collection Requests',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF17231A),
        elevation: 0,
        actions: [
          IconButton(
            tooltip: 'Refresh requests',
            onPressed: controller.isLoading
                ? null
                : () => controller.loadRequests(
                    status: controller.selectedStatus,
                  ),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: Column(
        children: [
          _buildSummary(controller),
          _buildFilters(controller),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () =>
                  controller.loadRequests(status: controller.selectedStatus),
              child: _buildRequestList(controller),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummary(CollectionRequestController controller) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(16, 14, 16, 10),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFE8F2E8),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFD6E8D7)),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.assignment_outlined,
            color: Color(0xFF28683A),
            size: 30,
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Farmer tea-ready requests',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF17231A),
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'Review and respond to your assigned farmers.',
                  style: TextStyle(fontSize: 11, color: Color(0xFF596B5C)),
                ),
              ],
            ),
          ),
          Column(
            children: [
              Text(
                '${controller.pendingCount}',
                style: const TextStyle(
                  color: Color(0xFF28683A),
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const Text(
                'Pending',
                style: TextStyle(color: Color(0xFF596B5C), fontSize: 10),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildFilters(CollectionRequestController controller) {
    final filters = <String, CollectionRequestStatus?>{
      'All': null,
      'Pending': CollectionRequestStatus.pending,
      'Accepted': CollectionRequestStatus.accepted,
      'Rejected': CollectionRequestStatus.rejected,
      'Collected': CollectionRequestStatus.collected,
      'Not collected': CollectionRequestStatus.notCollected,
    };

    return SizedBox(
      height: 52,
      child: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        scrollDirection: Axis.horizontal,
        children: filters.entries.map((entry) {
          final selected = controller.selectedStatus == entry.value;

          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: Text(entry.key),
              selected: selected,
              onSelected: (_) => _changeFilter(entry.value),
              selectedColor: const Color(0xFFDCEBDD),
              labelStyle: TextStyle(
                color: selected
                    ? const Color(0xFF28683A)
                    : const Color(0xFF596B5C),
                fontWeight: FontWeight.w700,
                fontSize: 12,
              ),
              side: BorderSide(
                color: selected
                    ? const Color(0xFF28683A)
                    : const Color(0xFFE1E8E1),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildRequestList(CollectionRequestController controller) {
    if (controller.isLoading && controller.requests.isEmpty) {
      return const Center(
        child: CircularProgressIndicator(color: Color(0xFF28683A)),
      );
    }

    if (controller.errorMessage != null && controller.requests.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(24),
        children: [
          const SizedBox(height: 70),
          const Icon(
            Icons.cloud_off_outlined,
            size: 44,
            color: Color(0xFFB42318),
          ),
          const SizedBox(height: 12),
          Text(
            controller.errorMessage!,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Color(0xFF596B5C)),
          ),
          const SizedBox(height: 14),
          Center(
            child: OutlinedButton.icon(
              onPressed: () =>
                  controller.loadRequests(status: controller.selectedStatus),
              icon: const Icon(Icons.refresh),
              label: const Text('Try again'),
            ),
          ),
        ],
      );
    }

    if (controller.requests.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(24),
        children: [
          const SizedBox(height: 70),
          const Icon(Icons.inbox_outlined, size: 48, color: Color(0xFF91A091)),
          const SizedBox(height: 12),
          const Text(
            'No collection requests found',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontWeight: FontWeight.w800,
              color: Color(0xFF17231A),
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Requests from your assigned farmers will appear here.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Color(0xFF758075), fontSize: 12),
          ),
        ],
      );
    }

    return ListView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
      itemCount: controller.requests.length,
      itemBuilder: (context, index) {
        final request = controller.requests[index];
        return _buildRequestCard(
          request,
          controller.processingRequestId == request.id,
        );
      },
    );
  }

  Widget _buildRequestCard(CollectionRequest request, bool isProcessing) {
    final isPending = request.status == CollectionRequestStatus.pending;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE8EDE8)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  request.farmerName.isEmpty ? 'Farmer' : request.farmerName,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                    color: Color(0xFF17231A),
                  ),
                ),
              ),
              _statusBadge(request.status),
            ],
          ),
          const SizedBox(height: 5),
          Text(
            'Farmer code: ${request.farmerCode.isEmpty ? '—' : request.farmerCode}',
            style: const TextStyle(fontSize: 11, color: Color(0xFF758075)),
          ),
          const SizedBox(height: 16),
          _detailRow(
            'Estimated quantity',
            '${request.estimatedQuantityKg.toStringAsFixed(2)} kg',
          ),
          const SizedBox(height: 8),
          _detailRow('Requested date', _formatDate(request.requestedAt)),
          if (request.collectorNote?.trim().isNotEmpty == true) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFFF7F9F7),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                'Your note: ${request.collectorNote}',
                style: const TextStyle(fontSize: 11, color: Color(0xFF596B5C)),
              ),
            ),
          ],
          if (isPending) ...[
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: isProcessing
                        ? null
                        : () => _showDecisionDialog(request, accept: false),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFFB42318),
                      side: const BorderSide(color: Color(0xFFB42318)),
                    ),
                    child: const Text('Reject'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton(
                    onPressed: isProcessing
                        ? null
                        : () => _showDecisionDialog(request, accept: true),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF28683A),
                      foregroundColor: Colors.white,
                    ),
                    child: isProcessing
                        ? const SizedBox(
                            height: 16,
                            width: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text('Accept'),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _statusBadge(CollectionRequestStatus status) {
    final Color foreground;
    final Color background;

    switch (status) {
      case CollectionRequestStatus.pending:
        foreground = const Color(0xFF9A6700);
        background = const Color(0xFFFFF4D6);
      case CollectionRequestStatus.accepted:
        foreground = const Color(0xFF28683A);
        background = const Color(0xFFE8F5E9);
      case CollectionRequestStatus.collected:
        foreground = const Color(0xFF176B87);
        background = const Color(0xFFE1F3F8);
      case CollectionRequestStatus.rejected:
      case CollectionRequestStatus.cancelled:
      case CollectionRequestStatus.notCollected:
        foreground = const Color(0xFFB42318);
        background = const Color(0xFFFDECEA);
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        status.displayName,
        style: TextStyle(
          color: foreground,
          fontWeight: FontWeight.w700,
          fontSize: 10,
        ),
      ),
    );
  }

  Widget _detailRow(String label, String value) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: const TextStyle(fontSize: 12, color: Color(0xFF758075)),
          ),
        ),
        Text(
          value,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: Color(0xFF17231A),
          ),
        ),
      ],
    );
  }

  String _formatDate(DateTime date) {
    final local = date.toLocal();
    final day = local.day.toString().padLeft(2, '0');
    final month = local.month.toString().padLeft(2, '0');
    return '$day/$month/${local.year}';
  }
}
