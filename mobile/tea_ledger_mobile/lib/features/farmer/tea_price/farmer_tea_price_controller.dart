import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/auth/auth_providers.dart';

import 'farmer_tea_price_model.dart';
import 'farmer_tea_price_repository.dart';

final farmerTeaPriceRepositoryProvider = Provider<FarmerTeaPriceRepository>((
  ref,
) {
  return FarmerTeaPriceRepository(ref.read(apiClientProvider));
});

final farmerTeaPriceProvider = FutureProvider.autoDispose<FarmerTeaPriceData>((
  ref,
) async {
  final auth = ref.watch(authControllerProvider);

  if (!auth.isAuthenticated || !auth.isFarmer) {
    throw StateError('Farmer authentication is required.');
  }

  final repository = ref.watch(farmerTeaPriceRepositoryProvider);

  final cancelToken = CancelToken();

  ref.onDispose(() {
    if (!cancelToken.isCancelled) {
      cancelToken.cancel('Tea price screen disposed.');
    }
  });

  return repository.getTeaPrices(cancelToken: cancelToken);
});
