import 'package:flutter/material.dart';

/// Spacing scale based on 8.
class AppSpacing {
  const AppSpacing._();

  static const double xs = 8;
  static const double sm = 16;
  static const double md = 24;
  static const double lg = 32;
  static const double xl = 48;
}

/// Corner radii used across the app.
class AppRadius {
  const AppRadius._();

  static const double card = 16;
  static const double field = 16;
  static const double sheet = 28;
}

/// The CodyMitra theme for light and dark mode.
class AppTheme {
  const AppTheme._();

  /// One calm, deep green accent colour. Every other colour comes from it.
  static const Color _seed = Color(0xFF2F6D5F);

  static ThemeData get light => _build(Brightness.light);

  static ThemeData get dark => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final base = ColorScheme.fromSeed(seedColor: _seed, brightness: brightness);
    final scheme = base.copyWith(
      surface: isDark ? const Color(0xFF111412) : const Color(0xFFF7F5EF),
      onSurface: isDark ? const Color(0xFFE3E6E0) : const Color(0xFF1A1C19),
      onSurfaceVariant: isDark
          ? const Color(0xFFC0C6BE)
          : const Color(0xFF464B45),
      surfaceContainerLowest: isDark
          ? const Color(0xFF0C0F0D)
          : const Color(0xFFFFFFFF),
      surfaceContainerLow: isDark
          ? const Color(0xFF1B1F1C)
          : const Color(0xFFF1EFE8),
      surfaceContainer: isDark
          ? const Color(0xFF212622)
          : const Color(0xFFECEAE2),
      surfaceContainerHigh: isDark
          ? const Color(0xFF2A2F2B)
          : const Color(0xFFE6E4DC),
      surfaceContainerHighest: isDark
          ? const Color(0xFF343A35)
          : const Color(0xFFDFDDD5),
      outline: isDark ? const Color(0xFF89928A) : const Color(0xFF747A73),
      outlineVariant: isDark
          ? const Color(0xFF3B423C)
          : const Color(0xFFD3D0C7),
    );

    final baseTheme = ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
    );
    final baseText = baseTheme.textTheme.apply(
      bodyColor: scheme.onSurface,
      displayColor: scheme.onSurface,
    );
    final text = baseText.copyWith(
      headlineLarge: baseText.headlineLarge?.copyWith(
        fontWeight: FontWeight.w700,
        color: scheme.onSurface,
      ),
      headlineMedium: baseText.headlineMedium?.copyWith(
        fontWeight: FontWeight.w700,
        color: scheme.onSurface,
      ),
      titleLarge: baseText.titleLarge?.copyWith(
        fontWeight: FontWeight.w600,
        color: scheme.onSurface,
      ),
      titleMedium: baseText.titleMedium?.copyWith(
        fontWeight: FontWeight.w600,
        color: scheme.onSurface,
      ),
      bodyLarge: baseText.bodyLarge?.copyWith(
        color: scheme.onSurface,
        height: 1.4,
      ),
      bodyMedium: baseText.bodyMedium?.copyWith(
        color: scheme.onSurface,
        height: 1.4,
      ),
      labelLarge: baseText.labelLarge?.copyWith(
        fontWeight: FontWeight.w600,
        color: scheme.onSurface,
      ),
      labelSmall: baseText.labelSmall?.copyWith(color: scheme.onSurfaceVariant),
    );

    final fieldRadius = BorderRadius.circular(AppRadius.field);
    final cardRadius = BorderRadius.circular(AppRadius.card);

    return baseTheme.copyWith(
      scaffoldBackgroundColor: scheme.surface,
      textTheme: text,
      cardTheme: CardThemeData(
        color: isDark
            ? scheme.surfaceContainerLow
            : scheme.surfaceContainerLowest,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(borderRadius: cardRadius),
        clipBehavior: Clip.antiAlias,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surfaceContainer,
        hintStyle: text.bodyLarge?.copyWith(color: scheme.onSurfaceVariant),
        prefixIconColor: scheme.onSurfaceVariant,
        suffixIconColor: scheme.onSurfaceVariant,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: fieldRadius,
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: fieldRadius,
          borderSide: BorderSide(color: scheme.outlineVariant),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: fieldRadius,
          borderSide: BorderSide(color: scheme.primary, width: 2),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(64, 48),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
          shape: RoundedRectangleBorder(borderRadius: fieldRadius),
          textStyle: text.labelLarge,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(48, 48),
          shape: RoundedRectangleBorder(borderRadius: fieldRadius),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(minimumSize: const Size(48, 48)),
      ),
      datePickerTheme: DatePickerThemeData(
        backgroundColor: scheme.surfaceContainerLowest,
        cancelButtonStyle: TextButton.styleFrom(
          foregroundColor: scheme.onSurface,
        ),
        confirmButtonStyle: FilledButton.styleFrom(
          backgroundColor: scheme.primary,
          foregroundColor: scheme.onPrimary,
        ),
        headerBackgroundColor: scheme.surfaceContainer,
        headerForegroundColor: scheme.onSurface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.sheet),
        ),
      ),
      timePickerTheme: TimePickerThemeData(
        backgroundColor: scheme.surfaceContainerLowest,
        cancelButtonStyle: TextButton.styleFrom(
          foregroundColor: scheme.onSurface,
        ),
        confirmButtonStyle: FilledButton.styleFrom(
          backgroundColor: scheme.primary,
          foregroundColor: scheme.onPrimary,
        ),
        dayPeriodTextColor: scheme.onSurface,
        dialBackgroundColor: scheme.surfaceContainer,
        dialTextColor: scheme.onSurface,
        helpTextStyle: text.bodyMedium?.copyWith(color: scheme.onSurface),
        hourMinuteTextColor: scheme.onSurface,
        hourMinuteTextStyle: text.headlineMedium,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.sheet),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: scheme.inverseSurface,
        contentTextStyle: text.bodyMedium?.copyWith(
          color: scheme.onInverseSurface,
        ),
        actionTextColor: scheme.inversePrimary,
        shape: RoundedRectangleBorder(borderRadius: cardRadius),
      ),
    );
  }
}
