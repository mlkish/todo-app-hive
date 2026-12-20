import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../models/task.dart';

class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  static const String _channelId = 'tasks_channel';
  static const String _channelName = 'Task reminders';
  static const String _channelDesc = 'Reminders for scheduled tasks';

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;
  bool _askedForExactAlarm = false;

  Future<void> init() async {
    if (_initialized) return;
    try {
      tzdata.initializeTimeZones();
      try {
        final String localName = await FlutterTimezone.getLocalTimezone();
        tz.setLocalLocation(tz.getLocation(localName));
      } catch (e) {
        debugPrint('Could not detect timezone, using UTC: $e');
        tz.setLocalLocation(tz.UTC);
      }

      const android = AndroidInitializationSettings('ic_notification');
      const darwin = DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      );
      await _plugin.initialize(
        const InitializationSettings(android: android, iOS: darwin),
      );
      _initialized = true;
    } catch (e) {
      debugPrint('Notification setup failed: $e');
    }
  }

  Future<bool> requestPermissions() async {
    if (!_initialized) return false;
    try {
      if (Platform.isAndroid) {
        final android = _plugin.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
        final granted = await android?.requestNotificationsPermission();
        return granted ?? true;
      }
      if (Platform.isIOS) {
        final ios = _plugin.resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin>();
        final granted = await ios?.requestPermissions(
          alert: true,
          badge: true,
          sound: true,
        );
        return granted ?? false;
      }
    } catch (e) {
      debugPrint('Notification permission failed: $e');
    }
    return false;
  }

  Future<bool> areNotificationsEnabled() async {
    if (!_initialized) return false;
    try {
      if (Platform.isAndroid) {
        final android = _plugin.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
        return await android?.areNotificationsEnabled() ?? true;
      }
    } catch (_) {}
    return true;
  }

  Future<bool> schedule(Task task, {bool requestExact = true}) async {
    if (!_initialized) return false;
    final when = task.reminderAt;
    if (when == null || task.isCompleted) return false;
    if (!when.isAfter(DateTime.now())) return false;

    final scheduled = tz.TZDateTime.from(when, tz.local);
    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        _channelId,
        _channelName,
        channelDescription: _channelDesc,
        importance: Importance.high,
        priority: Priority.high,
      ),
      iOS: DarwinNotificationDetails(
        presentAlert: true,
        presentSound: true,
        presentBadge: true,
      ),
    );
    final body = task.description.trim().isEmpty
        ? 'It is time for this task'
        : task.description;

    Future<void> doSchedule(AndroidScheduleMode mode) {
      return _plugin.zonedSchedule(
        task.notificationId,
        task.title,
        body,
        scheduled,
        details,
        androidScheduleMode: mode,
      );
    }

    try {
      var exactAllowed = true;
      if (Platform.isAndroid) {
        final android = _plugin.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
        exactAllowed = await android?.canScheduleExactNotifications() ?? false;
        if (!exactAllowed && requestExact && !_askedForExactAlarm) {
          _askedForExactAlarm = true;
          exactAllowed = await android?.requestExactAlarmsPermission() ?? false;
        }
      }
      await doSchedule(exactAllowed
          ? AndroidScheduleMode.exactAllowWhileIdle
          : AndroidScheduleMode.inexactAllowWhileIdle);
      return true;
    } catch (e) {
      debugPrint('Exact scheduling failed ($e), trying inexact scheduling');
      try {
        await doSchedule(AndroidScheduleMode.inexactAllowWhileIdle);
        return true;
      } catch (e2) {
        debugPrint('Scheduling failed: $e2');
        return false;
      }
    }
  }

  Future<void> cancel(Task task) async {
    if (!_initialized) return;
    try {
      await _plugin.cancel(task.notificationId);
    } catch (e) {
      debugPrint('Cancel failed: $e');
    }
  }
}
