import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/auth/auth_providers.dart';
import 'tea_ready_model.dart';
import 'tea_ready_repository.dart';

final teaReadyRepositoryProvider = Provider<TeaReadyRepository>((ref) {
  return TeaReadyRepository(ref.watch(apiClientProvider));
});

final teaReadyRequestsProvider =
    FutureProvider.autoDispose<List<TeaReadyRequest>>((ref) async {
      final auth = ref.watch(authControllerProvider);

      if (!auth.isAuthenticated || !auth.isFarmer) {
        throw StateError('An authenticated Farmer is required.');
      }

      final cancelToken = CancelToken();

      ref.onDispose(() {
        cancelToken.cancel();
      });

      final repository = ref.watch(teaReadyRepositoryProvider);

      return repository.getMyRequests(cancelToken: cancelToken);
    });

TeaReadyRequest? findTodaysRequest(
  List<TeaReadyRequest> requests, {
  DateTime? now,
}) {
  // Sri Lankan calendar day (UTC+05:30).
  final today = (now ?? DateTime.now()).toUtc().add(
    const Duration(hours: 5, minutes: 30),
  );

  TeaReadyRequest? latest;

  for (final request in requests) {
    final date = request.requestedAt.toUtc().add(
      const Duration(hours: 5, minutes: 30),
    );

    final sameDay =
        date.year == today.year &&
        date.month == today.month &&
        date.day == today.day;

    if (sameDay &&
        (latest == null || request.requestedAt.isAfter(latest.requestedAt))) {
      latest = request;
    }
  }

  return latest;
}

bool hasActiveTeaReadyRequest(List<TeaReadyRequest> requests) {
  return requests.any((request) => request.status.isActive);
}
