import 'dart:io';

import 'package:daily_task_manager/core/constants/app_constants.dart';
import 'package:daily_task_manager/domain/entities/task.dart';
import 'package:daily_task_manager/domain/enums/task_repeat_type.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter/services.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

class NotificationService {
  NotificationService({FlutterLocalNotificationsPlugin? plugin})
      : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  static const MethodChannel _maintenanceChannel =
      MethodChannel('daily_task_manager/maintenance');

  final FlutterLocalNotificationsPlugin _plugin;
  bool _initialized = false;
  bool _supportsScheduling = false;
  bool _recoveredLegacyAndroidScheduleCache = false;

  Future<void> initialize() async {
    if (_initialized) return;
    tz.initializeTimeZones();

    if (kIsWeb) {
      _initialized = true;
      return;
    }

    if (Platform.isAndroid) {
      const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
      const initSettings = InitializationSettings(android: androidInit);
      await _plugin.initialize(initSettings);
      final androidImpl = _androidPlugin;
      await androidImpl?.createNotificationChannel(
        const AndroidNotificationChannel(
          AppConstants.notificationChannelId,
          AppConstants.notificationChannelName,
          description: AppConstants.notificationChannelDescription,
          importance: Importance.max,
          playSound: true,
          enableVibration: true,
          enableLights: true,
          audioAttributesUsage: AudioAttributesUsage.alarm,
        ),
      );
      _supportsScheduling = true;
    } else if (Platform.isWindows) {
      _supportsScheduling = false;
    }

    _initialized = true;
  }

  Future<void> requestPermissionsIfNeeded({bool includeExactAlarm = false}) async {
    if (!_initialized || kIsWeb || !Platform.isAndroid) return;

    final androidImpl = _androidPlugin;
    await androidImpl?.requestNotificationsPermission();
    if (includeExactAlarm) {
      try {
        final canExact = await androidImpl?.canScheduleExactNotifications();
        if (canExact == false) {
          await androidImpl?.requestExactAlarmsPermission();
        }
      } catch (_) {
        // Not all Android versions/devices support this flow; fallback gracefully.
      }
    }
  }

  Future<void> scheduleTaskReminder(Task task) async {
    if (!_initialized || !_supportsScheduling || task.id == 0) return;
    final reminderAt = task.reminderAt;
    if (reminderAt == null) return;

    if (reminderAt.isBefore(DateTime.now())) {
      await cancelTaskReminder(task.id);
      return;
    }

    const androidDetails = AndroidNotificationDetails(
      AppConstants.notificationChannelId,
      AppConstants.notificationChannelName,
      channelDescription: AppConstants.notificationChannelDescription,
      importance: Importance.max,
      priority: Priority.high,
      playSound: true,
      enableVibration: true,
      enableLights: true,
      category: AndroidNotificationCategory.reminder,
      visibility: NotificationVisibility.public,
      ticker: 'Task reminder',
      audioAttributesUsage: AudioAttributesUsage.alarm,
    );

    final details = const NotificationDetails(android: androidDetails);
    final scheduledUtc = tz.TZDateTime.from(reminderAt.toUtc(), tz.UTC);
    final scheduleMode = await _resolveAndroidScheduleMode();

    await _runWithAndroidScheduleCacheRecovery(() {
      return _scheduleTaskReminderInternal(
        task: task,
        scheduledDate: scheduledUtc,
        details: details,
        scheduleMode: scheduleMode,
      );
    });
  }

  Future<void> cancelTaskReminder(int taskId) async {
    if (!_initialized || !_supportsScheduling || taskId == 0) return;
    await _runWithAndroidScheduleCacheRecovery(() => _plugin.cancel(taskId));
  }

  Future<void> _scheduleTaskReminderInternal({
    required Task task,
    required tz.TZDateTime scheduledDate,
    required NotificationDetails details,
    required AndroidScheduleMode scheduleMode,
  }) async {
    final body = (task.description?.trim().isNotEmpty ?? false)
        ? task.description
        : 'Task reminder';
    try {
      await _plugin.zonedSchedule(
        task.id,
        task.title,
        body,
        scheduledDate,
        details,
        androidScheduleMode: scheduleMode,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: _matchDateTimeComponents(task.repeatType),
        payload: task.id.toString(),
      );
    } on PlatformException catch (error) {
      final shouldFallback = scheduleMode == AndroidScheduleMode.exactAllowWhileIdle &&
          _isExactAlarmPermissionError(error);
      if (!shouldFallback) rethrow;

      await _plugin.zonedSchedule(
        task.id,
        task.title,
        body,
        scheduledDate,
        details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: _matchDateTimeComponents(task.repeatType),
        payload: task.id.toString(),
      );
    }
  }

  AndroidFlutterLocalNotificationsPlugin? get _androidPlugin => _plugin
      .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();

  Future<AndroidScheduleMode> _resolveAndroidScheduleMode() async {
    if (kIsWeb || !Platform.isAndroid) {
      return AndroidScheduleMode.inexactAllowWhileIdle;
    }

    try {
      final canExact = await _androidPlugin?.canScheduleExactNotifications();
      if (canExact == false) {
        return AndroidScheduleMode.inexactAllowWhileIdle;
      }
    } catch (_) {
      return AndroidScheduleMode.inexactAllowWhileIdle;
    }

    return AndroidScheduleMode.exactAllowWhileIdle;
  }

  Future<void> _runWithAndroidScheduleCacheRecovery(
    Future<void> Function() action,
  ) async {
    try {
      await action();
    } on PlatformException catch (error) {
      if (!await _shouldRecoverLegacyAndroidScheduleCache(error)) rethrow;

      await _clearLegacyAndroidScheduleCache();
      await action();
    }
  }

  Future<bool> _shouldRecoverLegacyAndroidScheduleCache(
    PlatformException error,
  ) async {
    if (kIsWeb || !Platform.isAndroid) return false;
    if (_recoveredLegacyAndroidScheduleCache) return false;

    final message = '${error.code} ${error.message} ${error.details}'.toLowerCase();
    return message.contains('missing type parameter');
  }

  Future<void> _clearLegacyAndroidScheduleCache() async {
    _recoveredLegacyAndroidScheduleCache = true;
    try {
      await _maintenanceChannel.invokeMethod<bool>(
        'clearLegacyNotificationScheduleCache',
      );
    } catch (_) {
      // If cache reset fails, the original scheduling error will be rethrown on retry.
    }
  }

  bool _isExactAlarmPermissionError(PlatformException error) {
    final message = '${error.code} ${error.message} ${error.details}'.toLowerCase();
    return message.contains('exact_alarms_not_permitted') ||
        message.contains('exact alarms') ||
        message.contains('schedule exact');
  }

  DateTimeComponents? _matchDateTimeComponents(TaskRepeatType repeatType) {
    return switch (repeatType) {
      TaskRepeatType.none => null,
      TaskRepeatType.daily => DateTimeComponents.time,
      TaskRepeatType.weekly => DateTimeComponents.dayOfWeekAndTime,
      TaskRepeatType.monthly => DateTimeComponents.dayOfMonthAndTime,
    };
  }
}
