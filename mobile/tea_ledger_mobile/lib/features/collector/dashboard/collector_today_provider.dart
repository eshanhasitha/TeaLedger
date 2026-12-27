import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/auth/auth_providers.dart';
import '../../../core/sync/sync_service.dart';

import '../collection_requests/collection_request_model.dart';
import '../collection_requests/collection_request_repository.dart';

enum TodayCollectionFilter { pending, collected, notCollected }

class CollectorTodayData {
  const CollectorTodayData({required this.requests});

  final List<CollectionRequest> requests;

  List<CollectionRequest> get pending =>
      requests.where((item) => item.isPending).toList();

  List<CollectionRequest> get collected =>
      requests.where((item) => item.isCollected).toList();

  List<CollectionRequest> get notCollected =>
      requests.where((item) => item.isNotCollected).toList();

  int get pendingCount => pending.length;

  int get collectedCount => collected.length;

  int get notCollectedCount => notCollected.length;

  List<CollectionRequest> filtered(TodayCollectionFilter filter) {
    switch (filter) {
      case TodayCollectionFilter.pending:
        return pending;

      case TodayCollectionFilter.collected:
        return collected;

      case TodayCollectionFilter.notCollected:
        return notCollected;
    }
  }
}

final collectorTodayProvider = FutureProvider.autoDispose<CollectorTodayData>((
  ref,
) async {
  final auth = ref.watch(authControllerProvider);

  if (!auth.isAuthenticated || !auth.isCollector) {
    throw StateError('Collector authentication required.');
  }

  final repository = CollectionRequestRepository(
    ref.watch(apiClientProvider),
    auth.user!.userId,
  );

  final sync = SyncService(
    dio: ref.read(apiClientProvider).dio,
    collectorUserId: auth.user!.userId,
  );
  final connectivity = await Connectivity().checkConnectivity();
  if (connectivity.any((result) => result != ConnectivityResult.none)) {
    try {
      await sync.syncPending();
    } catch (_) {
      // Offline operations remain persisted for the next dashboard refresh.
    }
  }

  final requests = await repository.getRequests(todayOnly: true);

  return CollectorTodayData(requests: requests);
});
