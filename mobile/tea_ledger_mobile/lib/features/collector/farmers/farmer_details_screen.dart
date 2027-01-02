import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/auth/auth_providers.dart';
import '../../../core/sync/sync_queue.dart';

import '../collection_requests/collection_request_model.dart';
import '../collection_requests/collection_request_repository.dart';

import '../dashboard/collector_today_provider.dart';

import 'farmer_controller.dart';
import 'farmer_model.dart';

class FarmerDetailsScreen extends ConsumerStatefulWidget {
  const FarmerDetailsScreen({required this.farmerId, super.key});

  final String farmerId;

  @override
  ConsumerState<FarmerDetailsScreen> createState() =>
      _FarmerDetailsScreenState();
}

class _FarmerDetailsScreenState extends ConsumerState<FarmerDetailsScreen> {
  static const navy = Color(0xFF193358);
  static const background = Color(0xFFF5F7FA);
  static const border = Color(0xFFE1E5EB);
  static const secondary = Color(0xFF68717D);
  static const dark = Color(0xFF17212C);

  static const green = Color(0xFF19764C);
  static const lightGreen = Color(0xFFDCF2E7);

  static const red = Color(0xFFB42318);

  static const avatarBackground = Color(0xFFD8E4FC);

  final _numberFormat = NumberFormat('#,##0.##', 'en');

  bool _openingAction = false;

  @override
  void initState() {
    super.initState();

    Future.microtask(() {
      if (mounted) {
        _load();
      }
    });
  }

  @override
  void didUpdateWidget(covariant FarmerDetailsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.farmerId != widget.farmerId) {
      Future.microtask(() {
        if (mounted) {
          _load();
        }
      });
    }
  }

  Future<void> _load() async {
    await ref.read(farmerControllerProvider).loadFarmerDetails(widget.farmerId);
  }

  String _formatWeight(double? weight) {
    if (weight == null) return '—';

    return '${_numberFormat.format(weight)} kg';
  }

  String _formatMoney(double? amount) {
    if (amount == null) return '—';

    return 'Rs. ${_numberFormat.format(amount)}';
  }

  void _message(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  // ---------------- RECORD COLLECTION ----------------

  Future<void> _recordCollection(Farmer farmer) async {
    if (_openingAction || !farmer.isActive) return;

    setState(() => _openingAction = true);

    try {
      final user = ref.read(authControllerProvider).user;

      if (user == null) {
        _message('Your session has expired.');
        return;
      }

      final apiClient = ref.read(apiClientProvider);

      final repository = CollectionRequestRepository(apiClient, user.userId);

      final requests = await repository.getRequests(todayOnly: true);

      final candidates = requests.where((request) {
        return request.farmerId == farmer.farmerId &&
            request.collectionId == null &&
            (request.status == CollectionRequestStatus.pending ||
                request.status == CollectionRequestStatus.accepted);
      }).toList();

      candidates.sort((a, b) => a.requestedAt.compareTo(b.requestedAt));

      final queue = SyncQueue();

      final available = <CollectionRequest>[];

      for (final request in candidates) {
        final savedOperation = await queue.forRequest(
          collectorUserId: user.userId,
          requestId: request.id,
        );

        if (savedOperation == null) {
          available.add(request);
        }
      }

      if (!mounted) return;

      if (available.isEmpty) {
        _message(
          'No eligible collection request is available '
          'for this farmer today.',
        );

        return;
      }

      CollectionRequest? selectedRequest;

      if (available.length == 1) {
        selectedRequest = available.first;
      } else {
        selectedRequest = await _selectRequest(available);
      }

      if (!mounted || selectedRequest == null) {
        return;
      }

      await context.push(
        '/collector/record-collection',
        extra: selectedRequest,
      );

      if (!mounted) return;

      ref.invalidate(collectorTodayProvider);

      await _load();
    } catch (_) {
      _message(
        'Unable to load collection requests. '
        'Please try again.',
      );
    } finally {
      if (mounted) {
        setState(() => _openingAction = false);
      }
    }
  }

  Future<CollectionRequest?> _selectRequest(List<CollectionRequest> requests) {
    return showModalBottomSheet<CollectionRequest>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 16),
              const Text(
                'Select collection request',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                  color: navy,
                ),
              ),
              const SizedBox(height: 12),
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: requests.length,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final request = requests[index];

                    return ListTile(
                      leading: const Icon(Icons.eco_outlined, color: navy),
                      title: Text(
                        '${_numberFormat.format(request.estimatedQuantityKg)} '
                        'kg estimated',
                      ),
                      subtitle: Text(request.status.displayName),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () {
                        Navigator.of(sheetContext).pop(request);
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // ---------------- ADD DEDUCTION ----------------

  Future<void> _addDeduction(Farmer farmer) async {
    if (_openingAction || !farmer.isActive) return;

    setState(() => _openingAction = true);

    try {
      await context.push(
        '/collector/farmers/${farmer.farmerId}/add-deduction',
        extra: farmer,
      );

      if (mounted) {
        await _load();
      }
    } catch (_) {
      _message('Unable to open Add Deduction.');
    } finally {
      if (mounted) {
        setState(() => _openingAction = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = ref.watch(farmerControllerProvider);

    return Material(color: background, child: _buildBody(controller));
  }

  Widget _buildBody(FarmerController controller) {
    if (controller.isLoadingDetails) {
      return const Center(child: CircularProgressIndicator(color: navy));
    }

    if (controller.detailsError != null) {
      return _errorView(controller.detailsError!);
    }

    final farmer = controller.selectedFarmer;

    if (farmer == null || farmer.farmerId != widget.farmerId) {
      return _errorView('Farmer details are unavailable.');
    }

    return RefreshIndicator(
      color: navy,
      onRefresh: _load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
        children: [
          _profileCard(farmer),
          const SizedBox(height: 12),
          _detailsCard(farmer),
          const SizedBox(height: 12),
          _summaryCards(farmer),
          const SizedBox(height: 12),
          _primaryButton(
            label: 'Record collection',
            onPressed: farmer.isActive && !_openingAction
                ? () => _recordCollection(farmer)
                : null,
          ),
          const SizedBox(height: 12),
          _secondaryButton(
            label: 'Add deduction',
            onPressed: farmer.isActive && !_openingAction
                ? () => _addDeduction(farmer)
                : null,
          ),
          if (_openingAction) ...[
            const SizedBox(height: 16),
            const Center(
              child: CircularProgressIndicator(color: navy, strokeWidth: 2),
            ),
          ],
          if (!farmer.isActive) ...[
            const SizedBox(height: 12),
            _informationPanel(
              'This farmer is inactive. New collections '
              'and deductions cannot be recorded.',
            ),
          ],
          if (farmer.monthlyCollectedWeightKg == null ||
              farmer.outstandingLoanBalance == null) ...[
            const SizedBox(height: 12),
            _informationPanel(
              'Some profile summary information is '
              'currently unavailable.',
            ),
          ],
        ],
      ),
    );
  }

  // ---------------- PROFILE CARD ----------------

  Widget _profileCard(Farmer farmer) {
    return _card(
      child: Column(
        children: [
          CircleAvatar(
            radius: 32,
            backgroundColor: avatarBackground,
            child: Text(
              farmer.initials,
              style: const TextStyle(
                fontSize: 20,
                color: navy,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            farmer.fullName,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: navy,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                farmer.farmerCode,
                style: const TextStyle(color: secondary, fontSize: 13),
              ),
              _statusBadge(farmer.isActive),
            ],
          ),
        ],
      ),
    );
  }

  Widget _statusBadge(bool active) {
    final color = active ? green : secondary;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(
        color: active ? lightGreen : const Color(0xFFEFF1F4),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(shape: BoxShape.circle, color: color),
          ),
          const SizedBox(width: 4),
          Text(
            active ? 'Active' : 'Inactive',
            style: TextStyle(
              fontSize: 11,
              color: color,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  // ---------------- DETAILS CARD ----------------

  Widget _detailsCard(Farmer farmer) {
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Details',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: dark,
            ),
          ),
          const SizedBox(height: 6),
          _detailRow('Phone', farmer.phoneNumber),
          _detailRow('Address', farmer.address),
          _detailRow('Collection area', farmer.collectionArea),
          _detailRow('Assigned collector', farmer.assignedCollectorName),
        ],
      ),
    );
  }

  Widget _detailRow(String label, String? value) {
    final display = value?.trim() ?? '';

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 5,
            child: Text(
              label,
              style: const TextStyle(fontSize: 13, color: secondary),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            flex: 6,
            child: Text(
              display.isEmpty ? '—' : display,
              textAlign: TextAlign.end,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: dark,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ---------------- SUMMARY CARDS ----------------

  Widget _summaryCards(Farmer farmer) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: _metricCard(
            title: 'This month',
            value: _formatWeight(farmer.monthlyCollectedWeightKg),
            color: dark,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _metricCard(
            title: 'Loan balance',
            value: _formatMoney(farmer.outstandingLoanBalance),
            color: (farmer.outstandingLoanBalance ?? 0) > 0 ? red : dark,
          ),
        ),
      ],
    );
  }

  Widget _metricCard({
    required String title,
    required String value,
    required Color color,
  }) {
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontSize: 12, color: secondary)),
          const SizedBox(height: 5),
          Text(
            value,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  // ---------------- SHARED WIDGETS ----------------

  Widget _card({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: border),
      ),
      child: child,
    );
  }

  Widget _primaryButton({
    required String label,
    required VoidCallback? onPressed,
  }) {
    return SizedBox(
      width: double.infinity,
      height: 48,
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: navy,
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
        child: Text(
          label,
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }

  Widget _secondaryButton({
    required String label,
    required VoidCallback? onPressed,
  }) {
    return SizedBox(
      width: double.infinity,
      height: 48,
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          backgroundColor: Colors.white,
          foregroundColor: navy,
          side: const BorderSide(color: navy),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
        child: Text(
          label,
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }

  Widget _informationPanel(String message) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFE8EDF9),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.info_outline, color: navy, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(color: navy, fontSize: 13, height: 1.4),
            ),
          ),
        ],
      ),
    );
  }

  Widget _errorView(String message) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, size: 40, color: red),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            _primaryButton(label: 'Retry', onPressed: _load),
          ],
        ),
      ),
    );
  }
}
