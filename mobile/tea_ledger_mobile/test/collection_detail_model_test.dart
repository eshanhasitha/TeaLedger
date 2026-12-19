import 'package:flutter_test/flutter_test.dart';

import 'package:tea_ledger_mobile/features/farmer/collection_detail/collection_detail_model.dart';

Map<String, dynamic> collectionJson({
  Object status = 'Collected',
  bool? verified = true,
  bool? posted = true,
  String? collectorName = 'Nimal Silva',
}) {
  return {
    'id': 'f6db29fd-8083-49f3-a60c-0b6cc653d256',

    'farmerId': 'farmer-001',

    'farmerName': 'Test Farmer',

    'farmerCode': '8492',

    'requestId': 'request-001',

    'collectorId': 'collector-001',

    'collectorName': collectorName,

    'grossWeight': 26.40,

    'bagWeight': 1.20,

    'waterReduction': 1.20,

    'otherReduction': 0,

    'finalWeight': 24.00,

    'pricePerKg': 100.00,

    'totalAmount': 2400.00,

    'status': status,

    'collectedAt': '2026-11-14T03:00:00Z',

    'hasWeightVerification': verified,

    'isPostedToPassbook': posted,
  };
}

void main() {
  test('Parses collection detail correctly', () {
    final detail = FarmerCollectionDetail.fromJson(collectionJson());

    expect(detail.grossWeight, 26.40);

    expect(detail.bagWeight, 1.20);

    expect(detail.waterReduction, 1.20);

    expect(detail.finalWeight, 24.00);

    expect(detail.pricePerKg, 100.00);

    expect(detail.totalAmount, 2400.00);

    expect(detail.collectorName, 'Nimal Silva');

    expect(detail.isVerified, isTrue);

    expect(detail.isPosted, isTrue);
  });

  test('Converts UTC to Sri Lankan time', () {
    final detail = FarmerCollectionDetail.fromJson(collectionJson());

    expect(detail.sriLankaCollectedAt.hour, 8);

    expect(detail.sriLankaCollectedAt.minute, 30);
  });

  test('Supports numeric collection status', () {
    final detail = FarmerCollectionDetail.fromJson(collectionJson(status: 1));

    expect(detail.status, FarmerCollectionStatus.collected);
  });

  test('Pending collection is not verified', () {
    final detail = FarmerCollectionDetail.fromJson(
      collectionJson(status: 'Pending', verified: false, posted: false),
    );

    expect(detail.isPending, isTrue);

    expect(detail.isVerified, isFalse);

    expect(detail.isPosted, isFalse);

    expect(detail.hasFinalValues, isFalse);
  });

  test('Collected does not imply verified', () {
    final detail = FarmerCollectionDetail.fromJson(
      collectionJson(status: 'Collected', verified: null),
    );

    expect(detail.isVerified, isFalse);
  });

  test('Handles cancelled collection', () {
    final detail = FarmerCollectionDetail.fromJson(
      collectionJson(status: 'Cancelled', verified: false, posted: false),
    );

    expect(detail.isCancelled, isTrue);

    expect(detail.hasFinalValues, isFalse);
  });

  test('Handles missing collector name', () {
    final detail = FarmerCollectionDetail.fromJson(
      collectionJson(collectorName: null),
    );

    expect(detail.collectorName, isNull);
  });

  test('Supports previous backend response', () {
    final json = collectionJson();

    json.remove('hasWeightVerification');
    json.remove('isPostedToPassbook');
    json.remove('collectorName');

    final detail = FarmerCollectionDetail.fromJson(json);

    expect(detail.finalWeight, 24.00);

    expect(detail.isVerified, isFalse);

    expect(detail.isPosted, isFalse);

    expect(detail.collectorName, isNull);
  });

  test('Rejects invalid numeric values', () {
    final json = collectionJson();

    json['finalWeight'] = 'invalid';

    expect(() => FarmerCollectionDetail.fromJson(json), throwsFormatException);
  });

  test('Rejects unknown status', () {
    expect(
      () => FarmerCollectionDetail.fromJson(collectionJson(status: 'Unknown')),

      throwsFormatException,
    );
  });
}
