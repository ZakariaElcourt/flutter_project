import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

abstract final class FocusService {
  static const channel = MethodChannel('dashboard/focus');
  static bool get supported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  static Future<Map<String, dynamic>?> state(String owner) async {
    if (!supported) return null;
    try {
      final data = await channel.invokeMapMethod<String, dynamic>('state');
      return data?['owner'] == owner ? data : null;
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }

  static Future<void> stop() async {
    if (!supported) return;
    try {
      await channel.invokeMethod<void>('stop');
    } on MissingPluginException {
      return;
    } on PlatformException {
      return;
    }
  }

  static Future<bool> start({
    required int module,
    required String owner,
    required DateTime end,
    required bool rest,
    required int minutes,
    required int pauseMinutes,
    required String label,
    required String done,
  }) async {
    if (!supported) return false;
    try {
      await channel.invokeMethod<void>('start', {
        'module': module,
        'owner': owner,
        'end': end.millisecondsSinceEpoch,
        'rest': rest,
        'minutes': minutes,
        'pauseMinutes': pauseMinutes,
        'label': label,
        'done': done,
      });
      return true;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }
}
