import 'package:flutter/material.dart';

import 'package:codymitra/domain/models/alarm.dart';
import 'package:codymitra/ui/core/themes/app_theme.dart';
import 'package:codymitra/ui/core/widgets/sheet_header.dart';

/// A bottom sheet for adding an alarm or editing [alarm].
///
/// A new alarm is passed to [onSave] with an empty id. The screen closes the
/// sheet afterwards.
class AlarmFormModal extends StatefulWidget {
  const AlarmFormModal({
    super.key,
    this.alarm,
    required this.onSave,
    this.onDelete,
  });

  final Alarm? alarm;
  final ValueChanged<Alarm> onSave;
  final VoidCallback? onDelete;

  @override
  State<AlarmFormModal> createState() => _AlarmFormModalState();
}

class _AlarmFormModalState extends State<AlarmFormModal> {
  late final _label = TextEditingController(text: widget.alarm?.label);
  late TimeOfDay _time =
      widget.alarm?.time ?? const TimeOfDay(hour: 7, minute: 0);
  late final Set<int> _weekdays = {...?widget.alarm?.weekdays};

  @override
  void dispose() {
    _label.dispose();
    super.dispose();
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _time,
      helpText: 'Alarm time',
    );
    if (picked != null && mounted) setState(() => _time = picked);
  }

  void _save() => widget.onSave(
    Alarm(
      id: widget.alarm?.id ?? '',
      time: _time,
      label: _label.text.trim(),
      weekdays: _weekdays,
      enabled: widget.alarm?.enabled ?? true,
    ),
  );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.md,
        AppSpacing.md + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SheetHeader(title: widget.alarm == null ? 'Add alarm' : 'Edit alarm'),
          const SizedBox(height: AppSpacing.sm),
          TextButton(
            onPressed: _pickTime,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                _time.format(context),
                semanticsLabel: 'Change time, ${_time.format(context)}',
                style: theme.textTheme.displayMedium?.copyWith(
                  color: theme.colorScheme.primary,
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          TextField(
            controller: _label,
            maxLength: 100,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              hintText: 'Label (optional)',
              counterText: '',
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Text('Repeat', style: theme.textTheme.labelLarge),
          const SizedBox(height: AppSpacing.xs),
          Wrap(
            spacing: AppSpacing.xs,
            children: [
              for (var day = 1; day <= 7; day++)
                FilterChip(
                  label: Text(weekdayNames[day - 1]),
                  showCheckmark: false,
                  selected: _weekdays.contains(day),
                  onSelected: (selected) => setState(
                    () => selected ? _weekdays.add(day) : _weekdays.remove(day),
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          FilledButton(onPressed: _save, child: const Text('Save alarm')),
          if (widget.onDelete != null)
            TextButton(
              onPressed: widget.onDelete,
              style: TextButton.styleFrom(
                foregroundColor: theme.colorScheme.error,
              ),
              child: const Text('Delete alarm'),
            ),
        ],
      ),
    );
  }
}

/// Short weekday names, starting on Monday.
const weekdayNames = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

/// Describes when an alarm repeats, such as "Weekdays".
String describeWeekdays(Set<int> weekdays) {
  if (weekdays.isEmpty) return 'Once';
  if (weekdays.length == 7) return 'Every day';
  final days = weekdays.toList()..sort();
  return switch (days.join()) {
    '12345' => 'Weekdays',
    '67' => 'Weekends',
    _ => days.map((day) => weekdayNames[day - 1]).join(', '),
  };
}
