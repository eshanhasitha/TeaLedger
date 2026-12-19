import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

final localeControllerProvider = NotifierProvider<LocaleController, Locale>(
  LocaleController.new,
);

class LocaleController extends Notifier<Locale> {
  static const _storageKey = 'app_language';

  final _preferences = SharedPreferencesAsync();

  @override
  Locale build() {
    return const Locale('en');
  }

  Future<void> restoreLanguage() async {
    final savedLanguage = await _preferences.getString(_storageKey);

    state = Locale(savedLanguage == 'si' ? 'si' : 'en');
  }

  Future<void> setLanguage(String languageCode) async {
    if (languageCode != 'en' && languageCode != 'si') {
      throw ArgumentError('Unsupported application language.');
    }

    await _preferences.setString(_storageKey, languageCode);

    state = Locale(languageCode);
  }
}
