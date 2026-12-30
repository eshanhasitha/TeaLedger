import 'package:flutter_test/flutter_test.dart';
import 'package:tea_ledger_mobile/features/collector/reports/collector_report_model.dart';

Map<String, dynamic> _json() => {
  'reportDate': '2026-09-09',
  'collectedTodayKg': 612,
  'collectedThisMonthKg': 7420.5,
  'collectedPreviousMonthKg': '7140',
  'dailyCollections': [
    {'date': '2026-09-08', 'totalWeightKg': 640},
    {'date': '2026-09-09', 'totalWeightKg': 612},
  ],
  'monthlyCollections': [
    {'year': 2026, 'month': 8, 'totalWeightKg': 7140},
    {'year': 2026, 'month': 9, 'totalWeightKg': 7420.5},
  ],
  'farmerCollections': [
    {
      'farmerId': 'farmer-1',
      'farmerName': 'Kamal Perera',
      'totalWeightKg': 132.5,
      'collectionCount': 5,
    },
  ],
  'outstandingLoans': [
    {
      'farmerId': 'farmer-1',
      'farmerName': 'Kamal Perera',
      'outstandingBalance': 30000,
      'activeLoanCount': 1,
    },
    {
      'farmerId': 'farmer-2',
      'farmerName': 'Anura Bandara',
      'outstandingBalance': 45000.5,
      'activeLoanCount': 2,
    },
  ],
};

void main() {
  test('parses the collector report summary', () {
    final report = CollectorReportSummary.fromJson(_json());

    expect(report.reportDate, DateTime(2026, 9, 9));
    expect(report.collectedTodayKg, 612);
    expect(report.collectedThisMonthKg, 7420.5);
    expect(report.collectedPreviousMonthKg, 7140);
    expect(report.dailyCollections.last.date, DateTime(2026, 9, 9));
    expect(report.monthlyCollections.first.date, DateTime(2026, 8));
    expect(report.farmerCollections.single.farmerName, 'Kamal Perera');
    expect(report.farmerCollections.single.collectionCount, 5);
    expect(report.outstandingLoans.last.activeLoanCount, 2);
  });

  test('adds up the outstanding loan balances', () {
    final report = CollectorReportSummary.fromJson(_json());

    expect(report.totalOutstandingBalance, 75000.5);
  });

  test('supports a collector without collections or loans', () {
    final report = CollectorReportSummary.fromJson(
      _json()
        ..['farmerCollections'] = []
        ..['outstandingLoans'] = [],
    );

    expect(report.farmerCollections, isEmpty);
    expect(report.totalOutstandingBalance, 0);
  });

  test('rejects a missing weight', () {
    expect(
      () =>
          CollectorReportSummary.fromJson(_json()..remove('collectedTodayKg')),
      throwsFormatException,
    );
  });
}
