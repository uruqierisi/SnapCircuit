import 'package:flutter/material.dart';

import 'package:snap_circuit/app/theme/app_typography.dart';
import 'package:snap_circuit/app/theme/snap_colors.dart';
import 'package:snap_circuit/app/theme/tokens/dimensions.dart';

/// Production Light/Dark themes built only from design tokens
/// (docs/DESIGN_SYSTEM.md). No widget should hardcode colours or radii.
abstract final class AppTheme {
  static ThemeData light() => _build(Brightness.light, SnapColors.light);

  static ThemeData dark() => _build(Brightness.dark, SnapColors.dark);

  static ThemeData _build(Brightness brightness, SnapColors c) {
    final scheme = ColorScheme(
      brightness: brightness,
      primary: c.primary,
      onPrimary: c.onPrimary,
      secondary: c.reward,
      onSecondary: c.textPrimary,
      tertiary: c.special,
      onTertiary: c.onPrimary,
      error: c.danger,
      onError: c.onPrimary,
      surface: c.surface,
      onSurface: c.textPrimary,
      onSurfaceVariant: c.textMuted,
      surfaceContainerHighest: c.surfaceRaised,
      outline: c.border,
      outlineVariant: c.border,
      scrim: c.scrim,
    );
    const buttonShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.all(Radius.circular(Radii.button)),
    );
    const panelShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.all(Radius.circular(Radii.panel)),
    );
    const buttonPadding = EdgeInsets.symmetric(
      horizontal: Space.xl,
      vertical: Space.md,
    );
    const minButton = Size(
      LayoutTokens.minTouchTarget,
      LayoutTokens.minTouchTarget,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      fontFamily: FontFamilies.body,
      textTheme: AppTypography.textTheme(c.textPrimary),
      scaffoldBackgroundColor: c.background,
      extensions: [c],
      appBarTheme: AppBarTheme(
        backgroundColor: c.background,
        foregroundColor: c.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: c.primary,
          foregroundColor: c.onPrimary,
          shape: buttonShape,
          padding: buttonPadding,
          minimumSize: minButton,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: c.textPrimary,
          side: BorderSide(color: c.border),
          shape: buttonShape,
          padding: buttonPadding,
          minimumSize: minButton,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: c.link,
          shape: buttonShape,
          minimumSize: minButton,
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: c.surface,
        shape: panelShape,
      ),
      cardTheme: CardThemeData(
        color: c.surface,
        shape: panelShape,
        elevation: 0,
        margin: EdgeInsets.zero,
      ),
      switchTheme: SwitchThemeData(
        trackColor: WidgetStateProperty.resolveWith(
          (states) =>
              states.contains(WidgetState.selected) ? c.primary : c.border,
        ),
        thumbColor: const WidgetStatePropertyAll(Colors.white),
        trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
      ),
      dividerTheme: DividerThemeData(color: c.border, thickness: 1),
    );
  }
}
