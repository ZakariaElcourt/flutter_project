typedef JsonMap = Map<String, dynamic>;

JsonMap requireJsonMap(Object? value, {String context = 'response'}) {
  if (value is Map<String, dynamic>) return value;
  if (value is Map) {
    return value.map((key, value) => MapEntry(key.toString(), value));
  }
  throw FormatException('Expected an object for $context.');
}

List<T> readJsonList<T>(
  JsonMap json,
  String key,
  T Function(JsonMap) fromJson,
) {
  final value = json[key];
  if (value is! List) {
    throw FormatException('Expected a list in "$key".');
  }
  return value
      .map((item) => fromJson(requireJsonMap(item, context: key)))
      .toList(growable: false);
}

int readJsonInt(JsonMap json, String key) {
  final value = json[key];
  if (value is int) return value;
  if (value is num) return value.toInt();
  throw FormatException('Expected an integer in "$key".');
}

double readJsonDouble(JsonMap json, String key) {
  final value = json[key];
  if (value is num) return value.toDouble();
  throw FormatException('Expected a number in "$key".');
}

double? readNullableJsonDouble(JsonMap json, String key) {
  final value = json[key];
  if (value == null) return null;
  if (value is num) return value.toDouble();
  throw FormatException('Expected a number or null in "$key".');
}

String readJsonString(JsonMap json, String key) {
  final value = json[key];
  if (value is String) return value;
  throw FormatException('Expected a string in "$key".');
}

String? readNullableJsonString(JsonMap json, String key) {
  final value = json[key];
  if (value == null) return null;
  if (value is String) return value;
  throw FormatException('Expected a string or null in "$key".');
}

DateTime readJsonDateTime(JsonMap json, String key) {
  final value = readJsonString(json, key);
  try {
    return DateTime.parse(value);
  } on FormatException {
    throw FormatException('Invalid date in "$key".');
  }
}

DateTime? readNullableJsonDateTime(JsonMap json, String key) {
  if (json[key] == null) return null;
  return readJsonDateTime(json, key);
}

List<String> readJsonStringList(JsonMap json, String key) {
  final value = json[key];
  if (value is! List || value.any((item) => item is! String)) {
    throw FormatException('Expected a list of strings in "$key".');
  }
  return value.cast<String>().toList(growable: false);
}
