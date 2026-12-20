import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;
import 'package:flutter_timezone/flutter_timezone.dart';

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  static NotificationService get instance => _instance;

  final FlutterLocalNotificationsPlugin _notificationsPlugin =
      FlutterLocalNotificationsPlugin();

  bool _isInitialized = false;

  NotificationService._internal();

  static const String _defaultTitle = 'Time to Practice Thai! 🇹🇭';
  static const String _defaultBody =
      'Keep your daily streak going! Take 5 minutes to learn Thai today.';

  Future<void> init() async {
    if (_isInitialized) return;

    try {
      tz_data.initializeTimeZones();
      final localTimeZone = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(localTimeZone));
      const androidSettings = AndroidInitializationSettings(
        '@drawable/ic_notification',
      );
      const darwinSettings = DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      );

      const initSettings = InitializationSettings(
        android: androidSettings,
        iOS: darwinSettings,
        macOS: darwinSettings,
      );

      await _notificationsPlugin.initialize(initSettings);
      _isInitialized = true;
    } catch (e) {
      debugPrint("Notification init error: $e");
    }
  }

  Future<bool> requestPermission() async {
    await init();
    try {
      final androidImplementation = _notificationsPlugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      if (androidImplementation != null) {
        final granted = await androidImplementation
            .requestNotificationsPermission();
        await androidImplementation.requestExactAlarmsPermission();
        return granted ?? false;
      }

      final iosImplementation = _notificationsPlugin
          .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin
          >();
      if (iosImplementation != null) {
        final granted = await iosImplementation.requestPermissions(
          alert: true,
          badge: true,
          sound: true,
        );
        return granted ?? false;
      }
    } catch (e) {
      debugPrint("Notification request permission error: $e");
    }

    return true;
  }

  Future<void> scheduleDailyReminder({
    required int hour,
    required int minute,
  }) async {
    try {
      await requestPermission();
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('reminder_enabled', true);
      await prefs.setInt('reminder_hour', hour);
      await prefs.setInt('reminder_minute', minute);
      await _scheduleReminder(hour: hour, minute: minute);
    } catch (e) {
      debugPrint("Schedule daily reminder exception: $e");
    }
  }

  Future<void> refreshDailyReminder() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (prefs.getBool('reminder_enabled') != true) return;
      final hour = prefs.getInt('reminder_hour');
      final minute = prefs.getInt('reminder_minute');
      if (hour == null || minute == null) return;
      await init();
      await _scheduleReminder(hour: hour, minute: minute);
    } catch (e) {
      debugPrint("Refresh daily reminder exception: $e");
    }
  }

  Future<void> _scheduleReminder({
    required int hour,
    required int minute,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    var title = prefs.getString('reminder_title') ?? _defaultTitle;
    var body = prefs.getString('reminder_body') ?? _defaultBody;
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('app_config')
          .doc('notifications')
          .get();
      if (snapshot.exists) {
        final data = snapshot.data() ?? {};
        title = (data['title'] as String?)?.trim() ?? title;
        body = (data['body'] as String?)?.trim() ?? body;
        if (title.isEmpty) title = _defaultTitle;
        if (body.isEmpty) body = _defaultBody;
        await prefs.setString('reminder_title', title);
        await prefs.setString('reminder_body', body);
      }
    } catch (e) {
      debugPrint("Load shared reminder content exception: $e");
    }
    await _notificationsPlugin.cancel(1001);
    const androidDetails = AndroidNotificationDetails(
      'daily_study_reminders',
      'Daily Study Reminders',
      channelDescription: 'Reminds you to practice Thai every day.',
      icon: '@drawable/ic_notification',
      importance: Importance.high,
      priority: Priority.high,
    );
    const notificationDetails = NotificationDetails(
      android: androidDetails,
      iOS: DarwinNotificationDetails(),
    );
    final now = tz.TZDateTime.now(tz.local);
    var scheduledDate = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      hour,
      minute,
    );
    if (!scheduledDate.isAfter(now)) {
      scheduledDate = scheduledDate.add(const Duration(days: 1));
    }
    await _notificationsPlugin.zonedSchedule(
      1001,
      title,
      body,
      scheduledDate,
      notificationDetails,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
      matchDateTimeComponents: DateTimeComponents.time,
    );
  }

  Future<void> cancelReminder() async {
    try {
      await init();
      await _notificationsPlugin.cancel(1001);

      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('reminder_enabled', false);
    } catch (e) {
      debugPrint("Cancel reminder exception: $e");
    }
  }
}

final notificationService = NotificationService.instance;
