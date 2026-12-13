import 'package:flutter/foundation.dart';

import '../models/api/student_profile_model.dart';
import '../models/api/user_preferences_model.dart';
import '../services/settings_repository.dart';

class SettingsController extends ChangeNotifier {
  SettingsController({required this.repository, this.onPreferencesSaved});

  final SettingsRepository repository;
  final void Function(UserPreferencesModel)? onPreferencesSaved;

  StudentProfileModel? _profile;
  UserPreferencesModel? _preferences;
  bool _isLoadingProfile = true;
  bool _isLoadingPreferences = false;
  bool _profileLoaded = false;
  bool _preferencesLoaded = false;
  bool _isSavingProfile = false;
  bool _isSavingPreferences = false;
  String? _profileLoadError;
  String? _preferencesLoadError;
  String? _profileMutationError;
  String? _preferencesMutationError;
  int _loadGeneration = 0;

  StudentProfileModel? get profile => _profile;
  UserPreferencesModel? get preferences => _preferences;
  bool get isLoadingProfile => _isLoadingProfile;
  bool get isLoadingPreferences => _isLoadingPreferences;
  bool get profileLoaded => _profileLoaded;
  bool get preferencesLoaded => _preferencesLoaded;
  bool get isSavingProfile => _isSavingProfile;
  bool get isSavingPreferences => _isSavingPreferences;
  String? get profileLoadError => _profileLoadError;
  String? get preferencesLoadError => _preferencesLoadError;
  String? get profileMutationError => _profileMutationError;
  String? get preferencesMutationError => _preferencesMutationError;

  Future<void> load() async {
    final generation = ++_loadGeneration;
    _isLoadingProfile = true;
    _isLoadingPreferences = false;
    _profileLoaded = false;
    _preferencesLoaded = false;
    _profileLoadError = null;
    _preferencesLoadError = null;
    notifyListeners();

    try {
      _profile = await repository.fetchProfile();
    } on SettingsRepositoryException catch (error) {
      if (generation != _loadGeneration) return;
      _profile = null;
      _profileLoadError = error.message;
      _profileLoaded = true;
      _isLoadingProfile = false;
      _preferencesLoaded = true;
      notifyListeners();
      return;
    } catch (error) {
      if (generation != _loadGeneration) return;
      _profile = null;
      _profileLoadError =
          'Erreur inattendue lors du chargement du profil : $error';
      _profileLoaded = true;
      _isLoadingProfile = false;
      _preferencesLoaded = true;
      notifyListeners();
      return;
    }

    if (generation != _loadGeneration) return;
    _profileLoaded = true;
    _isLoadingProfile = false;
    if (_profile == null) {
      _preferences = null;
      _preferencesLoaded = true;
      _isLoadingPreferences = false;
      _preferencesLoadError = null;
      notifyListeners();
      return;
    }

    notifyListeners();
    await _loadPreferences(generation);
  }

  Future<void> retryPreferences() async {
    if (_profile == null || !_profileLoaded) return;
    await _loadPreferences(_loadGeneration);
  }

  Future<bool> saveProfile(
    StudentProfileInput input, {
    Uint8List? avatarBytes,
    String? avatarFileName,
  }) async {
    if (_isSavingProfile) return false;
    _isSavingProfile = true;
    _profileMutationError = null;
    notifyListeners();

    try {
      _profile = _profile == null
          ? await repository.createProfile(input)
          : await repository.updateProfile(input);
      if (avatarBytes != null) {
        _profile = await repository.uploadAvatar(
          bytes: avatarBytes,
          filename: avatarFileName ?? 'avatar.png',
        );
      }
      _profileLoaded = true;
      _profileLoadError = null;
      _profileMutationError = null;
    } on SettingsRepositoryException catch (error) {
      _profileMutationError = error.message;
      _isSavingProfile = false;
      notifyListeners();
      return false;
    } catch (error) {
      _profileMutationError =
          'Erreur inattendue pendant l’enregistrement du profil : $error';
      _isSavingProfile = false;
      notifyListeners();
      return false;
    }

    _isSavingProfile = false;
    if (_preferences == null) {
      _preferencesLoaded = false;
      await _loadPreferences(_loadGeneration);
    } else {
      notifyListeners();
    }
    return true;
  }

  Future<bool> savePreferences(UserPreferencesInput input) async {
    final profileId = _profile?.id;
    if (profileId == null || _isSavingPreferences) return false;

    _isSavingPreferences = true;
    _preferencesMutationError = null;
    notifyListeners();
    try {
      _preferences = _preferences == null
          ? await repository.createPreferences(profileId, input)
          : await repository.updatePreferences(profileId, input);
      _preferencesLoaded = true;
      _preferencesLoadError = null;
      _preferencesMutationError = null;
      if (_preferences != null) {
        onPreferencesSaved?.call(_preferences!);
      }
    } on SettingsRepositoryException catch (error) {
      _preferencesMutationError = error.message;
      _isSavingPreferences = false;
      notifyListeners();
      return false;
    } catch (error) {
      _preferencesMutationError =
          'Erreur inattendue pendant l’enregistrement des préférences : $error';
      _isSavingPreferences = false;
      notifyListeners();
      return false;
    }

    _isSavingPreferences = false;
    notifyListeners();
    return true;
  }

  Future<void> _loadPreferences(int generation) async {
    if (_profile == null) return;
    _isLoadingPreferences = true;
    _preferencesLoaded = false;
    _preferencesLoadError = null;
    notifyListeners();

    try {
      final preferences = await repository.fetchPreferences();
      if (generation != _loadGeneration) return;
      if (preferences != null && preferences.profileId != _profile!.id) {
        throw const SettingsRepositoryException(
          'Les préférences reçues ne correspondent pas au profil étudiant.',
        );
      }
      _preferences = preferences;
    } on SettingsRepositoryException catch (error) {
      if (generation != _loadGeneration) return;
      _preferences = null;
      _preferencesLoadError = error.message;
    } catch (error) {
      if (generation != _loadGeneration) return;
      _preferences = null;
      _preferencesLoadError =
          'Erreur inattendue lors du chargement des préférences : $error';
    }

    if (generation != _loadGeneration) return;
    _preferencesLoaded = true;
    _isLoadingPreferences = false;
    notifyListeners();
  }
}
