import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import '../../../shared/widgets/tea_ledger_confirm_dialog.dart';

import '../../../core/auth/auth_providers.dart';
import '../../../core/sync/sync_queue.dart';
import '../../../core/sync/sync_service.dart';
import '../../../core/sync/pending_operation.dart';

import '../collection_requests/collection_request_model.dart';
import '../dashboard/collector_today_provider.dart';

import 'collection_weight_input.dart';
import 'record_collection_repository.dart';
import 'collection_review_provider.dart';
import 'verify_collection_screen.dart';

import 'package:go_router/go_router.dart';

import '../../../core/api/api_endpoints.dart';

import '../collection_requests/collection_request_repository.dart';

import 'collection_recorded_screen.dart';

class RecordCollectionScreen extends ConsumerStatefulWidget {
  const RecordCollectionScreen({super.key, required this.request});

  final CollectionRequest request;

  @override
  ConsumerState<RecordCollectionScreen> createState() =>
      _RecordCollectionScreenState();
}

class _RecordCollectionScreenState
    extends ConsumerState<RecordCollectionScreen> {
  static const navy = Color(0xFF193358);
  static const background = Color(0xFFF5F7FA);
  static const secondary = Color(0xFF64748B);
  static const border = Color(0xFFE1E5EB);
  static const lightBlue = Color(0xFFE8EDF9);

  final _gross = TextEditingController();
  final _water = TextEditingController(text: '0.0');
  final _bag = TextEditingController(text: '0.0');
  final _other = TextEditingController(text: '0.0');

  final _formKey = GlobalKey<FormState>();

  DateTime _date = DateTime.now();

  bool _saving = false;
  bool _saved = false;
  bool _loadingSavedOperation = true;
  bool _isVerifying = false;
  CollectionWeightInput? _reviewWeights;
  DateTime? _reviewDate;
  PendingCollectionOperation? _savedOperation;

  bool _showRecorded = false;

  bool _serverVerified = false;

  bool _loadingNextRequest = false;

  double? _recordedNetWeight;

  DateTime? _recordedAt;

  String? _recordedSyncError;

  String? _error;
  String? _collectionId;
  late final SyncQueue _syncQueue;
  late final SyncService _syncService;
  StreamSubscription<List<ConnectivityResult>>? _connectivitySubscription;

  CollectionRequest get request => widget.request;

  CollectionWeightInput get _weights => CollectionWeightInput(
    grossWeight: double.tryParse(_gross.text) ?? double.nan,
    waterReduction: double.tryParse(_water.text) ?? double.nan,
    bagWeight: double.tryParse(_bag.text) ?? double.nan,
    otherReduction: double.tryParse(_other.text) ?? double.nan,
  );

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(collectionReviewProvider.notifier).state = false;
    });

    _collectionId = request.collectionId;
    final apiClient = ref.read(apiClientProvider);
    final collectorUserId = ref.read(authControllerProvider).user!.userId;
    _syncQueue = SyncQueue();
    _syncService = SyncService(
      dio: apiClient.dio,
      collectorUserId: collectorUserId,
      queue: _syncQueue,
    );
    unawaited(_loadSavedOperation());
    _connectivitySubscription = Connectivity().onConnectivityChanged.listen((
      states,
    ) {
      if (states.any((state) => state != ConnectivityResult.none)) {
        _syncPendingInBackground();
      }
    });

    // Do not use estimated quantity as measured gross weight.
    // The collector must enter the actual measured weight.

    for (final controller in [_gross, _water, _bag, _other]) {
      controller.addListener(_onWeightChanged);
    }
  }

  Future<void> _loadSavedOperation() async {
    final collectorUserId = ref.read(authControllerProvider).user!.userId;
    try {
      final operation = await _syncQueue.forRequest(
        collectorUserId: collectorUserId,
        requestId: request.id,
      );
      if (!mounted) return;
      if (operation != null) {
        _gross.text = operation.grossWeight.toString();
        _water.text = operation.waterReduction.toString();
        _bag.text = operation.bagWeight.toString();
        _other.text = operation.otherReduction.toString();
        _date = operation.collectedAt.toLocal();
      }
      setState(() {
        _savedOperation = operation;
        _saved = operation != null;
        _loadingSavedOperation = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = 'Could not check saved measurements: $error';
        _loadingSavedOperation = false;
      });
    }
  }

  void _onWeightChanged() {
    if (!mounted) return;

    setState(() {
      _error = null;
    });
  }

 Future<void> _syncPendingInBackground() async {
  if (_saving) return;

  try {
    await _syncService.syncPending();

    if (!mounted) return;

    await _loadSavedOperation();

    if (!mounted) return;

    ref.invalidate(collectorTodayProvider);

    if (!_showRecorded || _serverVerified) {
      return;
    }

    final operation = _savedOperation;

    if (operation == null ||
        operation.status != 'synced') {
      return;
    }

    final expectedWeight = _recordedNetWeight;

    if (expectedWeight == null) return;

    final serverRecord = await _getServerRecordedRequest(
      expectedWeight: expectedWeight,
    );

    if (!mounted || serverRecord == null) return;

    setState(() {
      _serverVerified = true;

      _recordedNetWeight =
          serverRecord.finalWeightKg ??
          _recordedNetWeight;

      _recordedAt =
          serverRecord.collectedAt ??
          _recordedAt;

      _recordedSyncError = null;
    });
  } catch (_) {
    // Keep the locally saved state until
    // server confirmation becomes available.
  }
}

  Future<void> _retrySavedOperation() async {
    Future<CollectionRequest?> _getServerRecordedRequest({
      required double expectedWeight,
    }) async {
      try {
        final apiClient = ref.read(apiClientProvider);

        final response = await apiClient.dio.get(
          ApiEndpoints.collectorCollectionRequests,
        );

        final rows = response.data;

        if (rows is! List) return null;

        for (final row in rows) {
          if (row is! Map) continue;

          if (row['id']?.toString() != request.id) {
            continue;
          }

          final latest = CollectionRequest.fromJson(
            Map<String, dynamic>.from(row),
          );

          if (latest.status != CollectionRequestStatus.collected) {
            return null;
          }

          if (latest.collectionId == null || latest.finalWeightKg == null) {
            return null;
          }

          final actualWeight = latest.finalWeightKg!;

          if (!actualWeight.isFinite || actualWeight <= 0) {
            return null;
          }

          // Compare weights using the existing
          // three-decimal-place precision.
          final actualGrams = (actualWeight * 1000).round();

          final expectedGrams = (expectedWeight * 1000).round();

          if (actualGrams != expectedGrams) {
            return null;
          }

          return latest;
        }

        return null;
      } catch (_) {
        // Never report a verified result when
        // server confirmation cannot be retrieved.
        return null;
      }
    }

    if (_saving || _savedOperation == null) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await _syncService.syncPending();
      await _loadSavedOperation();
      ref.invalidate(collectorTodayProvider);
    } catch (error) {
      if (mounted) setState(() => _error = 'Sync failed: $error');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  void dispose() {
    _gross.dispose();
    _water.dispose();
    _bag.dispose();
    _other.dispose();
    _connectivitySubscription?.cancel();

    super.dispose();
  }

  String _formatWeight(double value) {
    if (!value.isFinite) return '—';

    return value.toStringAsFixed(3).replaceFirst(RegExp(r'\.?0+$'), '');
  }

  String _formatDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');

    return '$day/$month/${date.year}';
  }

  Future<void> _selectDate() async {
    if (_saving || _collectionId != null) return;

    final now = DateTime.now();

    final selected = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: now,
      builder: (context, child) {
        return Theme(
          data: Theme.of(
            context,
          ).copyWith(colorScheme: const ColorScheme.light(primary: navy)),
          child: child!,
        );
      },
    );

    if (selected == null || !mounted) return;

    setState(() {
      _date = DateTime(
        selected.year,
        selected.month,
        selected.day,
        now.hour,
        now.minute,
        now.second,
      );
    });
  }

  void _reviewCollection() {
    if (_saving || _saved || _loadingSavedOperation || _isVerifying) return;
    if (_formKey.currentState?.validate() != true) return;
    final weights = _weights;
    final validationError = weights.validate();
    if (validationError != null) {
      setState(() => _error = validationError);
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _reviewWeights = weights;
      _reviewDate = _date;
      _isVerifying = true;
      _error = null;
    });
    ref.read(collectionReviewProvider.notifier).state = true;
  }

  void _editWeights() {
    if (_saving || _saved) return;
    setState(() {
      _isVerifying = false;
      _reviewWeights = null;
      _reviewDate = null;
      _error = null;
    });
    ref.read(collectionReviewProvider.notifier).state = false;
  }

  Future<void> _saveCollection() async {
    if (_saving || _saved || _loadingSavedOperation || !_isVerifying) {
      return;
    }

    final weights = _reviewWeights;
    final collectedAt = _reviewDate;

    if (weights == null || collectedAt == null) {
      setState(() {
        _error = 'Review the collection before saving.';
      });

      return;
    }

    final validationError = weights.validate();

    if (validationError != null) {
      setState(() {
        _error = validationError;
      });

      return;
    }

    final apiClient = ref.read(apiClientProvider);

    final user = ref.read(authControllerProvider).user;

    if (user == null) {
      setState(() {
        _error =
            'Your session has expired. '
            'Please log in again.';
      });

      return;
    }

    final collectorUserId = user.userId;

    final repository = RecordCollectionRepository(apiClient, collectorUserId);

    setState(() {
      _saving = true;
      _error = null;
    });

    PendingCollectionOperation? queuedOperation;

    try {
      // STEP 1:
      // Save measurements to the existing SQLite queue.

      queuedOperation = await _syncQueue.enqueue(
        collectorUserId: collectorUserId,
        requestId: request.id,
        collectedAt: collectedAt,
        grossWeight: weights.grossWeight,
        waterReduction: weights.waterReduction,
        bagWeight: weights.bagWeight,
        otherReduction: weights.otherReduction,
        requestNeedsAcceptance:
            request.status == CollectionRequestStatus.pending,
      );

      if (!mounted) return;

      // STEP 2:
      // Lock the measurements once persisted.

      setState(() {
        _saved = true;
        _savedOperation = queuedOperation;
      });

      // STEP 3:
      // Check connectivity and attempt synchronization.

      final connectivity = await Connectivity().checkConnectivity();

      final online = connectivity.any(
        (state) => state != ConnectivityResult.none,
      );

      if (online) {
        await _syncService.syncPending();
      }

      // STEP 4:
      // Retrieve the status of this specific operation.

      final latestOperation = await _syncQueue.forRequest(
        collectorUserId: collectorUserId,
        requestId: request.id,
      );

      if (!mounted) return;

      // STEP 5:
      // Confirm the result directly from the server.

      CollectionRequest? serverRecord;

      if (online && latestOperation?.status == 'synced') {
        serverRecord = await _getServerRecordedRequest(
          expectedWeight: weights.finalWeight,
        );
      }

      if (!mounted) return;

      // STEP 6:
      // Display the correct result screen.

      _openRecordedScreen(
        verified: serverRecord != null,
        netWeight: serverRecord?.finalWeightKg ?? weights.finalWeight,
        recordedAt: serverRecord?.collectedAt ?? collectedAt,
        syncError: serverRecord == null
            ? 'Server confirmation is still pending.'
            : null,
      );

      ref.invalidate(collectorTodayProvider);
    } catch (error) {
      if (!mounted) return;

      if (queuedOperation != null) {
        // Measurements already exist in SQLite.
        // Do not allow the collector to create another
        // operation for the same request.

        _openRecordedScreen(
          verified: false,
          netWeight: weights.finalWeight,
          recordedAt: collectedAt,
          syncError:
              'Measurements are saved locally. '
              'Server confirmation is not available.',
        );

        ref.invalidate(collectorTodayProvider);

        return;
      }

      setState(() {
        _error = repository.getErrorMessage(error);
      });
    } finally {
      if (mounted) {
        setState(() {
          _saving = false;
        });
      }
    }
  }

  void _openRecordedScreen({
    required bool verified,
    required double netWeight,
    required DateTime recordedAt,
    String? syncError,
  }) {
    if (!mounted) return;

    setState(() {
      _showRecorded = true;

      _serverVerified = verified;

      _recordedNetWeight = netWeight;

      _recordedAt = recordedAt;

      _recordedSyncError = syncError;

      _saved = true;

      _isVerifying = false;

      _reviewWeights = null;

      _reviewDate = null;

      _saving = false;
    });

    ref.read(collectionReviewProvider.notifier).state = false;
  }

  Future<void> _openNextRequest() async {
    if (_loadingNextRequest || _saving) return;

    setState(() {
      _loadingNextRequest = true;
    });

    try {
      final user = ref.read(authControllerProvider).user;

      if (user == null) {
        throw StateError('Your session has expired.');
      }

      final apiClient = ref.read(apiClientProvider);

      final repository = CollectionRequestRepository(apiClient, user.userId);

      final requests = await repository.getRequests(todayOnly: true);

      final candidates = requests.where((item) {
        if (item.id == request.id) return false;

        return item.status == CollectionRequestStatus.pending ||
            item.status == CollectionRequestStatus.accepted;
      }).toList();

      // Prioritize the oldest unfinished request.

      candidates.sort((a, b) => a.requestedAt.compareTo(b.requestedAt));

      CollectionRequest? nextRequest;

      for (final candidate in candidates) {
        final savedOperation = await _syncQueue.forRequest(
          collectorUserId: user.userId,
          requestId: candidate.id,
        );

        // Skip requests already recorded on this device,
        // including operations awaiting synchronization.

        if (savedOperation != null) {
          continue;
        }

        nextRequest = candidate;
        break;
      }

      if (!mounted) return;

      if (nextRequest == null) {
        showTeaLedgerMessage(
          context,
          'No more collection requests are available.',
          type: TeaLedgerMessageType.info,
        );

        _backToTodayList();

        return;
      }

      // Replace the current request using the existing
      // Record Collection route.

      _navigateToNextCollection(nextRequest);
    } catch (_) {
      if (!mounted) return;

      showTeaLedgerMessage(
        context,
        'Unable to load the next request. '
        'Please return to today’s collection list.',
        type: TeaLedgerMessageType.info,
      );
    } finally {
      if (mounted) {
        setState(() {
          _loadingNextRequest = false;
        });
      }
    }
  }

  void _backToTodayList() {
    if (!mounted) return;

    ref.invalidate(collectorTodayProvider);

    ref.read(collectionReviewProvider.notifier).state = false;

    context.go('/collector');
  }

  BoxDecoration _cardDecoration({Color color = Colors.white}) {
    return BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: border),
    );
  }

  @override
  Widget build(BuildContext context) {
    @override
Widget build(BuildContext context) {
  if (_showRecorded &&
      _recordedNetWeight != null &&
      _recordedAt != null) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop && !_loadingNextRequest) {
          _backToTodayList();
        }
      },
      child: CollectionRecordedScreen(
        farmerName: request.farmerName,

        netWeight: _recordedNetWeight!,

        recordedAt: _recordedAt!,

        isVerified: _serverVerified,

        isLoading: _loadingNextRequest,

        syncError: _recordedSyncError,

        onNextRequest: _openNextRequest,

        onBackToToday: _backToTodayList,
      ),
    );
  }

  // KEEP your existing Verify Collection condition.

  if (_isVerifying &&
      _reviewWeights != null &&
      _reviewDate != null) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop && !_saving) {
          _editWeights();
        }
      },
      child: VerifyCollectionScreen(
        request: request,
        weights: _reviewWeights!,
        collectedAt: _reviewDate!,
        isSaving: _saving,
        errorMessage: _error,
        onConfirm: _saveCollection,
        onEdit: _editWeights,
      ),
    );
  }

  // KEEP the remaining existing Material,
  // Form and ListView implementation.
    if (_isVerifying && _reviewWeights != null && _reviewDate != null) {
      return PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, result) {
          if (!didPop && !_saving) _editWeights();
        },
        child: VerifyCollectionScreen(
          request: request,
          weights: _reviewWeights!,
          collectedAt: _reviewDate!,
          isSaving: _saving,
          errorMessage: _error,
          onConfirm: _saveCollection,
          onEdit: _editWeights,
        ),
      );
    }
    return Material(
      color: background,
      child: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
          children: [
            if (_loadingSavedOperation)
              const LinearProgressIndicator(minHeight: 2),

            if (_savedOperation != null) ...[
              _buildSavedOperationNotice(),
              const SizedBox(height: 12),
            ],

            _buildFarmerCard(),

            const SizedBox(height: 12),

            _buildDateField(),

            const SizedBox(height: 12),

            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: _weightField(
                    label: 'Gross weight',
                    controller: _gross,
                    positive: true,
                  ),
                ),

                const SizedBox(width: 12),

                Expanded(
                  child: _weightField(
                    label: 'Water reduction',
                    controller: _water,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),

            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: _weightField(label: 'Bag weight', controller: _bag),
                ),

                const SizedBox(width: 12),

                Expanded(
                  child: _weightField(
                    label: 'Other reduction',
                    controller: _other,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),

            _buildWeightSummary(),

            if (_error != null) ...[const SizedBox(height: 12), _buildError()],

            const SizedBox(height: 12),

            _buildSaveButton(),

            const SizedBox(height: 12),

            _buildConnectionInformation(),
          ],
        ),
      ),
    );
  }

  Widget _buildSavedOperationNotice() {
    final operation = _savedOperation!;
    final synced = operation.status == 'synced';
    final foreground = synced
        ? const Color(0xFF28683A)
        : const Color(0xFF725000);
    final background = synced
        ? const Color(0xFFE5F4E8)
        : const Color(0xFFFFF1CC);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          Icon(
            synced ? Icons.cloud_done_outlined : Icons.cloud_upload_outlined,
            color: foreground,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  synced
                      ? 'This collection is synced. Saved weights are locked.'
                      : 'Measurements are saved and locked until sync completes.',
                  style: TextStyle(color: foreground, fontSize: 12),
                ),
                if (!synced && operation.lastError != null) ...[
                  const SizedBox(height: 3),
                  Text(
                    operation.lastError!,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: foreground, fontSize: 11),
                  ),
                ],
              ],
            ),
          ),
          if (!synced)
            TextButton(
              onPressed: _saving ? null : _retrySavedOperation,
              child: Text(_saving ? 'Syncing' : 'Retry'),
            ),
        ],
      ),
    );
  }

  Widget _buildFarmerCard() {
    final farmerCode = request.farmerCode.startsWith('#')
        ? request.farmerCode
        : '#${request.farmerCode}';

    final bags = request.numberOfBags == null
        ? 'Bags —'
        : '${request.numberOfBags} bags';

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: _cardDecoration(),
      child: Row(
        children: [
          CircleAvatar(
            radius: 22,
            backgroundColor: const Color(0xFFD8E4FC),
            child: Text(
              request.initials,
              style: const TextStyle(color: navy, fontWeight: FontWeight.w600),
            ),
          ),

          const SizedBox(width: 12),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  request.farmerName,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),

                const SizedBox(height: 4),

                Text(
                  '$farmerCode · Est. '
                  '${_formatWeight(request.estimatedQuantityKg)}'
                  ' kg · $bags',
                  style: const TextStyle(
                    fontSize: 11,
                    color: secondary,
                    fontFamily: 'monospace',
                  ),
                ),
              ],
            ),
          ),

          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF1D8),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              _collectionId != null ? 'Unverified' : request.status.displayName,
              style: const TextStyle(fontSize: 11, color: Color(0xFFA65D08)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDateField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Collection date',
          style: TextStyle(fontSize: 12, color: secondary),
        ),

        const SizedBox(height: 6),

        Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          child: InkWell(
            onTap: _loadingSavedOperation || _saving || _saved
                ? null
                : _selectDate,
            borderRadius: BorderRadius.circular(10),
            child: Container(
              height: 48,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: _cardDecoration(),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      _formatDate(_date),
                      style: const TextStyle(fontSize: 15),
                    ),
                  ),

                  const Text(
                    'DATE',
                    style: TextStyle(
                      color: secondary,
                      fontSize: 11,
                      fontFamily: 'monospace',
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _weightField({
    required String label,
    required TextEditingController controller,
    bool positive = false,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 12, color: secondary)),

        const SizedBox(height: 6),

        TextFormField(
          controller: controller,
          enabled: !_loadingSavedOperation && !_saving && !_saved,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [
            TextInputFormatter.withFunction((oldValue, newValue) {
              final valid = RegExp(
                r'^\d{0,7}(\.\d{0,3})?$',
              ).hasMatch(newValue.text);

              return valid ? newValue : oldValue;
            }),
          ],
          style: const TextStyle(fontSize: 15),
          decoration: InputDecoration(
            hintText: '0.0',
            filled: true,
            fillColor: Colors.white,
            suffixText: 'kg',
            suffixStyle: const TextStyle(fontSize: 12, color: secondary),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 14,
            ),
            border: _inputBorder(border),
            enabledBorder: _inputBorder(border),
            focusedBorder: _inputBorder(navy),
            disabledBorder: _inputBorder(border),
          ),
          validator: (value) {
            final number = double.tryParse(value ?? '');

            if (number == null || !number.isFinite) {
              return 'Required';
            }

            if (number < 0) return 'Invalid weight';

            if (positive && number <= 0) {
              return 'Must exceed zero';
            }

            if (number > 1000000) {
              return 'Weight too large';
            }

            return null;
          },
        ),
      ],
    );
  }

  OutlineInputBorder _inputBorder(Color color) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: BorderSide(color: color),
    );
  }

  Widget _buildWeightSummary() {
    final weights = _weights;

    final valid = weights.validate() == null;

    final gross = _formatWeight(weights.grossWeight);
    final water = _formatWeight(weights.waterReduction);
    final bag = _formatWeight(weights.bagWeight);
    final other = _formatWeight(weights.otherReduction);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: lightBlue,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'FINAL WEIGHT = GROSS - WATER - BAG - OTHER',
            style: TextStyle(
              color: secondary,
              fontSize: 10,
              fontFamily: 'monospace',
            ),
          ),

          const SizedBox(height: 8),

          Text(
            '$gross - $water - $bag - $other',
            style: const TextStyle(
              color: navy,
              fontSize: 14,
              fontFamily: 'monospace',
            ),
          ),

          const SizedBox(height: 10),

          Row(
            children: [
              const Expanded(
                child: Text(
                  'Final weight',
                  style: TextStyle(
                    color: navy,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),

              Text(
                valid ? '${_formatWeight(weights.finalWeight)} kg' : '— kg',
                style: const TextStyle(
                  color: navy,
                  fontSize: 28,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSaveButton() {
    return SizedBox(
      height: 48,
      child: ElevatedButton(
        onPressed: _loadingSavedOperation || _saving || _saved
            ? null
            : _reviewCollection,
        style: ElevatedButton.styleFrom(
          backgroundColor: navy,
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
        child: const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.check, size: 19),

            SizedBox(width: 8),

            Text(
              'Review collection',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildError() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFFDE4E1),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        _error!,
        style: const TextStyle(color: Color(0xFFB42318), fontSize: 13),
      ),
    );
  }

  Widget _buildConnectionInformation() {
    return const Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(Icons.schedule, size: 16, color: secondary),

        SizedBox(width: 8),

        Expanded(
          child: Text(
            'Measurements save on this device and sync when '
            'a connection is available. Accepted requests are required.',
            style: TextStyle(fontSize: 12, color: secondary),
          ),
        ),
      ],
    );
  }
}
