import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/auth/auth_providers.dart';

import '../../authentication/data/auth_models.dart';

final farmerProfileProvider = FutureProvider.autoDispose<UserProfile>((
  ref,
) async {
  final auth = ref.watch(authControllerProvider);

  final userId = auth.user?.userId;

  if (!auth.isAuthenticated || !auth.isFarmer || userId == null) {
    throw StateError('An authenticated Farmer is required.');
  }

  final profile = await ref.watch(authRepositoryProvider).getProfile();

  if (profile.role != 'Farmer' || profile.userId != userId) {
    throw StateError('Invalid Farmer profile response.');
  }

  return profile;
});
