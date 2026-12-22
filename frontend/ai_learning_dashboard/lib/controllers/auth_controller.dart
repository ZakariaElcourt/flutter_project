import 'package:flutter/foundation.dart';

import '../core/network/api_client.dart';
import '../data/services/auth_service.dart';
import '../models/api/auth_models.dart';
import '../services/token_storage.dart';

enum AuthStatus { loading, authenticated, unauthenticated, error }

class AuthController extends ChangeNotifier {
  AuthController({
    required this._authService,
    required this._tokenStorage,
    required this._apiClient,
  }) {
    _apiClient.onUnauthorized = handleUnauthorized;
  }

  final AuthService _authService;
  final TokenStorage _tokenStorage;
  final ApiClient _apiClient;

  AuthStatus _status = AuthStatus.loading;
  AuthUserModel? _user;
  String? _errorMessage;
  bool _isSubmitting = false;

  AuthStatus get status => _status;
  AuthUserModel? get user => _user;
  String? get errorMessage => _errorMessage;
  bool get isSubmitting => _isSubmitting;
  ValueListenable<bool> get isOffline => _apiClient.isOffline;
  ValueListenable<DateTime?> get lastDataSync => _apiClient.lastDataSync;
  bool _loginOffline = false;
  bool get loginOffline => _loginOffline;

  Future<void> initialize() async {
    _loginOffline = false;
    _status = AuthStatus.loading;
    _errorMessage = null;
    notifyListeners();

    try {
      final token = await _tokenStorage.readToken();
      if (token == null || token.trim().isEmpty) {
        _apiClient.setAuthToken(null);
        _user = null;
        _status = AuthStatus.unauthenticated;
        notifyListeners();
        return;
      }

      _apiClient.setAuthToken(token);
      _user = await _authService.me();
      _status = AuthStatus.authenticated;
    } on ApiException catch (error) {
      if (error.isUnauthorized || error.statusCode == 403) {
        await _clearSession();
        _status = AuthStatus.unauthenticated;
      } else {
        _errorMessage = error.message;
        _status = AuthStatus.error;
      }
    } catch (error) {
      _errorMessage = 'Impossible de vérifier la session : $error';
      _status = AuthStatus.error;
    }

    notifyListeners();
  }

  Future<bool> login({required String email, required String password}) async {
    return _authenticate(
      () => _authService.login(email: email, password: password),
    );
  }

  Future<bool> register({
    required String fullName,
    required String email,
    required String password,
  }) async {
    if (_isSubmitting) return false;
    _loginOffline = false;
    _isSubmitting = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _authService.register(
        fullName: fullName,
        email: email,
        password: password,
      );
      await _clearSession();
      _status = AuthStatus.unauthenticated;
      return true;
    } on ApiException catch (error) {
      _errorMessage = error.message;
      return false;
    } catch (error) {
      _errorMessage = 'Erreur d’authentification : $error';
      return false;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  Future<bool> _authenticate(
    Future<AccessTokenResponseModel> Function() request,
  ) async {
    if (_isSubmitting) return false;
    _loginOffline = false;
    _isSubmitting = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final result = await request();
      await _tokenStorage.writeToken(result.accessToken);
      _apiClient.setAuthToken(result.accessToken);
      await _apiClient.cacheCurrentUser(result.user.toJson());
      _user = result.user;
      _status = AuthStatus.authenticated;
      return true;
    } on ApiException catch (error) {
      _loginOffline =
          error.type == ApiErrorType.connection ||
          error.type == ApiErrorType.timeout;
      _errorMessage = error.message;
      return false;
    } catch (error) {
      _errorMessage = 'Erreur d’authentification : $error';
      return false;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  Future<void> logout() async {
    try {
      if (_apiClient.authToken != null) {
        await _apiClient.post(
          '/auth/logout',
          timeout: const Duration(seconds: 4),
        );
      }
    } on ApiException {
      // Local sign-out must still work when the server cannot be reached.
    } finally {
      await _clearSession();
      _errorMessage = null;
      _status = AuthStatus.unauthenticated;
      notifyListeners();
    }
  }

  void handleUnauthorized() {
    if (_status == AuthStatus.unauthenticated) return;
    _clearSession();
    _status = AuthStatus.unauthenticated;
    notifyListeners();
  }

  Future<void> _clearSession() async {
    final clearCache = _apiClient.clearAuthSession();
    _user = null;
    await Future.wait([clearCache, _tokenStorage.deleteToken()]);
  }
}
