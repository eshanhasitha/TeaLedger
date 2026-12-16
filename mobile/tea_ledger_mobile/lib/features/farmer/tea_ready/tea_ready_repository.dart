import 'package:dio/dio.dart';

import '../../../core/api/api_client.dart';
import '../../../core/api/api_endpoints.dart';
import 'tea_ready_model.dart';

class TeaReadyRepository {
  TeaReadyRepository(this._apiClient);

  final ApiClient _apiClient;

  Future<TeaReadyRequest> createRequest({
    required double estimatedQuantityKg,
    required int numberOfBags,
  }) async {
    final response = await _apiClient.dio.post(
      ApiEndpoints.createTeaReadyRequest,

      data: {
        'estimatedQuantityKg': estimatedQuantityKg,
        'numberOfBags': numberOfBags,
      },
    );

    return TeaReadyRequest.fromJson(
      Map<String, dynamic>.from(response.data as Map),
    );
  }

  Future<List<TeaReadyRequest>> getMyRequests({
    CancelToken? cancelToken,
  }) async {
    final response = await _apiClient.dio.get(
      ApiEndpoints.myTeaReadyRequests,
      cancelToken: cancelToken,
    );

    if (response.data is! List) {
      throw const FormatException('Invalid collection request response.');
    }

    final requests = (response.data as List)
        .map(
          (item) =>
              TeaReadyRequest.fromJson(Map<String, dynamic>.from(item as Map)),
        )
        .toList();

    requests.sort((a, b) => b.requestedAt.compareTo(a.requestedAt));

    return requests;
  }

  String getErrorMessage(Object error) {
    if (error is DioException) {
      final data = error.response?.data;

      if (data is Map && data['message'] != null) {
        return data['message'].toString();
      }

      switch (error.response?.statusCode) {
        case 400:
          return 'Please check your quantity and bag count.';

        case 401:
          return 'Your session has expired.';

        case 403:
          return 'You cannot access this feature.';

        case 409:
          return 'You already have an active request.';

        case 500:
          return 'Server error. Refresh before trying again.';
      }

      return 'Connection failed. Check your internet '
          'connection and refresh before retrying.';
    }

    return 'Unable to process your request.';
  }
}
