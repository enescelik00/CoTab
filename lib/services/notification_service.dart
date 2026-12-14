import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

import '../utils/chore_rotation.dart';

// Chore reminders as local notifications: the phone itself shows them at
// the planned time, also when the app is closed. No server is needed.
//
// The reminders are planned again every time the chores may have changed
// (after a sync on the home screen and on the chore screen), so the plan
// always follows the latest chores and "Done" taps.
class NotificationService {
  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  static bool _isReady = false;

  // All chore reminders go into one Android notification channel, which
  // the user can turn off in the phone settings.
  static const String _channelId = 'chore_reminders';

  // Called once in main(), before the first screen.
  static Future<void> init() async {
    try {
      const settings = InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      );
      await _plugin.initialize(settings: settings);
      _isReady = true;
    } catch (error) {
      // Notifications are a nice extra; the app works without them.
      debugPrint('Notifications are not available: $error');
    }
  }

  // Asks the user to allow notifications (Android 13+ and iOS show a
  // dialog only the first time).
  static Future<void> askPermission() async {
    if (!_isReady) {
      return;
    }
    await _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.requestNotificationsPermission();
    await _plugin
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >()
        ?.requestPermissions(alert: true, sound: true);
  }

  // Removes the planned reminders and plans the given ones.
  // channelName is shown in the phone settings; title and body build the
  // texts of one reminder (they come from AppLocalizations).
  static Future<void> scheduleChoreReminders({
    required List<ChoreReminder> reminders,
    required String channelName,
    required String Function(ChoreReminder reminder) title,
    required String Function(ChoreReminder reminder) body,
  }) async {
    if (!_isReady) {
      return;
    }

    try {
      await _plugin.cancelAllPendingNotifications();

      final details = NotificationDetails(
        android: AndroidNotificationDetails(
          _channelId,
          channelName,
          importance: Importance.high,
          priority: Priority.high,
        ),
        iOS: const DarwinNotificationDetails(),
      );

      for (int i = 0; i < reminders.length; i++) {
        final reminder = reminders[i];
        await _plugin.zonedSchedule(
          id: i,
          title: title(reminder),
          body: body(reminder),
          // The time is given in UTC, so it is right whatever time zone
          // the phone is in.
          scheduledDate: tz.TZDateTime.from(reminder.time.toUtc(), tz.UTC),
          notificationDetails: details,
          // "Inexact" may be a few minutes late, but it needs no extra
          // permission (exact alarms need one since Android 14).
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        );
      }
    } catch (error) {
      debugPrint('Could not plan the chore reminders: $error');
    }
  }
}
