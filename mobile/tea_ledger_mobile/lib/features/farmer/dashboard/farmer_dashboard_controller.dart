
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/auth/auth_providers.dart';
import 'farmer_dashboard_model.dart';
import 'farmer_dashboard_repository.dart';

final farmerDashboardRepositoryProvider =
    Provider<FarmerDashboardRepository>((ref) {
  return FarmerDashboardRepository(
    ref.watch(apiClientProvider),
  );
});

final farmerDashboardProvider =
    FutureProvider.autoDispose<FarmerDashboard>(
  (ref) async {
    final auth = ref.watch(authControllerProvider);

    if (!auth.isAuthenticated || !auth.isFarmer) {
      throw StateError(
        'An authenticated Farmer account is required.',
      );
    }

    final cancelToken = CancelToken();

    ref.onDispose(() {
      if (!cancelToken.isCancelled) {
        cancelToken.cancel();
      }
    });

    final repository = ref.watch(
      farmerDashboardRepositoryProvider,
    );

    return repository.getDashboard(
      cancelToken: cancelToken,
    );
  },
);
