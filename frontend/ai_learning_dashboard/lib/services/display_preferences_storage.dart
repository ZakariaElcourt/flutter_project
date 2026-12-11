import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

enum AccentChoice { blue, violet, teal }

enum AppFontSize {
  system(1.0),
  large(1.15),
  extraLarge(1.3);

  const AppFontSize(this.factor);
  final double factor;
}

class DisplayChoices {
  const DisplayChoices({
    this.accent = AccentChoice.blue,
    this.fontSize = AppFontSize.system,
    this.highContrast = false,
  });

  final AccentChoice accent;
  final AppFontSize fontSize;
  final bool highContrast;

  DisplayChoices copyWith({
    AccentChoice? accent,
    AppFontSize? fontSize,
    bool? highContrast,
  }) => DisplayChoices(
    accent: accent ?? this.accent,
    fontSize: fontSize ?? this.fontSize,
    highContrast: highContrast ?? this.highContrast,
  );
}

abstract interface class DisplayPreferencesStorage {
  Future<DisplayChoices> read(int userId);
  Future<void> write(int userId, DisplayChoices choices);
}

class SecureDisplayPreferencesStorage implements DisplayPreferencesStorage {
  const SecureDisplayPreferencesStorage({
    this._storage = const FlutterSecureStorage(),
  });

  final FlutterSecureStorage _storage;

  String _key(int userId) => 'dashboard_display_v1_$userId';

  @override
  Future<DisplayChoices> read(int userId) async {
    final encoded = await _storage.read(key: _key(userId));
    if (encoded == null) return const DisplayChoices();
    final data = jsonDecode(encoded);
    if (data is! Map<String, dynamic>) return const DisplayChoices();
    return DisplayChoices(
      accent:
          AccentChoice.values.asNameMap()[data['accent']] ?? AccentChoice.blue,
      fontSize:
          AppFontSize.values.asNameMap()[data['fontSize']] ??
          AppFontSize.system,
      highContrast: data['highContrast'] == true,
    );
  }

  @override
  Future<void> write(int userId, DisplayChoices choices) {
    return _storage.write(
      key: _key(userId),
      value: jsonEncode({
        'accent': choices.accent.name,
        'fontSize': choices.fontSize.name,
        'highContrast': choices.highContrast,
      }),
    );
  }
}
