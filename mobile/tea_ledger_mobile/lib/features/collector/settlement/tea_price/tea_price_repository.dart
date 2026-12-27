import 'package:dio/dio.dart';

import '../../../../core/api/api_client.dart';
import '../../../../core/api/api_endpoints.dart';

import 'tea_price_model.dart';

class TeaPriceRepository {
  TeaPriceRepository(this._apiClient);

  final ApiClient _apiClient;

  Future<TeaPrice?> getCurrentPrice() async {
    try {
      final response = await _apiClient.dio.get(ApiEndpoints.currentTeaPrice);

      return TeaPrice.fromJson(Map<String, dynamic>.from(response.data as Map));
    } on DioException catch (error) {
      if (error.response?.statusCode == 404) {
        return null;
      }

      rethrow;
    }
  }

  Future<List<TeaPrice>> getPriceHistory() async {
    final response = await _apiClient.dio.get(ApiEndpoints.teaPriceHistory);

    if (response.data is! List) {
      throw const FormatException('Invalid tea price history response.');
    }

    final prices = (response.data as List)
        .map(
          (item) => TeaPrice.fromJson(Map<String, dynamic>.from(item as Map)),
        )
        .toList();

    prices.sort((a, b) => b.monthDate.compareTo(a.monthDate));

    return prices;
  }

  Future<TeaPrice> saveMonthlyPrice({
    required int year,
    required int month,
    required double pricePerKg,
    required DateTime effectiveFrom,
  }) async {
    final response = await _apiClient.dio.put(
      ApiEndpoints.setMonthlyTeaPrice,

      data: {
        'year': year,

        'month': month,

        'pricePerKg': pricePerKg,

        'effectiveFrom': effectiveFrom.toUtc().toIso8601String(),
      },
    );

    return TeaPrice.fromJson(Map<String, dynamic>.from(response.data as Map));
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
              messages.addAll(value.map((e) => e.toString()));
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
          return 'Please enter a valid tea price.';

        case 401:
          return 'Your session has expired.';

        case 403:
          return 'You do not have permission '
              'to update tea prices.';

        case 409:
          return 'The price could not be updated '
              'because of a conflict.';

        case 500:
          return 'Server error. Please refresh '
              'the price records before retrying.';
      }

      return 'Unable to connect to TeaLedger. '
          'Check your internet connection.';
    }

    if (error is FormatException) {
      return 'Invalid tea price information.';
    }

    return 'Unable to complete the operation.';
  }
}
