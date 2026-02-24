class AppConstants {
  static const String appName = 'Daily Task Manager';
  static const String appTagline = 'Plan today. Finish more.';

  // Bump the channel id so Android creates a fresh channel with sound/vibration
  // defaults for users who installed older builds with different channel settings.
  static const String notificationChannelId = 'task_reminders_v2';
  static const String notificationChannelName = 'Task Reminders';
  static const String notificationChannelDescription =
      'Reminders for scheduled daily tasks';

  static const Duration splashDuration = Duration(milliseconds: 1600);
}
