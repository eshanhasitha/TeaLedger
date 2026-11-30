import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/legacy.dart';

import '../data/auth_models.dart';
import '../data/auth_repository.dart';
import '../../../../core/auth/auth_providers.dart';

class AccountProfileController extends ChangeNotifier {
  AccountProfileController(this._repository);

  final AuthRepository _repository;

  UserProfile? _profile;
  bool _isLoading = false;
  String? _errorMessage;

  UserProfile? get profile => _profile;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  Future<void> loadProfile() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _profile = await _repository.getProfile();
    } catch (error) {
      _errorMessage = _repository.getErrorMessage(error);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}

final accountProfileControllerProvider =
    ChangeNotifierProvider<AccountProfileController>((ref) {
      return AccountProfileController(ref.read(authRepositoryProvider));
    });
