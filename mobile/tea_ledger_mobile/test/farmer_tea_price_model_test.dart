import 'package:flutter_test/flutter_test.dart';

import 'package:tea_ledger_mobile/features/farmer/tea_price/farmer_tea_price_model.dart';

Map<String, dynamic> priceJson({
  String id = 'price-001',
  int year = 2026,
  int month = 11,
  Object price = 100,
  String effectiveFrom = '2026-11-01T00:00:00Z',
}) {
  return {
    'id': id,
    'collectorId': 'collector-001',
    'year': year,
    'month': month,
    'pricePerKg': price,
    'effectiveFrom': effectiveFrom,
  };
}

void main() {
  test('Parses tea price response', () {
    final price = FarmerTeaPrice.fromJson(priceJson());

    expect(price.id, 'price-001');
    expect(price.year, 2026);
    expect(price.month, 11);
    expect(price.pricePerKg, 100.00);
  });

  test('Supports decimal prices', () {
    final price = FarmerTeaPrice.fromJson(priceJson(price: 105.75));

    expect(price.pricePerKg, 105.75);
  });

  test('Converts effective date to Sri Lankan time', () {
    final price = FarmerTeaPrice.fromJson(priceJson());

    expect(price.sriLankaEffectiveFrom.hour, 5);

    expect(price.sriLankaEffectiveFrom.minute, 30);
  });

  test('Sorts history newest first', () {
    final october = FarmerTeaPrice.fromJson(
      priceJson(
        id: 'october',
        month: 10,
        effectiveFrom: '2026-10-01T00:00:00Z',
      ),
    );

    final november = FarmerTeaPrice.fromJson(priceJson(id: 'november'));

    final data = FarmerTeaPriceData(
      current: november,

      history: [october, november],

      fetchedAt: DateTime.utc(2026, 11, 14),
    );

    expect(data.history.first.id, 'november');
  });

  test('Identifies current price by ID', () {
    final current = FarmerTeaPrice.fromJson(priceJson(id: 'current'));

    final past = FarmerTeaPrice.fromJson(
      priceJson(id: 'past', month: 10, effectiveFrom: '2026-10-01T00:00:00Z'),
    );

    final data = FarmerTeaPriceData(
      current: current,

      history: [current, past],

      fetchedAt: DateTime.utc(2026, 11, 14),
    );

    expect(data.isCurrent(current), isTrue);
    expect(data.isCurrent(past), isFalse);
  });

  test('Future price is scheduled', () {
    final future = FarmerTeaPrice.fromJson(
      priceJson(id: 'future', month: 12, effectiveFrom: '2026-12-01T00:00:00Z'),
    );

    expect(future.isScheduledAt(DateTime.utc(2026, 11, 14)), isTrue);
  });

  test('Future effective date in same month is scheduled', () {
    final future = FarmerTeaPrice.fromJson(
      priceJson(effectiveFrom: '2026-11-25T00:00:00Z'),
    );

    expect(future.isScheduledAt(DateTime.utc(2026, 11, 14)), isTrue);
  });

  test('Missing current price preserves history', () {
    final past = FarmerTeaPrice.fromJson(priceJson());

    final data = FarmerTeaPriceData(
      current: null,

      history: [past],

      fetchedAt: DateTime.utc(2026, 12, 14),
    );

    expect(data.hasCurrentPrice, isFalse);
    expect(data.hasHistory, isTrue);
    expect(data.isCurrent(past), isFalse);
  });

  test('Supports empty history', () {
    final data = FarmerTeaPriceData(
      current: null,

      history: [],

      fetchedAt: DateTime.utc(2026, 11, 14),
    );

    expect(data.hasCurrentPrice, isFalse);
    expect(data.hasHistory, isFalse);
  });

  test('Rejects invalid month', () {
    expect(
      () => FarmerTeaPrice.fromJson(priceJson(month: 13)),

      throwsFormatException,
    );
  });

  test('Rejects negative price', () {
    expect(
      () => FarmerTeaPrice.fromJson(priceJson(price: -100)),

      throwsFormatException,
    );
  });

  test('Rejects zero price', () {
    expect(
      () => FarmerTeaPrice.fromJson(priceJson(price: 0)),

      throwsFormatException,
    );
  });

  test('Rejects invalid price type', () {
    expect(
      () => FarmerTeaPrice.fromJson(priceJson(price: 'invalid')),

      throwsFormatException,
    );
  });
}
