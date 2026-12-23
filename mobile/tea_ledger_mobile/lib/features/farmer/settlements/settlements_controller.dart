
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/auth/auth_providers.dart';

import 'settlement_model.dart';
import 'farmer_settlement_repository.dart';

final farmerSettlementRepositoryProvider =
    Provider<FarmerSettlementRepository>((ref) {
  return FarmerSettlementRepository(
    ref.watch(apiClientProvider),
  );
});

final farmerSettlementsProvider =
    FutureProvider.autoDispose<List<FarmerSettlement>>(
  (ref) async {
    final auth = ref.watch(authControllerProvider);

    if (!auth.isAuthenticated || !auth.isFarmer) {
      throw StateError(
        'Farmer authentication required.',
      );
    }

    final repository = ref.watch(
      farmerSettlementRepositoryProvider,
    );

    return repository.getSettlements();
  },
);
