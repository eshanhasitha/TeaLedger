import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:flutter_riverpod/legacy.dart'
    show ChangeNotifierProvider;

import '../../../core/auth/auth_providers.dart';

import 'farmer_model.dart';
import 'farmer_repository.dart';

final farmerRepositoryProvider =
    Provider<FarmerRepository>((ref) {
  return FarmerRepository(
    ref.read(apiClientProvider),
  );
});

final farmerControllerProvider =
    ChangeNotifierProvider<FarmerController>((ref) {
  return FarmerController(
    ref.read(farmerRepositoryProvider),
  );
});

class FarmerController extends ChangeNotifier {
  FarmerController(this._repository);

  final FarmerRepository _repository;

  List<Farmer> _farmers = [];

  Farmer? _selectedFarmer;

  int _page = 1;
  int _totalPages = 0;
  int _totalCount = 0;

  String _search = '';

  bool? _isActive;

  bool _isLoading = false;
  bool _isLoadingMore = false;
  bool _isLoadingDetails = false;

  String? _errorMessage;
  String? _detailsError;

  int _listRequestVersion = 0;
  int _detailsRequestVersion = 0;

  bool _disposed = false;

  List<Farmer> get farmers =>
      List.unmodifiable(_farmers);

  Farmer? get selectedFarmer => _selectedFarmer;

  int get page => _page;
  int get totalPages => _totalPages;
  int get totalCount => _totalCount;

  String get search => _search;
  bool? get isActive => _isActive;

  bool get isLoading => _isLoading;

  bool get isLoadingMore => _isLoadingMore;

  bool get isLoadingDetails => _isLoadingDetails;

  String? get errorMessage => _errorMessage;

  String? get detailsError => _detailsError;

  void _notify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  Future<void> loadFarmers({
    bool refresh = true,
  }) async {
    if (_disposed) return;

    if (!refresh &&
        (_isLoading ||
            _isLoadingMore ||
            _page >= _totalPages)) {
      return;
    }

    final requestVersion = ++_listRequestVersion;

    final nextPage = refresh ? 1 : _page + 1;

    final search = _search;
    final active = _isActive;

    if (refresh) {
      _isLoading = true;
      _isLoadingMore = false;

      _page = 1;
      _totalPages = 0;
      _totalCount = 0;

      _farmers = [];
    } else {
      _isLoadingMore = true;
    }

    _errorMessage = null;

    _notify();

    try {
      final result = await _repository.getFarmers(
        page: nextPage,
        pageSize: 20,
        search: search,
        isActive: active,
      );

      if (_disposed ||
          requestVersion != _listRequestVersion) {
        return;
      }

      if (refresh) {
        _farmers = result.items;
      } else {
        final uniqueFarmers = <String, Farmer>{
          for (final farmer in _farmers)
            farmer.farmerId: farmer,

          for (final farmer in result.items)
            farmer.farmerId: farmer,
        };

        _farmers = uniqueFarmers.values.toList();
      }

      _page = result.page;
      _totalPages = result.totalPages;
      _totalCount = result.totalCount;
    } catch (error) {
      if (_disposed ||
          requestVersion != _listRequestVersion) {
        return;
      }

      _errorMessage =
          _repository.getErrorMessage(error);
    } finally {
      if (!_disposed &&
          requestVersion == _listRequestVersion) {
        _isLoading = false;
        _isLoadingMore = false;

        _notify();
      }
    }
  }

  Future<void> searchFarmers(String value) async {
    _search = value.trim();

    await loadFarmers();
  }

  Future<void> filterByStatus(bool? active) async {
    _isActive = active;

    await loadFarmers();
  }

  Future<void> loadMore() async {
    await loadFarmers(refresh: false);
  }

  Future<void> loadFarmerDetails(
    String farmerId,
  ) async {
    if (_disposed) return;

    final requestVersion =
        ++_detailsRequestVersion;

    _isLoadingDetails = true;
    _detailsError = null;
    _selectedFarmer = null;

    _notify();

    try {
      final farmer =
          await _repository.getFarmerDetails(
        farmerId,
      );

      if (_disposed ||
          requestVersion != _detailsRequestVersion) {
        return;
      }

      _selectedFarmer = farmer;
    } catch (error) {
      if (_disposed ||
          requestVersion != _detailsRequestVersion) {
        return;
      }

      _detailsError =
          _repository.getErrorMessage(error);
    } finally {
      if (!_disposed &&
          requestVersion == _detailsRequestVersion) {
        _isLoadingDetails = false;

        _notify();
      }
    }
  }

  void clearSelectedFarmer() {
    _detailsRequestVersion++;

    _selectedFarmer = null;
    _detailsError = null;
    _isLoadingDetails = false;

    _notify();
  }

  @override
  void dispose() {
    _disposed = true;

    _listRequestVersion++;
    _detailsRequestVersion++;

    super.dispose();
  }
}