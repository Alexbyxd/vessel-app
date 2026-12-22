
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vessel_app/app/theme.dart';
import 'package:vessel_app/shared/ui/tokens.dart';

import '../helpers/pump_app.dart';

void main() {
  group('AppTheme.light', () {
    test('builds ColorScheme directly from DESIGN.md tokens', () {
      final scheme = AppTheme.light.colorScheme;
      expect(scheme.brightness, Brightness.light);
      expect(scheme.primary, const Color(0xFF9C3F59));
      expect(scheme.onPrimary, const Color(0xFFFFFFFF));
      expect(scheme.primaryContainer, const Color(0xFFFF8EAA));
      expect(scheme.onPrimaryContainer, const Color(0xFF79233E));
      expect(scheme.secondary, const Color(0xFF536164));
      expect(scheme.secondaryContainer, const Color(0xFFD6E5E9));
      expect(scheme.onSecondaryContainer, const Color(0xFF59676B));
      expect(scheme.tertiary, const Color(0xFF2A6767));
      expect(scheme.tertiaryFixed, const Color(0xFFB1EEED));
      expect(scheme.error, const Color(0xFFBA1A1A));
      expect(scheme.onErrorContainer, const Color(0xFF93000A));
      expect(scheme.surface, const Color(0xFFFCF9F8));
      expect(scheme.surfaceContainerLowest, const Color(0xFFFFFFFF));
      expect(scheme.surfaceContainerLow, const Color(0xFFF6F3F2));
      expect(scheme.surfaceContainer, const Color(0xFFF0EDED));
      expect(scheme.surfaceContainerHigh, const Color(0xFFEAE7E7));
      expect(scheme.surfaceContainerHighest, const Color(0xFFE5E2E1));
      expect(scheme.onSurface, const Color(0xFF1C1B1B));
      expect(scheme.onSurfaceVariant, const Color(0xFF544245));
      expect(scheme.outline, const Color(0xFF877275));
      expect(scheme.outlineVariant, const Color(0xFFDAC0C4));
      expect(scheme.inverseSurface, const Color(0xFF313030));
      expect(scheme.onInverseSurface, const Color(0xFFF3F0EF));
      expect(scheme.surfaceTint, const Color(0xFF9C3F59));
    });

    test('is Material 3 with Plus Jakarta Sans textTheme', () {
      final theme = AppTheme.light;
      expect(theme.useMaterial3, isTrue);
      expect(theme.visualDensity, VisualDensity.standard);
      expect(theme.textTheme.bodyMedium?.fontFamily, 'Plus Jakarta Sans');
      expect(theme.textTheme.displayLarge?.fontFamily, 'Plus Jakarta Sans');
      expect(theme.textTheme.headlineSmall?.fontFamily, 'Plus Jakarta Sans');
      expect(theme.textTheme.bodyMedium?.fontSize, 13);
      expect(theme.textTheme.bodyMedium?.fontWeight, FontWeight.w500);
      expect(theme.textTheme.displayLarge?.fontSize, 80);
      expect(
        theme.textTheme.displayLarge?.letterSpacing,
        closeTo(-3.2, 0.0001),
      );
    });

    test('exposes AppThemeExtension tokens', () {
      final extension = AppTheme.light.extension<AppThemeExtension>();
      expect(extension, isNotNull);
      expect(extension!.radii.card, 30);
      expect(extension.radii.tile, 26);
      expect(extension.spacing.containerPadding, 16);
      expect(extension.motion.page, const Duration(milliseconds: 420));
      expect(extension.glass.blur, 26);
      expect(extension.shadows.card, hasLength(2));
    });
  });

  group('AppTheme.dark', () {
    test('is conservative and uses only DESIGN.md tokens', () {
      final theme = AppTheme.dark;
      expect(theme.colorScheme.brightness, Brightness.dark);
      expect(theme.colorScheme.surface, AppColors.inverseSurface);
      expect(theme.colorScheme.onSurface, AppColors.inverseOnSurface);
      expect(theme.colorScheme.primary, AppColors.inversePrimary);
      expect(theme.textTheme.bodyMedium?.fontFamily, 'Plus Jakarta Sans');
      expect(theme.extension<AppThemeExtension>(), isNotNull);
    });
  });

  // `app/DESIGN.md` ahora describe el sistema Faro Pastel (paleta ref5) y su
  // contrato vive en `test/app/faro_tokens_test.dart` (FaroColors). AppColors
  // queda congelado como paleta legacy de las pantallas aún no rediseñadas.
  group('AppColors (legacy Soft Tock) frozen snapshot', () {
    test('keeps the legacy palette values', () {
      expect(AppColors.surface, const Color(0xFFFCF9F8));
      expect(AppColors.primary, const Color(0xFF9C3F59));
      expect(AppColors.tertiary, const Color(0xFF2A6767));
      expect(AppColors.onSurface, const Color(0xFF1C1B1B));
      expect(AppColors.inverseSurface, const Color(0xFF313030));
      expect(AppColors.primaryContainer, const Color(0xFFFF8EAA));
      expect(AppColors.secondaryContainer, const Color(0xFFD6E5E9));
      expect(AppColors.all['primary'], AppColors.primary);
      expect(AppColors.all.length, greaterThanOrEqualTo(40));
    });
  });

  group('pumpSamApp helper', () {
    testWidgets('wraps children in MaterialApp with AppTheme.light',
        (tester) async {
      late BuildContext captured;
      await pumpSamApp(
        tester,
        Builder(builder: (context) {
          captured = context;
          return const Text('hola');
        }),
      );

      expect(find.text('hola'), findsOneWidget);
      expect(Theme.of(captured).colorScheme.primary, AppColors.primary);
      expect(Theme.of(captured).useMaterial3, isTrue);
      expect(MediaQuery.of(captured).disableAnimations, isFalse);
    });

    testWidgets('honours disableAnimations and ThemeMode.dark',
        (tester) async {
      late BuildContext captured;
      await pumpSamApp(
        tester,
        Builder(builder: (context) {
          captured = context;
          return const Text('hola');
        }),
        mode: ThemeMode.dark,
        disableAnimations: true,
      );

      expect(MediaQuery.of(captured).disableAnimations, isTrue);
      expect(Theme.of(captured).brightness, Brightness.dark);
    });
  });
}
