import '../../models/api/api_json.dart';

Map<String, dynamic> parseJsonObject(Object? response, String endpoint) {
  return requireJsonMap(response, context: endpoint);
}

List<T> parseJsonArray<T>(
  Object? response,
  String endpoint,
  T Function(JsonMap) fromJson,
) {
  if (response is! List) {
    throw FormatException('Expected a list in the response from $endpoint.');
  }
  return response
      .map((item) => fromJson(requireJsonMap(item, context: endpoint)))
      .toList(growable: false);
}
