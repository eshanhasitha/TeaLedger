import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/auth/auth_providers.dart';

import 'collection_detail_model.dart';
import 'collection_detail_repository.dart';

final collectionDetailRepositoryProvider = Provider<CollectionDetailRepository>(
  (ref) {
    return CollectionDetailRepository(ref.read(apiClientProvider));
  },
);

final collectionDetailProvider = FutureProvider.autoDispose
    .family<FarmerCollectionDetail, String>((ref, collectionId) async {
      final auth = ref.watch(authControllerProvider);

      if (!auth.isAuthenticated || !auth.isFarmer) {
        throw StateError('Farmer authentication is required.');
      }

      final repository = ref.watch(collectionDetailRepositoryProvider);

      final cancelToken = CancelToken();

      ref.onDispose(() {
        if (!cancelToken.isCancelled) {
          cancelToken.cancel('Collection detail disposed.');
        }
      });

      return repository.getCollectionDetail(
        collectionId,
        cancelToken: cancelToken,
      );
    });
