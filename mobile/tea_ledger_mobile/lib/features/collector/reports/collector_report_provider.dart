import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/auth/auth_providers.dart';

import 'collector_report_model.dart';
import 'collector_report_repository.dart';

final collectorReportRepositoryProvider = Provider<CollectorReportRepository>((
  ref,
) {
  return CollectorReportRepository(ref.watch(apiClientProvider));
});

final collectorReportProvider =
    FutureProvider.autoDispose<CollectorReportSummary>(
      (ref) async {
        final auth = ref.watch(authControllerProvider);

        if (!auth.isAuthenticated || !auth.isCollector) {
          throw StateError('Collector authentication required.');
        }

        return ref.watch(collectorReportRepositoryProvider).getSummary();
      },
      // Show the error and the Try again button straight away. Riverpod would
      // otherwise keep retrying behind the loading indicator.
      retry: (retryCount, error) => null,
    );
