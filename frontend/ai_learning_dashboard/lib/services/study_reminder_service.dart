import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

typedef StudyReminder = ({int id, DateTime date});

enum ReminderResult { scheduled, permissionDenied, datePassed, cancelled }

class StudyReminderService {
  StudyReminderService();

  static final instance = StudyReminderService();
  static bool get isSupported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  final _plugin = FlutterLocalNotificationsPlugin();
  Future<void>? _initializing;
  Future<void> _clearing = Future.value();
  int _generation = 0;
  bool _enabled = true;

  void setEnabled(bool value) {
    if (value == _enabled) return;
    _enabled = value;
    if (!value) unawaited(_clear());
  }

  Future<void> _initialize() async {
    try {
      await (_initializing ??= _plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('ic_study_reminder'),
          iOS: DarwinInitializationSettings(
            requestAlertPermission: false,
            requestBadgePermission: false,
            requestSoundPermission: false,
          ),
        ),
      ));
    } catch (_) {
      _initializing = null;
      rethrow;
    }
  }

  Future<List<StudyReminder>> pending() async {
    await _clearing;
    await _initialize();
    final requests = await _plugin.pendingNotificationRequests();
    final result = [
      for (final request in requests)
        if (DateTime.tryParse(request.payload ?? '') case final date?)
          (id: request.id, date: date.toLocal()),
    ];
    return result..sort((a, b) => a.date.compareTo(b.date));
  }

  Future<ReminderResult> schedule({
    required DateTime date,
    required String title,
    required String body,
  }) async {
    if (!_enabled) return ReminderResult.cancelled;
    final generation = _generation;
    final requests = await pending();
    final granted = switch (defaultTargetPlatform) {
      TargetPlatform.android =>
        await _plugin
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >()
            ?.requestNotificationsPermission(),
      TargetPlatform.iOS =>
        await _plugin
            .resolvePlatformSpecificImplementation<
              IOSFlutterLocalNotificationsPlugin
            >()
            ?.requestPermissions(alert: true, sound: true),
      _ => false,
    };
    if (generation != _generation) return ReminderResult.cancelled;
    if (granted != true) return ReminderResult.permissionDenied;
    if (!date.isAfter(DateTime.now())) return ReminderResult.datePassed;

    final used = requests.map((request) => request.id).toSet();
    var id = 1;
    while (used.contains(id)) {
      id++;
    }

    await _plugin.zonedSchedule(
      id: id,
      title: title,
      body: body,
      scheduledDate: tz.TZDateTime.from(date, tz.UTC),
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails('study_reminders', title),
        iOS: const DarwinNotificationDetails(),
      ),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      payload: date.toUtc().toIso8601String(),
    );
    if (generation != _generation) {
      await cancel(id);
      return ReminderResult.cancelled;
    }
    return ReminderResult.scheduled;
  }

  Future<void> cancel(int id) async {
    await _initialize();
    await _plugin.cancel(id: id);
  }

  Future<void> _clear() {
    _generation++;
    if (!isSupported) return Future.value();
    return _clearing = _clearing.then((_) async {
      try {
        await _initialize();
        await _plugin.cancelAll();
      } catch (_) {
        // State changes such as logout must also work without the native plugin.
      }
    });
  }
}
