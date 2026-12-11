import 'package:flutter/material.dart';

import '../models/api/user_preferences_model.dart';
import '../services/settings_repository.dart';

class AppPreferencesController extends ChangeNotifier {
  AppPreferencesController({required this.repository});

  final SettingsRepository repository;

  UserPreferencesModel? _preferences;
  ThemeMode _themeMode = ThemeMode.system;
  String _languageCode = 'fr';
  bool _isLoading = false;
  bool _isSaving = false;
  String? _errorMessage;

  UserPreferencesModel? get preferences => _preferences;
  ThemeMode get themeMode => _themeMode;
  String get languageCode => _languageCode;
  Locale get locale => Locale(_languageCode);
  bool get isLoading => _isLoading;
  bool get isSaving => _isSaving;
  String? get errorMessage => _errorMessage;

  static ThemeMode parseThemeMode(String? theme) {
    return switch (theme) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
  }

  Future<void> loadForAuthenticatedUser() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final prefs = await repository.fetchPreferences();
      _preferences = prefs;
      if (prefs != null) {
        _themeMode = parseThemeMode(prefs.theme);
        _languageCode = prefs.language;
      } else {
        _themeMode = ThemeMode.system;
        _languageCode = 'fr';
      }
    } catch (error) {
      _errorMessage = error.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void applySavedPreferences(UserPreferencesModel prefs) {
    _preferences = prefs;
    _themeMode = parseThemeMode(prefs.theme);
    _languageCode = prefs.language;
    _errorMessage = null;
    notifyListeners();
  }

  Future<bool> setTheme(String theme) async {
    if (_isSaving) return false;
    _isSaving = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final current = _preferences;
      final input = UserPreferencesInput(
        theme: theme,
        notificationsEnabled: current?.notificationsEnabled ?? true,
        language: current?.language ?? _languageCode,
      );
      final UserPreferencesModel saved;
      if (current != null) {
        saved = await repository.updatePreferences(current.profileId, input);
      } else {
        final profile = await repository.fetchProfile();
        if (profile == null) {
          throw const SettingsRepositoryException(
            'Aucun profil étudiant associé pour enregistrer le thème.',
          );
        }
        saved = await repository.createPreferences(profile.id, input);
      }
      applySavedPreferences(saved);
      return true;
    } catch (error) {
      _errorMessage = error.toString();
      return false;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  void reset() {
    _preferences = null;
    _themeMode = ThemeMode.system;
    _languageCode = 'fr';
    _isLoading = false;
    _isSaving = false;
    _errorMessage = null;
    notifyListeners();
  }
}
