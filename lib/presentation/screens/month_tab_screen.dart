import 'dart:async';

import 'package:daily_task_manager/application/controllers/task_filter_controller.dart';
import 'package:daily_task_manager/application/providers/app_providers.dart';
import 'package:daily_task_manager/core/utils/date_time_utils.dart';
import 'package:daily_task_manager/domain/entities/task.dart';
import 'package:daily_task_manager/domain/entities/task_filter.dart';
import 'package:daily_task_manager/presentation/screens/task_form_screen.dart';
import 'package:daily_task_manager/presentation/widgets/common/empty_state_view.dart';
import 'package:daily_task_manager/presentation/widgets/common/error_state_view.dart';
import 'package:daily_task_manager/presentation/widgets/common/loading_state_view.dart';
import 'package:daily_task_manager/presentation/widgets/filter_bottom_sheet.dart';
import 'package:daily_task_manager/presentation/widgets/task_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:table_calendar/table_calendar.dart';

class MonthTabScreen extends ConsumerStatefulWidget {
  const MonthTabScreen({super.key});

  @override
  ConsumerState<MonthTabScreen> createState() => _MonthTabScreenState();
}

class _MonthTabScreenState extends ConsumerState<MonthTabScreen> {
  late final TextEditingController _searchController;
  DateTime _focusedDay = DateTime.now();

  @override
  void initState() {
    super.initState();
    final filter = ref.read(taskFilterProvider(TaskListScope.monthDay));
    _searchController = TextEditingController(text: filter.searchQuery);
    final selected = ref.read(selectedMonthDateProvider);
    _focusedDay = selected;
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final selectedDate = ref.watch(selectedMonthDateProvider);
    final filter = ref.watch(taskFilterProvider(TaskListScope.monthDay));
    final categories = ref.watch(categoriesProvider);
    final allTasksAsync = ref.watch(allTasksStreamProvider);
    final selectedTasksAsync = ref.watch(monthSelectedTasksProvider);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    final allTasks = allTasksAsync.valueOrNull ?? const <Task>[];

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: TableCalendar<Task>(
              firstDay: DateTime.utc(2020, 1, 1),
              lastDay: DateTime.utc(2100, 12, 31),
              focusedDay: _focusedDay,
              selectedDayPredicate: (day) => isSameDay(day, selectedDate),
              startingDayOfWeek: StartingDayOfWeek.monday,
              headerStyle: HeaderStyle(
                titleCentered: false,
                formatButtonVisible: false,
                titleTextStyle: theme.textTheme.titleLarge!.copyWith(
                  fontWeight: FontWeight.w700,
                ),
                leftChevronIcon: const Icon(Icons.chevron_left),
                rightChevronIcon: const Icon(Icons.chevron_right),
              ),
              calendarStyle: CalendarStyle(
                todayDecoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: scheme.primary.withValues(alpha: 0.25),
                ),
                selectedDecoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: scheme.primary,
                ),
                markerDecoration: BoxDecoration(
                  color: scheme.primary,
                  shape: BoxShape.circle,
                ),
                markersAlignment: Alignment.bottomCenter,
                outsideTextStyle: TextStyle(
                  color: scheme.onSurfaceVariant.withValues(alpha: 0.5),
                ),
              ),
              eventLoader: (day) {
                final dayOnly = dateOnly(day);
                return allTasks.where((task) => isSameDate(task.dueDate, dayOnly)).toList();
              },
              onDaySelected: (selected, focused) {
                ref.read(selectedMonthDateProvider.notifier).state = dateOnly(selected);
                setState(() => _focusedDay = focused);
              },
              onPageChanged: (focused) => setState(() => _focusedDay = focused),
              calendarBuilders: CalendarBuilders<Task>(
                markerBuilder: (context, date, tasks) {
                  if (tasks.isEmpty) return null;
                  return Positioned(
                    bottom: 4,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: List.generate(
                        tasks.length > 3 ? 3 : tasks.length,
                        (index) => Container(
                          width: 5,
                          height: 5,
                          margin: const EdgeInsets.symmetric(horizontal: 1),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: scheme.primary,
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _searchController,
                onChanged: (value) => ref
                    .read(taskFilterProvider(TaskListScope.monthDay).notifier)
                    .setSearchQuery(value),
                decoration: const InputDecoration(
                  hintText: 'Search tasks for this date...',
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
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ActionChip(
                onPressed: () {
                  ref
                      .read(taskFilterProvider(TaskListScope.monthDay).notifier)
                      .clearAll();
                  _searchController.clear();
                },
                avatar: const Icon(Icons.close, size: 16),
                label: const Text('Clear filters'),
              ),
            ],
          ),
        ],
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: Text(
                formatWeekdayMonthDay(selectedDate),
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            selectedTasksAsync.when(
              data: (tasks) => Text(
                '${tasks.length} task${tasks.length == 1 ? '' : 's'}',
                style: theme.textTheme.labelLarge?.copyWith(
                  color: scheme.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              loading: () => const SizedBox.shrink(),
              error: (_, _) => const SizedBox.shrink(),
            ),
          ],
        ),
        const SizedBox(height: 10),
        selectedTasksAsync.when(
          data: (tasks) {
            if (tasks.isEmpty) {
              return const EmptyStateView(
                title: 'No tasks for this date',
                message: 'Tap another date or add a new task.',
                icon: Icons.calendar_today_outlined,
              );
            }

            return Column(
              children: [
                for (final task in tasks) ...[
                  TaskCard(
                    task: task,
                    onTap: () => _openTaskForm(task),
                    onEdit: () => _openTaskForm(task),
                    onDelete: () => _deleteTask(task),
                    onCompletionChanged: (value) => _toggleCompletion(task, value),
                  ),
                  const SizedBox(height: 10),
                ],
              ],
            );
          },
          loading: () => const LoadingStateView(message: 'Loading date tasks...'),
          error: (error, _) => ErrorStateView(message: error.toString()),
        ),
      ],
    );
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
      scope: TaskListScope.monthDay,
    );
    if (updated == null || !mounted) return;
    ref.read(taskFilterProvider(TaskListScope.monthDay).notifier).replace(updated);
  }

  Future<void> _openTaskForm(Task task) async {
    await Navigator.of(context).pushNamed(TaskFormScreen.routeName, arguments: task);
  }

  Future<void> _deleteTask(Task task) async {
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

  Future<void> _toggleCompletion(Task task, bool isCompleted) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref.read(taskActionsProvider).toggleTaskCompletion(task, isCompleted);
      if (!mounted) return;
      messenger.hideCurrentSnackBar();
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            isCompleted ? 'Task completed' : 'Task marked pending',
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
}
