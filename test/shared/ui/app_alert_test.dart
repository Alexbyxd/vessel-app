import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vessel_app/shared/ui/app_alert.dart';
import 'package:vessel_app/shared/ui/tokens.dart';

import '../../helpers/pump_app.dart';

void main() {
  group('AppAlert', () {
    testWidgets('maps each tone to the exact DESIGN.md token colors',
        (tester) async {
      const expectations = <AppAlertTone, (Color, Color)>{
        AppAlertTone.info: (
          AppColors.secondaryContainer,
          AppColors.onSecondaryFixedVariant,
        ),
        AppAlertTone.success: (
          AppColors.tertiaryFixed,
          AppColors.onTertiaryContainer,
        ),
        AppAlertTone.warning: (
          AppColors.primaryFixed,
          AppColors.onPrimaryContainer,
        ),
        AppAlertTone.error: (
          AppColors.errorContainer,
          AppColors.onErrorContainer,
        ),
      };

      for (final entry in expectations.entries) {
        await pumpSamApp(
          tester,
          AppAlert(message: 'Aviso ${entry.key.name}', tone: entry.key),
        );

        expect(find.text('Aviso ${entry.key.name}'), findsOneWidget);

        final surface = tester.widget<DecoratedBox>(
          find.byKey(AppAlert.surfaceKey),
        );
        final decoration = surface.decoration as BoxDecoration;
        expect(decoration.color, entry.value.$1);
        expect(
          decoration.borderRadius,
          BorderRadius.circular(AppRadii.standard.lg),
        );

        final text = tester.widget<Text>(find.text('Aviso ${entry.key.name}'));
        expect(text.style?.color, entry.value.$2);

        final icon = tester.widget<Icon>(
          find.descendant(
            of: find.byType(AppAlert),
            matching: find.byType(Icon),
          ),
        );
        expect(icon.color, entry.value.$2);
      }
    });

    testWidgets('uses the error icon for error tone and custom icons',
        (tester) async {
      await pumpSamApp(
        tester,
        const AppAlert(
          message: 'Saldo insuficiente',
          tone: AppAlertTone.error,
        ),
      );
      expect(find.byIcon(Icons.error), findsOneWidget);

      await pumpSamApp(
        tester,
        const AppAlert(
          message: 'Aviso',
          icon: Icons.lightbulb_outline,
        ),
      );
      expect(find.byIcon(Icons.lightbulb_outline), findsOneWidget);
    });

    testWidgets('is a live region and renders its optional action',
        (tester) async {
      final handle = tester.ensureSemantics();
      await pumpSamApp(
        tester,
        AppAlert(
          message: 'No se pudo guardar',
          tone: AppAlertTone.error,
          semanticLabel: 'Error al guardar',
          action: TextButton(onPressed: () {}, child: const Text('Reintentar')),
        ),
      );

      final node = tester.getSemantics(find.byKey(AppAlert.semanticsKey));
      expect(node.flagsCollection.isLiveRegion, isTrue);
      expect(node.label, 'Error al guardar');
      expect(find.text('Reintentar'), findsOneWidget);
      handle.dispose();
    });
  });
}
