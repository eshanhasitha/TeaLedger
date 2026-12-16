import 'package:flutter_test/flutter_test.dart';

import 'package:tea_ledger_mobile/features/farmer/tea_ready/tea_ready_model.dart';

import 'package:tea_ledger_mobile/features/farmer/tea_ready/tea_ready_controller.dart';

Map<String, dynamic> response({
  Object status = 0,
  int? bags = 3,
  String requestedAt = '2026-12-16T08:00:00Z',
}) {
  return {
    'id': 'request-001',
    'farmerId': 'farmer-001',
    'farmerName': 'Kamal Perera',
    'farmerCode': '8492',
    'estimatedQuantityKg': 30,
    'numberOfBags': bags,
    'status': status,
    'requestedAt': requestedAt,
    'respondedAt': null,
    'collectorNote': null,
  };
}

void main() {
  test('parses quantity and number of bags', () {
    final request = TeaReadyRequest.fromJson(response());

    expect(request.estimatedQuantityKg, 30);
    expect(request.numberOfBags, 3);
    expect(request.status, CollectionRequestStatus.pending);
  });

  test('supports older requests without bag count', () {
    final request = TeaReadyRequest.fromJson(response(bags: null));

    expect(request.numberOfBags, isNull);
  });

  test('parses all numeric statuses', () {
    for (var i = 0; i < 6; i++) {
      expect(
        CollectionRequestStatus.fromJson(i),
        CollectionRequestStatus.values[i],
      );
    }
  });

  test('parses string statuses', () {
    expect(
      CollectionRequestStatus.fromJson('Pending'),
      CollectionRequestStatus.pending,
    );

    expect(
      CollectionRequestStatus.fromJson('NotCollected'),
      CollectionRequestStatus.notCollected,
    );
  });

  test('active request prevents another submission', () {
    final requests = [TeaReadyRequest.fromJson(response(status: 1))];

    expect(hasActiveTeaReadyRequest(requests), isTrue);
  });

  test('completed request is not active', () {
    final requests = [TeaReadyRequest.fromJson(response(status: 5))];

    expect(hasActiveTeaReadyRequest(requests), isFalse);
  });

  test('today uses Sri Lankan calendar boundaries', () {
    final request = TeaReadyRequest.fromJson(
      response(requestedAt: '2026-12-15T20:00:00Z'),
    );

    final result = findTodaysRequest([
      request,
    ], now: DateTime.parse('2026-12-16T05:00:00Z'));

    expect(result?.id, request.id);
  });

  test('previous-day request is excluded from today', () {
    final request = TeaReadyRequest.fromJson(
      response(requestedAt: '2026-12-15T08:00:00Z'),
    );

    final result = findTodaysRequest([
      request,
    ], now: DateTime.parse('2026-12-16T05:00:00Z'));

    expect(result, isNull);
  });
}
