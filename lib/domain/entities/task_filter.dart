import 'package:daily_task_manager/domain/enums/task_priority.dart';

class DateRangeFilter {
  const DateRangeFilter({required this.start, required this.end});

  final DateTime start;
  final DateTime end;

  DateRangeFilter copyWith({DateTime? start, DateTime? end}) {
    return DateRangeFilter(start: start ?? this.start, end: end ?? this.end);
  }
}

enum DateRangePreset { any, today, tomorrow, thisWeek, thisMonth, custom }

enum TaskStatusFilter { all, pending, completed }

class TaskFilter {
  const TaskFilter({
    this.searchQuery = '',
    this.dateRangePreset = DateRangePreset.any,
    this.customRange,
    this.priority,
    this.category,
    this.status = TaskStatusFilter.all,
  });

  final String searchQuery;
  final DateRangePreset dateRangePreset;
  final DateRangeFilter? customRange;
  final TaskPriority? priority;
  final String? category;
  final TaskStatusFilter status;

  static const Object _unset = Object();

  TaskFilter copyWith({
    String? searchQuery,
    DateRangePreset? dateRangePreset,
    Object? customRange = _unset,
    Object? priority = _unset,
    Object? category = _unset,
    TaskStatusFilter? status,
  }) {
    return TaskFilter(
      searchQuery: searchQuery ?? this.searchQuery,
      dateRangePreset: dateRangePreset ?? this.dateRangePreset,
      customRange: identical(customRange, _unset)
          ? this.customRange
          : customRange as DateRangeFilter?,
      priority: identical(priority, _unset)
          ? this.priority
          : priority as TaskPriority?,
      category: identical(category, _unset) ? this.category : category as String?,
      status: status ?? this.status,
    );
  }

  bool get hasActiveFilters {
    return searchQuery.trim().isNotEmpty ||
        dateRangePreset != DateRangePreset.any ||
        priority != null ||
        (category != null && category!.trim().isNotEmpty) ||
        status != TaskStatusFilter.all;
  }
}
