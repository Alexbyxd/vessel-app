import 'package:flutter/material.dart';

/// Color tokens from `app/DESIGN.md` (Soft Tock). These are the only valid
/// colors in the app; variants must be alpha derivations of these values.
class AppColors {
  const AppColors._();

  static const Color surface = Color(0xFFFCF9F8);
  static const Color surfaceDim = Color(0xFFDCD9D9);
  static const Color surfaceBright = Color(0xFFFCF9F8);
  static const Color surfaceContainerLowest = Color(0xFFFFFFFF);
  static const Color surfaceContainerLow = Color(0xFFF6F3F2);
  static const Color surfaceContainer = Color(0xFFF0EDED);
  static const Color surfaceContainerHigh = Color(0xFFEAE7E7);
  static const Color surfaceContainerHighest = Color(0xFFE5E2E1);
  static const Color onSurface = Color(0xFF1C1B1B);
  static const Color onSurfaceVariant = Color(0xFF544245);
  static const Color inverseSurface = Color(0xFF313030);
  static const Color inverseOnSurface = Color(0xFFF3F0EF);
  static const Color outline = Color(0xFF877275);
  static const Color outlineVariant = Color(0xFFDAC0C4);
  static const Color surfaceTint = Color(0xFF9C3F59);
  static const Color primary = Color(0xFF9C3F59);
  static const Color onPrimary = Color(0xFFFFFFFF);
  static const Color primaryContainer = Color(0xFFFF8EAA);
  static const Color onPrimaryContainer = Color(0xFF79233E);
  static const Color inversePrimary = Color(0xFFFFB1C2);
  static const Color secondary = Color(0xFF536164);
  static const Color onSecondary = Color(0xFFFFFFFF);
  static const Color secondaryContainer = Color(0xFFD6E5E9);
  static const Color onSecondaryContainer = Color(0xFF59676B);
  static const Color tertiary = Color(0xFF2A6767);
  static const Color onTertiary = Color(0xFFFFFFFF);
  static const Color tertiaryContainer = Color(0xFF7FBBBA);
  static const Color onTertiaryContainer = Color(0xFF004C4C);
  static const Color error = Color(0xFFBA1A1A);
  static const Color onError = Color(0xFFFFFFFF);
  static const Color errorContainer = Color(0xFFFFDAD6);
  static const Color onErrorContainer = Color(0xFF93000A);
  static const Color primaryFixed = Color(0xFFFFD9DF);
  static const Color primaryFixedDim = Color(0xFFFFB1C2);
  static const Color onPrimaryFixed = Color(0xFF3F0018);
  static const Color onPrimaryFixedVariant = Color(0xFF7D2742);
  static const Color secondaryFixed = Color(0xFFD6E5E9);
  static const Color secondaryFixedDim = Color(0xFFBAC9CD);
  static const Color onSecondaryFixed = Color(0xFF101E21);
  static const Color onSecondaryFixedVariant = Color(0xFF3C494D);
  static const Color tertiaryFixed = Color(0xFFB1EEED);
  static const Color tertiaryFixedDim = Color(0xFF95D1D1);
  static const Color onTertiaryFixed = Color(0xFF002020);
  static const Color onTertiaryFixedVariant = Color(0xFF074F4F);
  static const Color background = Color(0xFFFCF9F8);
  static const Color onBackground = Color(0xFF1C1B1B);
  static const Color surfaceVariant = Color(0xFFE5E2E1);

  /// Every token keyed by its `app/DESIGN.md` frontmatter name.
  static const Map<String, Color> all = <String, Color>{
    'surface': surface,
    'surface-dim': surfaceDim,
    'surface-bright': surfaceBright,
    'surface-container-lowest': surfaceContainerLowest,
    'surface-container-low': surfaceContainerLow,
    'surface-container': surfaceContainer,
    'surface-container-high': surfaceContainerHigh,
    'surface-container-highest': surfaceContainerHighest,
    'on-surface': onSurface,
    'on-surface-variant': onSurfaceVariant,
    'inverse-surface': inverseSurface,
    'inverse-on-surface': inverseOnSurface,
    'outline': outline,
    'outline-variant': outlineVariant,
    'surface-tint': surfaceTint,
    'primary': primary,
    'on-primary': onPrimary,
    'primary-container': primaryContainer,
    'on-primary-container': onPrimaryContainer,
    'inverse-primary': inversePrimary,
    'secondary': secondary,
    'on-secondary': onSecondary,
    'secondary-container': secondaryContainer,
    'on-secondary-container': onSecondaryContainer,
    'tertiary': tertiary,
    'on-tertiary': onTertiary,
    'tertiary-container': tertiaryContainer,
    'on-tertiary-container': onTertiaryContainer,
    'error': error,
    'on-error': onError,
    'error-container': errorContainer,
    'on-error-container': onErrorContainer,
    'primary-fixed': primaryFixed,
    'primary-fixed-dim': primaryFixedDim,
    'on-primary-fixed': onPrimaryFixed,
    'on-primary-fixed-variant': onPrimaryFixedVariant,
    'secondary-fixed': secondaryFixed,
    'secondary-fixed-dim': secondaryFixedDim,
    'on-secondary-fixed': onSecondaryFixed,
    'on-secondary-fixed-variant': onSecondaryFixedVariant,
    'tertiary-fixed': tertiaryFixed,
    'tertiary-fixed-dim': tertiaryFixedDim,
    'on-tertiary-fixed': onTertiaryFixed,
    'on-tertiary-fixed-variant': onTertiaryFixedVariant,
    'background': background,
    'on-background': onBackground,
    'surface-variant': surfaceVariant,
  };
}

/// Type scale from `app/DESIGN.md`.
///
/// Variable weights (`840`, `830`, `750`) are quantised to the bundled Plus
/// Jakarta Sans static weights (w800/w700).
class AppTypography {
  const AppTypography._();

  static const String fontFamily = 'Plus Jakarta Sans';

  static const TextStyle displayScore = TextStyle(
    fontFamily: fontFamily,
    fontSize: 46,
    fontWeight: FontWeight.w800,
    height: 46 / 46,
    letterSpacing: -0.055 * 46,
  );

  static const TextStyle displayTime = TextStyle(
    fontFamily: fontFamily,
    fontSize: 80,
    fontWeight: FontWeight.w800,
    height: 88 / 80,
    letterSpacing: -0.04 * 80,
  );

  static const TextStyle headlineLg = TextStyle(
    fontFamily: fontFamily,
    fontSize: 32,
    fontWeight: FontWeight.w700,
    height: 40 / 32,
    letterSpacing: -0.02 * 32,
  );

  static const TextStyle headlineMd = TextStyle(
    fontFamily: fontFamily,
    fontSize: 21,
    fontWeight: FontWeight.w800,
    height: 24 / 21,
    letterSpacing: -0.03 * 21,
  );

  static const TextStyle headlineSm = TextStyle(
    fontFamily: fontFamily,
    fontSize: 18,
    fontWeight: FontWeight.w800,
    height: 24 / 18,
    letterSpacing: -0.025 * 18,
  );

  static const TextStyle titleCard = TextStyle(
    fontFamily: fontFamily,
    fontSize: 21,
    fontWeight: FontWeight.w800,
    height: 24 / 21,
    letterSpacing: -0.03 * 21,
  );

  static const TextStyle labelCard = TextStyle(
    fontFamily: fontFamily,
    fontSize: 11.5,
    fontWeight: FontWeight.w800,
    height: 16 / 11.5,
  );

  static const TextStyle bodyLg = TextStyle(
    fontFamily: fontFamily,
    fontSize: 15,
    fontWeight: FontWeight.w500,
    height: 22 / 15,
  );

  static const TextStyle bodyMd = TextStyle(
    fontFamily: fontFamily,
    fontSize: 13,
    fontWeight: FontWeight.w500,
    height: 18 / 13,
  );

  static const TextStyle microLabel = TextStyle(
    fontFamily: fontFamily,
    fontSize: 10,
    fontWeight: FontWeight.w800,
    height: 14 / 10,
    letterSpacing: 0.16 * 10,
  );

  static const TextStyle labelSm = TextStyle(
    fontFamily: fontFamily,
    fontSize: 12,
    fontWeight: FontWeight.w700,
    height: 16 / 12,
    letterSpacing: 0.05 * 12,
  );
}

/// Spacing rhythm from `app/DESIGN.md`.
class AppSpacing {
  const AppSpacing({
    this.base = 8,
    this.containerPadding = 16,
    this.stackGap = 12,
    this.elementGap = 8,
    this.sectionMargin = 18,
  });

  final double base;
  final double containerPadding;
  final double stackGap;
  final double elementGap;
  final double sectionMargin;

  static const AppSpacing standard = AppSpacing();
}

/// Shape radii from `app/DESIGN.md`.
class AppRadii {
  const AppRadii({
    this.sm = 8,
    this.md = 12,
    this.lg = 16,
    this.xl = 24,
    this.tile = 26,
    this.card = 30,
    this.full = 9999,
  });

  final double sm;
  final double md;
  final double lg;
  final double xl;
  final double tile;
  final double card;
  final double full;

  static const AppRadii standard = AppRadii();
}

/// Elevation, specular and chunky-control shadows from `app/DESIGN.md`.
class AppShadows {
  const AppShadows({
    required this.card,
    required this.dock,
    required this.specular,
    required this.hard,
  });

  final List<BoxShadow> card;
  final List<BoxShadow> dock;
  final BoxShadow specular;
  final BoxShadow hard;

  static const AppShadows standard = AppShadows(
    card: <BoxShadow>[
      BoxShadow(
        color: Color(0x579C3F59), // primary @ 34%
        offset: Offset(0, 18),
        blurRadius: 34,
        spreadRadius: -22,
      ),
      BoxShadow(
        color: Color(0x1A1C1B1B), // on-surface @ 10%
        offset: Offset(0, 2),
        blurRadius: 8,
        spreadRadius: -4,
      ),
    ],
    dock: <BoxShadow>[
      BoxShadow(
        color: Color(0x8C9C3F59), // primary @ 55%
        offset: Offset(0, 22),
        blurRadius: 40,
        spreadRadius: -22,
      ),
    ],
    specular: BoxShadow(
      color: Color(0xF2FFFFFF), // white @ 95%
      offset: Offset(0, 1),
      blurRadius: 0,
    ),
    hard: BoxShadow(
      color: Color(0x4D1C1B1B), // on-surface @ 30%
      offset: Offset(0, 3),
      blurRadius: 0,
    ),
  );
}

/// Liquid Glass parameters from `app/DESIGN.md`.
class AppGlass {
  const AppGlass({
    this.blur = 26,
    this.saturation = 170,
    this.tintTop = const Color(0xB8FFFFFF), // white @ 72%
    this.tintBottom = const Color(0x85FFFFFF), // white @ 52%
    this.border = const Color(0xEBFFFFFF), // white @ 92%
    this.specular = const Color(0xF2FFFFFF), // white @ 95%
  });

  final double blur;
  final double saturation;
  final Color tintTop;
  final Color tintBottom;
  final Color border;
  final Color specular;

  static const AppGlass standard = AppGlass();
}

/// Motion durations and curves from `app/DESIGN.md`.
class AppMotion {
  const AppMotion({
    this.press = const Duration(milliseconds: 140),
    this.state = const Duration(milliseconds: 180),
    this.gauge = const Duration(milliseconds: 1400),
    this.live = const Duration(milliseconds: 2400),
    this.page = const Duration(milliseconds: 420),
    this.container = const Duration(milliseconds: 480),
    this.stagger = const Duration(milliseconds: 60),
    this.shake = const Duration(milliseconds: 420),
    this.pressCurve = const Cubic(0.2, 0, 0, 1),
    this.stateCurve = const Cubic(0.2, 0, 0, 1),
    this.gaugeCurve = Curves.easeOutCubic,
    this.liveCurve = Curves.easeInOut,
    this.pageCurve = const Cubic(0.2, 0, 0, 1),
    this.containerCurve = const Cubic(0.2, 0, 0, 1),
    this.shakeCurve = Curves.easeOutCubic,
  });

  final Duration press;
  final Duration state;
  final Duration gauge;
  final Duration live;
  final Duration page;
  final Duration container;
  final Duration stagger;
  final Duration shake;

  final Curve pressCurve;
  final Curve stateCurve;
  final Curve gaugeCurve;
  final Curve liveCurve;
  final Curve pageCurve;
  final Curve containerCurve;
  final Curve shakeCurve;

  static const AppMotion standard = AppMotion();
}

/// Layout reference constants from `app/DESIGN.md`.
class AppConstraints {
  const AppConstraints._();

  static const double referenceWidth = 430;
  static const double artboardWidth = 430;
  static const double phoneWidth = 430;
  static const double touchTarget = 44;
}
