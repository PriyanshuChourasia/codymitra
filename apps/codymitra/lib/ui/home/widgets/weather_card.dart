import 'package:flutter/material.dart';

import 'package:codymitra/domain/models/weather.dart';
import 'package:codymitra/ui/core/themes/app_theme.dart';

/// Shows the current weather.
class WeatherCard extends StatelessWidget {
  const WeatherCard({super.key, required this.weather});

  final Weather weather;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = theme.colorScheme.onPrimaryContainer;
    final (icon, label) = switch (weather.condition) {
      WeatherCondition.clear when weather.isDay => (
        Icons.wb_sunny_rounded,
        'Sunny',
      ),
      WeatherCondition.clear => (Icons.nightlight_round, 'Clear'),
      WeatherCondition.partlyCloudy => (
        Icons.wb_cloudy_outlined,
        'Partly cloudy',
      ),
      WeatherCondition.cloudy => (Icons.cloud_rounded, 'Cloudy'),
      WeatherCondition.fog => (Icons.foggy, 'Fog'),
      WeatherCondition.rain => (Icons.water_drop_rounded, 'Rain'),
      WeatherCondition.snow => (Icons.ac_unit_rounded, 'Snow'),
      WeatherCondition.thunderstorm => (
        Icons.thunderstorm_rounded,
        'Thunderstorm',
      ),
    };
    final small = theme.textTheme.bodyMedium?.copyWith(color: color);

    return Card(
      color: theme.colorScheme.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.sm),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(weather.place, style: small),
            const SizedBox(height: AppSpacing.xs),
            Row(
              children: [
                Icon(icon, size: 40, color: color),
                const SizedBox(width: AppSpacing.sm),
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      '${weather.temperatureC}°',
                      style: theme.textTheme.displaySmall?.copyWith(
                        color: color,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              label,
              style: theme.textTheme.titleMedium?.copyWith(color: color),
            ),
            Text(
              'Feels like ${weather.feelsLikeC}° · '
              'High ${weather.highC}° · Low ${weather.lowC}°',
              style: small,
            ),
          ],
        ),
      ),
    );
  }
}
