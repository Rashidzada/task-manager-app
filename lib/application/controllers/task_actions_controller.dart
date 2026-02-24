import 'package:daily_task_manager/core/utils/date_time_utils.dart';
import 'package:daily_task_manager/data/services/notification_service.dart';
import 'package:daily_task_manager/domain/entities/task.dart';
import 'package:daily_task_manager/domain/repositories/task_repository.dart';
import 'package:flutter/foundation.dart';

class TaskActionsController {
  TaskActionsController(this._repository, this._notificationService);

  final TaskRepository _repository;
  final NotificationService _notificationService;

  Future<Task> saveTask(Task task) async {
    final now = DateTime.now();
    final sanitized = task.copyWith(
      title: task.title.trim(),
      description: (task.description?.trim().isEmpty ?? true)
          ? null
          : task.description?.trim(),
      category:
          (task.category?.trim().isEmpty ?? true) ? null : task.category?.trim(),
      dueDate: dateOnly(task.dueDate),
      createdAt: task.id == 0 ? now : task.createdAt,
      updatedAt: now,
    );

    final saved = await _repository.upsertTask(sanitized);
    await _syncTaskReminderSafely(saved);
    return saved;
  }

  Future<void> deleteTask(Task task) async {
    await _repository.deleteTask(task.id);
    await _runNotificationActionSafely(() {
      return _notificationService.cancelTaskReminder(task.id);
    });
  }

  Future<Task> toggleTaskCompletion(Task task, bool isCompleted) async {
    final updated = await _repository.setTaskCompletion(
      id: task.id,
      isCompleted: isCompleted,
    );

    await _syncTaskReminderSafely(updated);
    return updated;
  }

  Future<int> deleteAllCompletedTasks() async {
    final all = await _repository.getAllTasks();
    final completedIds = all.where((task) => task.isCompleted).map((e) => e.id);
    final count = await _repository.deleteCompletedTasks();
    for (final id in completedIds) {
      await _runNotificationActionSafely(() {
        return _notificationService.cancelTaskReminder(id);
      });
    }
    return count;
  }

  Future<void> addDebugSampleTasks() async {
    await _repository.addDebugSampleTasks();
  }

  Future<void> _syncTaskReminderSafely(Task task) async {
    await _runNotificationActionSafely(() {
      if (task.isCompleted || task.reminderAt == null) {
        return _notificationService.cancelTaskReminder(task.id);
      }
      return _notificationService.scheduleTaskReminder(task);
    });
  }

  Future<void> _runNotificationActionSafely(Future<void> Function() action) async {
    try {
      await action();
    } catch (error, stackTrace) {
      debugPrint('Notification sync failed: $error');
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stackTrace,
          library: 'task_actions_controller',
          context: ErrorDescription('while syncing task reminder'),
        ),
      );
    }
  }
}
