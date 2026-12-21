import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/auth/auth_providers.dart';

import 'farmer_finance_model.dart';
import 'farmer_finance_repository.dart';

final farmerFinanceRepositoryProvider = Provider<FarmerFinanceRepository>((
  ref,
) {
  return FarmerFinanceRepository(ref.read(apiClientProvider));
});

final farmerFinanceProvider = FutureProvider.autoDispose<FarmerFinanceData>((
  ref,
) async {
  final auth = ref.watch(authControllerProvider);

  if (!auth.isAuthenticated || !auth.isFarmer) {
    throw StateError('Farmer authentication is required.');
  }

  final repository = ref.watch(farmerFinanceRepositoryProvider);

  final cancelToken = CancelToken();

  ref.onDispose(() {
    if (!cancelToken.isCancelled) {
      cancelToken.cancel('Farmer finance disposed.');
    }
  });

  return repository.getFinance(cancelToken: cancelToken);
});
