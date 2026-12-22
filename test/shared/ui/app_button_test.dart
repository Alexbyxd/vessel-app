import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vessel_app/shared/ui/app_button.dart';
import 'package:vessel_app/shared/ui/press_scale.dart';
import 'package:vessel_app/shared/ui/tokens.dart';

import '../../helpers/pump_app.dart';

Widget _host(Widget child) {
  return Scaffold(body: Center(child: child));
}

double _currentScale(WidgetTester tester) {
  final scale = tester.widget<AnimatedScale>(
    find.descendant(
      of: find.byType(PressScale),
      matching: find.byType(AnimatedScale),
    ),
  );
  return scale.scale;
}

void main() {
  group('AppButton', () {
    testWidgets('maps every variant to the exact DESIGN.md token colors',
        (tester) async {
      await pumpSamApp(
        tester,
        _host(AppButton(label: 'Filled', onPressed: () {})),
      );
      final filled = tester.widget<FilledButton>(find.byType(FilledButton));
      expect(
        filled.style?.backgroundColor?.resolve(<WidgetState>{}),
        AppColors.primary,
      );
      expect(
        filled.style?.foregroundColor?.resolve(<WidgetState>{}),
        AppColors.onPrimary,
      );
      expect(
        filled.style?.minimumSize?.resolve(<WidgetState>{}),
        const Size(0, 46),
      );
      final filledShape =
          filled.style?.shape?.resolve(<WidgetState>{}) as RoundedRectangleBorder;
      expect(
        filledShape.borderRadius,
        BorderRadius.circular(AppRadii.standard.lg),
      );

      await pumpSamApp(
        tester,
        _host(
          AppButton(
            label: 'Tonal',
            variant: AppButtonVariant.tonal,
            onPressed: () {},
          ),
        ),
      );
      final tonal = tester.widget<FilledButton>(find.byType(FilledButton));
      expect(
        tonal.style?.backgroundColor?.resolve(<WidgetState>{}),
        AppColors.primaryFixed,
      );
      expect(
        tonal.style?.foregroundColor?.resolve(<WidgetState>{}),
        AppColors.onPrimaryContainer,
      );

      await pumpSamApp(
        tester,
        _host(
          AppButton(
            label: 'Outlined',
            variant: AppButtonVariant.outlined,
            onPressed: () {},
          ),
        ),
      );
      final outlined = tester.widget<OutlinedButton>(
        find.byType(OutlinedButton),
      );
      expect(
        outlined.style?.backgroundColor?.resolve(<WidgetState>{}),
        Colors.transparent,
      );
      expect(
        outlined.style?.foregroundColor?.resolve(<WidgetState>{}),
        AppColors.primary,
      );
      expect(
        outlined.style?.side?.resolve(<WidgetState>{})?.color,
        AppColors.outline,
      );

      await pumpSamApp(
        tester,
        _host(
          AppButton(
            label: 'Text',
            variant: AppButtonVariant.text,
            onPressed: () {},
          ),
        ),
      );
      final text = tester.widget<TextButton>(find.byType(TextButton));
      expect(
        text.style?.foregroundColor?.resolve(<WidgetState>{}),
        AppColors.primary,
      );
      expect(
        text.style?.backgroundColor?.resolve(<WidgetState>{}),
        Colors.transparent,
      );

      await pumpSamApp(
        tester,
        _host(
          AppButton(
            label: 'Danger',
            variant: AppButtonVariant.danger,
            onPressed: () {},
          ),
        ),
      );
      final danger = tester.widget<FilledButton>(find.byType(FilledButton));
      expect(
        danger.style?.backgroundColor?.resolve(<WidgetState>{}),
        AppColors.error,
      );
      expect(
        danger.style?.foregroundColor?.resolve(<WidgetState>{}),
        AppColors.onError,
      );
    });

    testWidgets('scales down to 0.985 while pressed via PressScale',
        (tester) async {
      var taps = 0;
      await pumpSamApp(
        tester,
        _host(
          AppButton(
            label: 'Guardar',
            onPressed: () => taps++,
          ),
        ),
      );

      expect(find.byType(PressScale), findsOneWidget);

      final gesture = await tester.startGesture(
        tester.getCenter(find.text('Guardar')),
      );
      await tester.pump();
      await tester.pump(AppMotion.standard.press);
      expect(_currentScale(tester), closeTo(0.985, 0.001));

      await gesture.up();
      await tester.pump();
      await tester.pump(AppMotion.standard.press);
      expect(_currentScale(tester), closeTo(1.0, 0.001));
      expect(taps, 1);
    });

    testWidgets('disabled state lowers opacity and blocks the callback',
        (tester) async {
      var taps = 0;
      await pumpSamApp(
        tester,
        _host(
          AppButton(
            label: 'Guardar',
            onPressed: null,
          ),
        ),
      );

      final button = tester.widget<FilledButton>(find.byType(FilledButton));
      expect(button.onPressed, isNull);

      final opacity = tester.widget<Opacity>(
        find.descendant(
          of: find.byType(AppButton),
          matching: find.byType(Opacity),
        ),
      );
      expect(opacity.opacity, lessThan(1));

      await tester.tap(find.text('Guardar'));
      await tester.pump();
      expect(taps, 0);
    });

    testWidgets('exposes button semantics with its label', (tester) async {
      final handle = tester.ensureSemantics();
      var taps = 0;
      await pumpSamApp(
        tester,
        _host(
          AppButton(
            label: 'Continuar',
            onPressed: () => taps++,
          ),
        ),
      );

      final node = tester.getSemantics(find.byKey(PressScale.semanticsKey));
      expect(node.flagsCollection.isButton, isTrue);
      expect(node.label, 'Continuar');

      await tester.tap(find.text('Continuar'));
      await tester.pump();
      expect(taps, 1);
      handle.dispose();
    });

    testWidgets('expand fills the available width and expand false hugs',
        (tester) async {
      await pumpSamApp(
        tester,
        _host(AppButton(label: 'Ancho', onPressed: () {})),
      );
      expect(tester.getSize(find.byType(AppButton)).width, 800);

      await pumpSamApp(
        tester,
        _host(
          AppButton(
            label: 'Compacto',
            expand: false,
            onPressed: () {},
          ),
        ),
      );
      expect(tester.getSize(find.byType(AppButton)).width, lessThan(800));
    });
  });
}
