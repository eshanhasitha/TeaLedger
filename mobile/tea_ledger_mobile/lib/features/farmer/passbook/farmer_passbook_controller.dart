import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/auth/auth_providers.dart';

import 'farmer_passbook_model.dart';
import 'farmer_passbook_repository.dart';

final farmerPassbookRepositoryProvider = Provider<FarmerPassbookRepository>((
  ref,
) {
  return FarmerPassbookRepository(ref.watch(apiClientProvider));
});

final farmerPassbookProvider = FutureProvider.autoDispose
    .family<FarmerPassbookSummary, DateTime>((ref, month) async {
      final auth = ref.watch(authControllerProvider);

      if (!auth.isAuthenticated || !auth.isFarmer) {
        throw StateError('An authenticated Farmer is required.');
      }

      final cancelToken = CancelToken();

      ref.onDispose(() {
        if (!cancelToken.isCancelled) {
          cancelToken.cancel();
        }
      });

      final repository = ref.watch(farmerPassbookRepositoryProvider);

      return repository.getPassbook(month: month, cancelToken: cancelToken);
    });
