import 'package:dio/dio.dart';

import '../../../core/api/api_client.dart';
import '../../../core/api/api_endpoints.dart';

import 'farmer_passbook_model.dart';

class FarmerPassbookRepository {
  FarmerPassbookRepository(this._apiClient);

  final ApiClient _apiClient;

  Future<FarmerPassbookSummary> getPassbook({
    required DateTime month,
    CancelToken? cancelToken,
  }) async {
    final range = PassbookMonthRange.forMonth(month);

    final response = await _apiClient.dio.get(
      ApiEndpoints.farmerPassbook,

      queryParameters: {
        'from': range.from.toIso8601String(),
        'to': range.to.toIso8601String(),
      },

      cancelToken: cancelToken,
    );

    final data = response.data;

    if (data is! List) {
      throw const FormatException('Invalid passbook API response.');
    }

    final entries = data.map((item) {
      if (item is! Map) {
        throw const FormatException('Invalid passbook entry.');
      }

      return FarmerPassbookEntry.fromJson(Map<String, dynamic>.from(item));
    }).toList();

    return FarmerPassbookSummary.fromEntries(entries);
  }

  String getErrorMessage(Object error) {
    if (error is DioException) {
      switch (error.response?.statusCode) {
        case 400:
          return 'Invalid passbook date range.';

        case 401:
          return 'Your session has expired. '
              'Please log in again.';

        case 403:
          return 'You cannot access this passbook.';

        case 404:
          return 'Passbook API was not found.';

        case 500:
          return 'Server error. Please try again.';
      }

      return 'Unable to connect to the server. '
          'Check your internet connection.';
    }

    if (error is FormatException || error is TypeError) {
      return 'The server returned invalid '
          'passbook information.';
    }

    return 'Unable to load your passbook.';
  }
}
