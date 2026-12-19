import 'package:flutter_test/flutter_test.dart';

import 'package:tea_ledger_mobile/features/farmer/tea_ready/tea_ready_model.dart';

import 'package:tea_ledger_mobile/features/farmer/my_requests/my_requests_utils.dart';

TeaReadyRequest createRequest(
  String id,
  CollectionRequestStatus status,
  DateTime date,
) {
  return TeaReadyRequest(
    id: id,
    farmerId: 'farmer-001',
    farmerName: 'Test Farmer',
    farmerCode: '8492',
    estimatedQuantityKg: 30,
    numberOfBags: 3,
    status: status,
    requestedAt: date,
  );
}

void main() {
  final requests = [
    createRequest(
      'request-001',
      CollectionRequestStatus.collected,
      DateTime.utc(2026, 12, 10),
    ),

    createRequest(
      'request-002',
      CollectionRequestStatus.pending,
      DateTime.utc(2026, 12, 19),
    ),

    createRequest(
      'request-003',
      CollectionRequestStatus.accepted,
      DateTime.utc(2026, 12, 18),
    ),

    createRequest(
      'request-004',
      CollectionRequestStatus.cancelled,
      DateTime.utc(2026, 12, 8),
    ),
  ];

  group('My Requests filters', () {
    test('All returns every status', () {
      final result = filterMyRequests(requests, MyRequestsFilter.all);

      expect(result.length, 4);
    });

    test('Pending returns pending requests only', () {
      final result = filterMyRequests(requests, MyRequestsFilter.pending);

      expect(result.length, 1);

      expect(result.first.status, CollectionRequestStatus.pending);
    });

    test('Accepted returns accepted requests only', () {
      final result = filterMyRequests(requests, MyRequestsFilter.accepted);

      expect(result.length, 1);

      expect(result.first.status, CollectionRequestStatus.accepted);
    });

    test('Collected returns completed requests only', () {
      final result = filterMyRequests(requests, MyRequestsFilter.collected);

      expect(result.length, 1);

      expect(result.first.status, CollectionRequestStatus.collected);
    });

    test('Requests are sorted newest first', () {
      final result = filterMyRequests(requests, MyRequestsFilter.all);

      expect(result.first.id, 'request-002');
    });

    test('Active request is featured first', () {
      final sorted = filterMyRequests(requests, MyRequestsFilter.all);

      final featured = selectFeaturedRequest(sorted);

      expect(featured?.id, 'request-002');
    });

    test('Empty request list is handled', () {
      expect(selectFeaturedRequest([]), isNull);
    });
  });

  group('Request status parsing', () {
    test('Numeric status is supported', () {
      expect(
        CollectionRequestStatus.fromJson(1),
        CollectionRequestStatus.accepted,
      );
    });

    test('String status is supported', () {
      expect(
        CollectionRequestStatus.fromJson('Collected'),

        CollectionRequestStatus.collected,
      );
    });

    test('Not collected status is supported', () {
      expect(
        CollectionRequestStatus.fromJson('not-collected'),

        CollectionRequestStatus.notCollected,
      );
    });
  });

  group('Request model', () {
    test('Parses historical acceptance information', () {
      final request = TeaReadyRequest.fromJson({
        'id': 'a53d1042-9b13-4b10-98f5-012345678901',

        'farmerId': 'farmer-001',

        'farmerName': 'Test Farmer',

        'farmerCode': '8492',

        'estimatedQuantityKg': 30,

        'numberOfBags': 3,

        'status': 'Accepted',

        'requestedAt': '2026-12-19T02:15:00Z',

        'acceptedAt': '2026-12-19T02:32:00Z',

        'acceptedByCollectorName': 'Nimal Silva',
      });

      expect(request.wasAccepted, isTrue);

      expect(request.acceptedByCollectorName, 'Nimal Silva');

      expect(request.requestNumber, 'TR-A53D1042');
    });

    test('Supports old API responses', () {
      final request = TeaReadyRequest.fromJson({
        'id': 'request-001',

        'farmerId': 'farmer-001',

        'estimatedQuantityKg': 30,

        'status': 0,

        'requestedAt': '2026-12-19T02:15:00Z',
      });

      expect(request.acceptedAt, isNull);

      expect(request.acceptedByCollectorName, isNull);

      expect(request.finalWeightKg, isNull);
    });

    test('Collected request can have missing history', () {
      final request = createRequest(
        'request-005',
        CollectionRequestStatus.collected,
        DateTime.utc(2026, 12, 19),
      );

      expect(request.isCollected, isTrue);

      expect(request.wasAccepted, isFalse);
    });
  });

  group('Sri Lankan date formatting', () {
    test('Converts UTC time to Sri Lankan time', () {
      final date = DateTime.utc(2026, 12, 19, 2, 15);

      expect(formatRequestTime(date), '07:45');
    });

    test('Handles Sri Lankan midnight boundary', () {
      final date = DateTime.utc(2026, 12, 18, 20, 0);

      expect(formatRequestDate(date), '19 Dec 2026');
    });

    test('Formats decimal weight correctly', () {
      expect(formatRequestWeight(26.5), '26.5');
    });
  });
}
