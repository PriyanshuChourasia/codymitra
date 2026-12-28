import 'package:flutter/material.dart';

import 'package:codymitra/domain/models/alarm.dart';
import 'package:codymitra/ui/alarm/widgets/alarm_form_modal.dart';
import 'package:codymitra/ui/core/themes/app_theme.dart';

/// One alarm with a switch to turn it on or off.
class AlarmTile extends StatelessWidget {
  const AlarmTile({
    super.key,
    required this.alarm,
    required this.onTap,
    required this.onToggle,
  });

  final Alarm alarm;
  final VoidCallback onTap;
  final ValueChanged<bool> onToggle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final time = alarm.time.format(context);
    final label = alarm.label.isEmpty ? 'Alarm' : alarm.label;
    return Card(
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.sm),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      time,
                      style: theme.textTheme.headlineMedium?.copyWith(
                        color: alarm.enabled ? null : muted,
                      ),
                    ),
                    Text(
                      '$label · ${describeWeekdays(alarm.weekdays)}',
                      style: theme.textTheme.bodyMedium?.copyWith(color: muted),
                    ),
                  ],
                ),
              ),
              Semantics(
                label: '$label at $time',
                child: Switch(value: alarm.enabled, onChanged: onToggle),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
