import 'dart:typed_data';

import '../core/network/api_client.dart';

class ChatRepository {
  ChatRepository(this.client);

  final ApiClient client;

  String? get session => client.authToken;

  static Map<String, dynamic> _map(Object? json) =>
      Map<String, dynamic>.from(json as Map);

  static List<Map<String, dynamic>> rows(Object? json) =>
      (json as List? ?? const []).map(_map).toList(growable: false);

  static String _path(String id) =>
      '/chat/conversations/${Uri.encodeComponent(id)}';

  Future<List<Map<String, dynamic>>> conversations() async =>
      rows(await client.get('/chat/conversations'));

  Future<Map<String, dynamic>> create() async =>
      _map(await client.post('/chat/conversations', body: const {}));

  Future<Map<String, dynamic>> read(String id) async =>
      _map(await client.get(_path(id)));

  Future<void> rename(String id, String title) async {
    await client.put(_path(id), body: {'title': title});
  }

  Future<void> delete(String id) async {
    await client.delete(_path(id));
  }

  Future<void> send(String id, String question, String mode) async {
    await client.post(
      '${_path(id)}/messages',
      body: {'question': question, 'mode': mode},
      timeout: const Duration(seconds: 95),
    );
  }

  Future<void> upload(String id, String filename, Uint8List bytes) async {
    await client.postMultipart(
      '${_path(id)}/documents',
      field: 'file',
      bytes: bytes,
      filename: filename,
      timeout: const Duration(seconds: 95),
    );
  }

  Future<void> removeDocument(String id, String documentId) async {
    await client.delete(
      '${_path(id)}/documents/${Uri.encodeComponent(documentId)}',
    );
  }
}
