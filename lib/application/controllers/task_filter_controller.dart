import 'package:daily_task_manager/domain/entities/task_filter.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

enum TaskListScope { today, upcoming, monthDay, all, completed }

class TaskFilterController extends StateNotifier<TaskFilter> {
  TaskFilterController(this.scope) : super(initialForScope(scope));

  final TaskListScope scope;

  static TaskFilter initialForScope(TaskListScope scope) {
    final defaultStatus = switch (scope) {
      TaskListScope.today || TaskListScope.upcoming => TaskStatusFilter.pending,
      TaskListScope.completed => TaskStatusFilter.completed,
      TaskListScope.monthDay || TaskListScope.all => TaskStatusFilter.all,
    };
    return TaskFilter(status: defaultStatus);
  }

  void setSearchQuery(String value) {
    state = state.copyWith(searchQuery: value);
  }

  void replace(TaskFilter next) {
    state = next;
  }

  void clearAll() {
    state = initialForScope(scope);
  }
}
