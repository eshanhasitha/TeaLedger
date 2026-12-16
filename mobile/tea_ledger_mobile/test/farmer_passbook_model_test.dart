import 'package:flutter_test/flutter_test.dart';

import 'package:tea_ledger_mobile/features/farmer/passbook/farmer_passbook_model.dart';

Map<String, dynamic> entryJson({
  String id = 'entry-001',
  double gross = 35,
  double reduction = 2,
  double finalWeight = 33,
  String date = '2026-09-09T08:30:00Z',
}) {
  return {
    'id': id,
    'collectionId': 'collection-$id',
    'grossWeight': gross,
    'totalReduction': reduction,
    'finalWeight': finalWeight,
    'pricePerKg': 100,
    'totalAmount': finalWeight * 100,
    'recordedAt': date,
  };
}

void main() {
  group('FarmerPassbookEntry', () {
    test('parses actual backend DTO fields', () {
      final entry = FarmerPassbookEntry.fromJson(entryJson());

      expect(entry.id, 'entry-001');
      expect(entry.grossWeight, 35);
      expect(entry.totalReduction, 2);
      expect(entry.finalWeight, 33);
      expect(entry.pricePerKg, 100);
      expect(entry.totalAmount, 3300);
    });

    test('supports decimal collection weights', () {
      final entry = FarmerPassbookEntry.fromJson(
        entryJson(gross: 28, reduction: 1.5, finalWeight: 26.5),
      );

      expect(entry.totalReduction, 1.5);
      expect(entry.finalWeight, 26.5);
    });

    test('rejects invalid numeric values', () {
      final json = entryJson();

      json['grossWeight'] = 'invalid';

      expect(() => FarmerPassbookEntry.fromJson(json), throwsFormatException);
    });

    test('converts date to Sri Lankan time', () {
      final entry = FarmerPassbookEntry.fromJson(
        entryJson(date: '2026-09-08T20:00:00Z'),
      );

      expect(entry.sriLankaRecordedAt.day, 9);
      expect(entry.sriLankaRecordedAt.hour, 1);
      expect(entry.sriLankaRecordedAt.minute, 30);
    });
  });

  group('FarmerPassbookSummary', () {
    test('calculates monthly totals', () {
      final records = [
        [25.0, 1.0, 24.0],
        [30.0, 2.0, 28.0],
        [28.0, 1.5, 26.5],
        [22.0, 1.0, 21.0],
        [35.0, 2.0, 33.0],
      ];

      final entries = List.generate(records.length, (index) {
        final record = records[index];

        return FarmerPassbookEntry.fromJson(
          entryJson(
            id: 'entry-$index',
            gross: record[0],
            reduction: record[1],
            finalWeight: record[2],
          ),
        );
      });

      final summary = FarmerPassbookSummary.fromEntries(entries);

      expect(summary.collectionCount, 5);
      expect(summary.totalGrossWeight, 140);
      expect(summary.totalReductions, 7.5);
      expect(summary.totalFinalWeight, 132.5);
      expect(summary.totalEarnings, 13250);
    });

    test('handles empty months', () {
      final summary = FarmerPassbookSummary.fromEntries([]);

      expect(summary.entries, isEmpty);
      expect(summary.collectionCount, 0);
      expect(summary.totalGrossWeight, 0);
      expect(summary.totalReductions, 0);
      expect(summary.totalFinalWeight, 0);
    });

    test('sorts oldest records first', () {
      final entries = [
        FarmerPassbookEntry.fromJson(
          entryJson(id: 'new', date: '2026-09-09T08:00:00Z'),
        ),

        FarmerPassbookEntry.fromJson(
          entryJson(id: 'old', date: '2026-09-01T08:00:00Z'),
        ),
      ];

      final summary = FarmerPassbookSummary.fromEntries(entries);

      expect(summary.entries.first.id, 'old');
      expect(summary.entries.last.id, 'new');
    });
  });

  group('PassbookMonthRange', () {
    test('uses Sri Lankan month boundaries', () {
      final range = PassbookMonthRange.forMonth(DateTime.utc(2026, 9));

      expect(range.from, DateTime.utc(2026, 8, 31, 18, 30));

      expect(range.to, DateTime.utc(2026, 9, 29, 18, 30));

      // The backend adds one day.
      expect(
        range.to.add(const Duration(days: 1)),
        DateTime.utc(2026, 9, 30, 18, 30),
      );
    });

    test('handles leap-year February', () {
      final range = PassbookMonthRange.forMonth(DateTime.utc(2028, 2));

      expect(
        range.to.add(const Duration(days: 1)),
        DateTime.utc(2028, 2, 29, 18, 30),
      );
    });

    test('handles December to January', () {
      final range = PassbookMonthRange.forMonth(DateTime.utc(2026, 12));

      expect(
        range.to.add(const Duration(days: 1)),
        DateTime.utc(2026, 12, 31, 18, 30),
      );
    });

    test('selects the current Sri Lankan month', () {
      final month = currentSriLankaMonth(now: DateTime.utc(2026, 8, 31, 20));

      expect(month, DateTime.utc(2026, 9));
    });
  });
}
