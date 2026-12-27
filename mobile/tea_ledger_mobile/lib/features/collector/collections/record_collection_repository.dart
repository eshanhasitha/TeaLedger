import 'package:dio/dio.dart';

import '../../../core/api/api_client.dart';
import '../../../core/api/api_endpoints.dart';

import '../collection_requests/collection_request_model.dart';
import '../collection_requests/collection_request_repository.dart';

import 'collection_weight_input.dart';

class RecordCollectionRepository {
  RecordCollectionRepository(this._apiClient, this.collectorUserId);

  final ApiClient _apiClient;
  final String collectorUserId;

  CollectionRequestRepository get _requests =>
      CollectionRequestRepository(_apiClient, collectorUserId);

  Future<void> ensureAccepted(CollectionRequest request) async {
    if (request.status == CollectionRequestStatus.pending) {
      await _requests.decideRequest(requestId: request.id, decision: 'accept');
      return;
    }
    if (request.status != CollectionRequestStatus.accepted) {
      throw StateError('Only accepted requests can be collected.');
    }
  }

  Future<CollectionRequest> getLatestRequest(String requestId) async {
    final requests = await _requests.getRequests();

    for (final request in requests) {
      if (request.id == requestId) {
        return request;
      }
    }

    throw StateError('Collection request is no longer available.');
  }

  Future<String> createOrResumeCollection({
    required String requestId,
    required DateTime collectedAt,
  }) async {
    var request = await getLatestRequest(requestId);

    // Resume a collection that has already been created.
    if (request.collectionId != null) {
      return request.collectionId!;
    }

    // The backend only permits accepted requests.
    if (request.status == CollectionRequestStatus.pending) {
      request = await _requests.decideRequest(
        requestId: request.id,
        decision: 'accept',
      );
    }

    if (request.status != CollectionRequestStatus.accepted) {
      throw StateError('This request cannot be collected.');
    }

    try {
      final response = await _apiClient.dio.post(
        ApiEndpoints.createCollection,
        data: {
          'requestId': requestId,
          'collectedAt': collectedAt.toUtc().toIso8601String(),
        },
      );

      final data = response.data;

      if (data is! Map || data['id'] == null) {
        throw const FormatException('Invalid collection response.');
      }

      return data['id'].toString();
    } on DioException catch (error) {
      // A timeout or conflict can occur after creation.
      // Check the server before attempting another POST.
      if (error.response?.statusCode == 409 || error.response == null) {
        try {
          final latest = await getLatestRequest(requestId);

          if (latest.collectionId != null) {
            return latest.collectionId!;
          }
        } catch (_) {
          // Preserve the original error.
        }
      }

      rethrow;
    }
  }

  Future<Map<String, dynamic>> verifyWeight({
    required String collectionId,
    required CollectionWeightInput weights,
  }) async {
    final validationError = weights.validate();

    if (validationError != null) {
      throw ArgumentError(validationError);
    }

    final response = await _apiClient.dio.post(
      ApiEndpoints.verifyCollectionWeight(collectionId),
      data: weights.toJson(),
    );

    if (response.data is! Map) {
      throw const FormatException('Invalid passbook response.');
    }

    return Map<String, dynamic>.from(response.data as Map);
  }

  String getErrorMessage(Object error) {
    if (error is DioException) {
      final data = error.response?.data;

      if (data is Map && data['message'] != null) {
        return data['message'].toString();
      }

      switch (error.response?.statusCode) {
        case 400:
          return 'Invalid collection weight or date.';
        case 401:
          return 'Session expired. Please log in again.';
        case 403:
          return 'You cannot manage this collection.';
        case 404:
          return 'Collection was not found.';
        case 409:
          return 'Collection has already been processed. '
              'Refresh the collection list.';
      }

      if (error.response == null) {
        return 'Connection unavailable. '
            'Check your internet connection and retry.';
      }
    }

    if (error is StateError) {
      return error.message;
    }

    if (error is ArgumentError) {
      return error.message.toString();
    }

    return 'Unable to save collection. Please try again.';
  }
}
