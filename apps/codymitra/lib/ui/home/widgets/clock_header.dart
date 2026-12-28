import 'package:flutter/material.dart';

import 'package:codymitra/ui/core/themes/app_theme.dart';

/// A greeting with the current time and date.
class ClockHeader extends StatelessWidget {
  const ClockHeader({super.key, required this.now});

  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodyLarge?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(switch (now.hour) {
          < 5 => 'Good night',
          < 12 => 'Good morning',
          < 17 => 'Good afternoon',
          _ => 'Good evening',
        }, style: muted),
        const SizedBox(height: AppSpacing.xs),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            TimeOfDay.fromDateTime(now).format(context),
            style: theme.textTheme.displayLarge?.copyWith(
              fontWeight: FontWeight.w600,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
        Text(
          MaterialLocalizations.of(context).formatFullDate(now),
          style: muted,
        ),
      ],
    );
  }
}
