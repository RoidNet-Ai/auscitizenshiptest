import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import 'package:flutter/foundation.dart';

import '../l10n/strings.dart';

/// Local-only daily study reminders. Nothing leaves the device: no server,
/// no scheduling beyond the on-device notification plugin. Permission is
/// requested only when the user turns reminders on.
class ReminderService {
  static const _dailyId = 1;

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _ready = false;

  Future<void> _ensureReady() async {
    if (_ready) return;
    try {
      tzdata.initializeTimeZones();
      final local = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(local.identifier));
      await _plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
          iOS: DarwinInitializationSettings(
            requestAlertPermission: false,
            requestBadgePermission: false,
            requestSoundPermission: false,
          ),
        ),
      );
      _ready = true;
    } on MissingPluginException {
      // No notifications engine on this platform (tests, desktop).
    }
  }

  /// Asks Android 13+ for the notifications permission. Returns true when
  /// notifications can be posted (or no engine exists to deny them).
  Future<bool> requestPermission() async {
    await _ensureReady();
    if (!_ready) return false;
    try {
      if (defaultTargetPlatform == TargetPlatform.iOS) {
        final ios = _plugin.resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin>();
        return await ios?.requestPermissions(alert: true, sound: true) ?? false;
      }
      final android = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      final granted = await android?.requestNotificationsPermission();
      return granted ?? true;
    } on MissingPluginException {
      return false;
    }
  }

  Future<void> scheduleDaily(int minutesSinceMidnight, int dailyGoal, {required String lang}) async {
    final l = L.forCode(lang);
    await _ensureReady();
    if (!_ready) return;
    try {
      final now = tz.TZDateTime.now(tz.local);
      var when = tz.TZDateTime(
        tz.local,
        now.year,
        now.month,
        now.day,
        minutesSinceMidnight ~/ 60,
        minutesSinceMidnight % 60,
      );
      if (!when.isAfter(now)) {
        when = when.add(const Duration(days: 1));
      }
      await _plugin.zonedSchedule(
        id: _dailyId,
        title: l('reminder_title'),
        body: l('reminder_body', {'n': dailyGoal}),
        scheduledDate: when,
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            'daily_reminder',
            'Daily study reminder',
            channelDescription:
                'A once-a-day nudge to keep your study streak going.',
            importance: Importance.defaultImportance,
          ),
          iOS: DarwinNotificationDetails(),
        ),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        matchDateTimeComponents: DateTimeComponents.time,
      );
    } on MissingPluginException {
      // No engine; reminders simply do nothing here.
    }
  }

  Future<void> cancel() async {
    await _ensureReady();
    if (!_ready) return;
    try {
      await _plugin.cancel(id: _dailyId);
    } on MissingPluginException {
      // No engine.
    }
  }
}

final reminderServiceProvider = Provider<ReminderService>(
  (ref) => ReminderService(),
);
