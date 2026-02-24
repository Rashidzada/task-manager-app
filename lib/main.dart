import 'package:daily_task_manager/app.dart';
import 'package:daily_task_manager/application/providers/app_providers.dart';
import 'package:daily_task_manager/data/datasources/isar_database_service.dart';
import 'package:daily_task_manager/data/services/notification_service.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final prefs = await SharedPreferences.getInstance();
  final isar = await const IsarDatabaseService().open();
  final notificationService = NotificationService();
  await notificationService.initialize();
  await notificationService.requestPermissionsIfNeeded(includeExactAlarm: true);

  runApp(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        isarProvider.overrideWithValue(isar),
        notificationServiceProvider.overrideWithValue(notificationService),
      ],
      child: const DailyTaskManagerApp(),
    ),
  );
}
