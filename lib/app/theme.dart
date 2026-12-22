import 'package:flutter/material.dart' as material;
import 'package:vessel_app/shared/ui/tokens.dart';

/// Exposes the Soft Tock token groups to widgets through
/// `Theme.of(context).extension<AppThemeExtension>()`.
class AppThemeExtension extends material.ThemeExtension<AppThemeExtension> {
  const AppThemeExtension({
    this.spacing = AppSpacing.standard,
    this.radii = AppRadii.standard,
    this.motion = AppMotion.standard,
    this.glass = AppGlass.standard,
    this.shadows = AppShadows.standard,
  });

  final AppSpacing spacing;
  final AppRadii radii;
  final AppMotion motion;
  final AppGlass glass;
  final AppShadows shadows;

  @override
  AppThemeExtension copyWith({
    AppSpacing? spacing,
    AppRadii? radii,
    AppMotion? motion,
    AppGlass? glass,
    AppShadows? shadows,
  }) {
    return AppThemeExtension(
      spacing: spacing ?? this.spacing,
      radii: radii ?? this.radii,
      motion: motion ?? this.motion,
      glass: glass ?? this.glass,
      shadows: shadows ?? this.shadows,
    );
  }

  @override
  AppThemeExtension lerp(
    material.ThemeExtension<AppThemeExtension>? other,
    double t,
  ) {
    if (other is! AppThemeExtension) return this;
    return t < 0.5 ? this : other;
  }
}

class AppTheme {
  static final material.ThemeData light = _buildTheme(_lightScheme);
  static final material.ThemeData dark = _buildTheme(_darkScheme);

  static const material.ColorScheme _lightScheme = material.ColorScheme(
    brightness: material.Brightness.light,
    primary: AppColors.primary,
    onPrimary: AppColors.onPrimary,
    primaryContainer: AppColors.primaryContainer,
    onPrimaryContainer: AppColors.onPrimaryContainer,
    secondary: AppColors.secondary,
    onSecondary: AppColors.onSecondary,
    secondaryContainer: AppColors.secondaryContainer,
    onSecondaryContainer: AppColors.onSecondaryContainer,
    tertiary: AppColors.tertiary,
    onTertiary: AppColors.onTertiary,
    tertiaryContainer: AppColors.tertiaryContainer,
    onTertiaryContainer: AppColors.onTertiaryContainer,
    error: AppColors.error,
    onError: AppColors.onError,
    errorContainer: AppColors.errorContainer,
    onErrorContainer: AppColors.onErrorContainer,
    surface: AppColors.surface,
    onSurface: AppColors.onSurface,
    surfaceDim: AppColors.surfaceDim,
    surfaceBright: AppColors.surfaceBright,
    surfaceContainerLowest: AppColors.surfaceContainerLowest,
    surfaceContainerLow: AppColors.surfaceContainerLow,
    surfaceContainer: AppColors.surfaceContainer,
    surfaceContainerHigh: AppColors.surfaceContainerHigh,
    surfaceContainerHighest: AppColors.surfaceContainerHighest,
    onSurfaceVariant: AppColors.onSurfaceVariant,
    outline: AppColors.outline,
    outlineVariant: AppColors.outlineVariant,
    inverseSurface: AppColors.inverseSurface,
    onInverseSurface: AppColors.inverseOnSurface,
    inversePrimary: AppColors.inversePrimary,
    surfaceTint: AppColors.surfaceTint,
    primaryFixed: AppColors.primaryFixed,
    primaryFixedDim: AppColors.primaryFixedDim,
    onPrimaryFixed: AppColors.onPrimaryFixed,
    onPrimaryFixedVariant: AppColors.onPrimaryFixedVariant,
    secondaryFixed: AppColors.secondaryFixed,
    secondaryFixedDim: AppColors.secondaryFixedDim,
    onSecondaryFixed: AppColors.onSecondaryFixed,
    onSecondaryFixedVariant: AppColors.onSecondaryFixedVariant,
    tertiaryFixed: AppColors.tertiaryFixed,
    tertiaryFixedDim: AppColors.tertiaryFixedDim,
    onTertiaryFixed: AppColors.onTertiaryFixed,
    onTertiaryFixedVariant: AppColors.onTertiaryFixedVariant,
    shadow: AppColors.onSurface,
    scrim: AppColors.onSurface,
  );

  /// Conservative dark scheme built only from inverse/public-dark and fixed
  /// tokens declared in `app/DESIGN.md` (no new hex values).
  static const material.ColorScheme _darkScheme = material.ColorScheme(
    brightness: material.Brightness.dark,
    primary: AppColors.inversePrimary,
    onPrimary: AppColors.onPrimaryFixedVariant,
    primaryContainer: AppColors.onPrimaryFixedVariant,
    onPrimaryContainer: AppColors.primaryFixed,
    secondary: AppColors.secondaryFixedDim,
    onSecondary: AppColors.onSecondaryFixed,
    secondaryContainer: AppColors.onSecondaryFixedVariant,
    onSecondaryContainer: AppColors.secondaryFixed,
    tertiary: AppColors.tertiaryFixedDim,
    onTertiary: AppColors.onTertiaryFixed,
    tertiaryContainer: AppColors.onTertiaryFixedVariant,
    onTertiaryContainer: AppColors.tertiaryFixed,
    error: AppColors.errorContainer,
    onError: AppColors.onErrorContainer,
    errorContainer: AppColors.onErrorContainer,
    onErrorContainer: AppColors.errorContainer,
    surface: AppColors.inverseSurface,
    onSurface: AppColors.inverseOnSurface,
    surfaceDim: AppColors.onSurface,
    surfaceBright: AppColors.onSecondaryContainer,
    surfaceContainerLowest: AppColors.onSurface,
    surfaceContainerLow: AppColors.inverseSurface,
    surfaceContainer: AppColors.inverseSurface,
    surfaceContainerHigh: AppColors.secondary,
    surfaceContainerHighest: AppColors.onSecondaryContainer,
    onSurfaceVariant: AppColors.outlineVariant,
    outline: AppColors.outlineVariant,
    outlineVariant: AppColors.outline,
    inverseSurface: AppColors.surface,
    onInverseSurface: AppColors.onSurface,
    inversePrimary: AppColors.primary,
    surfaceTint: AppColors.inversePrimary,
    primaryFixed: AppColors.primaryFixed,
    primaryFixedDim: AppColors.primaryFixedDim,
    onPrimaryFixed: AppColors.onPrimaryFixed,
    onPrimaryFixedVariant: AppColors.onPrimaryFixedVariant,
    secondaryFixed: AppColors.secondaryFixed,
    secondaryFixedDim: AppColors.secondaryFixedDim,
    onSecondaryFixed: AppColors.onSecondaryFixed,
    onSecondaryFixedVariant: AppColors.onSecondaryFixedVariant,
    tertiaryFixed: AppColors.tertiaryFixed,
    tertiaryFixedDim: AppColors.tertiaryFixedDim,
    onTertiaryFixed: AppColors.onTertiaryFixed,
    onTertiaryFixedVariant: AppColors.onTertiaryFixedVariant,
    shadow: AppColors.onSurface,
    scrim: AppColors.onSurface,
  );

  static const material.TextTheme _textTheme = material.TextTheme(
    displayLarge: AppTypography.displayTime,
    displayMedium: AppTypography.displayScore,
    displaySmall: AppTypography.headlineLg,
    headlineLarge: AppTypography.headlineLg,
    headlineMedium: AppTypography.headlineMd,
    headlineSmall: AppTypography.headlineSm,
    titleLarge: AppTypography.titleCard,
    titleMedium: AppTypography.headlineMd,
    titleSmall: AppTypography.labelSm,
    bodyLarge: AppTypography.bodyLg,
    bodyMedium: AppTypography.bodyMd,
    bodySmall: AppTypography.labelCard,
    labelLarge: AppTypography.labelSm,
    labelMedium: AppTypography.microLabel,
    labelSmall: AppTypography.microLabel,
  );

  static const material.PageTransitionsTheme _pageTransitionsTheme =
      material.PageTransitionsTheme(
    builders: <material.TargetPlatform, material.PageTransitionsBuilder>{
      material.TargetPlatform.android:
          material.FadeForwardsPageTransitionsBuilder(),
      material.TargetPlatform.iOS:
          material.FadeForwardsPageTransitionsBuilder(),
      material.TargetPlatform.macOS:
          material.FadeForwardsPageTransitionsBuilder(),
      material.TargetPlatform.windows:
          material.FadeForwardsPageTransitionsBuilder(),
      material.TargetPlatform.linux:
          material.FadeForwardsPageTransitionsBuilder(),
      material.TargetPlatform.fuchsia:
          material.FadeForwardsPageTransitionsBuilder(),
    },
  );

  static material.ThemeData _buildTheme(material.ColorScheme scheme) {
    return material.ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      visualDensity: material.VisualDensity.standard,
      fontFamily: AppTypography.fontFamily,
      textTheme: _textTheme,
      pageTransitionsTheme: _pageTransitionsTheme,
      extensions: const <material.ThemeExtension<dynamic>>[
        AppThemeExtension(),
      ],
    );
  }
}
