import 'package:intl/intl.dart';

import '../tea_ready/tea_ready_model.dart';

enum MyRequestsFilter {
  all,
  pending,
  accepted,
  notCollected,
  collected;

  String get label => switch (this) {
    all => 'All',
    pending => 'Pending',
    accepted => 'Accepted',
    notCollected => 'Not collected',
    collected => 'Collected',
  };
}

List<TeaReadyRequest> filterMyRequests(
  List<TeaReadyRequest> requests,
  MyRequestsFilter filter,
) {
  final filtered = requests.where((request) {
    return switch (filter) {
      MyRequestsFilter.all => true,

      MyRequestsFilter.pending =>
        request.status == CollectionRequestStatus.pending,

      MyRequestsFilter.accepted =>
        request.status == CollectionRequestStatus.accepted,

      MyRequestsFilter.notCollected =>
        request.status == CollectionRequestStatus.notCollected,

      MyRequestsFilter.collected =>
        request.status == CollectionRequestStatus.collected,
    };
  }).toList();

  filtered.sort((a, b) {
    final result = b.requestedAt.compareTo(a.requestedAt);

    return result == 0 ? b.id.compareTo(a.id) : result;
  });

  return filtered;
}

TeaReadyRequest? selectFeaturedRequest(List<TeaReadyRequest> requests) {
  if (requests.isEmpty) return null;

  for (final request in requests) {
    if (request.status.isActive) {
      return request;
    }
  }

  return requests.first;
}

DateTime sriLankaTime(DateTime value) {
  return value.toUtc().add(const Duration(hours: 5, minutes: 30));
}

String formatRequestDate(DateTime value) {
  // intl bundles en_US date data without requiring locale initialization.
  return DateFormat('dd MMM yyyy', 'en_US').format(sriLankaTime(value));
}

String formatRequestTime(DateTime? value) {
  if (value == null) return '—';

  return DateFormat('HH:mm', 'en_US').format(sriLankaTime(value));
}

String formatSubmittedDate(
  DateTime value, {
  DateTime? now,
  String todayLabel = 'Today',
}) {
  final date = sriLankaTime(value);

  final today = sriLankaTime(now ?? DateTime.now());

  final sameDay =
      date.year == today.year &&
      date.month == today.month &&
      date.day == today.day;

  final time = formatRequestTime(value);

  if (sameDay) {
    return '$todayLabel, $time';
  }

  return '${formatRequestDate(value)}, $time';
}

String formatRequestWeight(double weight) {
  return NumberFormat('0.##', 'en').format(weight);
}
