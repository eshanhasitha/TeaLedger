import 'package:dio/dio.dart';

import '../../../core/api/api_client.dart';
import '../../../core/api/api_endpoints.dart';
import 'farmer_model.dart';

class FarmerRepository {
  FarmerRepository(this._apiClient);

  final ApiClient _apiClient;

  Future<FarmerListResponse> getFarmers({
    int page = 1,
    int pageSize = 20,
    String? search,
    bool? isActive,
  }) async {
    final response = await _apiClient.dio.get(
      ApiEndpoints.collectorFarmers,
      queryParameters: {
        'page': page,
        'pageSize': pageSize,
        if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
        'isActive': ?isActive,
      },
    );

    if (response.data is! Map) {
      throw const FormatException('Invalid farmer list response.');
    }

    return FarmerListResponse.fromJson(
      Map<String, dynamic>.from(response.data as Map),
    );
  }

  Future<Farmer> createFarmer({
    required String fullName,
    required String phoneNumber,
    required String password,
    required String confirmPassword,
    required String farmerCode,
    required String address,
    required double farmSizeHectares,
  }) async {
    final response = await _apiClient.dio.post(
      ApiEndpoints.collectorFarmerAccounts,
      data: {
        'fullName': fullName.trim(),
        'phoneNumber': phoneNumber.trim(),
        'password': password,
        'confirmPassword': confirmPassword,
        'farmerCode': farmerCode.trim(),
        'address': address.trim(),
        'farmSizeHectares': farmSizeHectares,
      },
    );

    if (response.data is! Map) {
      throw const FormatException('Invalid farmer account creation response.');
    }

    return Farmer.fromJson(Map<String, dynamic>.from(response.data as Map));
  }

  Future<Farmer> getFarmerDetails(String farmerId) async {
    final response = await _apiClient.dio.get(
      ApiEndpoints.collectorFarmerDetails(farmerId),
    );

    if (response.data is! Map) {
      throw const FormatException('Invalid farmer details response.');
    }

    return Farmer.fromJson(Map<String, dynamic>.from(response.data as Map));
  }

  String getErrorMessage(Object error) {
    if (error is DioException) {
      final data = error.response?.data;

      if (data is Map) {
        final errors = data['errors'];

        if (errors is Map) {
          final messages = <String>[];

          for (final value in errors.values) {
            if (value is List) {
              messages.addAll(value.map((item) => item.toString()));
            }
          }

          if (messages.isNotEmpty) {
            return messages.join('\n');
          }
        }

        final message = data['message'];

        if (message is String && message.trim().isNotEmpty) {
          return message;
        }
      }

      switch (error.response?.statusCode) {
        case 400:
          return 'Please check the entered farmer information.';
        case 401:
          return 'Your session has expired. Please log in again.';
        case 403:
          return 'You do not have permission to perform this action.';
        case 404:
          return 'The requested resource was not found.';
        case 409:
          return 'This mobile number or farmer code is already registered.';
        case 500:
          return 'Server error. Please try again.';
      }

      if (error.type == DioExceptionType.connectionError ||
          error.type == DioExceptionType.connectionTimeout ||
          error.type == DioExceptionType.receiveTimeout ||
          error.type == DioExceptionType.sendTimeout) {
        return 'Cannot connect to TeaLedger. '
            'Check your internet connection.';
      }
    }

    if (error is FormatException) {
      return error.message;
    }

    return 'Something went wrong. Please try again.';
  }
}
