import 'package:flutter_test/flutter_test.dart';

import 'package:tea_ledger_mobile/features/farmer/dashboard/farmer_dashboard_model.dart';

Map<String, dynamic> createResponse() {
  return {
    'summary': {
      'fromUtc': '2026-12-01T00:00:00Z',
      'toUtc': '2026-12-16T23:59:59Z',
      'totalFinalWeightKg': 132.5,
      'collectedCollectionCount': 5,
      'collectionEarnings': 13250,
      'outstandingLoanBalance': 30000,
    },

    'farmerProfile': {
      'farmerId': '11111111-1111-1111-1111-111111111111',
      'farmerCode': '8492',
      'fullName': 'Kamal Perera',
      'collectorName': 'Nimal Silva',
      'isActive': true,
    },

    'lastCollection': {
      'id': 'collection-001',
      'collectionDate': '2026-12-09T08:30:00Z',
      'grossWeightKg': 35,
      'reductionsKg': 2,
      'finalWeightKg': 33,
    },

    'latestPassbookEntry': {
      'id': 'collection-001',
      'collectionDate': '2026-12-09T08:30:00Z',
      'grossWeightKg': 35,
      'reductionsKg': 2,
      'finalWeightKg': 33,
    },

    'teaPricePerKg': 100,
    'originalLoanAmount': 50000,
  };
}

void main() {
  group('FarmerDashboard', () {
    test('parses nested backend response', () {
      final data = FarmerDashboard.fromJson(createResponse());

      expect(data.fullName, 'Kamal Perera');
      expect(data.farmerCode, '8492');
      expect(data.collectorName, 'Nimal Silva');
      expect(data.isActive, isTrue);

      expect(data.monthlyCollectedWeightKg, 132.5);
      expect(data.monthlyCollectionCount, 5);
      expect(data.monthlyEarnings, 13250);

      expect(data.outstandingLoanBalance, 30000);
      expect(data.originalLoanAmount, 50000);
      expect(data.teaPricePerKg, 100);

      expect(data.lastCollection?.finalWeightKg, 33);
      expect(data.latestPassbookEntry?.grossWeightKg, 35);
      expect(data.latestPassbookEntry?.reductionsKg, 2);
    });

    test('supports a Farmer with no collections', () {
      final json = createResponse();

      json.remove('lastCollection');
      json.remove('latestPassbookEntry');

      final data = FarmerDashboard.fromJson(json);

      expect(data.lastCollection, isNull);
      expect(data.latestPassbookEntry, isNull);
    });

    test('supports a missing tea price', () {
      final json = createResponse();

      json.remove('teaPricePerKg');

      final data = FarmerDashboard.fromJson(json);

      expect(data.teaPricePerKg, isNull);
    });

    test('preserves zero financial balances', () {
      final json = createResponse();

      final summary = json['summary'] as Map<String, dynamic>;

      summary['collectionEarnings'] = 0;
      summary['outstandingLoanBalance'] = 0;
      summary['totalFinalWeightKg'] = 0;
      summary['collectedCollectionCount'] = 0;

      json['originalLoanAmount'] = 0;

      final data = FarmerDashboard.fromJson(json);

      expect(data.monthlyEarnings, 0);
      expect(data.outstandingLoanBalance, 0);
      expect(data.monthlyCollectedWeightKg, 0);
      expect(data.monthlyCollectionCount, 0);
    });

    test('rejects the old incompatible API response', () {
      final json = createResponse();

      json.remove('farmerProfile');

      expect(() => FarmerDashboard.fromJson(json), throwsFormatException);
    });
  });
}
