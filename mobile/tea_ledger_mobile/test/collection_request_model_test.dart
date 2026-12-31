import 'package:flutter_test/flutter_test.dart';
import 'package:tea_ledger_mobile/features/collector/collection_requests/collection_request_model.dart';

// 31 December, 08:00 in Sri Lanka.
final _now = DateTime.utc(2026, 12, 31, 2, 30);
final _earlier = DateTime.utc(2026, 12, 28, 12);

CollectionRequest _request(
  CollectionRequestStatus status, {
  DateTime? requestedAt,
  DateTime? respondedAt,
  DateTime? collectedAt,
}) => CollectionRequest(
  id: '1',
  farmerId: '1',
  farmerName: 'Kamal Perera',
  farmerCode: 'F001',
  estimatedQuantityKg: 30,
  status: status,
  requestedAt: requestedAt ?? _earlier,
  respondedAt: respondedAt,
  collectedAt: collectedAt,
);

void main() {
  test('unfinished requests from earlier days stay on the Today list', () {
    for (final status in [
      CollectionRequestStatus.pending,
      CollectionRequestStatus.accepted,
    ]) {
      expect(_request(status).belongsToToday(_now), true, reason: '$status');
    }
  });

  test('collected requests are listed on the day they were collected', () {
    const collected = CollectionRequestStatus.collected;

    expect(_request(collected, collectedAt: _now).belongsToToday(_now), true);
    expect(
      _request(
        collected,
        requestedAt: _now,
        collectedAt: _earlier,
      ).belongsToToday(_now),
      false,
    );
  });

  test('requests that were not collected use the response date', () {
    const notCollected = CollectionRequestStatus.notCollected;

    expect(
      _request(notCollected, respondedAt: _now).belongsToToday(_now),
      true,
    );
    expect(
      _request(notCollected, respondedAt: _earlier).belongsToToday(_now),
      false,
    );
  });

  test('rejected and cancelled requests are not listed', () {
    for (final status in [
      CollectionRequestStatus.rejected,
      CollectionRequestStatus.cancelled,
    ]) {
      expect(
        _request(
          status,
          requestedAt: _now,
          respondedAt: _now,
        ).belongsToToday(_now),
        false,
        reason: '$status',
      );
    }
  });

  test('the day changes at midnight in Sri Lanka', () {
    // 00:10 and 23:50 the evening before, both on 30 December in UTC.
    final afterMidnight = DateTime.utc(2026, 12, 30, 18, 40);
    final beforeMidnight = DateTime.utc(2026, 12, 30, 18, 20);
    const collected = CollectionRequestStatus.collected;

    expect(
      _request(collected, collectedAt: afterMidnight).belongsToToday(_now),
      true,
    );
    expect(
      _request(collected, collectedAt: beforeMidnight).belongsToToday(_now),
      false,
    );
  });
}
