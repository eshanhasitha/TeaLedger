import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart' show ChangeNotifierProvider;

import '../../../core/auth/auth_providers.dart';
import 'collection_request_model.dart';
import 'collection_request_repository.dart';

final collectionRequestRepositoryProvider =
    Provider<CollectionRequestRepository>((ref) {
      // Only follow the signed-in collector. Other auth changes, such as the
      // loading state while logging out, must not reset an open screen.
      final userId = ref.watch(
        authControllerProvider.select((auth) => auth.user?.userId ?? ''),
      );

      return CollectionRequestRepository(ref.watch(apiClientProvider), userId);
    });

final collectionRequestControllerProvider =
    ChangeNotifierProvider.autoDispose<CollectionRequestController>((ref) {
      return CollectionRequestController(
        ref.watch(collectionRequestRepositoryProvider),
      );
    });

class CollectionRequestController extends ChangeNotifier {
  CollectionRequestController(this._repository);

  final CollectionRequestRepository _repository;

  // Every request of the collector. The status filter is applied on top of it,
  // so the counts stay correct whichever filter is selected.
  List<CollectionRequest> _allRequests = [];

  CollectionRequestStatus? _selectedStatus = CollectionRequestStatus.pending;

  bool _isLoading = false;
  bool _disposed = false;

  String? _errorMessage;
  String? _successMessage;
  String? _processingRequestId;

  List<CollectionRequest> get requests => List.unmodifiable(
    _selectedStatus == null
        ? _allRequests
        : _allRequests.where((request) => request.status == _selectedStatus),
  );

  CollectionRequestStatus? get selectedStatus => _selectedStatus;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  String? get successMessage => _successMessage;
  String? get processingRequestId => _processingRequestId;
  bool get isProcessing => _processingRequestId != null;

  int get totalCount => _allRequests.length;

  int get pendingCount => _allRequests
      .where((request) => request.status == CollectionRequestStatus.pending)
      .length;

  // Looks at every request, because a request leaves the filtered list as soon
  // as its status changes.
  CollectionRequest? findRequestById(String id) {
    for (final request in _allRequests) {
      if (request.id == id) return request;
    }

    return null;
  }

  void _notify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  void setFilter(CollectionRequestStatus? status) {
    _selectedStatus = status;
    _notify();
  }

  Future<void> refresh() async {
    // A refresh must not overwrite a decision that is still being saved.
    if (_disposed || _isLoading || isProcessing) return;

    _isLoading = true;
    _errorMessage = null;
    _successMessage = null;
    _notify();

    try {
      final result = await _repository.getRequests();

      // Newest requests first.
      _allRequests = [...result]
        ..sort((a, b) => b.requestedAt.compareTo(a.requestedAt));
    } catch (error) {
      _errorMessage = _repository.getErrorMessage(error);
    } finally {
      _isLoading = false;
      _notify();
    }
  }

  Future<bool> decideRequest({
    required CollectionRequest request,
    required bool accept,
    String? note,
  }) async {
    if (_disposed || _isLoading || isProcessing) return false;

    final stillPending = _allRequests.any(
      (item) =>
          item.id == request.id &&
          item.status == CollectionRequestStatus.pending,
    );

    if (!stillPending) {
      _errorMessage = 'Only pending requests can be processed.';
      _notify();
      return false;
    }

    _processingRequestId = request.id;
    _errorMessage = null;
    _successMessage = null;
    _notify();

    try {
      final updated = await _repository.decideRequest(
        requestId: request.id,
        decision: accept ? 'accept' : 'reject',
        note: note,
      );

      // Replace the old item with the server response.
      _allRequests = _allRequests
          .map((item) => item.id == updated.id ? updated : item)
          .toList();

      _successMessage = accept
          ? 'Request accepted successfully.'
          : 'Request rejected successfully.';

      return true;
    } catch (error) {
      _errorMessage = _repository.getErrorMessage(error);
      return false;
    } finally {
      _processingRequestId = null;
      _notify();
    }
  }

  void clearMessages() {
    _errorMessage = null;
    _successMessage = null;
    _notify();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
