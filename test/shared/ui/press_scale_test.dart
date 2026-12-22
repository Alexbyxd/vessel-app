import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vessel_app/shared/ui/press_scale.dart';

import '../../helpers/pump_app.dart';

double _currentScale(WidgetTester tester) {
  final transition = tester.widget<ScaleTransition>(
    find.descendant(
      of: find.byType(PressScale),
      matching: find.byType(ScaleTransition),
    ),
  );
  return transition.scale.value;
}

void main() {
  group('PressScale', () {
    testWidgets('scales down on press and restores on release', (tester) async {
      var taps = 0;
      await pumpSamApp(
        tester,
        Center(
          child: PressScale(
            onTap: () => taps++,
            child: const SizedBox(
              width: 100,
              height: 100,
              child: Text('Tile'),
            ),
          ),
        ),
      );

      final gesture = await tester.startGesture(
        tester.getCenter(find.text('Tile')),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 140));
      expect(_currentScale(tester), closeTo(0.985, 0.001));

      await gesture.up();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 140));
      expect(_currentScale(tester), closeTo(1.0, 0.001));
      expect(taps, 1);
    });

    testWidgets('fires onTap and exposes button semantics', (tester) async {
      final handle = tester.ensureSemantics();
      var taps = 0;
      await pumpSamApp(
        tester,
        Center(
          child: PressScale(
            semanticLabel: 'Abrir detalle',
            onTap: () => taps++,
            child: const Text('Abrir'),
          ),
        ),
      );

      final node = tester.getSemantics(find.byKey(PressScale.semanticsKey));
      expect(node.flagsCollection.isButton, isTrue);
      expect(node.label, 'Abrir detalle');

      await tester.tap(find.text('Abrir'));
      await tester.pump();
      expect(taps, 1);
      handle.dispose();
    });

    testWidgets('does not scale with reduced motion but still fires tap',
        (tester) async {
      var taps = 0;
      await pumpSamApp(
        tester,
        Center(
          child: PressScale(
            onTap: () => taps++,
            child: const SizedBox(
              width: 100,
              height: 100,
              child: Text('Tile'),
            ),
          ),
        ),
        disableAnimations: true,
      );

      final gesture = await tester.startGesture(
        tester.getCenter(find.text('Tile')),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 140));
      expect(_currentScale(tester), 1.0);

      await gesture.up();
      await tester.pump();
      expect(taps, 1);
    });

    testWidgets('restores scale on pointer cancel without firing tap',
        (tester) async {
      var taps = 0;
      await pumpSamApp(
        tester,
        Center(
          child: PressScale(
            onTap: () => taps++,
            child: const SizedBox(
              width: 100,
              height: 100,
              child: Text('Tile'),
            ),
          ),
        ),
      );

      final gesture = await tester.startGesture(
        tester.getCenter(find.text('Tile')),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 70));
      expect(_currentScale(tester), lessThan(1.0));

      await gesture.cancel();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 140));
      expect(_currentScale(tester), closeTo(1.0, 0.001));
      expect(taps, 0);
    });
  });
}
