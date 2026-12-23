
import 'package:dio/dio.dart';

import '../../../core/api/api_client.dart';
import '../../../core/api/api_endpoints.dart';
import 'collection_request_model.dart';

class CollectionRequestRepository {
  CollectionRequestRepository(this._apiClient);

  final ApiClient _apiClient;

  Future<List<CollectionRequest>> getRequests({
    CollectionRequestStatus? status,
    bool todayOnly = false,
  }) async {
    final response = await _apiClient.dio.get(
      ApiEndpoints.collectorCollectionRequests,
      queryParameters: {
        if (status != null)
          'status': status.apiValue,

        if (todayOnly)
          'todayOnly': true,
      },
    );

    final data = response.data;

    if (data is! List) {
      throw const FormatException(
        'Unexpected collection request response.',
      );
    }

    return data.map((item) {
      return CollectionRequest.fromJson(
        Map<String, dynamic>.from(item as Map),
      );
    }).toList();
  }

  Future<CollectionRequest> decideRequest({
    required String requestId,
    required String decision,
    String? note,
  }) async {
    final response = await _apiClient.dio.patch(
      ApiEndpoints.decideCollectionRequest(requestId),
      data: {
        'decision': decision,
        'note': note?.trim().isEmpty == true ? null : note?.trim(),
      },
    );

    return CollectionRequest.fromJson(
      Map<String, dynamic>.from(response.data as Map),
    );
  }

  String getErrorMessage(Object error) {
    if (error is DioException) {
      final data = error.response?.data;

      if (data is Map && data['message'] != null) {
        return data['message'].toString();
      }

      switch (error.response?.statusCode) {
        case 400:
          return 'The request decision is invalid.';
        case 401:
          return 'Your session has expired. Please log in again.';
        case 403:
          return 'You are not allowed to manage this request.';
        case 404:
          return 'The collection request was not found.';
        case 409:
          return 'This request has already been processed. Refresh the list.';
        case 500:
          return 'Server error. Please try again later.';
      }

      if (error.type == DioExceptionType.connectionTimeout ||
          error.type == DioExceptionType.connectionError) {
        return 'Cannot connect to TeaLedger. Check your internet connection.';
      }
    }

    if (error is FormatException) {
      return error.message;
    }

    return 'Something went wrong. Please try again.';
  }
}
