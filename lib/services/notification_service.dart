import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

import 'session_log.dart';

class NotificationService {
  NotificationService._();

  static final NotificationService instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;

  bool get isInitialized => _initialized;

  static const AndroidNotificationDetails _androidDetails =
      AndroidNotificationDetails(
        'smart_planner_reminders',
        'Nhắc nhở Smart Planner',
        channelDescription: 'Thông báo nhắc nhở công việc và lịch trình',
        importance: Importance.max,
        priority: Priority.high,
        playSound: true,
        enableVibration: true,
        icon: 'ic_notification',
      );

  static const NotificationDetails _details = NotificationDetails(
    android: _androidDetails,
  );

  AndroidFlutterLocalNotificationsPlugin? get _android => _plugin
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();

  Future<void> initialize() async {
    if (_initialized) return;

    await sessionStep('timezone.load', () async {
      tz.initializeTimeZones();
      final info = await FlutterTimezone.getLocalTimezone();
      sessionLog('timezone.resolve ${info.identifier}');
      tz.setLocalLocation(tz.getLocation(info.identifier));
    });

    const settings = InitializationSettings(
      android: AndroidInitializationSettings('ic_notification'),
    );

    final result = await sessionStep(
      'plugin.initialize ic_notification',
      () => _plugin.initialize(settings: settings),
    );

    if (result == false) {
      throw StateError('Khong the khoi tao thong bao');
    }

    _initialized = true;
  }

  Future<bool> requestNotificationPermission() async {
    await initialize();

    final granted = await _android?.requestNotificationsPermission();

    return granted ?? false;
  }

  Future<bool> requestExactAlarmPermission() async {
    await initialize();

    final granted = await _android?.requestExactAlarmsPermission();

    return granted ?? false;
  }

  Future<bool> notificationsEnabled() async {
    await initialize();

    final allowed = await _android?.areNotificationsEnabled() ?? false;
    sessionLog('notifications.allowed=$allowed');
    return allowed;
  }

  Future<bool> canScheduleExactNotifications() async {
    await initialize();

    return await _android?.canScheduleExactNotifications() ?? false;
  }

  Future<void> showNotification({
    required int id,
    required String title,
    required String body,
    String? payload,
  }) async {
    await initialize();

    await _plugin.show(
      id: id,
      title: title,
      body: body,
      notificationDetails: _details,
      payload: payload,
    );
  }

  Future<void> scheduleNotification({
    required int id,
    required String title,
    required String body,
    required DateTime scheduledTime,
    String? payload,
  }) async {
    await initialize();

    if (!scheduledTime.isAfter(DateTime.now())) {
      throw ArgumentError('Thoi gian nhac nho phai nam trong tuong lai');
    }

    final exactAllowed = await canScheduleExactNotifications();
    sessionLog('notifications.exact=$exactAllowed');

    await _plugin.zonedSchedule(
      id: id,
      title: title,
      body: body,
      scheduledDate: tz.TZDateTime.from(scheduledTime, tz.local),
      notificationDetails: _details,
      androidScheduleMode: exactAllowed
          ? AndroidScheduleMode.exactAllowWhileIdle
          : AndroidScheduleMode.inexactAllowWhileIdle,
      payload: payload,
    );
  }

  Future<void> cancelNotification(int id) async {
    await _plugin.cancel(id: id);
  }

  Future<void> cancelAllNotifications() async {
    // Android cancellation must work even if timezone or icon setup fails.
    await _plugin.cancelAll();
  }

  Future<List<PendingNotificationRequest>> getPendingNotifications() async {
    await initialize();

    return _plugin.pendingNotificationRequests();
  }
}
