import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/auth/auth_providers.dart';
import '../../../core/sync/pending_operation.dart';
import '../../../core/sync/sync_queue.dart';
import '../../../core/sync/sync_service.dart';
import '../collection_requests/collection_request_repository.dart';

class SyncStatusScreen extends ConsumerStatefulWidget {
  const SyncStatusScreen({super.key});

  @override
  ConsumerState<SyncStatusScreen> createState() => _SyncStatusScreenState();
}

class _SyncStatusScreenState extends ConsumerState<SyncStatusScreen> {
  List<PendingCollectionOperation> _operations = [];
  Map<String, String> _farmerNames = {};
  bool _loading = true;
  bool _syncing = false;
  String? _message;
  StreamSubscription<void>? _queueSubscription;

  String get _userId => ref.read(authControllerProvider).user!.userId;

  @override
  void initState() {
    super.initState();
    _queueSubscription = SyncQueue.changes.listen((_) => _load());
    _load();
  }

  @override
  void dispose() {
    _queueSubscription?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    if (mounted) setState(() => _loading = true);
    final queue = SyncQueue();
    try {
      final operations = await queue.all(_userId);
      final cachedRequests = await CollectionRequestRepository(
        ref.read(apiClientProvider),
        _userId,
      ).getCachedRequests();
      if (!mounted) return;
      setState(() {
        _operations = operations;
        _farmerNames = {
          for (final request in cachedRequests) request.id: request.farmerName,
        };
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _message = 'Could not load local sync history: $error';
        _loading = false;
      });
    }
  }

  Future<void> _syncNow() async {
    final connectivity = await Connectivity().checkConnectivity();
    if (connectivity.every((result) => result == ConnectivityResult.none)) {
      setState(
        () => _message =
            'You are offline. Saved items will sync when you reconnect.',
      );
      return;
    }
    setState(() {
      _syncing = true;
      _message = null;
    });
    try {
      final result = await SyncService(
        dio: ref.read(apiClientProvider).dio,
        collectorUserId: _userId,
      ).syncPending();
      await _load();
      if (mounted) {
        setState(() {
          _message = result.pending == 0
              ? '${result.synced} item(s) synced.'
              : '${result.synced} synced; ${result.pending} still pending.';
        });
      }
    } catch (error) {
      if (mounted) setState(() => _message = 'Sync failed: $error');
    } finally {
      if (mounted) setState(() => _syncing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final pending = _operations.where((item) => item.status != 'synced').length;
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        title: const Text('Sync status'),
        actions: [
          IconButton(
            onPressed: _load,
            tooltip: 'Refresh',
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (_message != null)
                  Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEAF0FA),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(_message!),
                  ),
                Text(
                  '$pending waiting to sync · ${_operations.length - pending} synced',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 12),
                if (_operations.isEmpty)
                  const Padding(
                    padding: EdgeInsets.only(top: 50),
                    child: Center(
                      child: Text('No collection sync history yet.'),
                    ),
                  )
                else
                  ..._operations.map(_operationCard),
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: _syncing || pending == 0 ? null : _syncNow,
                  icon: _syncing
                      ? const SizedBox.square(
                          dimension: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.sync),
                  label: Text(_syncing ? 'Syncing…' : 'Sync now'),
                ),
              ],
            ),
    );
  }

  Widget _operationCard(PendingCollectionOperation operation) {
    final synced = operation.status == 'synced';
    final failed = operation.status == 'failed';
    final color = synced
        ? const Color(0xFF28683A)
        : failed
        ? const Color(0xFFB42318)
        : const Color(0xFF9A6700);
    final label = synced
        ? 'Synced'
        : failed
        ? 'Failed'
        : 'Pending sync';
    final farmer = _farmerNames[operation.requestId];
    final date = operation.collectedAt.toLocal();
    final dateLabel =
        '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/${date.year}';
    final finalWeight =
        operation.grossWeight -
        operation.waterReduction -
        operation.bagWeight -
        operation.otherReduction;

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    farmer?.isNotEmpty == true ? farmer! : 'Collection request',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
                Chip(
                  label: Text(label),
                  labelStyle: TextStyle(color: color, fontSize: 11),
                  backgroundColor: color.withValues(alpha: 0.1),
                  visualDensity: VisualDensity.compact,
                ),
              ],
            ),
            Text(
              '$dateLabel · Final weight ${finalWeight.toStringAsFixed(3)} kg',
            ),
            if (failed && operation.lastError != null) ...[
              const SizedBox(height: 6),
              Text(
                operation.lastError!,
                style: const TextStyle(color: Color(0xFFB42318), fontSize: 12),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
