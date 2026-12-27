import 'package:flutter/foundation.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:flutter_riverpod/legacy.dart' show ChangeNotifierProvider;

import '../../../../core/auth/auth_providers.dart';

import 'tea_price_model.dart';
import 'tea_price_repository.dart';

final teaPriceRepositoryProvider = Provider<TeaPriceRepository>((ref) {
  return TeaPriceRepository(ref.read(apiClientProvider));
});

final teaPriceControllerProvider =
    ChangeNotifierProvider.autoDispose<TeaPriceController>((ref) {
      return TeaPriceController(ref.read(teaPriceRepositoryProvider));
    });

class TeaPriceController extends ChangeNotifier {
  TeaPriceController(this._repository);

  final TeaPriceRepository _repository;

  TeaPrice? _currentPrice;

  List<TeaPrice> _history = [];

  DateTime _selectedMonth = DateTime(
    DateTime.now().toUtc().year,
    DateTime.now().toUtc().month,
  );

  bool _loading = false;
  bool _saving = false;
  bool _disposed = false;
  bool _requiresRefresh = false;

  String? _error;

  TeaPrice? get currentPrice => _currentPrice;

  List<TeaPrice> get history => List.unmodifiable(_history);

  DateTime get selectedMonth => _selectedMonth;

  bool get loading => _loading;
  bool get saving => _saving;

  bool get requiresRefresh => _requiresRefresh;

  String? get error => _error;

  TeaPrice? get selectedMonthPrice {
    for (final price in _history) {
      if (price.matchesMonth(_selectedMonth)) {
        return price;
      }
    }

    return null;
  }

  List<TeaPrice> get previousPrices {
    final now = DateTime.now().toUtc();

    final currentMonth = DateTime(now.year, now.month);

    return _history
        .where((price) => price.monthDate.isBefore(currentMonth))
        .toList();
  }

  void _notify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  Future<void> load() async {
    if (_disposed || _loading || _saving) {
      return;
    }

    _loading = true;
    _error = null;

    _notify();

    try {
      final results = await Future.wait([
        _repository.getCurrentPrice(),
        _repository.getPriceHistory(),
      ]);

      if (_disposed) return;

      _currentPrice = results[0] as TeaPrice?;

      _history = results[1] as List<TeaPrice>;

      _requiresRefresh = false;
    } catch (error) {
      if (_disposed) return;

      _error = _repository.getErrorMessage(error);

      _requiresRefresh = true;
    } finally {
      _loading = false;
      _notify();
    }
  }

  void selectMonth(DateTime date) {
    if (_disposed || _saving || _loading) {
      return;
    }

    _selectedMonth = DateTime(date.year, date.month);

    if (!_requiresRefresh) {
      _error = null;
    }

    _notify();
  }

  Future<bool> savePrice(double amount) async {
    if (_disposed || _saving || _loading || _requiresRefresh) {
      return false;
    }

    if (!amount.isFinite || amount <= 0 || amount > 1000000) {
      _error = 'Enter a valid price per kg.';
      _notify();
      return false;
    }

    final year = _selectedMonth.year;
    final month = _selectedMonth.month;

    // Preserve the existing effective date.
    // New prices apply from the first UTC
    // day of the selected month.
    final effectiveFrom =
        selectedMonthPrice?.effectiveFrom ?? DateTime.utc(year, month, 1);

    _saving = true;
    _error = null;

    _notify();

    try {
      final saved = await _repository.saveMonthlyPrice(
        year: year,
        month: month,
        pricePerKg: amount,
        effectiveFrom: effectiveFrom,
      );

      if (_disposed) return false;

      _history = [
        saved,
        ..._history.where(
          (price) => price.year != saved.year || price.month != saved.month,
        ),
      ];

      _history.sort((a, b) => b.monthDate.compareTo(a.monthDate));
    } catch (error) {
      if (_disposed) return false;

      _error =
          '${_repository.getErrorMessage(error)} '
          'Refresh records before retrying.';

      _requiresRefresh = true;

      return false;
    } finally {
      _saving = false;
      _notify();
    }

    // Refresh the authoritative current price
    // and history after a successful PUT.
    await load();

    return true;
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
