import 'package:daily_task_manager/domain/enums/task_priority.dart';
import 'package:daily_task_manager/domain/enums/task_repeat_type.dart';
import 'package:isar/isar.dart';

part 'task_entity.g.dart';

@collection
class TaskEntity {
  Id id = Isar.autoIncrement;

  late String title;
  String? description;

  @Index()
  late DateTime dueDate;

  DateTime? dueTime;

  @Index()
  @enumerated
  late TaskPriority priority;

  @Index()
  String? category;

  @Index()
  late bool isCompleted;

  late DateTime createdAt;
  late DateTime updatedAt;
  DateTime? reminderAt;
  @enumerated
  late TaskRepeatType repeatType;
}
