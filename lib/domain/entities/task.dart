import 'package:daily_task_manager/domain/enums/task_priority.dart';
import 'package:daily_task_manager/domain/enums/task_repeat_type.dart';

class Task {
  const Task({
    this.id = 0,
    required this.title,
    this.description,
    required this.dueDate,
    this.dueTime,
    this.priority = TaskPriority.medium,
    this.category,
    this.isCompleted = false,
    required this.createdAt,
    required this.updatedAt,
    this.reminderAt,
    this.repeatType = TaskRepeatType.none,
  });

  final int id;
  final String title;
  final String? description;
  final DateTime dueDate;
  final DateTime? dueTime;
  final TaskPriority priority;
  final String? category;
  final bool isCompleted;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? reminderAt;
  final TaskRepeatType repeatType;

  static const Object _unset = Object();

  Task copyWith({
    int? id,
    String? title,
    Object? description = _unset,
    DateTime? dueDate,
    Object? dueTime = _unset,
    TaskPriority? priority,
    Object? category = _unset,
    bool? isCompleted,
    DateTime? createdAt,
    DateTime? updatedAt,
    Object? reminderAt = _unset,
    TaskRepeatType? repeatType,
  }) {
    return Task(
      id: id ?? this.id,
      title: title ?? this.title,
      description: identical(description, _unset)
          ? this.description
          : description as String?,
      dueDate: dueDate ?? this.dueDate,
      dueTime: identical(dueTime, _unset) ? this.dueTime : dueTime as DateTime?,
      priority: priority ?? this.priority,
      category: identical(category, _unset) ? this.category : category as String?,
      isCompleted: isCompleted ?? this.isCompleted,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      reminderAt: identical(reminderAt, _unset)
          ? this.reminderAt
          : reminderAt as DateTime?,
      repeatType: repeatType ?? this.repeatType,
    );
  }
}
