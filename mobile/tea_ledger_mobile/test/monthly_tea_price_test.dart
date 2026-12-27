import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:tea_ledger_mobile/features/collector/settlement/tea_price/tea_price_controller.dart';
import 'package:tea_ledger_mobile/features/collector/settlement/tea_price/tea_price_model.dart';
import 'package:tea_ledger_mobile/features/collector/settlement/tea_price/tea_price_repository.dart';

TeaPrice price({double amount = 100, DateTime? effectiveFrom}) => TeaPrice(
  id: 'price-1',
  collectorId: 'collector-1',
  year: 2026,
  month: 9,
  pricePerKg: amount,
  effectiveFrom: effectiveFrom ?? DateTime.utc(2026, 9),
  createdAt: DateTime.utc(2026, 9),
);

class _Repository extends Fake implements TeaPriceRepository {
  List<TeaPrice> prices = [];
  bool failSave = false;
  bool failLoad = false;
  bool failRefreshAfterSave = false;
  int writes = 0;
  DateTime? submittedEffectiveFrom;
  Completer<TeaPrice>? pendingSave;

  @override
  Future<TeaPrice?> getCurrentPrice() async {
    if (failLoad) throw Exception('Load failed');
    return prices.firstOrNull;
  }

  @override
  Future<List<TeaPrice>> getPriceHistory() async {
    if (failLoad) throw Exception('Load failed');
    return List.of(prices);
  }

  @override
  Future<TeaPrice> saveMonthlyPrice({
    required int year,
    required int month,
    required double pricePerKg,
    required DateTime effectiveFrom,
  }) async {
    writes++;
    submittedEffectiveFrom = effectiveFrom;
    if (failSave) throw Exception('Save failed');
    final saved = pendingSave == null
        ? price(amount: pricePerKg, effectiveFrom: effectiveFrom)
        : await pendingSave!.future;
    prices = [saved];
    failLoad = failRefreshAfterSave;
    return saved;
  }

  @override
  String getErrorMessage(Object error) => 'Request failed.';
}

void main() {
  late _Repository repository;
  late TeaPriceController controller;

  setUp(() {
    repository = _Repository();
    controller = TeaPriceController(repository);
    controller.selectMonth(DateTime(2026, 9));
  });

  tearDown(() => controller.dispose());

  test('New monthly prices begin on the first UTC day', () async {
    await controller.load();
    expect(await controller.savePrice(120.50), isTrue);
    expect(repository.submittedEffectiveFrom, DateTime.utc(2026, 9));
    expect(repository.submittedEffectiveFrom!.isUtc, isTrue);
    expect(controller.currentPrice!.pricePerKg, 120.50);
    expect(controller.history, hasLength(1));
  });

  test('Editing preserves the existing effective date', () async {
    final existingDate = DateTime.utc(2026, 9, 15, 6);
    repository.prices = [price(effectiveFrom: existingDate)];
    await controller.load();
    expect(await controller.savePrice(150), isTrue);
    expect(repository.submittedEffectiveFrom, existingDate);
    expect(controller.history, hasLength(1));
    expect(controller.selectedMonthPrice!.pricePerKg, 150);
  });

  test('Invalid amounts never issue a write', () async {
    for (final amount in [0.0, -1.0, double.nan, double.infinity, 1000001.0]) {
      expect(await controller.savePrice(amount), isFalse);
    }
    expect(repository.writes, 0);
  });

  test('Failed saves require a successful refresh before retrying', () async {
    repository.failSave = true;
    expect(await controller.savePrice(120), isFalse);
    expect(controller.requiresRefresh, isTrue);
    controller.selectMonth(DateTime(2026, 10));
    expect(await controller.savePrice(130), isFalse);
    expect(repository.writes, 1);
    repository.failSave = false;
    await controller.load();
    expect(controller.requiresRefresh, isFalse);
    expect(controller.error, isNull);
    expect(await controller.savePrice(130), isTrue);
    expect(repository.writes, 2);
  });

  test('A successful write remains successful if its refresh fails', () async {
    repository.failRefreshAfterSave = true;
    expect(await controller.savePrice(120), isTrue);
    expect(controller.requiresRefresh, isTrue);
    expect(controller.history.single.pricePerKg, 120);
    expect(await controller.savePrice(130), isFalse);
    expect(repository.writes, 1);
  });

  test(
    'Concurrent saves and month changes are blocked during a write',
    () async {
      repository.pendingSave = Completer<TeaPrice>();
      final saving = controller.savePrice(120);
      expect(controller.saving, isTrue);
      controller.selectMonth(DateTime(2026, 10));
      expect(controller.selectedMonth.month, 9);
      expect(await controller.savePrice(130), isFalse);
      expect(repository.writes, 1);
      repository.pendingSave!.complete(price(amount: 120));
      expect(await saving, isTrue);
      expect(controller.saving, isFalse);
    },
  );
}
