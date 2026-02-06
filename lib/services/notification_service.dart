// lib/services/notification_service.dart
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

/// Local Notification Service (professional-ready)
class NotificationService {
  NotificationService._();
  static final NotificationService I = NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  bool _inited = false;

  Future<void> init() async {
    if (_inited) return;

    // timezone init (tanpa flutter_timezone)
    tz.initializeTimeZones();

    // Default Indonesia (UNIBA)
    const defaultTz = 'Asia/Jakarta';
    try {
      tz.setLocalLocation(tz.getLocation(defaultTz));
    } catch (_) {
      // fallback aman
      tz.setLocalLocation(tz.local);
    }

    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosInit = DarwinInitializationSettings();

    const initSettings = InitializationSettings(
      android: androidInit,
      iOS: iosInit,
    );

    await _plugin.initialize(initSettings);
    _inited = true;
  }

  Future<bool> requestPermissionIfNeeded() async {
    await init();

    if (Platform.isIOS) {
      final ios = _plugin.resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin>();
      final granted = await ios?.requestPermissions(
            alert: true,
            badge: true,
            sound: true,
          ) ??
          false;
      return granted;
    }

    if (Platform.isAndroid) {
      final android = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();

      // Android 13+ butuh permission, versi plugin baru ada method ini
      final granted = await android?.requestNotificationsPermission() ?? true;
      return granted;
    }

    return true;
  }

  Future<void> showTest({
    String title = 'Presensi UNIBA',
    String body = 'Notifikasi berhasil diaktifkan. 🎉',
  }) async {
    await init();

    const androidDetails = AndroidNotificationDetails(
      'presensi_info',
      'Info Presensi',
      channelDescription: 'Info dan pengingat presensi',
      importance: Importance.high,
      priority: Priority.high,
    );

    const iosDetails = DarwinNotificationDetails();

    await _plugin.show(
      1001,
      title,
      body,
      const NotificationDetails(android: androidDetails, iOS: iosDetails),
    );
  }

  Future<void> cancelAll() async {
    await init();
    await _plugin.cancelAll();
  }

  /// Jadwal pengingat mingguan (repeat weekly) sesuai weekday & time.
  /// id harus unik per schedule.
  Future<void> scheduleWeeklyReminder({
    required int id,
    required int weekday, // 1=Senin..7=Minggu (DateTime.weekday)
    required int hour,
    required int minute,
    required String title,
    required String body,
  }) async {
    await init();

    final now = tz.TZDateTime.now(tz.local);

    tz.TZDateTime next = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      hour,
      minute,
    );

    while (next.weekday != weekday || next.isBefore(now)) {
      next = next.add(const Duration(days: 1));
    }

    const androidDetails = AndroidNotificationDetails(
      'presensi_reminder',
      'Pengingat Jadwal',
      channelDescription: 'Pengingat jadwal mengajar/presensi',
      importance: Importance.high,
      priority: Priority.high,
    );

    const iosDetails = DarwinNotificationDetails();

    await _plugin.zonedSchedule(
      id,
      title,
      body,
      next,
      const NotificationDetails(android: androidDetails, iOS: iosDetails),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
      matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
    );
  }

  /// Helper: snackbar cantik
  static void toast(BuildContext context, String text) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(text),
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.fromLTRB(14, 0, 14, 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
  }
}
