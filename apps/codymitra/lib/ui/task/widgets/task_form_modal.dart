import 'package:flutter/material.dart';

import 'package:codymitra/domain/models/task.dart';
import 'package:codymitra/ui/core/themes/app_theme.dart';
import 'package:codymitra/ui/core/widgets/sheet_header.dart';

/// Fields used by the add and edit task modal.
class TaskDraft {
  const TaskDraft({
    this.title = '',
    this.details = '',
    this.date,
    this.reminderTime,
    this.repeat = Repeat.never,
    this.priority = Priority.normal,
  });

  final String title;
  final String details;
  final DateTime? date;
  final TimeOfDay? reminderTime;
  final Repeat repeat;
  final Priority priority;

  TaskDraft copyWith({
    String? title,
    String? details,
    DateTime? date,
    TimeOfDay? reminderTime,
    Repeat? repeat,
    Priority? priority,
    bool clearDate = false,
    bool clearReminder = false,
  }) {
    return TaskDraft(
      title: title ?? this.title,
      details: details ?? this.details,
      date: clearDate ? null : (date ?? this.date),
      reminderTime: clearReminder ? null : (reminderTime ?? this.reminderTime),
      repeat: repeat ?? this.repeat,
      priority: priority ?? this.priority,
    );
  }
}

/// A bottom sheet for adding a task or editing an existing one.
///
/// The sheet owns its controllers and focus nodes and calls [onSave] when the
/// user presses "Save". The screen closes the sheet afterwards.
class TaskFormModal extends StatefulWidget {
  const TaskFormModal({
    super.key,
    required this.initial,
    required this.title,
    required this.saveLabel,
    required this.onSave,
    this.onDelete,
  });

  final TaskDraft initial;
  final String title;
  final String saveLabel;
  final ValueChanged<TaskDraft> onSave;

  /// Shows a delete button when set.
  final VoidCallback? onDelete;

  static const Key titleFieldKey = Key('task-form-title-field');
  static const Key detailsFieldKey = Key('task-form-details-field');
  static const Key saveButtonKey = Key('task-form-save-button');

  @override
  State<TaskFormModal> createState() => _TaskFormModalState();
}

class _TaskFormModalState extends State<TaskFormModal> {
  late final TextEditingController _titleController;
  late final TextEditingController _detailsController;
  late final FocusNode _titleFocus;
  late final FocusNode _detailsFocus;
  late TaskDraft _draft;

  DateTime? _pickedDate;
  TimeOfDay? _pickedTime;
  String? _titleError;
  String? _timeError;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.initial.title);
    _detailsController = TextEditingController(text: widget.initial.details);
    _titleFocus = FocusNode();
    _detailsFocus = FocusNode();
    _draft = widget.initial;
    _pickedDate = widget.initial.date;
    _pickedTime = widget.initial.reminderTime;
  }

  @override
  void didUpdateWidget(covariant TaskFormModal oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initial != widget.initial) {
      _titleController.text = widget.initial.title;
      _detailsController.text = widget.initial.details;
      _draft = widget.initial;
      _pickedDate = widget.initial.date;
      _pickedTime = widget.initial.reminderTime;
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _detailsController.dispose();
    _titleFocus.dispose();
    _detailsFocus.dispose();
    super.dispose();
  }

  /// Shows the standard date picker, styled by the theme.
  Future<void> _pickDate(BuildContext context) async {
    final today = DateUtils.dateOnly(DateTime.now());
    final initial = _pickedDate ?? today;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: initial.isBefore(today) ? initial : today,
      lastDate: DateTime(initial.year + 5, 12, 31),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _pickedDate = picked;
    });
  }

  /// Shows the standard time picker, styled by the theme.
  Future<void> _pickTime(BuildContext context) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _pickedTime ?? const TimeOfDay(hour: 9, minute: 0),
      helpText: 'Reminder time',
    );
    if (picked == null || !mounted) return;
    setState(() {
      _pickedTime = picked;
      _timeError = null;
    });
  }

  void _clearDate() {
    setState(() {
      _pickedDate = null;
      _draft = _draft.copyWith(clearDate: true);
    });
  }

  void _clearTime() {
    setState(() {
      _pickedTime = null;
      _draft = _draft.copyWith(clearReminder: true);
      _timeError = null;
    });
  }

  /// Checks that a one-time reminder is not in the past.
  String? _validateReminder() {
    final date = _pickedDate;
    final time = _pickedTime;
    if (_draft.repeat == Repeat.daily || date == null || time == null) {
      return null;
    }
    final reminder = DateUtils.dateOnly(
      date,
    ).copyWith(hour: time.hour, minute: time.minute);
    return reminder.isAfter(DateTime.now())
        ? null
        : 'This time is in the past. Choose a later time or day.';
  }

  /// Picks the next day a reminder can ring when the user chose only a time.
  DateTime? _dateToSave() {
    final time = _pickedTime;
    if (_pickedDate != null || time == null || _draft.repeat == Repeat.daily) {
      return _pickedDate;
    }
    final now = DateTime.now();
    final passed = time.compareTo(TimeOfDay.fromDateTime(now)) <= 0;
    return DateUtils.addDaysToDate(now, passed ? 1 : 0);
  }

  void _save() {
    setState(() {
      _titleError = _titleController.text.trim().isEmpty
          ? 'Enter a task name.'
          : null;
      _timeError = _validateReminder();
    });
    if (_titleError != null || _timeError != null) return;

    widget.onSave(
      _draft.copyWith(
        title: _titleController.text.trim(),
        details: _detailsController.text.trim(),
        date: _dateToSave(),
        reminderTime: _pickedTime,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final text = theme.textTheme;
    final hasTime = _pickedTime != null;
    final isDaily = _draft.repeat == Repeat.daily;

    return Padding(
      padding: EdgeInsets.only(
        left: AppSpacing.md,
        right: AppSpacing.md,
        top: AppSpacing.sm,
        // The sheet grows with the keyboard, so the bottom padding follows it.
        bottom: AppSpacing.md + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SheetHeader(title: widget.title),
            const SizedBox(height: AppSpacing.sm),
            TextField(
              key: TaskFormModal.titleFieldKey,
              controller: _titleController,
              focusNode: _titleFocus,
              autofocus: true,
              textCapitalization: TextCapitalization.sentences,
              textInputAction: TextInputAction.next,
              onChanged: (value) => _draft = _draft.copyWith(title: value),
              decoration: InputDecoration(
                hintText: 'Task name',
                errorText: _titleError,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            TextField(
              key: TaskFormModal.detailsFieldKey,
              controller: _detailsController,
              focusNode: _detailsFocus,
              minLines: 2,
              maxLines: 5,
              textCapitalization: TextCapitalization.sentences,
              onChanged: (value) => _draft = _draft.copyWith(details: value),
              decoration: const InputDecoration(hintText: 'Details (optional)'),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              'When',
              style: text.labelLarge?.copyWith(color: scheme.onSurfaceVariant),
            ),
            const SizedBox(height: AppSpacing.xs),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.xs,
              children: [
                _ChoiceButton(
                  label: 'Today',
                  selected:
                      !isDaily &&
                      _pickedDate != null &&
                      DateUtils.isSameDay(_pickedDate!, DateTime.now()),
                  onTap: () {
                    final now = DateTime.now();
                    setState(() {
                      _pickedDate = DateTime(now.year, now.month, now.day);
                      _draft = _draft.copyWith(date: _pickedDate);
                    });
                  },
                ),
                _ChoiceButton(
                  label: 'Tomorrow',
                  selected:
                      !isDaily &&
                      _pickedDate != null &&
                      DateUtils.isSameDay(
                        _pickedDate!,
                        DateTime.now().add(const Duration(days: 1)),
                      ),
                  onTap: () {
                    final tomorrow = DateTime.now().add(
                      const Duration(days: 1),
                    );
                    setState(() {
                      _pickedDate = DateTime(
                        tomorrow.year,
                        tomorrow.month,
                        tomorrow.day,
                      );
                      _draft = _draft.copyWith(date: _pickedDate);
                    });
                  },
                ),
                _ChoiceButton(
                  label: _pickedDate == null
                      ? 'Pick a date'
                      : _formatDate(_pickedDate!),
                  selected: _pickedDate != null,
                  onTap: () => _pickDate(context),
                ),
                if (_pickedDate != null)
                  _ChoiceButton(
                    label: 'Clear date',
                    selected: false,
                    onTap: _clearDate,
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Reminder',
              style: text.labelLarge?.copyWith(color: scheme.onSurfaceVariant),
            ),
            const SizedBox(height: AppSpacing.xs),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.xs,
              children: [
                _ChoiceButton(
                  label: hasTime ? _pickedTime!.format(context) : 'Pick a time',
                  selected: hasTime,
                  onTap: () => _pickTime(context),
                ),
                if (hasTime)
                  _ChoiceButton(
                    label: 'Clear time',
                    selected: false,
                    onTap: _clearTime,
                  ),
              ],
            ),
            if (_timeError != null)
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.xs),
                child: Text(
                  _timeError!,
                  style: text.bodySmall?.copyWith(
                    color: theme.colorScheme.error,
                  ),
                ),
              ),
            const SizedBox(height: AppSpacing.sm),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: isDaily,
              onChanged: (value) => setState(() {
                _draft = _draft.copyWith(
                  repeat: value ? Repeat.daily : Repeat.never,
                );
              }),
              title: const Text('Repeat every day'),
              subtitle: Text(
                'Becomes unfinished again each new day.',
                style: text.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
              ),
            ),
            Text(
              'Priority',
              style: text.labelLarge?.copyWith(color: scheme.onSurfaceVariant),
            ),
            const SizedBox(height: AppSpacing.xs),
            SegmentedButton<Priority>(
              segments: const [
                ButtonSegment(value: Priority.normal, label: Text('Normal')),
                ButtonSegment(value: Priority.high, label: Text('High')),
              ],
              selected: {_draft.priority},
              onSelectionChanged: (values) => setState(
                () => _draft = _draft.copyWith(priority: values.first),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            SizedBox(
              height: 56,
              child: FilledButton(
                key: TaskFormModal.saveButtonKey,
                onPressed: _save,
                child: Text(widget.saveLabel),
              ),
            ),
            if (widget.onDelete != null)
              TextButton(
                onPressed: widget.onDelete,
                style: TextButton.styleFrom(foregroundColor: scheme.error),
                child: const Text('Delete task'),
              ),
          ],
        ),
      ),
    );
  }

  String _formatDate(DateTime date) =>
      MaterialLocalizations.of(context).formatMediumDate(date);
}

/// A quick choice button in the date row.
class _ChoiceButton extends StatelessWidget {
  const _ChoiceButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final color = selected ? scheme.primary : scheme.onSurface;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 4),
      child: TextButton(
        onPressed: onTap,
        style: TextButton.styleFrom(
          foregroundColor: color,
          backgroundColor: selected
              ? scheme.primaryContainer
              : scheme.surfaceContainer,
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm,
            vertical: 8,
          ),
          minimumSize: const Size(48, 48),
        ),
        child: Text(label),
      ),
    );
  }
}
