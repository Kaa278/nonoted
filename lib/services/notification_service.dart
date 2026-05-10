import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:android_intent_plus/android_intent.dart';
import '../models/task_model.dart';
import 'dart:io';
import 'dart:typed_data';

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  static void notificationTapBackground(
      NotificationResponse notificationResponse) {}

  final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();

  Future<void> init() async {
    try {
      tz.initializeTimeZones();
      print('DEBUG: [Notif] Initializing Timezones...');

      String currentTimeZone = 'Asia/Jakarta';
      try {
        final res = await FlutterTimezone.getLocalTimezone();
        currentTimeZone = res.toString(); // Handle both String and Info types
      } catch (e) {
        print(
            'DEBUG: [Notif] Failed to get local timezone, using Asia/Jakarta');
      }

      print('DEBUG: [Notif] Device Timezone: $currentTimeZone');

      try {
        tz.setLocalLocation(tz.getLocation(currentTimeZone));
      } catch (e) {
        print(
            'DEBUG: [Notif] Location not found for $currentTimeZone, using Asia/Jakarta');
        tz.setLocalLocation(tz.getLocation('Asia/Jakarta'));
      }

      const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
      const iosInit = DarwinInitializationSettings(
        requestAlertPermission: true,
        requestBadgePermission: true,
        requestSoundPermission: true,
      );

      const initSettings = InitializationSettings(
        android: androidInit,
        iOS: iosInit,
      );

      await _notifications.initialize(
        settings: initSettings,
        onDidReceiveNotificationResponse: (details) {
          print('DEBUG: [Notif] Notification Clicked: ${details.payload}');
        },
        onDidReceiveBackgroundNotificationResponse: notificationTapBackground,
      );

      if (Platform.isAndroid) {
        final androidPlugin =
            _notifications.resolvePlatformSpecificImplementation<
                AndroidFlutterLocalNotificationsPlugin>();

        // Create Android Notification Channel (v6)
        final AndroidNotificationChannel channel = AndroidNotificationChannel(
          'task_reminders_v6',
          'Task Reminders',
          description: 'Notifications for task due dates',
          importance: Importance.max, // Wajib max biar pop-up (heads-up)
          playSound: true,
          enableVibration: true,
          vibrationPattern: Int64List.fromList([0, 500, 200, 500]),
          showBadge: true,
        );

        await androidPlugin?.createNotificationChannel(channel);
        await androidPlugin?.requestExactAlarmsPermission();
        await androidPlugin
            ?.requestNotificationsPermission(); // Wajib untuk Android 13+
        print('DEBUG: [Notif] Permissions requested contextually');
      }
    } catch (e) {
      print('DEBUG: Error scheduling notification: $e');
    }
  }

  Future<void> scheduleTaskNotification(TaskModel task) async {
    if (task.dueDate == null || task.isDone) {
      await cancelTaskNotification(task.id);
      return;
    }

    if (tz.local.name == 'UTC') {
      try {
        tz.initializeTimeZones();
        tz.setLocalLocation(tz.getLocation('Asia/Jakarta'));
      } catch (_) {}
    }

    // Pastikan channel sudah dibuat (penting kalau init() terlewat saat hot-reload)
    if (Platform.isAndroid) {
      final androidPlugin =
          _notifications.resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();

      final AndroidNotificationChannel channel = AndroidNotificationChannel(
        'task_reminders_v6',
        'Task Reminders',
        description: 'Notifications for task due dates',
        importance: Importance.max,
        playSound: true,
        enableVibration: true,
        vibrationPattern: Int64List.fromList([0, 500, 200, 500]),
        showBadge: true,
      );

      await androidPlugin?.createNotificationChannel(channel);
    }

    final id = task.id.hashCode.abs() %
        1000000; // Pastikan ID aman (tidak overflow 32-bit)
    final now = DateTime.now();
    final scheduledDate = task.dueDate!;

    print('DEBUG: [Notif] Current time: $now');
    print('DEBUG: [Notif] Target time: $scheduledDate');

    if (scheduledDate.isBefore(now)) return;

    final androidDetails = AndroidNotificationDetails(
      'task_reminders_v6',
      'Task Reminders',
      channelDescription: 'Notifications for task due dates',
      importance: Importance.max,
      priority: Priority.max,
      ticker: 'ticker',
      category: AndroidNotificationCategory.reminder,
      visibility: NotificationVisibility.public,
      // fullScreenIntent: true, // Kadang ganggu kalau nggak ada Activity pendukung
      audioAttributesUsage: AudioAttributesUsage.alarm,
      showWhen: true,
    );

    final details = NotificationDetails(android: androidDetails);

    print(
        'DEBUG: Scheduling notification for task: ${task.title} at $scheduledDate');
    try {
      // 📍 FIX: Gunakan komponen langsung (Wall Clock Time)
      // Ini menjamin 19:06 tetap 19:06 di waktu lokal, meski asalnya UTC dari Supabase.
      final scheduledTZ = tz.TZDateTime(
        tz.local,
        scheduledDate.year,
        scheduledDate.month,
        scheduledDate.day,
        scheduledDate.hour,
        scheduledDate.minute,
      );

      print(
          'DEBUG: [Notif] Final Scheduled TZ Time: $scheduledTZ (Local Name: ${tz.local.name})');

      // 1. Jadwalkan Notifikasi Deadline (Tepat Waktu)
      await _notifications.zonedSchedule(
        id: id,
        title: 'Waktunya: ${task.title}',
        body: task.description ?? 'Tenggat waktu tugas ini sudah tiba!',
        scheduledDate: scheduledTZ,
        notificationDetails: details,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        matchDateTimeComponents: _getMatchComponent(task.repeat),
      );

      // 2. Jadwalkan Notifikasi Pengingat (Jika Ada)
      if (task.reminderMinutes != null && task.reminderMinutes! > 0) {
        final reminderDate =
            scheduledDate.subtract(Duration(minutes: task.reminderMinutes!));
        if (reminderDate.isAfter(now)) {
          final reminderTZ = tz.TZDateTime(
            tz.local,
            reminderDate.year,
            reminderDate.month,
            reminderDate.day,
            reminderDate.hour,
            reminderDate.minute,
          );
          final reminderId = id + 1000000; // Unique & Safe
          print(
              'DEBUG: [Notif] Scheduling reminder for $reminderDate (ID: $reminderId)');

          await _notifications.zonedSchedule(
            id: reminderId,
            title: '⏰ Pengingat: ${task.title}',
            body:
                'Tenggat waktu tugas ini tinggal ${task.reminderMinutes} menit lagi!',
            scheduledDate: reminderTZ,
            notificationDetails: details,
            androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
          );
          print('DEBUG: [Notif] Reminder scheduled successfully');
        } else {
          print('DEBUG: [Notif] Reminder time already passed: $reminderDate');
        }
      }

      // 📍 FALLBACK: Timer untuk foreground (jika deadline < 5 menit)
      final diff = scheduledTZ.difference(tz.TZDateTime.now(tz.local));
      if (diff.inSeconds > 0 && diff.inMinutes < 5) {
        print(
            'DEBUG: [Notif] Setting foreground Timer fallback: ${diff.inSeconds}s');
        Future.delayed(diff, () async {
          // Cek apakah task masih belum selesai (opsional, tapi bagus untuk UX)
          // Untuk simpelnya, kita show aja karena ini debug & fallback
          await showTestNotification(
            title: 'Waktunya: ${task.title}',
            body: task.description ?? 'Tenggat waktu tugas ini sudah tiba!',
          );
          print('DEBUG: [Notif] Foreground Timer triggered');
        });
      }
    } catch (e) {
      print('DEBUG: [Notif] Error scheduling: $e. Using inexact fallback.');
      try {
        await _notifications.zonedSchedule(
          id: id,
          title: 'Waktunya: ${task.title}',
          body: task.description ?? 'Waktunya mengerjakan tugas ini!',
          scheduledDate: tz.TZDateTime.from(scheduledDate, tz.local),
          notificationDetails: details,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          matchDateTimeComponents: _getMatchComponent(task.repeat),
        );
      } catch (e2) {
        print('DEBUG: [Notif] Inexact fallback also failed: $e2');
      }
    }
  }

  Future<void> showTestNotification({String? title, String? body}) async {
    final androidDetails = AndroidNotificationDetails(
      'task_reminders_v6',
      'Task Reminders',
      channelDescription: 'Notifications for task due dates',
      importance: Importance.max,
      priority: Priority.max,
      ticker: 'Test Notif',
      category: AndroidNotificationCategory.reminder,
      visibility: NotificationVisibility.public,
      audioAttributesUsage: AudioAttributesUsage.alarm,
    );
    final details = NotificationDetails(android: androidDetails);
    await _notifications.show(
      id: 999,
      title: title ?? 'Test Notif',
      body: body ?? 'Ini adalah notifikasi percobaan dari Nonoted!',
      notificationDetails: details,
    );
  }

  DateTimeComponents? _getMatchComponent(TaskRepeat repeat) {
    switch (repeat) {
      case TaskRepeat.daily:
        return DateTimeComponents.time;
      case TaskRepeat.weekly:
        return DateTimeComponents.dayOfWeekAndTime;
      case TaskRepeat.monthly:
        return DateTimeComponents.dayOfMonthAndTime;
      case TaskRepeat.none:
        return null;
    }
  }

  Future<void> cancelTaskNotification(String taskId) async {
    final id = taskId.hashCode.abs() % 1000000;
    await _notifications.cancel(id: id);
    await _notifications.cancel(id: id + 1000000); // Cancel reminder juga
    print('DEBUG: [Notif] Canceled IDs: $id and ${id + 1000000}');
  }

  Future<void> cancelAll() async {
    await _notifications.cancelAll();
  }

  // --- System Intent Helpers ---

  Future<void> openAlarmSettings() async {
    if (Platform.isAndroid) {
      const intent = AndroidIntent(
        action: 'android.settings.REQUEST_SCHEDULE_EXACT_ALARM',
      );
      await intent.launch();
    }
  }

  Future<void> openBatteryOptimization() async {
    if (Platform.isAndroid) {
      const intent = AndroidIntent(
        action: 'android.settings.IGNORE_BATTERY_OPTIMIZATION_SETTINGS',
      );
      await intent.launch();
    }
  }

  Future<void> openNotificationSettings() async {
    if (Platform.isAndroid) {
      const intent = AndroidIntent(
        action: 'android.settings.APP_NOTIFICATION_SETTINGS',
        arguments: <String, dynamic>{
          'android.provider.extra.APP_PACKAGE': 'com.example.nonoted',
        },
      );
      await intent.launch();
    }
  }

  Future<bool> isExactAlarmPermissionGranted() async {
    if (Platform.isAndroid) {
      final androidPlugin =
          _notifications.resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();
      return await androidPlugin?.canScheduleExactNotifications() ?? false;
    }
    return true;
  }

  Future<bool> isNotificationPermissionGranted() async {
    if (Platform.isAndroid) {
      final androidPlugin =
          _notifications.resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();
      return await androidPlugin?.areNotificationsEnabled() ?? false;
    }
    return true;
  }

  Future<void> requestNotificationPermission() async {
    if (Platform.isAndroid) {
      final androidPlugin =
          _notifications.resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();
      await androidPlugin?.requestNotificationsPermission();
    }
  }
}
