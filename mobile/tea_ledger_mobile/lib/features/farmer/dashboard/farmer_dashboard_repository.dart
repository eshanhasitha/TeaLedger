import 'package:dio/dio.dart';
import 'package:intl/intl.dart';

import '../../../core/api/api_client.dart';
import '../../../core/api/api_endpoints.dart';
import 'farmer_dashboard_model.dart';

class FarmerDashboardRepository {
  FarmerDashboardRepository(this._apiClient);

  final ApiClient _apiClient;

  Future<FarmerDashboard> getDashboard({CancelToken? cancelToken}) async {
    // Match the existing backend's UTC reporting boundaries.
    final now = DateTime.now().toUtc();

    final firstDay = DateTime.utc(now.year, now.month, 1);

    final formatter = DateFormat('yyyy-MM-dd');

    final response = await _apiClient.dio.get(
      ApiEndpoints.farmerDashboard,
      queryParameters: {
        'from': formatter.format(firstDay),
        'to': formatter.format(now),
      },
      cancelToken: cancelToken,
    );

    if (response.data is! Map) {
      throw const FormatException('Invalid dashboard response.');
    }

    return FarmerDashboard.fromJson(
      Map<String, dynamic>.from(response.data as Map),
    );
  }

  String getErrorMessage(Object error) {
    if (error is DioException) {
      switch (error.response?.statusCode) {
        case 400:
          return 'Invalid dashboard reporting period.';

        case 401:
          return 'Your session has expired. Please log in again.';

        case 403:
          return 'Your account cannot access this dashboard.';

        case 404:
          return 'Dashboard endpoint was not found.';

        case 500:
          return 'Server error. Please try again.';
      }

      return 'Unable to connect. Check your internet connection.';
    }

    if (error is FormatException || error is TypeError) {
      return 'Dashboard response is incompatible. '
          'Please verify that the updated backend is deployed.';
    }

    return 'Unable to load your dashboard.';
  }
}
