import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import 'session_read_cache.dart';

enum ApiErrorType { http, connection, timeout, invalidResponse }

class ApiException implements Exception {
  const ApiException({
    required this.type,
    required this.message,
    this.statusCode,
    this.cause,
  });

  final ApiErrorType type;
  final String message;
  final int? statusCode;
  final Object? cause;

  bool get isUnauthorized => statusCode == 401;
  bool get isNotFound => statusCode == 404;
  bool get isValidationError => statusCode == 422;
  bool get isServerError => statusCode != null && statusCode! >= 500;

  @override
  String toString() => message;
}

class ApiClient {
  ApiClient({
    http.Client? client,
    String? baseUrl,
    Duration? timeout,
    this._authToken,
    this.onUnauthorized,
    this._readCache,
  }) : _client = client ?? http.Client(),
       _timeout = timeout ?? ApiConfig.requestTimeout,
       _baseUri = _createBaseUri(baseUrl ?? ApiConfig.baseUrl);

  final SessionReadCache? _readCache;
  final ValueNotifier<bool> isOffline = ValueNotifier(false);
  final lastDataSync = ValueNotifier<DateTime?>(null);
  final http.Client _client;
  final Duration _timeout;
  final Uri _baseUri;
  String? _authToken;
  void Function()? onUnauthorized;

  String? get authToken => _authToken;

  Map<String, String>? avatarHeaders(String url) {
    final uri = Uri.tryParse(url);
    final token = _authToken;
    if (token == null ||
        uri == null ||
        !uri.hasAuthority ||
        uri.scheme != _baseUri.scheme ||
        uri.host != _baseUri.host ||
        uri.port != _baseUri.port ||
        uri.userInfo.isNotEmpty ||
        !RegExp(r'^/uploads/avatars/user_[0-9]+_[a-f0-9]{32}\.(png|jpeg|jpg)$')
            .hasMatch(uri.path)) {
      return null;
    }
    return {'Authorization': 'Bearer $token'};
  }

  void setAuthToken(String? token) {
    final normalized = token?.trim();
    final nextToken = (normalized == null || normalized.isEmpty)
        ? null
        : normalized;
    if (_authToken != nextToken) {
      isOffline.value = false;
      lastDataSync.value = null;
    }
    _authToken = nextToken;
  }

  Future<void> clearAuthSession() async {
    final token = _authToken;
    setAuthToken(null);
    if (token != null) await _readCache?.clear(_baseUri, token);
  }

  Future<void> cacheCurrentUser(Map<String, Object?> user) async {
    final token = _authToken;
    if (token != null) {
      await _readCache?.put(_baseUri, token, _buildUri('/auth/me', null), user);
    }
  }

  Map<String, String> _buildHeaders() {
    final token = _authToken;
    return {
      'Accept': 'application/json',
      'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }

  Future<Object?> get(
    String path, {
    Map<String, Object?>? queryParameters,
  }) async {
    final uri = _buildUri(path, queryParameters);
    final token = _authToken;
    final root = path.split('/').where((part) => part.isNotEmpty).firstOrNull;
    final cacheable =
        token != null &&
        (path == '/auth/me' ||
            const {
              'dashboard',
              'modules',
              'assessments',
              'statistics',
              'study-sessions',
              'profile',
              'preferences',
              'recommendations',
            }.contains(root));
    try {
      final result = await _send(
        uri,
        () => _client.get(uri, headers: _buildHeaders()),
      );
      if (cacheable && token == _authToken && result != null) {
        final syncedAt = path == '/auth/me' ? null : DateTime.now();
        if (syncedAt != null) lastDataSync.value = syncedAt;
        await _readCache?.put(_baseUri, token, uri, result, syncedAt: syncedAt);
      }
      return result;
    } on ApiException catch (error) {
      if (cacheable &&
          token == _authToken &&
          (error.type == ApiErrorType.connection ||
              error.type == ApiErrorType.timeout)) {
        final cached = await _readCache?.get(_baseUri, token, uri);
        if (cached != null && token == _authToken) {
          lastDataSync.value ??= cached.syncedAt;
          if (cached.data != null) return cached.data;
        }
      }
      rethrow;
    }
  }

  Future<Object?> post(
    String path, {
    Object? body,
    Map<String, Object?>? queryParameters,
    Duration? timeout,
  }) {
    final uri = _buildUri(path, queryParameters);
    return _send(
      uri,
      () => _client.post(
        uri,
        headers: _buildHeaders(),
        body: body == null ? null : jsonEncode(body),
      ),
      timeout: timeout,
    );
  }

  Future<Object?> put(
    String path, {
    Object? body,
    Map<String, Object?>? queryParameters,
  }) {
    final uri = _buildUri(path, queryParameters);
    return _send(
      uri,
      () => _client.put(
        uri,
        headers: _buildHeaders(),
        body: body == null ? null : jsonEncode(body),
      ),
    );
  }

  Future<Object?> delete(String path, {Map<String, Object?>? queryParameters}) {
    final uri = _buildUri(path, queryParameters);
    return _send(uri, () => _client.delete(uri, headers: _buildHeaders()));
  }

  Future<Object?> postMultipart(
    String path, {
    required String field,
    required List<int> bytes,
    required String filename,
    Map<String, Object?>? queryParameters,
    Duration? timeout,
  }) {
    final uri = _buildUri(path, queryParameters);
    return _send(uri, () async {
      final request = http.MultipartRequest('POST', uri);
      final token = _authToken;
      request.headers['Accept'] = 'application/json';
      if (token != null) {
        request.headers['Authorization'] = 'Bearer $token';
      }
      request.files.add(
        http.MultipartFile.fromBytes(field, bytes, filename: filename),
      );
      final streamed = await _client.send(request);
      return http.Response.fromStream(streamed);
    }, timeout: timeout);
  }

  Uri _buildUri(String path, Map<String, Object?>? queryParameters) {
    final relativePath = path.startsWith('/') ? path.substring(1) : path;
    final uri = _baseUri.resolve(relativePath);
    if (queryParameters == null) return uri;

    final parameters = <String, String>{
      for (final entry in queryParameters.entries)
        if (entry.value != null) entry.key: entry.value.toString(),
    };
    return uri.replace(queryParameters: parameters.isEmpty ? null : parameters);
  }

  Future<Object?> _send(
    Uri uri,
    Future<http.Response> Function() send, {
    Duration? timeout,
  }) async {
    final token = _authToken;
    late final http.Response response;
    try {
      response = await send().timeout(timeout ?? _timeout);
    } on TimeoutException catch (error) {
      if (token != null && token == _authToken) isOffline.value = true;
      throw ApiException(
        type: ApiErrorType.timeout,
        message: 'La requête vers le serveur a dépassé le délai autorisé.',
        cause: error,
      );
    } on http.ClientException catch (error) {
      if (token != null && token == _authToken) isOffline.value = true;
      throw ApiException(
        type: ApiErrorType.connection,
        message:
            'Impossible de se connecter à l’API ($uri). Vérifiez '
            'l’adresse du serveur et votre connexion réseau.',
        cause: error,
      );
    }

    if (token != null && token == _authToken) isOffline.value = false;
    if (response.statusCode < 200 || response.statusCode >= 300) {
      if (response.statusCode == 401 && token == _authToken) {
        onUnauthorized?.call();
      }
      final payload = _tryDecode(response.body);
      final detail = _extractDetail(payload);
      final statusMessage = _statusMessage(response.statusCode);
      throw ApiException(
        type: ApiErrorType.http,
        statusCode: response.statusCode,
        message: detail == null ? statusMessage : '$statusMessage $detail',
      );
    }

    if (response.body.trim().isEmpty) return null;
    try {
      return jsonDecode(response.body);
    } on FormatException catch (error) {
      throw ApiException(
        type: ApiErrorType.invalidResponse,
        message: 'Le serveur a renvoyé une réponse JSON invalide.',
        cause: error,
      );
    }
  }

  Object? _tryDecode(String body) {
    if (body.trim().isEmpty) return null;
    try {
      return jsonDecode(body);
    } on FormatException {
      return body;
    }
  }

  String? _extractDetail(Object? payload) {
    if (payload is Map) {
      final detail = payload['detail'] ?? payload['message'];
      if (detail is String && detail.trim().isNotEmpty) return detail.trim();
      if (detail is List) {
        final messages = detail
            .map((item) {
              if (item is Map) {
                final location = item['loc'];
                final message = item['msg'];
                final field = location is List && location.isNotEmpty
                    ? location.map((part) => part.toString()).join('.')
                    : null;
                if (message is String && field != null) {
                  return '$field: $message';
                }
                if (message is String) {
                  return message;
                }
              }
              return item.toString();
            })
            .where((message) => message.isNotEmpty)
            .toList();
        if (messages.isNotEmpty) return messages.join('; ');
      }
      if (detail != null) return detail.toString();
    }
    if (payload is String && payload.trim().isNotEmpty) {
      return payload.trim();
    }
    return null;
  }

  String _statusMessage(int statusCode) {
    switch (statusCode) {
      case 400:
        return 'Requête refusée (HTTP 400).';
      case 401:
        return 'Session expirée ou non authentifiée (HTTP 401).';
      case 404:
        return 'Ressource introuvable (HTTP 404).';
      case 422:
        return 'Données invalides (HTTP 422).';
      case 500:
        return 'Erreur interne du serveur (HTTP 500).';
      default:
        return 'La requête a échoué (HTTP $statusCode).';
    }
  }

  static Uri _createBaseUri(String baseUrl) {
    final normalized = baseUrl.endsWith('/') ? baseUrl : '$baseUrl/';
    final uri = Uri.parse(normalized);
    if (!uri.hasScheme || uri.host.isEmpty) {
      throw ArgumentError.value(baseUrl, 'baseUrl', 'URL absolue requise.');
    }
    return uri;
  }

  void close() {
    _client.close();
    isOffline.dispose();
    lastDataSync.dispose();
  }
}

final ApiClient sharedApiClient = ApiClient(readCache: SessionReadCache());
