import 'package:dio/dio.dart';

import '../../../core/api/api_client.dart';
import '../../../core/api/api_endpoints.dart';

import 'collector_report_model.dart';

class CollectorReportRepository {
  CollectorReportRepository(this._apiClient);

  final ApiClient _apiClient;

  Future<CollectorReportSummary> getSummary() async {
    final response = await _apiClient.dio.get(
      ApiEndpoints.collectorReportSummary,
    );

    return CollectorReportSummary.fromJson(
      Map<String, dynamic>.from(response.data as Map),
    );
  }

  String getErrorMessage(Object error) {
    if (error is DioException && error.response == null) {
      return 'Check your internet connection and try again.';
    }

    if (error is DioException && error.response?.statusCode == 401) {
      return 'Your session has expired. Please log in again.';
    }

    return 'The server could not load your reports. Please try again later.';
  }
}
