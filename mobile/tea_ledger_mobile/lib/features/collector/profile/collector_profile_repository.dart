
import 'package:dio/dio.dart';

import '../../../../core/api/api_client.dart';
import '../../../../core/api/api_endpoints.dart';
import 'collector_profile_model.dart';

class CollectorProfileRepository {
  CollectorProfileRepository(this._apiClient);

  final ApiClient _apiClient;

  Future<CollectorProfile> getMyProfile() async {
    final response = await _apiClient.dio.get(
      ApiEndpoints.collectorProfile,
    );

    return CollectorProfile.fromJson(
      Map<String, dynamic>.from(response.data as Map),
    );
  }

  Future<CollectorProfile> updateMyProfile({
    required String fullName,
    required String phoneNumber,
    String? area,
  }) async {
    final request = UpdateCollectorProfileRequest(
      fullName: fullName,
      phoneNumber: phoneNumber,
      area: area,
    );

    final response = await _apiClient.dio.put(
      ApiEndpoints.collectorProfile,
      data: request.toJson(),
    );

    return CollectorProfile.fromJson(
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
          return 'Please check the information you entered.';
        case 401:
          return 'Your session has expired. Please log in again.';
        case 403:
          return 'You do not have permission to perform this action.';
        case 404:
          return 'Collector profile was not found.';
        case 409:
          return 'This phone number is already registered.';
        case 500:
          return 'Server error. Please try again later.';
      }

      if (error.type == DioExceptionType.connectionTimeout ||
          error.type == DioExceptionType.connectionError) {
        return 'Cannot connect to TeaLedger server.';
      }
    }

    return 'Something went wrong. Please try again.';
  }
}
