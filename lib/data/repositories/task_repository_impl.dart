import 'package:daily_task_manager/core/utils/date_time_utils.dart';
import 'package:daily_task_manager/data/mappers/task_mapper.dart';
import 'package:daily_task_manager/data/models/task_entity.dart';
import 'package:daily_task_manager/domain/entities/task.dart';
import 'package:daily_task_manager/domain/enums/task_priority.dart';
import 'package:daily_task_manager/domain/enums/task_repeat_type.dart';
import 'package:daily_task_manager/domain/repositories/task_repository.dart';
import 'package:isar/isar.dart';

class TaskRepositoryImpl implements TaskRepository {
  TaskRepositoryImpl(this._isar);

  final Isar _isar;

  @override
  Stream<List<Task>> watchAllTasks() async* {
    yield await getAllTasks();
    yield* _isar.taskEntitys.watchLazy().asyncMap((_) => getAllTasks());
  }

  @override
  Future<List<Task>> getAllTasks() async {
    final entities = await _isar.taskEntitys.where().findAll();
    return entities.map((e) => e.toDomain()).toList();
  }

  @override
  Future<Task?> getTaskById(int id) async {
    final entity = await _isar.taskEntitys.get(id);
    return entity?.toDomain();
  }

  @override
  Future<Task> upsertTask(Task task) async {
    final entity = task.toEntity();
    late int savedId;
    await _isar.writeTxn(() async {
      savedId = await _isar.taskEntitys.put(entity);
    });

    final savedEntity = await _isar.taskEntitys.get(savedId);
    if (savedEntity == null) {
      throw StateError('Failed to load saved task (id: $savedId).');
    }
    return savedEntity.toDomain();
  }

  @override
  Future<void> deleteTask(int id) async {
    await _isar.writeTxn(() async {
      await _isar.taskEntitys.delete(id);
    });
  }

  @override
  Future<int> deleteCompletedTasks() async {
    final completed =
        await _isar.taskEntitys.filter().isCompletedEqualTo(true).findAll();
    if (completed.isEmpty) return 0;

    final ids = completed.map((task) => task.id).toList();
    await _isar.writeTxn(() async {
      await _isar.taskEntitys.deleteAll(ids);
    });
    return ids.length;
  }

  @override
  Future<Task> setTaskCompletion({
    required int id,
    required bool isCompleted,
  }) async {
    final entity = await _isar.taskEntitys.get(id);
    if (entity == null) {
      throw StateError('Task not found.');
    }

    entity
      ..isCompleted = isCompleted
      ..updatedAt = DateTime.now();

    await _isar.writeTxn(() async {
      await _isar.taskEntitys.put(entity);
    });
    return entity.toDomain();
  }

  @override
  Future<void> addDebugSampleTasks() async {
    final now = DateTime.now();
    final today = dateOnly(now);
    final tomorrow = today.add(const Duration(days: 1));
    final nextWeek = today.add(const Duration(days: 5));

    final samples = <Task>[
      Task(
        title: 'Finish UI design plan',
        description: 'Review card spacing and update final visual pass.',
        dueDate: today,
        dueTime: DateTime(today.year, today.month, today.day, 9, 0),
        priority: TaskPriority.high,
        category: 'Work',
        createdAt: now,
        updatedAt: now,
        reminderAt: DateTime(today.year, today.month, today.day, 8, 30),
      ),
      Task(
        title: 'Team sync with design',
        description: 'Discuss iteration feedback and launch checklist.',
        dueDate: today,
        dueTime: DateTime(today.year, today.month, today.day, 11, 30),
        priority: TaskPriority.medium,
        category: 'Work',
        createdAt: now,
        updatedAt: now,
      ),
      Task(
        title: 'Buy weekly groceries',
        dueDate: today,
        dueTime: DateTime(today.year, today.month, today.day, 17, 0),
        priority: TaskPriority.low,
        category: 'Personal',
        isCompleted: true,
        createdAt: now,
        updatedAt: now.subtract(const Duration(hours: 1)),
        repeatType: TaskRepeatType.weekly,
      ),
      Task(
        title: 'Read 20 pages of Flutter book',
        dueDate: tomorrow,
        dueTime: DateTime(tomorrow.year, tomorrow.month, tomorrow.day, 20, 0),
        priority: TaskPriority.medium,
        category: 'Study',
        createdAt: now,
        updatedAt: now,
        repeatType: TaskRepeatType.daily,
      ),
      Task(
        title: 'Review project proposal',
        dueDate: nextWeek,
        dueTime: DateTime(nextWeek.year, nextWeek.month, nextWeek.day, 14, 0),
        priority: TaskPriority.high,
        category: 'Work',
        createdAt: now,
        updatedAt: now,
      ),
    ];

    await _isar.writeTxn(() async {
      await _isar.taskEntitys.putAll(samples.map((task) => task.toEntity()).toList());
    });
  }
}
