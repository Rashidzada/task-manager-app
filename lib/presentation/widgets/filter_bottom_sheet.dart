import 'package:daily_task_manager/application/controllers/task_filter_controller.dart';
import 'package:daily_task_manager/core/utils/date_time_utils.dart';
import 'package:daily_task_manager/domain/entities/task_filter.dart';
import 'package:daily_task_manager/domain/enums/task_priority.dart';
import 'package:flutter/material.dart';

class TaskFilterBottomSheet extends StatefulWidget {
  const TaskFilterBottomSheet({
    super.key,
    required this.initialFilter,
    required this.categories,
    required this.scope,
  });

  final TaskFilter initialFilter;
  final List<String> categories;
  final TaskListScope scope;

  static Future<TaskFilter?> show(
    BuildContext context, {
    required TaskFilter initialFilter,
    required List<String> categories,
    required TaskListScope scope,
  }) {
    return showModalBottomSheet<TaskFilter>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
        ),
        child: TaskFilterBottomSheet(
          initialFilter: initialFilter,
          categories: categories,
          scope: scope,
        ),
      ),
    );
  }

  @override
  State<TaskFilterBottomSheet> createState() => _TaskFilterBottomSheetState();
}

class _TaskFilterBottomSheetState extends State<TaskFilterBottomSheet> {
  late DateRangePreset _preset;
  DateRangeFilter? _customRange;
  TaskPriority? _priority;
  String? _category;
  late TaskStatusFilter _status;

  @override
  void initState() {
    super.initState();
    final filter = widget.initialFilter;
    _preset = filter.dateRangePreset;
    _customRange = filter.customRange;
    _priority = filter.priority;
    _category = filter.category;
    _status = filter.status;
  }

  @override
  Widget build(BuildContext context) {
    final showStatus = widget.scope != TaskListScope.completed;
    final maxHeight = MediaQuery.of(context).size.height * 0.9;

    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: maxHeight),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Filter Tasks',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
            ),
            const SizedBox(height: 16),
            Text(
              'Date Range',
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final preset in DateRangePreset.values)
                  ChoiceChip(
                    label: Text(_presetLabel(preset)),
                    selected: _preset == preset,
                    onSelected: (_) => setState(() => _preset = preset),
                  ),
              ],
            ),
            if (_preset == DateRangePreset.custom) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _pickCustomStart,
                      icon: const Icon(Icons.event_outlined),
                      label: Text(
                        _customRange == null
                            ? 'Start date'
                            : formatShortDate(_customRange!.start),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _pickCustomEnd,
                      icon: const Icon(Icons.event_available_outlined),
                      label: Text(
                        _customRange == null
                            ? 'End date'
                            : formatShortDate(_customRange!.end),
                      ),
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 16),
            DropdownButtonFormField<TaskPriority?>(
              value: _priority,
              decoration: const InputDecoration(labelText: 'Priority'),
              items: [
                const DropdownMenuItem<TaskPriority?>(
                  value: null,
                  child: Text('Any priority'),
                ),
                ...TaskPriority.values.map(
                  (priority) => DropdownMenuItem<TaskPriority?>(
                    value: priority,
                    child: Text(priority.label),
                  ),
                ),
              ],
              onChanged: (value) => setState(() => _priority = value),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String?>(
              value: _category,
              decoration: const InputDecoration(labelText: 'Category'),
              items: [
                const DropdownMenuItem<String?>(
                  value: null,
                  child: Text('Any category'),
                ),
                ...widget.categories.map(
                  (category) => DropdownMenuItem<String?>(
                    value: category,
                    child: Text(category),
                  ),
                ),
              ],
              onChanged: (value) => setState(() => _category = value),
            ),
            if (showStatus) ...[
              const SizedBox(height: 12),
              DropdownButtonFormField<TaskStatusFilter>(
                value: _status,
                decoration: const InputDecoration(labelText: 'Status'),
                items: [
                  for (final status in TaskStatusFilter.values)
                    DropdownMenuItem<TaskStatusFilter>(
                      value: status,
                      child: Text(_statusLabel(status)),
                    ),
                ],
                onChanged: (value) {
                  if (value != null) {
                    setState(() => _status = value);
                  }
                },
              ),
            ],
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: _reset,
                    child: const Text('Reset'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    onPressed: _apply,
                    child: const Text('Apply'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickCustomStart() async {
    final now = DateTime.now();
    final initial = _customRange?.start ?? now;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(now.year - 5),
      lastDate: DateTime(now.year + 10),
    );
    if (picked == null) return;

    setState(() {
      final start = dateOnly(picked);
      final end = _customRange?.end ?? start;
      _customRange = DateRangeFilter(
        start: start,
        end: end.isBefore(start) ? start : end,
      );
    });
  }

  Future<void> _pickCustomEnd() async {
    final now = DateTime.now();
    final initial = _customRange?.end ?? _customRange?.start ?? now;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(now.year - 5),
      lastDate: DateTime(now.year + 10),
    );
    if (picked == null) return;

    setState(() {
      final start = _customRange?.start ?? dateOnly(picked);
      var end = dateOnly(picked);
      if (end.isBefore(start)) {
        end = start;
      }
      _customRange = DateRangeFilter(start: start, end: end);
    });
  }

  void _reset() {
    final reset = TaskFilterController.initialForScope(widget.scope);
    setState(() {
      _preset = reset.dateRangePreset;
      _customRange = reset.customRange;
      _priority = reset.priority;
      _category = reset.category;
      _status = reset.status;
    });
  }

  void _apply() {
    Navigator.of(context).pop(
      widget.initialFilter.copyWith(
        dateRangePreset: _preset,
        customRange: _preset == DateRangePreset.custom ? _customRange : null,
        priority: _priority,
        category: _category,
        status: widget.scope == TaskListScope.completed
            ? TaskStatusFilter.completed
            : _status,
      ),
    );
  }

  String _presetLabel(DateRangePreset preset) => switch (preset) {
        DateRangePreset.any => 'Any',
        DateRangePreset.today => 'Today',
        DateRangePreset.tomorrow => 'Tomorrow',
        DateRangePreset.thisWeek => 'This week',
        DateRangePreset.thisMonth => 'This month',
        DateRangePreset.custom => 'Custom',
      };

  String _statusLabel(TaskStatusFilter status) => switch (status) {
        TaskStatusFilter.all => 'All',
        TaskStatusFilter.pending => 'Pending',
        TaskStatusFilter.completed => 'Completed',
      };
}
