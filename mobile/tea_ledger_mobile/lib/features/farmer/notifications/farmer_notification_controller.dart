import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/auth/auth_providers.dart';

import 'farmer_notification_model.dart';
import 'farmer_notification_repository.dart';

final farmerNotificationRepositoryProvider =
    Provider<FarmerNotificationRepository>((ref) {
      return FarmerNotificationRepository(ref.watch(apiClientProvider));
    });

final farmerNotificationsProvider =
    FutureProvider.autoDispose<List<FarmerNotification>>((ref) async {
      final auth = ref.watch(authControllerProvider);

      if (!auth.isAuthenticated || !auth.isFarmer) {
        throw StateError('An authenticated Farmer is required.');
      }

      final cancelToken = CancelToken();

      ref.onDispose(() {
        cancelToken.cancel();
      });

      return ref
          .watch(farmerNotificationRepositoryProvider)
          .getNotifications(cancelToken: cancelToken);
    });

final farmerUnreadNotificationCountProvider = Provider.autoDispose<int>((ref) {
  final notifications = ref.watch(farmerNotificationsProvider);

  return notifications.maybeWhen(
    data: (items) => items.where((item) => item.isUnread).length,
    orElse: () => 0,
  );
});
