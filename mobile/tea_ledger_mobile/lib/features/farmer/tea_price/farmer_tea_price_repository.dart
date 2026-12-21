import 'package:dio/dio.dart';

import '../../../core/api/api_client.dart';
import '../../../core/api/api_endpoints.dart';

import 'farmer_tea_price_model.dart';

class FarmerTeaPriceRepository {
  FarmerTeaPriceRepository(this._apiClient);

  final ApiClient _apiClient;

  Future<FarmerTeaPriceData> getTeaPrices({CancelToken? cancelToken}) async {
    final results = await Future.wait([
      _getCurrentPrice(cancelToken: cancelToken),

      _getPriceHistory(cancelToken: cancelToken),
    ]);

    final current = results[0] as FarmerTeaPrice?;

    final history = results[1] as List<FarmerTeaPrice>;

    if (current != null &&
        history.any((price) => price.collectorId != current.collectorId)) {
      throw const FormatException('Inconsistent collector price data.');
    }

    return FarmerTeaPriceData(
      current: current,

      history: history,

      fetchedAt: DateTime.now().toUtc(),
    );
  }

  Future<FarmerTeaPrice?> _getCurrentPrice({CancelToken? cancelToken}) async {
    try {
      final response = await _apiClient.dio.get(
        ApiEndpoints.currentTeaPrice,

        cancelToken: cancelToken,
      );

      return FarmerTeaPrice.fromJson(_object(response.data));
    } on DioException catch (error) {
      if (error.response?.statusCode == 404) {
        // No applicable price has been configured.
        return null;
      }

      rethrow;
    }
  }

  Future<List<FarmerTeaPrice>> _getPriceHistory({
    CancelToken? cancelToken,
  }) async {
    final response = await _apiClient.dio.get(
      ApiEndpoints.teaPriceHistory,

      cancelToken: cancelToken,
    );

    if (response.data is! List) {
      throw const FormatException('Invalid tea price history response.');
    }

    final prices = (response.data as List)
        .map((item) => FarmerTeaPrice.fromJson(_object(item)))
        .toList();

    if (prices.isNotEmpty &&
        prices.any((price) => price.collectorId != prices.first.collectorId)) {
      throw const FormatException('Inconsistent price history.');
    }

    return prices;
  }

  Map<String, dynamic> _object(Object? value) {
    if (value is! Map) {
      throw const FormatException('Invalid tea price response.');
    }

    return Map<String, dynamic>.from(value);
  }

  String getErrorMessage(Object error) {
    if (error is DioException) {
      switch (error.response?.statusCode) {
        case 401:
          return 'Your session has expired.';

        case 403:
          return 'You cannot access tea prices.';

        case 500:
          return 'Server error. Please try again.';
      }

      return 'Unable to connect. '
          'Check your internet connection.';
    }

    if (error is FormatException) {
      return 'Invalid tea price information.';
    }

    return 'Unable to load tea prices.';
  }
}
