import 'package:daily_task_manager/application/controllers/task_actions_controller.dart';
import 'package:daily_task_manager/application/controllers/task_filter_controller.dart';
import 'package:daily_task_manager/application/controllers/theme_controller.dart';
import 'package:daily_task_manager/application/models/dashboard_summary.dart';
import 'package:daily_task_manager/application/services/task_query_service.dart';
import 'package:daily_task_manager/data/repositories/task_repository_impl.dart';
import 'package:daily_task_manager/data/services/notification_service.dart';
import 'package:daily_task_manager/domain/entities/task.dart';
import 'package:daily_task_manager/domain/entities/task_filter.dart';
import 'package:daily_task_manager/domain/repositories/task_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:isar/isar.dart';
import 'package:shared_preferences/shared_preferences.dart';

final isarProvider = Provider<Isar>((ref) {
  throw UnimplementedError('isarProvider must be overridden in main.dart');
});

final sharedPreferencesProvider = Provider<SharedPreferences>((ref) {
  throw UnimplementedError(
    'sharedPreferencesProvider must be overridden in main.dart',
  );
});

final notificationServiceProvider = Provider<NotificationService>((ref) {
  throw UnimplementedError(
    'notificationServiceProvider must be overridden in main.dart',
  );
});

final themeModeProvider = StateNotifierProvider<ThemeController, ThemeMode>((ref) {
  return ThemeController(ref.watch(sharedPreferencesProvider));
});

final taskRepositoryProvider = Provider<TaskRepository>((ref) {
  return TaskRepositoryImpl(ref.watch(isarProvider));
});

final taskActionsProvider = Provider<TaskActionsController>((ref) {
  return TaskActionsController(
    ref.watch(taskRepositoryProvider),
    ref.watch(notificationServiceProvider),
  );
});

final allTasksStreamProvider = StreamProvider<List<Task>>((ref) {
  return ref.watch(taskRepositoryProvider).watchAllTasks();
});

final taskFilterProvider =
    StateNotifierProvider.family<TaskFilterController, TaskFilter, TaskListScope>(
  (ref, scope) => TaskFilterController(scope),
);

final selectedMonthDateProvider = StateProvider<DateTime>((ref) {
  final now = DateTime.now();
  return DateTime(now.year, now.month, now.day);
});

final categoriesProvider = Provider<List<String>>((ref) {
  final tasks = ref.watch(allTasksStreamProvider).valueOrNull ?? const <Task>[];
  return TaskQueryService.extractCategories(tasks);
});

final dashboardSummaryProvider = Provider<AsyncValue<DashboardSummary>>((ref) {
  final tasksAsync = ref.watch(allTasksStreamProvider);
  return tasksAsync.whenData(TaskQueryService.buildDashboardSummary);
});

final todayTasksProvider = Provider<AsyncValue<List<Task>>>((ref) {
  final filter = ref.watch(taskFilterProvider(TaskListScope.today));
  final tasksAsync = ref.watch(allTasksStreamProvider);
  return tasksAsync.whenData(
    (tasks) => TaskQueryService.queryTasks(
      tasks: tasks,
      scope: TaskListScope.today,
      filter: filter,
    ),
  );
});

final upcomingTasksProvider = Provider<AsyncValue<List<Task>>>((ref) {
  final filter = ref.watch(taskFilterProvider(TaskListScope.upcoming));
  final tasksAsync = ref.watch(allTasksStreamProvider);
  return tasksAsync.whenData(
    (tasks) => TaskQueryService.queryTasks(
      tasks: tasks,
      scope: TaskListScope.upcoming,
      filter: filter,
    ),
  );
});

final completedTasksProvider = Provider<AsyncValue<List<Task>>>((ref) {
  final filter = ref.watch(taskFilterProvider(TaskListScope.completed));
  final tasksAsync = ref.watch(allTasksStreamProvider);
  return tasksAsync.whenData(
    (tasks) => TaskQueryService.queryTasks(
      tasks: tasks,
      scope: TaskListScope.completed,
      filter: filter,
    ),
  );
});

final allFilteredTasksProvider = Provider<AsyncValue<List<Task>>>((ref) {
  final filter = ref.watch(taskFilterProvider(TaskListScope.all));
  final tasksAsync = ref.watch(allTasksStreamProvider);
  return tasksAsync.whenData(
    (tasks) => TaskQueryService.queryTasks(
      tasks: tasks,
      scope: TaskListScope.all,
      filter: filter,
    ),
  );
});

final monthSelectedTasksProvider = Provider<AsyncValue<List<Task>>>((ref) {
  final selectedDate = ref.watch(selectedMonthDateProvider);
  final filter = ref.watch(taskFilterProvider(TaskListScope.monthDay));
  final tasksAsync = ref.watch(allTasksStreamProvider);
  return tasksAsync.whenData(
    (tasks) => TaskQueryService.queryTasks(
      tasks: tasks,
      scope: TaskListScope.monthDay,
      filter: filter,
      selectedDate: selectedDate,
    ),
  );
});
