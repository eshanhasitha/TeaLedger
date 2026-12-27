import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart' show ChangeNotifierProvider;

import '../../../core/auth/auth_providers.dart';
import 'collection_request_model.dart';
import 'collection_request_repository.dart';

final collectionRequestRepositoryProvider =
    Provider<CollectionRequestRepository>((ref) {
      final userId = ref.read(authControllerProvider).user?.userId ?? '';
      return CollectionRequestRepository(ref.read(apiClientProvider), userId);
    });

final collectionRequestControllerProvider =
    ChangeNotifierProvider<CollectionRequestController>((ref) {
      return CollectionRequestController(
        ref.read(collectionRequestRepositoryProvider),
      );
    });

class CollectionRequestController extends ChangeNotifier {
  CollectionRequestController(this._repository);

  final CollectionRequestRepository _repository;

  List<CollectionRequest> _requests = [];
  CollectionRequestStatus? _selectedStatus;

  bool _isLoading = false;
  String? _errorMessage;
  String? _successMessage;
  String? _processingRequestId;

  List<CollectionRequest> get requests => List.unmodifiable(_requests);
  CollectionRequestStatus? get selectedStatus => _selectedStatus;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  String? get successMessage => _successMessage;
  String? get processingRequestId => _processingRequestId;

  int get pendingCount => _requests
      .where((request) => request.status == CollectionRequestStatus.pending)
      .length;

  Future<void> loadRequests({CollectionRequestStatus? status}) async {
    _selectedStatus = status;
    _isLoading = true;
    _errorMessage = null;
    _successMessage = null;
    notifyListeners();

    try {
      _requests = await _repository.getRequests(status: status);
    } catch (error) {
      _errorMessage = _repository.getErrorMessage(error);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> decideRequest({
    required CollectionRequest request,
    required bool accept,
    String? note,
  }) async {
    if (_processingRequestId != null) return false;

    if (request.status != CollectionRequestStatus.pending) {
      _errorMessage = 'Only pending requests can be processed.';
      notifyListeners();
      return false;
    }

    _processingRequestId = request.id;
    _errorMessage = null;
    _successMessage = null;
    notifyListeners();

    try {
      final updated = await _repository.decideRequest(
        requestId: request.id,
        decision: accept ? 'accept' : 'reject',
        note: note,
      );

      // Replace the old item with the server response.
      _requests = _requests
          .map((item) => item.id == updated.id ? updated : item)
          .toList();

      // When a status filter is active, remove the item if it no longer
      // belongs in the filtered result.
      if (_selectedStatus != null && updated.status != _selectedStatus) {
        _requests = _requests.where((item) => item.id != updated.id).toList();
      }

      _successMessage = accept
          ? 'Request accepted successfully.'
          : 'Request rejected successfully.';

      return true;
    } catch (error) {
      _errorMessage = _repository.getErrorMessage(error);
      return false;
    } finally {
      _processingRequestId = null;
      notifyListeners();
    }
  }

  void clearMessages() {
    _errorMessage = null;
    _successMessage = null;
    notifyListeners();
  }
}
