import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vessel_app/shared/ui/app_alert.dart';
import 'package:vessel_app/shared/ui/app_snack_bar.dart';
import 'package:vessel_app/shared/ui/press_scale.dart';
import 'package:vessel_app/shared/ui/tokens.dart';

import '../../helpers/pump_app.dart';

Widget _showButton(void Function(BuildContext context) onPressed) {
  return Scaffold(
    body: Builder(
      builder: (context) => Center(
        child: ElevatedButton(
          onPressed: () => onPressed(context),
          child: const Text('Mostrar'),
        ),
      ),
    ),
  );
}

void main() {
  group('AppSnackBar', () {
    testWidgets('shows the message and auto-dismisses after duration',
        (tester) async {
      await pumpSamApp(
        tester,
        _showButton(
          (context) => AppSnackBar.show(
            context,
            message: 'Cambios guardados',
            duration: const Duration(seconds: 2),
          ),
        ),
      );

      await tester.tap(find.text('Mostrar'));
      await tester.pump();
      expect(find.text('Cambios guardados'), findsOneWidget);

      await tester.pump(const Duration(seconds: 2));
      await tester.pump();
      expect(find.text('Cambios guardados'), findsNothing);
    });

    testWidgets('uses inverse tokens, a pill surface and live semantics',
        (tester) async {
      final handle = tester.ensureSemantics();
      await pumpSamApp(
        tester,
        _showButton(
          (context) => AppSnackBar.show(
            context,
            message: 'En línea',
            tone: AppAlertTone.success,
            duration: const Duration(seconds: 3),
          ),
        ),
      );

      await tester.tap(find.text('Mostrar'));
      await tester.pump();

      final surface =
          tester.widget<DecoratedBox>(find.byKey(AppSnackBar.surfaceKey));
      final decoration = surface.decoration as BoxDecoration;
      expect(decoration.color, AppColors.inverseSurface);
      expect(
        decoration.borderRadius,
        BorderRadius.circular(AppRadii.standard.full),
      );

      final text = tester.widget<Text>(find.text('En línea'));
      expect(text.style?.color, AppColors.inverseOnSurface);

      final node = tester.getSemantics(find.byKey(AppSnackBar.semanticsKey));
      expect(node.flagsCollection.isLiveRegion, isTrue);

      await tester.pump(const Duration(seconds: 3));
      await tester.pump();
      expect(find.text('En línea'), findsNothing);
      handle.dispose();
    });

    testWidgets('fires action via PressScale and leaves no pending timers',
        (tester) async {
      var actions = 0;
      await pumpSamApp(
        tester,
        _showButton(
          (context) => AppSnackBar.show(
            context,
            message: 'Movimiento eliminado',
            actionLabel: 'Deshacer',
            onAction: () => actions++,
            duration: const Duration(seconds: 5),
          ),
        ),
      );

      await tester.tap(find.text('Mostrar'));
      await tester.pump();
      expect(find.text('Deshacer'), findsOneWidget);
      expect(find.byType(PressScale), findsOneWidget);

      await tester.tap(find.text('Deshacer'));
      await tester.pump();
      expect(actions, 1);
      await tester.pumpAndSettle();
      expect(find.text('Movimiento eliminado'), findsNothing);
    });

    testWidgets('replaces a previous snackbar without leaking timers',
        (tester) async {
      late BuildContext screenContext;
      await pumpSamApp(
        tester,
        Scaffold(
          body: Builder(builder: (context) {
            screenContext = context;
            return const SizedBox.shrink();
          }),
        ),
      );

      AppSnackBar.show(
        screenContext,
        message: 'Primero',
        duration: const Duration(seconds: 4),
      );
      await tester.pump();
      expect(find.text('Primero'), findsOneWidget);

      AppSnackBar.show(
        screenContext,
        message: 'Segundo',
        duration: const Duration(seconds: 1),
      );
      await tester.pump();
      expect(find.text('Primero'), findsNothing);
      expect(find.text('Segundo'), findsOneWidget);

      await tester.pump(const Duration(seconds: 1));
      await tester.pump();
      expect(find.text('Segundo'), findsNothing);
    });
  });
}
