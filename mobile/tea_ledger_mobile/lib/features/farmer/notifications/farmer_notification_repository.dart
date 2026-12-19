import 'package:dio/dio.dart';

import '../../../core/api/api_client.dart';
import '../../../core/api/api_endpoints.dart';

import 'farmer_notification_model.dart';

class FarmerNotificationRepository {
  FarmerNotificationRepository(this._apiClient);

  final ApiClient _apiClient;

  Future<List<FarmerNotification>> getNotifications({
    CancelToken? cancelToken,
  }) async {
    final response = await _apiClient.dio.get(
      ApiEndpoints.notifications,
      cancelToken: cancelToken,
    );

    final data = response.data;

    if (data is! List) {
      throw const FormatException('Invalid notification response.');
    }

    final notifications = data.map((item) {
      return FarmerNotification.fromJson(
        Map<String, dynamic>.from(item as Map),
      );
    }).toList();

    notifications.sort((a, b) => b.createdAt.compareTo(a.createdAt));

    return List.unmodifiable(notifications);
  }

  Future<void> markAsRead(String id, {CancelToken? cancelToken}) async {
    await _apiClient.dio.patch(
      ApiEndpoints.markNotificationAsRead(id),
      cancelToken: cancelToken,
    );
  }

  String getErrorMessage(Object error) {
    if (error is DioException) {
      switch (error.response?.statusCode) {
        case 401:
          return 'Your session has expired. '
              'Please log in again.';

        case 403:
          return 'Access denied.';

        case 404:
          return 'Notification not found.';

        case 500:
          return 'Server error. Please try again.';
      }

      return 'Unable to connect to the server. '
          'Check your internet connection.';
    }

    if (error is FormatException || error is TypeError) {
      return 'Invalid notification information '
          'received from the server.';
    }

    return 'Unable to load notifications.';
  }
}
