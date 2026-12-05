import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart' show ChangeNotifierProvider;

import '../../../core/auth/auth_providers.dart';
import 'farmer_model.dart';
import 'farmer_repository.dart';

final farmerRepositoryProvider = Provider<FarmerRepository>((ref) {
  return FarmerRepository(ref.read(apiClientProvider));
});

final farmerControllerProvider = ChangeNotifierProvider<FarmerController>((
  ref,
) {
  return FarmerController(ref.read(farmerRepositoryProvider));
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

  List<Farmer> get farmers => List.unmodifiable(_farmers);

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

  Future<void> loadFarmers({bool refresh = true}) async {
    if (_isLoading || _isLoadingMore) return;

    if (refresh) {
      _page = 1;
      _isLoading = true;
      _farmers = [];
    } else {
      if (_page >= _totalPages) return;
      _isLoadingMore = true;
    }

    _errorMessage = null;
    notifyListeners();

    try {
      final nextPage = refresh ? 1 : _page + 1;

      final result = await _repository.getFarmers(
        page: nextPage,
        pageSize: 20,
        search: _search,
        isActive: _isActive,
      );

      if (refresh) {
        _farmers = result.items;
      } else {
        _farmers = [..._farmers, ...result.items];
      }

      _page = result.page;
      _totalPages = result.totalPages;
      _totalCount = result.totalCount;
    } catch (error) {
      _errorMessage = _repository.getErrorMessage(error);
    } finally {
      _isLoading = false;
      _isLoadingMore = false;
      notifyListeners();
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

  Future<void> loadFarmerDetails(String farmerId) async {
    _isLoadingDetails = true;
    _detailsError = null;
    _selectedFarmer = null;
    notifyListeners();

    try {
      _selectedFarmer = await _repository.getFarmerDetails(farmerId);
    } catch (error) {
      _detailsError = _repository.getErrorMessage(error);
    } finally {
      _isLoadingDetails = false;
      notifyListeners();
    }
  }

  void clearSelectedFarmer() {
    _selectedFarmer = null;
    _detailsError = null;
    notifyListeners();
  }
}
