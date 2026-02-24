import 'dart:async';

import 'package:daily_task_manager/application/controllers/task_filter_controller.dart';
import 'package:daily_task_manager/application/providers/app_providers.dart';
import 'package:daily_task_manager/core/utils/date_time_utils.dart';
import 'package:daily_task_manager/domain/entities/task.dart';
import 'package:daily_task_manager/domain/entities/task_filter.dart';
import 'package:daily_task_manager/domain/enums/task_priority.dart';
import 'package:daily_task_manager/presentation/screens/all_tasks_screen.dart';
import 'package:daily_task_manager/presentation/screens/task_form_screen.dart';
import 'package:daily_task_manager/presentation/widgets/common/empty_state_view.dart';
import 'package:daily_task_manager/presentation/widgets/common/error_state_view.dart';
import 'package:daily_task_manager/presentation/widgets/common/loading_state_view.dart';
import 'package:daily_task_manager/presentation/widgets/dashboard_summary_card.dart';
import 'package:daily_task_manager/presentation/widgets/filter_bottom_sheet.dart';
import 'package:daily_task_manager/presentation/widgets/task_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class TaskListContent extends ConsumerStatefulWidget {
  const TaskListContent({
    super.key,
    required this.scope,
    this.showDashboard = false,
    this.showGreeting = false,
  });

  final TaskListScope scope;
  final bool showDashboard;
  final bool showGreeting;

  @override
  ConsumerState<TaskListContent> createState() => _TaskListContentState();
}

class _TaskListContentState extends ConsumerState<TaskListContent> {
  late final TextEditingController _searchController;

  @override
  void initState() {
    super.initState();
    final initialFilter = ref.read(taskFilterProvider(widget.scope));
    _searchController = TextEditingController(text: initialFilter.searchQuery);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final filter = ref.watch(taskFilterProvider(widget.scope));
    final categories = ref.watch(categoriesProvider);
    final tasksAsync = _readTasksAsync(ref, widget.scope);
    final theme = Theme.of(context);
    final now = DateTime.now();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
      children: [
        if (widget.showGreeting) ...[
          _GreetingHeader(now: now, onViewAll: _openAllTasks),
          const SizedBox(height: 12),
        ],
        if (widget.showDashboard) ...[
          ref.watch(dashboardSummaryProvider).when(
                data: (summary) => DashboardSummaryCard(summary: summary),
                loading: () => const Card(
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: LoadingStateView(message: 'Loading progress...'),
                  ),
                ),
                error: (error, _) => Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text('Unable to load dashboard summary: $error'),
                  ),
                ),
              ),
          const SizedBox(height: 16),
        ],
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _searchController,
                onChanged: (value) => ref
                    .read(taskFilterProvider(widget.scope).notifier)
                    .setSearchQuery(value),
                decoration: const InputDecoration(
                  hintText: 'Search tasks...',
                  prefixIcon: Icon(Icons.search),
                ),
              ),
            ),
            const SizedBox(width: 12),
            FilledButton.tonalIcon(
              onPressed: () => _openFilterSheet(context, filter, categories),
              icon: Badge(
                isLabelVisible: filter.hasActiveFilters,
                smallSize: 8,
                child: const Icon(Icons.tune_rounded),
              ),
              label: const Text('Filter'),
            ),
          ],
        ),
        if (filter.hasActiveFilters) ...[
          const SizedBox(height: 10),
          _ActiveFilterSummary(
            filter: filter,
            onClear: () {
              ref.read(taskFilterProvider(widget.scope).notifier).clearAll();
              _searchController.clear();
            },
          ),
        ],
        const SizedBox(height: 14),
        Text(
          _sectionLabel(widget.scope),
          style: theme.textTheme.labelLarge?.copyWith(
            fontWeight: FontWeight.w700,
            color: theme.colorScheme.onSurfaceVariant,
            letterSpacing: 0.6,
          ),
        ),
        const SizedBox(height: 8),
        tasksAsync.when(
          data: (tasks) {
            if (tasks.isEmpty) {
              return const EmptyStateView(
                title: 'No tasks found',
                message: 'Add a task or adjust filters to see tasks here.',
                icon: Icons.task_alt_outlined,
              );
            }

            return Column(
              children: [
                for (final task in tasks) ...[
                  TaskCard(
                    task: task,
                    onTap: () => _openTaskForm(context, task),
                    onEdit: () => _openTaskForm(context, task),
                    onDelete: () => _deleteTask(context, task),
                    onCompletionChanged: (value) =>
                        _toggleTaskCompletion(context, task, value),
                  ),
                  const SizedBox(height: 10),
                ],
              ],
            );
          },
          loading: () => const LoadingStateView(message: 'Loading tasks...'),
          error: (error, _) => ErrorStateView(message: error.toString()),
        ),
      ],
    );
  }

  AsyncValue<List<Task>> _readTasksAsync(WidgetRef ref, TaskListScope scope) {
    return switch (scope) {
      TaskListScope.today => ref.watch(todayTasksProvider),
      TaskListScope.upcoming => ref.watch(upcomingTasksProvider),
      TaskListScope.completed => ref.watch(completedTasksProvider),
      TaskListScope.all => ref.watch(allFilteredTasksProvider),
      TaskListScope.monthDay => ref.watch(monthSelectedTasksProvider),
    };
  }

  Future<void> _openFilterSheet(
    BuildContext context,
    TaskFilter filter,
    List<String> categories,
  ) async {
    final updated = await TaskFilterBottomSheet.show(
      context,
      initialFilter: filter,
      categories: categories,
      scope: widget.scope,
    );
    if (updated == null || !mounted) return;
    ref.read(taskFilterProvider(widget.scope).notifier).replace(updated);
  }

  Future<void> _openTaskForm(BuildContext context, Task? task) async {
    await Navigator.of(context).pushNamed(TaskFormScreen.routeName, arguments: task);
  }

  Future<void> _deleteTask(BuildContext context, Task task) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref.read(taskActionsProvider).deleteTask(task);
      if (!mounted) return;
      messenger.showSnackBar(SnackBar(content: Text('Deleted "${task.title}"')));
    } catch (error) {
      if (!mounted) return;
      messenger.showSnackBar(SnackBar(content: Text('Delete failed: $error')));
    }
  }

  Future<void> _toggleTaskCompletion(
    BuildContext context,
    Task task,
    bool isCompleted,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref.read(taskActionsProvider).toggleTaskCompletion(task, isCompleted);
      if (!mounted) return;
      messenger.hideCurrentSnackBar();
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            isCompleted
                ? 'Marked "${task.title}" as completed'
                : 'Marked "${task.title}" as pending',
          ),
          action: SnackBarAction(
            label: 'Undo',
            onPressed: () {
              unawaited(
                ref
                    .read(taskActionsProvider)
                    .toggleTaskCompletion(task, !isCompleted),
              );
            },
          ),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      messenger.showSnackBar(SnackBar(content: Text('Update failed: $error')));
    }
  }

  Future<void> _openAllTasks() async {
    if (!mounted) return;
    await Navigator.of(context).pushNamed(AllTasksScreen.routeName);
  }

  String _sectionLabel(TaskListScope scope) => switch (scope) {
        TaskListScope.today => 'Today Tasks',
        TaskListScope.upcoming => 'Upcoming Tasks',
        TaskListScope.completed => 'Completed Tasks',
        TaskListScope.all => 'All Tasks',
        TaskListScope.monthDay => 'Tasks For Selected Date',
      };
}

class _GreetingHeader extends StatelessWidget {
  const _GreetingHeader({required this.now, required this.onViewAll});

  final DateTime now;
  final VoidCallback onViewAll;

  @override
  Widget build(BuildContext context) {
    final greeting = switch (now.hour) {
      < 12 => 'Good Morning',
      < 17 => 'Good Afternoon',
      _ => 'Good Evening',
    };

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: LinearGradient(
          colors: [
            Theme.of(context).colorScheme.primary.withValues(alpha: 0.14),
            Theme.of(context).colorScheme.surfaceContainerHigh,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$greeting!',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                ),
                const SizedBox(height: 4),
                Text(
                  formatWeekdayMonthDay(now),
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Theme.of(context).colorScheme.primary,
                        fontWeight: FontWeight.w600,
                      ),
                ),
              ],
            ),
          ),
          TextButton(onPressed: onViewAll, child: const Text('View All')),
        ],
      ),
    );
  }
}

class _ActiveFilterSummary extends StatelessWidget {
  const _ActiveFilterSummary({
    required this.filter,
    required this.onClear,
  });

  final TaskFilter filter;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final labels = <String>[];
    if (filter.searchQuery.trim().isNotEmpty) {
      labels.add('Search: "${filter.searchQuery.trim()}"');
    }
    if (filter.priority != null) labels.add('Priority: ${filter.priority!.label}');
    if (filter.category?.trim().isNotEmpty ?? false) {
      labels.add('Category: ${filter.category}');
    }
    if (filter.status != TaskStatusFilter.all) {
      labels.add(
        'Status: ${filter.status == TaskStatusFilter.pending ? 'Pending' : 'Completed'}',
      );
    }
    if (filter.dateRangePreset != DateRangePreset.any) {
      labels.add('Date: ${filter.dateRangePreset.name}');
    }

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final label in labels) Chip(label: Text(label)),
        ActionChip(
          onPressed: onClear,
          label: const Text('Clear'),
          avatar: const Icon(Icons.close, size: 16),
        ),
      ],
    );
  }
}
