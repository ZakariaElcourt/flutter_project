import 'package:flutter/material.dart';

import '../models/api/user_preferences_model.dart';
import '../services/display_preferences_storage.dart';
import '../services/settings_repository.dart';

export '../services/display_preferences_storage.dart'
    show AccentChoice, AppFontSize;

class AppPreferencesController extends ChangeNotifier {
  AppPreferencesController({
    required this.repository,
    this._displayStorage = const SecureDisplayPreferencesStorage(),
  });

  final SettingsRepository repository;
  final DisplayPreferencesStorage _displayStorage;

  DisplayChoices _display = const DisplayChoices();
  Future<void> _displayWrites = Future<void>.value();
  int? _displayUserId;
  int _sessionVersion = 0;
  int _displayVersion = 0;
  bool _disposed = false;

  AccentChoice get accent => _display.accent;
  AppFontSize get fontSize => _display.fontSize;
  bool get highContrast => _display.highContrast;

  Future<bool> setAccent(AccentChoice value) =>
      _saveDisplay(_display.copyWith(accent: value));

  Future<bool> setFontSize(AppFontSize value) =>
      _saveDisplay(_display.copyWith(fontSize: value));

  Future<bool> setHighContrast(bool value) =>
      _saveDisplay(_display.copyWith(highContrast: value));

  Future<bool> _saveDisplay(DisplayChoices next) async {
    _displayVersion++;
    _display = next;
    notifyListeners();
    final user = _displayUserId;
    if (user == null) return true;
    var saved = false;
    _displayWrites = _displayWrites.then((_) async {
      try {
        await _displayStorage.write(user, next);
        saved = true;
      } catch (_) {
        // Preserve the current appearance when local storage is unavailable.
      }
    });
    await _displayWrites;
    return saved;
  }

  Future<void> _loadDisplay(int user, int session, int version) async {
    try {
      await _displayWrites;
      final saved = await _displayStorage.read(user);
      if (_disposed ||
          session != _sessionVersion ||
          version != _displayVersion) {
        return;
      }
      _display = saved;
      notifyListeners();
    } catch (_) {
      // A missing storage plugin or malformed data must not block sign-in.
    }
  }

  Widget wrapTextScale(BuildContext context, Widget child) {
    if (fontSize == AppFontSize.system) return child;
    final media = MediaQuery.of(context);
    return MediaQuery(
      data: media.copyWith(
        textScaler: _DisplayTextScaler(media.textScaler, fontSize.factor),
      ),
      child: child,
    );
  }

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

  Future<void> loadForAuthenticatedUser({int? userId}) async {
    final session = ++_sessionVersion;
    if (_displayUserId != userId) {
      _displayUserId = userId;
      _display = const DisplayChoices();
    }
    final display = userId == null
        ? Future<void>.value()
        : _loadDisplay(userId, session, _displayVersion);
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final prefs = await repository.fetchPreferences();
      if (_disposed || session != _sessionVersion) return;
      _preferences = prefs;
      if (prefs != null) {
        _themeMode = parseThemeMode(prefs.theme);
        _languageCode = prefs.language;
      } else {
        _themeMode = ThemeMode.system;
        _languageCode = 'fr';
      }
    } catch (error) {
      if (!_disposed && session == _sessionVersion) {
        _errorMessage = error.toString();
      }
    } finally {
      if (!_disposed && session == _sessionVersion) {
        _isLoading = false;
        notifyListeners();
      }
      await display;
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
    _sessionVersion++;
    _displayUserId = null;
    _display = const DisplayChoices();
    _preferences = null;
    _themeMode = ThemeMode.system;
    _languageCode = 'fr';
    _isLoading = false;
    _isSaving = false;
    _errorMessage = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

class _DisplayTextScaler extends TextScaler {
  const _DisplayTextScaler(this.system, this.factor);

  final TextScaler system;
  final double factor;

  @override
  double scale(double fontSize) => system.scale(fontSize) * factor;

  @override
  double get textScaleFactor => scale(14) / 14;

  @override
  bool operator ==(Object other) =>
      other is _DisplayTextScaler &&
      other.system == system &&
      other.factor == factor;

  @override
  int get hashCode => Object.hash(system, factor);
}
