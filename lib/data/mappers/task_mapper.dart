import 'package:daily_task_manager/data/models/task_entity.dart';
import 'package:daily_task_manager/domain/entities/task.dart';
import 'package:isar/isar.dart';

extension TaskEntityMapper on TaskEntity {
  Task toDomain() {
    return Task(
      id: id,
      title: title,
      description: description,
      dueDate: dueDate,
      dueTime: dueTime,
      priority: priority,
      category: category,
      isCompleted: isCompleted,
      createdAt: createdAt,
      updatedAt: updatedAt,
      reminderAt: reminderAt,
      repeatType: repeatType,
    );
  }
}

extension TaskDomainMapper on Task {
  TaskEntity toEntity() {
    return TaskEntity()
      ..id = id == 0 ? Isar.autoIncrement : id
      ..title = title
      ..description = description
      ..dueDate = dueDate
      ..dueTime = dueTime
      ..priority = priority
      ..category = category
      ..isCompleted = isCompleted
      ..createdAt = createdAt
      ..updatedAt = updatedAt
      ..reminderAt = reminderAt
      ..repeatType = repeatType;
  }
}
