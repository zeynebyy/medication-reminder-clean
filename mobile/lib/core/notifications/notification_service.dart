import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import 'alarm_service.dart';

class NotificationService {
  factory NotificationService() => _instance;

  NotificationService._internal();

  static final NotificationService _instance = NotificationService._internal();
  final AlarmService _alarmService = AlarmService();

  Future<void> initialize() => _alarmService.initialize();

  Future<AlarmPermissionStatus> requestPermissions() =>
      _alarmService.requestPermissions();

  Future<void> scheduleReminder({
    required int id,
    required String title,
    required String body,
    required DateTime scheduledTime,
    List<int>? daysOfWeek,
    String? payload,
  }) {
    return _alarmService.setAlarm(
      id: id,
      title: title,
      body: body,
      scheduledTime: scheduledTime,
      daysOfWeek: daysOfWeek,
      payload: payload,
    );
  }

  Future<void> cancelReminder(int id) => _alarmService.cancelAlarm(id);

  Future<void> cancelAllReminders() => _alarmService.cancelAllAlarms();

  Future<List<PendingNotificationRequest>> getPendingNotifications() =>
      _alarmService.getActiveAlarms();

  Future<void> showImmediateNotification({
    required int id,
    required String title,
    required String body,
    String? payload,
  }) {
    return _alarmService.showImmediateNotification(
      id: id,
      title: title,
      body: body,
      payload: payload,
    );
  }
}
