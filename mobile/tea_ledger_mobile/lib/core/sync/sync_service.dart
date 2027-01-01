import 'package:dio/dio.dart';

import '../api/api_endpoints.dart';
import 'pending_operation.dart';
import 'sync_queue.dart';

class OfflineSyncResult {
  const OfflineSyncResult({required this.synced, required this.pending});

  final int synced;
  final int pending;
}

class SyncService {
  static final Set<String> _activeCollectors = <String>{};

  SyncService({
    required this.dio,
    required this.collectorUserId,
    SyncQueue? queue,
  }) : _queue = queue ?? SyncQueue();

  final Dio dio;
  final String collectorUserId;
  final SyncQueue _queue;

  Future<OfflineSyncResult> syncPending() async {
    if (!_activeCollectors.add(collectorUserId)) {
      return OfflineSyncResult(
        synced: 0,
        pending: (await _queue.pending(collectorUserId)).length,
      );
    }

    var synced = 0;
    try {
      final operations = await _queue.pending(collectorUserId);
      for (final operation in operations) {
        try {
          if (operation.requestNeedsAcceptance) {
            await _acceptRequest(operation.requestId);
          }
          final response = await dio.post(
            ApiEndpoints.syncOfflineCollections,
            data: {
              'collections': [operation.toCreateSyncJson()],
            },
          );
          final body = response.data;
          final results = body is Map ? body['results'] : null;
          if (results is! List || results.isEmpty || results.first is! Map) {
            throw const FormatException('Invalid collection sync response.');
          }
          final result = Map<String, dynamic>.from(results.first as Map);
          if (result['clientOperationId']?.toString() !=
              operation.clientOperationId) {
            throw const FormatException(
              'The server response did not match the saved operation ID.',
            );
          }

          final collectionId = result['collectionId']?.toString();
          if (result['status'] != 'Synced' || collectionId == null) {
            throw StateError(
              result['message']?.toString() ?? 'Collection sync was rejected.',
            );
          }

          // Sync returns Synced only after the server has verified the exact
          // submitted measurements and saved the passbook and ledger entries.
          await _queue.markSynced(operation.clientOperationId);
          synced++;
        } catch (error) {
          await _queue.failed(
            operation.clientOperationId,
            _describeError(error),
          );
        }
      }
      return OfflineSyncResult(
        synced: synced,
        pending: (await _queue.pending(collectorUserId)).length,
      );
    } finally {
      _activeCollectors.remove(collectorUserId);
    }
  }

  Future<List<PendingCollectionOperation>> pending() =>
      _queue.pending(collectorUserId);

  Future<void> _acceptRequest(String requestId) async {
    try {
      await dio.patch(
        ApiEndpoints.decideCollectionRequest(requestId),
        data: {'decision': 'accept'},
      );
    } on DioException catch (error) {
      if (error.response?.statusCode != 409) rethrow;
      final response = await dio.get(ApiEndpoints.collectorCollectionRequests);
      final rows = response.data;
      if (rows is! List) rethrow;
      for (final raw in rows) {
        if (raw is! Map || raw['id'].toString() != requestId) continue;
        final status = raw['status'];
        final accepted =
            status == 1 || status?.toString().toLowerCase() == 'accepted';
        final alreadyCollected =
            status == 5 || status?.toString().toLowerCase() == 'collected';
        if (accepted || alreadyCollected) return;
      }
      rethrow;
    }
  }

  String _describeError(Object error) {
    if (error is DioException) {
      final status = error.response?.statusCode;
      final body = error.response?.data;
      if (body is Map) {
        final message = body['message'] ?? body['title'];
        if (message != null) return 'HTTP $status: $message';
        final errors = body['errors'];
        if (errors is Map) {
          final details = errors.entries
              .map((entry) => '${entry.key}: ${entry.value}')
              .join('; ');
          return 'HTTP $status: $details';
        }
      }
      if (status != null) {
        return 'HTTP $status: ${error.message ?? 'Request failed.'}';
      }
      return error.message ?? 'Connection failed.';
    }
    return error.toString();
  }
}
