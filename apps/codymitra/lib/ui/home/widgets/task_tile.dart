import 'package:flutter/material.dart';

import 'package:codymitra/domain/models/task.dart';
import 'package:codymitra/ui/core/themes/app_theme.dart';

/// One task with a checkbox to complete it.
class TaskTile extends StatelessWidget {
  const TaskTile({
    super.key,
    required this.task,
    required this.now,
    required this.onTap,
    required this.onCompleted,
  });

  final Task task;
  final DateTime now;
  final VoidCallback onTap;
  final ValueChanged<bool> onCompleted;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final date = task.date;
    final overdue =
        !task.completed &&
        task.repeat == Repeat.never &&
        date != null &&
        date.isBefore(DateUtils.dateOnly(now));
    final info = [
      if (overdue) 'Overdue',
      if (task.repeat == Repeat.daily)
        'Every day'
      else if (date != null)
        _describeDate(context, date),
      if (task.reminderTime != null) task.reminderTime!.format(context),
      if (task.priority == Priority.high) 'High priority',
    ].join(' · ');

    return Card(
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(4, 12, AppSpacing.sm, 12),
          child: Row(
            children: [
              Checkbox(
                value: task.completed,
                shape: const CircleBorder(),
                semanticLabel: 'Complete ${task.title}',
                onChanged: (value) => onCompleted(value!),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      task.title,
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: task.completed ? scheme.onSurfaceVariant : null,
                        decoration: task.completed
                            ? TextDecoration.lineThrough
                            : null,
                      ),
                    ),
                    if (info.isNotEmpty)
                      Text(
                        info,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: overdue
                              ? scheme.error
                              : scheme.onSurfaceVariant,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _describeDate(BuildContext context, DateTime date) {
    for (final (offset, name) in [
      (-1, 'Yesterday'),
      (0, 'Today'),
      (1, 'Tomorrow'),
    ]) {
      if (DateUtils.isSameDay(date, DateUtils.addDaysToDate(now, offset))) {
        return name;
      }
    }
    return MaterialLocalizations.of(context).formatShortDate(date);
  }
}
