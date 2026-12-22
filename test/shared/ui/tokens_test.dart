import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vessel_app/shared/ui/tokens.dart';

void main() {
  group('AppColors', () {
    test('exposes the Soft Tock palette tokens', () {
      expect(AppColors.primary, const Color(0xFF9C3F59));
      expect(AppColors.onPrimaryContainer, const Color(0xFF79233E));
      expect(AppColors.secondaryContainer, const Color(0xFFD6E5E9));
      expect(AppColors.tertiaryFixed, const Color(0xFFB1EEED));
      expect(AppColors.surface, const Color(0xFFFCF9F8));
      expect(AppColors.surfaceContainerLowest, const Color(0xFFFFFFFF));
      expect(AppColors.surfaceContainer, const Color(0xFFF0EDED));
      expect(AppColors.surfaceContainerHighest, const Color(0xFFE5E2E1));
      expect(AppColors.onSurface, const Color(0xFF1C1B1B));
      expect(AppColors.onSurfaceVariant, const Color(0xFF544245));
      expect(AppColors.outlineVariant, const Color(0xFFDAC0C4));
      expect(AppColors.error, const Color(0xFFBA1A1A));
    });

    test('AppColors.all lists every token once', () {
      expect(AppColors.all, hasLength(47));
      expect(AppColors.all.values.toSet(), hasLength(greaterThanOrEqualTo(36)));
    });
  });

  group('AppTypography', () {
    test('exposes the type scale with Plus Jakarta Sans', () {
      for (final style in [
        AppTypography.displayScore,
        AppTypography.displayTime,
        AppTypography.headlineLg,
        AppTypography.headlineMd,
        AppTypography.headlineSm,
        AppTypography.titleCard,
        AppTypography.labelCard,
        AppTypography.bodyLg,
        AppTypography.bodyMd,
        AppTypography.microLabel,
        AppTypography.labelSm,
      ]) {
        expect(style.fontFamily, 'Plus Jakarta Sans');
      }

      expect(AppTypography.displayScore.fontSize, 46);
      expect(AppTypography.displayScore.fontWeight, FontWeight.w800);
      expect(AppTypography.displayScore.height, 1.0);
      expect(AppTypography.displayScore.letterSpacing, closeTo(-2.53, 0.0001));

      expect(AppTypography.displayTime.fontSize, 80);
      expect(AppTypography.displayTime.height, closeTo(1.1, 0.0001));
      expect(AppTypography.displayTime.letterSpacing, closeTo(-3.2, 0.0001));

      expect(AppTypography.headlineLg.fontSize, 32);
      expect(AppTypography.headlineLg.fontWeight, FontWeight.w700);
      expect(AppTypography.headlineLg.height, closeTo(1.25, 0.0001));
      expect(AppTypography.headlineLg.letterSpacing, closeTo(-0.64, 0.0001));

      expect(AppTypography.headlineMd.fontSize, 21);
      expect(AppTypography.headlineMd.fontWeight, FontWeight.w800);

      expect(AppTypography.headlineSm.fontSize, 18);
      expect(AppTypography.headlineSm.fontWeight, FontWeight.w800);

      expect(AppTypography.titleCard.fontSize, 21);
      expect(AppTypography.titleCard.fontWeight, FontWeight.w800);

      expect(AppTypography.labelCard.fontSize, 11.5);
      expect(AppTypography.labelCard.fontWeight, FontWeight.w800);

      expect(AppTypography.bodyLg.fontSize, 15);
      expect(AppTypography.bodyLg.fontWeight, FontWeight.w500);

      expect(AppTypography.bodyMd.fontSize, 13);
      expect(AppTypography.bodyMd.height, closeTo(18 / 13, 0.0001));

      expect(AppTypography.microLabel.fontSize, 10);
      expect(AppTypography.microLabel.letterSpacing, closeTo(1.6, 0.0001));

      expect(AppTypography.labelSm.fontSize, 12);
      expect(AppTypography.labelSm.letterSpacing, closeTo(0.6, 0.0001));
    });
  });

  group('AppSpacing', () {
    test('matches the design rhythm', () {
      const spacing = AppSpacing.standard;
      expect(spacing.base, 8);
      expect(spacing.containerPadding, 16);
      expect(spacing.stackGap, 12);
      expect(spacing.elementGap, 8);
      expect(spacing.sectionMargin, 18);
    });
  });

  group('AppRadii', () {
    test('matches the expressive shape tokens', () {
      const radii = AppRadii.standard;
      expect(radii.sm, 8);
      expect(radii.md, 12);
      expect(radii.lg, 16);
      expect(radii.xl, 24);
      expect(radii.tile, 26);
      expect(radii.card, 30);
      expect(radii.full, 9999);
    });
  });

  group('AppShadows', () {
    test('matches elevation and specular tokens', () {
      const shadows = AppShadows.standard;
      expect(shadows.card, hasLength(2));
      expect(shadows.card.first.offset, const Offset(0, 18));
      expect(shadows.card.first.blurRadius, 34);
      expect(shadows.card.first.spreadRadius, -22);
      expect(shadows.dock, hasLength(1));
      expect(shadows.dock.first.offset, const Offset(0, 22));
      expect(shadows.dock.first.blurRadius, 40);
      expect(shadows.dock.first.spreadRadius, -22);
      expect(shadows.hard.offset, const Offset(0, 3));
      expect(shadows.hard.blurRadius, 0);
      expect(shadows.specular.offset, const Offset(0, 1));
    });
  });

  group('AppGlass', () {
    test('matches blur, saturation, tint and border tokens', () {
      const glass = AppGlass.standard;
      expect(glass.blur, 26);
      expect(glass.saturation, 170);
      expect(glass.tintTop.a, closeTo(0.72, 0.01));
      expect(glass.tintBottom.a, closeTo(0.52, 0.01));
      expect(glass.border.a, closeTo(0.92, 0.01));
      expect(glass.specular.a, closeTo(0.95, 0.01));
    });
  });

  group('AppMotion', () {
    test('matches durations and curves', () {
      const motion = AppMotion.standard;
      expect(motion.press, const Duration(milliseconds: 140));
      expect(motion.state, const Duration(milliseconds: 180));
      expect(motion.gauge, const Duration(milliseconds: 1400));
      expect(motion.live, const Duration(milliseconds: 2400));
      expect(motion.page, const Duration(milliseconds: 420));
      expect(motion.container, const Duration(milliseconds: 480));
      expect(motion.stagger, const Duration(milliseconds: 60));
      expect(motion.shake, const Duration(milliseconds: 420));

      expect(motion.gaugeCurve, Curves.easeOutCubic);
      expect(
        motion.pressCurve.transform(0.5),
        closeTo(const Cubic(0.2, 0.0, 0.0, 1.0).transform(0.5), 1e-9),
      );
      expect(
        motion.pageCurve.transform(0.5),
        closeTo(const Cubic(0.2, 0.0, 0.0, 1.0).transform(0.5), 1e-9),
      );
      expect(
        motion.containerCurve.transform(0.5),
        closeTo(const Cubic(0.2, 0.0, 0.0, 1.0).transform(0.5), 1e-9),
      );
    });
  });

  group('AppConstraints', () {
    test('matches artboard and touch target references', () {
      expect(AppConstraints.artboardWidth, 430);
      expect(AppConstraints.phoneWidth, 430);
      expect(AppConstraints.referenceWidth, 430);
      expect(AppConstraints.touchTarget, 44);
    });
  });
}
