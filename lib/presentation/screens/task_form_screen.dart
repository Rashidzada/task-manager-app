import 'package:daily_task_manager/application/providers/app_providers.dart';
import 'package:daily_task_manager/core/utils/date_time_utils.dart';
import 'package:daily_task_manager/domain/entities/task.dart';
import 'package:daily_task_manager/domain/enums/task_priority.dart';
import 'package:daily_task_manager/domain/enums/task_repeat_type.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class TaskFormScreen extends ConsumerStatefulWidget {
  const TaskFormScreen({super.key, this.task});

  static const routeName = '/task-form';

  final Task? task;

  @override
  ConsumerState<TaskFormScreen> createState() => _TaskFormScreenState();
}

class _TaskFormScreenState extends ConsumerState<TaskFormScreen> {
  final _formKey = GlobalKey<FormState>();
  static const List<int> _reminderLeadMinuteOptions = [5, 10, 15, 30, 60, 120];
  late final TextEditingController _titleController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _categoryController;

  late DateTime _dueDate;
  TimeOfDay? _dueTime;
  late TaskPriority _priority;
  late TaskRepeatType _repeatType;
  late bool _reminderEnabled;
  DateTime? _reminderAt;
  late int _reminderLeadMinutes;
  bool _isSaving = false;

  bool get _isEditing => widget.task != null;

  DateTime? get _dueDateTime => _dueTime == null
      ? null
      : DateTime(
          _dueDate.year,
          _dueDate.month,
          _dueDate.day,
          _dueTime!.hour,
          _dueTime!.minute,
        );

  @override
  void initState() {
    super.initState();
    final task = widget.task;
    final now = DateTime.now();

    _titleController = TextEditingController(text: task?.title ?? '');
    _descriptionController = TextEditingController(text: task?.description ?? '');
    _categoryController = TextEditingController(text: task?.category ?? '');

    _dueDate = dateOnly(task?.dueDate ?? now);
    _dueTime = task?.dueTime == null
        ? null
        : TimeOfDay(hour: task!.dueTime!.hour, minute: task.dueTime!.minute);
    _priority = task?.priority ?? TaskPriority.medium;
    _repeatType = task?.repeatType ?? TaskRepeatType.none;
    _reminderEnabled = task?.reminderAt != null;
    _reminderAt = task?.reminderAt;
    _reminderLeadMinutes = _inferReminderLeadMinutes(task?.dueTime, task?.reminderAt);
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _categoryController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit Task' : 'New Task'),
        actions: [
          TextButton(
            onPressed: _isSaving ? null : _saveTask,
            child: const Text('Save'),
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          children: [
            TextFormField(
              controller: _titleController,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: 'Task title *',
                hintText: 'e.g., Weekly grocery shopping',
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Title is required';
                }
                return null;
              },
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _descriptionController,
              minLines: 3,
              maxLines: 5,
              decoration: const InputDecoration(
                labelText: 'Description',
                hintText: 'Add notes or details (optional)',
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Schedule',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: _PickerTile(
                    icon: Icons.calendar_today_rounded,
                    label: 'Due Date *',
                    value: formatFullDate(_dueDate),
                    onTap: _pickDueDate,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _PickerTile(
                    icon: Icons.schedule_rounded,
                    label: 'Due Time',
                    value: _dueTime == null
                        ? 'Not set'
                        : _formatTimeOfDay(context, _dueTime!),
                    onTap: _pickDueTime,
                    onClear: _dueTime == null
                        ? null
                        : () => setState(() => _dueTime = null),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              'Priority',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            SegmentedButton<TaskPriority>(
              showSelectedIcon: false,
              segments: TaskPriority.values
                  .map(
                    (priority) => ButtonSegment<TaskPriority>(
                      value: priority,
                      label: Text(priority.label),
                    ),
                  )
                  .toList(),
              selected: {_priority},
              onSelectionChanged: (selection) {
                setState(() => _priority = selection.first);
              },
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _categoryController,
              textInputAction: TextInputAction.done,
              decoration: const InputDecoration(
                labelText: 'Category / Tag',
                hintText: 'Work, Personal, Study...',
              ),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<TaskRepeatType>(
              initialValue: _repeatType,
              decoration: const InputDecoration(labelText: 'Repeat'),
              items: TaskRepeatType.values
                  .map(
                    (type) => DropdownMenuItem<TaskRepeatType>(
                      value: type,
                      child: Text(type.label),
                    ),
                  )
                  .toList(),
              onChanged: (value) {
                if (value != null) {
                  setState(() => _repeatType = value);
                }
              },
            ),
            const SizedBox(height: 16),
            Card(
              child: Column(
                children: [
                  SwitchListTile(
                    value: _reminderEnabled,
                    onChanged: (value) {
                      setState(() {
                        _reminderEnabled = value;
                        if (value && _reminderAt == null) {
                          final base = _defaultReminderDateTime();
                          _reminderAt = base;
                        }
                        if (!value) {
                          _reminderAt = null;
                        }
                      });
                    },
                    title: const Text('Set Reminder'),
                    subtitle: const Text(
                      'Play a reminder notification with sound (Android supported)',
                    ),
                    secondary: Icon(
                      Icons.notifications_active_outlined,
                      color: scheme.primary,
                    ),
                  ),
                  if (_reminderEnabled) ...[
                    const Divider(height: 1),
                    if (_dueDateTime != null)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Quick Reminder Options',
                              style: theme.textTheme.labelLarge?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 8),
                            DropdownButtonFormField<int>(
                              initialValue: _reminderLeadMinutes,
                              decoration: const InputDecoration(
                                labelText: 'Before how much time?',
                              ),
                              items: _reminderLeadMinuteOptions
                                  .map(
                                    (minutes) => DropdownMenuItem<int>(
                                      value: minutes,
                                      child: Text(
                                        minutes < 60
                                            ? '$minutes minutes before'
                                            : '${minutes ~/ 60} hour${minutes ~/ 60 == 1 ? '' : 's'} before',
                                      ),
                                    ),
                                  )
                                  .toList(),
                              onChanged: (value) {
                                if (value == null) return;
                                setState(() => _reminderLeadMinutes = value);
                              },
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                FilledButton.tonalIcon(
                                  onPressed: _setReminderAtTaskTime,
                                  icon: const Icon(Icons.alarm),
                                  label: const Text('Exact task time'),
                                ),
                                FilledButton.tonalIcon(
                                  onPressed: _setReminderBeforeAndExact,
                                  icon: const Icon(Icons.notifications_active),
                                  label: const Text('Before + exact time'),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Phone will notify at the reminder time and at the exact task time.',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    Padding(
                      padding: const EdgeInsets.all(12),
                      child: Row(
                        children: [
                          Expanded(
                            child: _PickerTile(
                              icon: Icons.event_outlined,
                              label: 'Reminder Date',
                              value: _reminderAt == null
                                  ? 'Select date'
                                  : formatFullDate(_reminderAt!),
                              onTap: _pickReminderDate,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _PickerTile(
                              icon: Icons.access_time_rounded,
                              label: 'Reminder Time',
                              value: _reminderAt == null
                                  ? 'Select time'
                                  : _formatTimeOfDay(
                                      context,
                                      TimeOfDay(
                                        hour: _reminderAt!.hour,
                                        minute: _reminderAt!.minute,
                                      ),
                                    ),
                              onTap: _pickReminderTime,
                              onClear: _reminderAt == null
                                  ? null
                                  : () => setState(() => _reminderAt = null),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (_reminderAt != null)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: scheme.primaryContainer.withValues(alpha: 0.45),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            _reminderPreviewText(context),
                            style: theme.textTheme.bodySmall?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 18),
            if (_reminderEnabled && _reminderAt != null && _reminderAt!.isBefore(DateTime.now()))
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(
                  'Reminder is in the past and will not be scheduled.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.error,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            FilledButton.icon(
              onPressed: _isSaving ? null : _saveTask,
              icon: _isSaving
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.check_circle_outline),
              label: Text(_isEditing ? 'Update Task' : 'Save Task'),
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickDueDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _dueDate,
      firstDate: DateTime(2020, 1, 1),
      lastDate: DateTime(2100, 12, 31),
    );
    if (picked == null) return;
    setState(() {
      _dueDate = dateOnly(picked);
    });
  }

  Future<void> _pickDueTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _dueTime ?? TimeOfDay.now(),
    );
    if (picked == null) return;
    setState(() => _dueTime = picked);
  }

  Future<void> _pickReminderDate() async {
    final initialDate = _reminderAt ?? _defaultReminderDateTime();
    final picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime(2020, 1, 1),
      lastDate: DateTime(2100, 12, 31),
    );
    if (picked == null) return;
    setState(() {
      final current = _reminderAt ?? _defaultReminderDateTime();
      _reminderAt = DateTime(
        picked.year,
        picked.month,
        picked.day,
        current.hour,
        current.minute,
      );
    });
  }

  Future<void> _pickReminderTime() async {
    final initial = _reminderAt == null
        ? (_dueTime ?? const TimeOfDay(hour: 9, minute: 0))
        : TimeOfDay(hour: _reminderAt!.hour, minute: _reminderAt!.minute);
    final picked = await showTimePicker(context: context, initialTime: initial);
    if (picked == null) return;
    setState(() {
      final baseDate = _reminderAt ?? _defaultReminderDateTime();
      _reminderAt = DateTime(
        baseDate.year,
        baseDate.month,
        baseDate.day,
        picked.hour,
        picked.minute,
      );
    });
  }

  int _inferReminderLeadMinutes(DateTime? dueMoment, DateTime? reminderAt) {
    if (dueMoment == null || reminderAt == null) return 15;
    final diff = dueMoment.difference(reminderAt).inMinutes;
    if (diff <= 0) return 15;

    for (final option in _reminderLeadMinuteOptions) {
      if (option == diff) return option;
    }
    return _reminderLeadMinuteOptions.reduce(
      (best, current) =>
          (current - diff).abs() < (best - diff).abs() ? current : best,
    );
  }

  void _setReminderAtTaskTime() {
    final due = _dueDateTime;
    if (due == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Set a due time first to use exact task-time reminder.')),
      );
      return;
    }

    setState(() {
      _reminderEnabled = true;
      _reminderAt = due;
    });
  }

  void _setReminderBeforeAndExact() {
    final due = _dueDateTime;
    if (due == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Set a due time first to use before-time reminder.')),
      );
      return;
    }

    setState(() {
      _reminderEnabled = true;
      _reminderAt = due.subtract(Duration(minutes: _reminderLeadMinutes));
    });
  }

  String _reminderPreviewText(BuildContext context) {
    final reminderAt = _reminderAt;
    if (reminderAt == null) {
      return 'No reminder time selected.';
    }

    final due = _dueDateTime;
    final reminderTimeText = _formatTimeOfDay(
      context,
      TimeOfDay(hour: reminderAt.hour, minute: reminderAt.minute),
    );

    if (due == null) {
      return 'Reminder will notify at $reminderTimeText on ${formatFullDate(reminderAt)}.';
    }

    final dueTimeText = _formatTimeOfDay(
      context,
      TimeOfDay(hour: due.hour, minute: due.minute),
    );
    final diff = due.difference(reminderAt).inMinutes;

    if (diff <= 0) {
      return 'Exact reminder at task time: $dueTimeText.';
    }

    return 'Two notifications: $reminderTimeText ($diff min before) and $dueTimeText (exact task time).';
  }

  DateTime _defaultReminderDateTime() {
    if (_dueTime != null) {
      return DateTime(
        _dueDate.year,
        _dueDate.month,
        _dueDate.day,
        _dueTime!.hour,
        _dueTime!.minute,
      );
    }
    return DateTime(_dueDate.year, _dueDate.month, _dueDate.day, 9, 0);
  }

  String _formatTimeOfDay(BuildContext context, TimeOfDay value) {
    final localizations = MaterialLocalizations.of(context);
    return localizations.formatTimeOfDay(value);
  }

  Future<void> _saveTask() async {
    if (_isSaving) return;
    if (!_formKey.currentState!.validate()) return;

    if (_reminderEnabled && _reminderAt == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please choose a reminder date and time.')),
      );
      return;
    }

    setState(() => _isSaving = true);
    final existing = widget.task;
    final now = DateTime.now();
    final dueTimeDateTime = _dueTime == null
        ? null
        : DateTime(
            _dueDate.year,
            _dueDate.month,
            _dueDate.day,
            _dueTime!.hour,
            _dueTime!.minute,
          );

    final draft = Task(
      id: existing?.id ?? 0,
      title: _titleController.text,
      description: _descriptionController.text,
      dueDate: _dueDate,
      dueTime: dueTimeDateTime,
      priority: _priority,
      category: _categoryController.text,
      isCompleted: existing?.isCompleted ?? false,
      createdAt: existing?.createdAt ?? now,
      updatedAt: now,
      reminderAt: _reminderEnabled ? _reminderAt : null,
      repeatType: _repeatType,
    );

    try {
      await ref.read(taskActionsProvider).saveTask(draft);
      if (!mounted) return;
      Navigator.of(context).pop(true);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_isEditing ? 'Task updated' : 'Task created'),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Save failed: $error')),
      );
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }
}

class _PickerTile extends StatelessWidget {
  const _PickerTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.onTap,
    this.onClear,
  });

  final IconData icon;
  final String label;
  final String value;
  final VoidCallback onTap;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          color: scheme.surfaceContainerHigh.withValues(alpha: 0.7),
          border: Border.all(color: scheme.outlineVariant.withValues(alpha: 0.5)),
        ),
        child: Row(
          children: [
            Icon(icon, size: 18, color: scheme.primary),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    value,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            if (onClear != null)
              IconButton(
                onPressed: onClear,
                icon: const Icon(Icons.close, size: 18),
                visualDensity: VisualDensity.compact,
                tooltip: 'Clear',
              ),
          ],
        ),
      ),
    );
  }
}
