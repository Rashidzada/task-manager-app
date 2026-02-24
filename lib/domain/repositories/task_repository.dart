import 'package:daily_task_manager/domain/entities/task.dart';

abstract class TaskRepository {
  Stream<List<Task>> watchAllTasks();
  Future<List<Task>> getAllTasks();
  Future<Task?> getTaskById(int id);
  Future<Task> upsertTask(Task task);
  Future<void> deleteTask(int id);
  Future<int> deleteCompletedTasks();
  Future<Task> setTaskCompletion({required int id, required bool isCompleted});
  Future<void> addDebugSampleTasks();
}
