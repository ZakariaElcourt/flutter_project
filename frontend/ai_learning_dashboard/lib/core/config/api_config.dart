import 'package:flutter/foundation.dart';

abstract final class ApiConfig {
  /// Set `API_BASE_URL` with `--dart-define` to target a device on the LAN.
  static const String _baseUrlOverride = String.fromEnvironment('API_BASE_URL');

  static const Duration requestTimeout = Duration(seconds: 15);

  static String get baseUrl {
    final override = _baseUrlOverride.trim();
    if (override.isNotEmpty) return override;

    if (kIsWeb) return 'http://127.0.0.1:8000';
    if (defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:8000';
    }
    return 'http://127.0.0.1:8000';
  }

  /// Résout une URL de média relative renvoyée par l'API.
  static String resolveMediaUrl(String path) {
    final trimmed = path.trim();
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return trimmed;
    }
    final base = baseUrl.endsWith('/')
        ? baseUrl.substring(0, baseUrl.length - 1)
        : baseUrl;
    return trimmed.startsWith('/') ? '$base$trimmed' : '$base/$trimmed';
  }
}
