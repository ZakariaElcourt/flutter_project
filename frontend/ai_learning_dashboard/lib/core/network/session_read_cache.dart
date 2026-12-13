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

  Future<Object?> get(Uri base, String token, Uri uri) async {
    await _pending;
    try {
      return (await _read(_key(base, token)))[uri.toString()];
    } catch (_) {
      return null;
    }
  }

  Future<void> put(Uri base, String token, Uri uri, Object value) {
    final key = _key(base, token);
    return _enqueue(() async {
      final entries = await _read(key);
      entries.remove(uri.toString());
      entries[uri.toString()] = value;
      var snapshot = jsonEncode(entries);
      while (entries.length > 20 || snapshot.length > 200000) {
        final oldest = entries.keys.firstWhere(
          (entry) => !Uri.parse(entry).path.endsWith('/auth/me'),
          orElse: () => entries.keys.first,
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
