import 'package:daily_task_manager/application/controllers/task_filter_controller.dart';
import 'package:daily_task_manager/application/models/dashboard_summary.dart';
import 'package:daily_task_manager/core/utils/date_time_utils.dart';
import 'package:daily_task_manager/domain/entities/task.dart';
import 'package:daily_task_manager/domain/entities/task_filter.dart';
import 'package:daily_task_manager/domain/enums/task_priority.dart';

class TaskQueryService {
  static List<Task> queryTasks({
    required List<Task> tasks,
    required TaskListScope scope,
    required TaskFilter filter,
    DateTime? selectedDate,
    DateTime? now,
  }) {
    final current = dateOnly(now ?? DateTime.now());
    final baseDate = dateOnly(selectedDate ?? current);

    final filtered = tasks.where((task) {
      if (!_matchesScope(task, scope, current, baseDate)) return false;
      if (!_matchesStatus(task, filter.status)) return false;
      if (!_matchesSearch(task, filter.searchQuery)) return false;
      if (!_matchesPriority(task, filter.priority)) return false;
      if (!_matchesCategory(task, filter.category)) return false;
      if (!_matchesDatePreset(task, filter, current)) return false;
      return true;
    }).toList();

    filtered.sort(_taskComparator);
    return filtered;
  }

  static List<String> extractCategories(List<Task> tasks) {
    final categories = tasks
        .map((task) => task.category?.trim())
        .whereType<String>()
        .where((value) => value.isNotEmpty)
        .toSet()
        .toList()
      ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    return categories;
  }

  static DashboardSummary buildDashboardSummary(List<Task> tasks, {DateTime? now}) {
    final current = dateOnly(now ?? DateTime.now());
    final todayTasks = tasks.where((t) => isSameDate(t.dueDate, current)).toList();
    final completedToday = todayTasks.where((t) => t.isCompleted).length;
    final pendingToday = todayTasks.where((t) => !t.isCompleted).length;

    final monthTasks = tasks.where((t) {
      final due = dateOnly(t.dueDate);
      return due.year == current.year && due.month == current.month;
    }).toList();

    final monthCompleted = monthTasks.where((t) => t.isCompleted).length;
    final percent =
        monthTasks.isEmpty ? 0.0 : (monthCompleted / monthTasks.length) * 100;

    return DashboardSummary(
      totalToday: todayTasks.length,
      completedToday: completedToday,
      pendingToday: pendingToday,
      monthlyCompletionPercent: percent,
    );
  }

  static bool _matchesScope(
    Task task,
    TaskListScope scope,
    DateTime today,
    DateTime selectedDate,
  ) {
    final dueDate = dateOnly(task.dueDate);

    return switch (scope) {
      TaskListScope.today => isSameDate(dueDate, today),
      TaskListScope.upcoming => dueDate.isAfter(today),
      TaskListScope.monthDay => isSameDate(dueDate, selectedDate),
      TaskListScope.all => true,
      TaskListScope.completed => task.isCompleted,
    };
  }

  static bool _matchesStatus(Task task, TaskStatusFilter status) {
    return switch (status) {
      TaskStatusFilter.all => true,
      TaskStatusFilter.pending => !task.isCompleted,
      TaskStatusFilter.completed => task.isCompleted,
    };
  }

  static bool _matchesSearch(Task task, String query) {
    final normalized = query.trim().toLowerCase();
    if (normalized.isEmpty) return true;

    return task.title.toLowerCase().contains(normalized) ||
        (task.description?.toLowerCase().contains(normalized) ?? false);
  }

  static bool _matchesPriority(Task task, TaskPriority? priority) {
    if (priority == null) return true;
    return task.priority == priority;
  }

  static bool _matchesCategory(Task task, String? category) {
    final normalized = category?.trim();
    if (normalized == null || normalized.isEmpty) return true;
    return (task.category ?? '').trim().toLowerCase() == normalized.toLowerCase();
  }

  static bool _matchesDatePreset(Task task, TaskFilter filter, DateTime now) {
    final dueDate = dateOnly(task.dueDate);
    final today = dateOnly(now);

    return switch (filter.dateRangePreset) {
      DateRangePreset.any => true,
      DateRangePreset.today => isSameDate(dueDate, today),
      DateRangePreset.tomorrow =>
        isSameDate(dueDate, today.add(const Duration(days: 1))),
      DateRangePreset.thisWeek => _isInCurrentWeek(dueDate, today),
      DateRangePreset.thisMonth =>
        dueDate.year == today.year && dueDate.month == today.month,
      DateRangePreset.custom => filter.customRange == null
          ? true
          : isDateInRangeInclusive(
              dueDate,
              filter.customRange!.start,
              filter.customRange!.end,
            ),
    };
  }

  static bool _isInCurrentWeek(DateTime value, DateTime reference) {
    final weekdayOffset = reference.weekday - DateTime.monday;
    final weekStart = dateOnly(reference.subtract(Duration(days: weekdayOffset)));
    final weekEnd = weekStart.add(const Duration(days: 6));
    return isDateInRangeInclusive(value, weekStart, weekEnd);
  }

  static int _taskComparator(Task a, Task b) {
    if (a.isCompleted && b.isCompleted) {
      return b.updatedAt.compareTo(a.updatedAt);
    }
    if (a.isCompleted != b.isCompleted) {
      return a.isCompleted ? 1 : -1;
    }

    final dateCompare = dateOnly(a.dueDate).compareTo(dateOnly(b.dueDate));
    if (dateCompare != 0) return dateCompare;

    final priorityCompare = a.priority.sortRank.compareTo(b.priority.sortRank);
    if (priorityCompare != 0) return priorityCompare;

    final aTime = a.dueTime;
    final bTime = b.dueTime;
    if (aTime == null && bTime == null) {
      return a.title.toLowerCase().compareTo(b.title.toLowerCase());
    }
    if (aTime == null) return 1;
    if (bTime == null) return -1;

    final hourCompare = aTime.hour.compareTo(bTime.hour);
    if (hourCompare != 0) return hourCompare;

    final minuteCompare = aTime.minute.compareTo(bTime.minute);
    if (minuteCompare != 0) return minuteCompare;

    return a.title.toLowerCase().compareTo(b.title.toLowerCase());
  }
}
