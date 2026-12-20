import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Stores a bounded set of previously loaded responses for one saved session.
class SessionReadCache {
  SessionReadCache({this._storage = const FlutterSecureStorage()});

  final FlutterSecureStorage _storage;
  Future<void> _pending = Future.value();

  String _key(Uri base, String token) =>
      'offline:${sha256.convert(utf8.encode(jsonEncode([base.toString(), token])))}';

  Future<Map<String, dynamic>> _read(String key) async {
    final raw = await _storage.read(key: key);
    if (raw == null) return {};
    return jsonDecode(raw) as Map<String, dynamic>;
  }

  static const _syncKey = '_lastDataSync';

  Future<({Object? data, DateTime? syncedAt})> get(
    Uri base,
    String token,
    Uri uri,
  ) async {
    await _pending;
    try {
      final entries = await _read(_key(base, token));
      return (
        data: entries[uri.toString()],
        syncedAt: DateTime.tryParse(entries[_syncKey]?.toString() ?? '')
            ?.toLocal(),
      );
    } catch (_) {
      return (data: null, syncedAt: null);
    }
  }

  Future<void> put(
    Uri base,
    String token,
    Uri uri,
    Object value, {
    DateTime? syncedAt,
  }) {
    final key = _key(base, token);
    return _enqueue(() async {
      final entries = await _read(key);
      entries.remove(uri.toString());
      entries[uri.toString()] = value;
      if (syncedAt != null) {
        entries[_syncKey] = syncedAt.toUtc().toIso8601String();
      }
      var snapshot = jsonEncode(entries);
      final limit = entries.containsKey(_syncKey) ? 21 : 20;
      while (entries.length > limit || snapshot.length > 200000) {
        final oldest = entries.keys.firstWhere(
          (entry) =>
              entry != _syncKey && !Uri.parse(entry).path.endsWith('/auth/me'),
          orElse: () => entries.keys.firstWhere((entry) => entry != _syncKey),
        );
        entries.remove(oldest);
        snapshot = jsonEncode(entries);
      }
      await _storage.write(key: key, value: snapshot);
    });
  }

  Future<void> clear(Uri base, String token) =>
      _enqueue(() => _storage.delete(key: _key(base, token)));

  Future<void> _enqueue(Future<void> Function() operation) {
    return _pending = _pending.then((_) async {
      try {
        await operation();
      } catch (_) {
        // Storage can be unavailable, for example in a private browser session.
      }
    });
  }
}
