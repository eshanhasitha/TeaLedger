import 'package:dio/dio.dart';

import '../../../core/api/api_client.dart';
import '../../../core/api/api_endpoints.dart';

import 'collection_detail_model.dart';

class CollectionDetailRepository {
  CollectionDetailRepository(this._apiClient);

  final ApiClient _apiClient;

  Future<FarmerCollectionDetail> getCollectionDetail(
    String collectionId, {
    CancelToken? cancelToken,
  }) async {
    final validId = RegExp(
      r'^[0-9a-fA-F]{8}-'
      r'[0-9a-fA-F]{4}-'
      r'[0-9a-fA-F]{4}-'
      r'[0-9a-fA-F]{4}-'
      r'[0-9a-fA-F]{12}$',
    );

    if (!validId.hasMatch(collectionId)) {
      throw const FormatException('Invalid collection ID.');
    }

    final response = await _apiClient.dio.get(
      ApiEndpoints.farmerCollectionDetail(collectionId),

      cancelToken: cancelToken,
    );

    if (response.data is! Map) {
      throw const FormatException('Invalid collection details response.');
    }

    final detail = FarmerCollectionDetail.fromJson(
      Map<String, dynamic>.from(response.data as Map),
    );

    if (detail.id.toLowerCase() != collectionId.toLowerCase()) {
      throw const FormatException('Unexpected collection response.');
    }

    return detail;
  }

  String getErrorMessage(Object error) {
    if (error is DioException) {
      switch (error.response?.statusCode) {
        case 400:
          return 'Invalid collection information.';

        case 401:
          return 'Your session has expired.';

        case 403:
          return 'You cannot access this collection.';

        case 404:
          return 'Collection was not found.';

        case 500:
          return 'Server error. Please try again.';
      }

      return 'Unable to connect. '
          'Check your internet connection.';
    }

    if (error is FormatException) {
      return 'Invalid collection information.';
    }

    return 'Unable to load collection details.';
  }
}
