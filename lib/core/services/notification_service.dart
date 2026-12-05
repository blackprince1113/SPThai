import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  static NotificationService get instance => _instance;

  final FlutterLocalNotificationsPlugin _notificationsPlugin =
      FlutterLocalNotificationsPlugin();

  bool _isInitialized = false;

  NotificationService._internal();

  Future<void> init() async {
    if (_isInitialized) return;

    try {
      const androidSettings =
          AndroidInitializationSettings('@mipmap/launcher_icon');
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
      final androidImplementation =
          _notificationsPlugin.resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();
      if (androidImplementation != null) {
        final granted =
            await androidImplementation.requestNotificationsPermission();
        return granted ?? false;
      }

      final iosImplementation =
          _notificationsPlugin.resolvePlatformSpecificImplementation<
              IOSFlutterLocalNotificationsPlugin>();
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

      // Store in SharedPreferences
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('reminder_enabled', true);
      await prefs.setInt('reminder_hour', hour);
      await prefs.setInt('reminder_minute', minute);

      // Cancel existing reminders first
      await _notificationsPlugin.cancel(1001);

      const androidDetails = AndroidNotificationDetails(
        'daily_study_reminders',
        'Daily Study Reminders',
        channelDescription: 'Reminds you to practice Thai every day.',
        importance: Importance.high,
        priority: Priority.high,
      );

      const notificationDetails = NotificationDetails(
        android: androidDetails,
        iOS: DarwinNotificationDetails(),
      );

      // Periodically show daily notification
      await _notificationsPlugin.periodicallyShow(
        1001,
        'Time to Practice Thai! 🇹🇭',
        'Keep your daily streak going! Take 5 minutes to learn Thai today.',
        RepeatInterval.daily,
        notificationDetails,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      );
    } catch (e) {
      debugPrint("Schedule daily reminder exception: $e");
    }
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
