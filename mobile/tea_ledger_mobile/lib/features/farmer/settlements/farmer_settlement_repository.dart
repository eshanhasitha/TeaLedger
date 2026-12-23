import 'package:dio/dio.dart';

import '../../../core/api/api_client.dart';
import '../../../core/api/api_endpoints.dart';

import 'settlement_model.dart';

class FarmerSettlementRepository {
  FarmerSettlementRepository(this._apiClient);

  final ApiClient _apiClient;

  Future<List<FarmerSettlement>> getSettlements() async {
    final response = await _apiClient.dio.get(
      ApiEndpoints.farmerSettlements,
    );

    final data = response.data;

    if (data is! List) {
      throw const FormatException(
        'Unexpected settlement response.',
      );
    }

    final settlements = data.map((item) {
      return FarmerSettlement.fromJson(
        Map<String, dynamic>.from(item as Map),
      );
    }).toList();

    settlements.sort((a, b) {
      final yearComparison = b.year.compareTo(a.year);

      if (yearComparison != 0) {
        return yearComparison;
      }

      return b.month.compareTo(a.month);
    });

    return settlements;
  }

  Future<FarmerSettlement> getSettlementDetails(
    String settlementId,
  ) async {
    final response = await _apiClient.dio.get(
      ApiEndpoints.farmerSettlementDetail(
        settlementId,
      ),
    );

    if (response.data is! Map) {
      throw const FormatException(
        'Unexpected settlement detail response.',
      );
    }

    return FarmerSettlement.fromJson(
      Map<String, dynamic>.from(
        response.data as Map,
      ),
    );
  }

  String getErrorMessage(Object error) {
    if (error is DioException) {
      switch (error.response?.statusCode) {
        case 401:
          return 'Your session has expired. '
              'Please log in again.';

        case 403:
          return 'You are not allowed to access '
              'these settlements.';

        case 404:
          return 'Settlement information was not found.';

        case 500:
          return 'Server error. Please try again later.';
      }

      switch (error.type) {
        case DioExceptionType.connectionTimeout:
        case DioExceptionType.sendTimeout:
        case DioExceptionType.receiveTimeout:
        case DioExceptionType.connectionError:
          return 'Cannot connect to TeaLedger. '
              'Check your internet connection.';

        default:
          break;
      }
    }

    if (error is FormatException) {
      return 'Settlement information could not be read.';
    }

    return 'Unable to load settlements. '
        'Please try again.';
  }
}