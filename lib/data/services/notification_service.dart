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

  static const int _preReminderSlot = 1;
  static const int _exactTaskTimeSlot = 2;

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
    final dueMoment = task.dueTime;
    if (reminderAt == null && dueMoment == null) return;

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
    final scheduleMode = await _resolveAndroidScheduleMode();
    final now = DateTime.now();

    // Always clear old reminders for this task before re-scheduling.
    await cancelTaskReminder(task.id);

    // Reminder alert (custom time / before task time)
    if (reminderAt != null && !reminderAt.isBefore(now)) {
      final reminderDate = tz.TZDateTime.from(reminderAt.toUtc(), tz.UTC);
      final exactDueTime = dueMoment;
      final isExactTaskTime = exactDueTime != null && _sameMinute(reminderAt, exactDueTime);
      final reminderBody = isExactTaskTime
          ? 'Task time reached'
          : _beforeReminderBody(task, reminderAt, exactDueTime);

      await _runWithAndroidScheduleCacheRecovery(() {
        return _scheduleSingleTaskReminderInternal(
          notificationId: _notificationIdFor(task.id, _preReminderSlot),
          title: task.title,
          body: reminderBody,
          scheduledDate: reminderDate,
          details: details,
          scheduleMode: scheduleMode,
          repeatType: task.repeatType,
        );
      });
    }

    // Exact task time alert (second notification) when task has a due time and the reminder
    // time is different from the task time.
    if (dueMoment != null &&
        !dueMoment.isBefore(now) &&
        (reminderAt == null || !_sameMinute(reminderAt, dueMoment))) {
      final exactDate = tz.TZDateTime.from(dueMoment.toUtc(), tz.UTC);
      await _runWithAndroidScheduleCacheRecovery(() {
        return _scheduleSingleTaskReminderInternal(
          notificationId: _notificationIdFor(task.id, _exactTaskTimeSlot),
          title: task.title,
          body: 'Task time reached',
          scheduledDate: exactDate,
          details: details,
          scheduleMode: scheduleMode,
          repeatType: task.repeatType,
        );
      });
    }
  }

  Future<void> cancelTaskReminder(int taskId) async {
    if (!_initialized || !_supportsScheduling || taskId == 0) return;
    await _runWithAndroidScheduleCacheRecovery(() async {
      await _plugin.cancel(taskId); // Backward compatibility with older builds.
      await _plugin.cancel(_notificationIdFor(taskId, _preReminderSlot));
      await _plugin.cancel(_notificationIdFor(taskId, _exactTaskTimeSlot));
    });
  }

  Future<void> _scheduleSingleTaskReminderInternal({
    required int notificationId,
    required String title,
    required String body,
    required tz.TZDateTime scheduledDate,
    required NotificationDetails details,
    required AndroidScheduleMode scheduleMode,
    required TaskRepeatType repeatType,
  }) async {
    try {
      await _plugin.zonedSchedule(
        notificationId,
        title,
        body,
        scheduledDate,
        details,
        androidScheduleMode: scheduleMode,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: _matchDateTimeComponents(repeatType),
        payload: notificationId.toString(),
      );
    } on PlatformException catch (error) {
      final shouldFallback = scheduleMode == AndroidScheduleMode.exactAllowWhileIdle &&
          _isExactAlarmPermissionError(error);
      if (!shouldFallback) rethrow;

      await _plugin.zonedSchedule(
        notificationId,
        title,
        body,
        scheduledDate,
        details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: _matchDateTimeComponents(repeatType),
        payload: notificationId.toString(),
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

  int _notificationIdFor(int taskId, int slot) => taskId * 10 + slot;

  bool _sameMinute(DateTime a, DateTime b) {
    return a.year == b.year &&
        a.month == b.month &&
        a.day == b.day &&
        a.hour == b.hour &&
        a.minute == b.minute;
  }

  String _beforeReminderBody(Task task, DateTime reminderAt, DateTime? dueMoment) {
    if (dueMoment == null) {
      return (task.description?.trim().isNotEmpty ?? false)
          ? task.description!
          : 'Task reminder';
    }

    final diff = dueMoment.difference(reminderAt);
    final minutes = diff.inMinutes;
    if (minutes > 0) {
      return minutes == 1 ? 'Starts in 1 minute' : 'Starts in $minutes minutes';
    }

    return (task.description?.trim().isNotEmpty ?? false)
        ? task.description!
        : 'Task reminder';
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
