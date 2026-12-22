import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vessel_app/shared/ui/arc_gauge.dart';

import '../../helpers/pump_app.dart';

double _painterProgress(WidgetTester tester) {
  final customPaint =
      tester.widget<CustomPaint>(find.byKey(ArcGauge.painterKey));
  return (customPaint.painter! as ArcGaugePainter).progress;
}

void main() {
  group('ArcGauge', () {
    testWidgets('exposes the harmony percentage semantics label',
        (tester) async {
      final handle = tester.ensureSemantics();
      await pumpSamApp(
        tester,
        const Center(child: ArcGauge(progress: 0.78)),
        disableAnimations: true,
      );

      expect(
        find.bySemanticsLabel('Nivel de armonía: 78 por ciento'),
        findsOneWidget,
      );
      expect(tester.getSize(find.byType(ArcGauge)), const Size(152, 152));
      handle.dispose();
    });

    testWidgets('animates from 0 to progress over AppMotion.gauge',
        (tester) async {
      await pumpSamApp(tester, const Center(child: ArcGauge(progress: 0.78)));

      expect(_painterProgress(tester), 0.0);

      await tester.pump(const Duration(milliseconds: 700));
      final midpoint = _painterProgress(tester);
      expect(midpoint, greaterThan(0.0));
      expect(midpoint, lessThan(0.78));

      await tester.pump(const Duration(milliseconds: 700));
      expect(_painterProgress(tester), closeTo(0.78, 0.0001));
    });

    testWidgets('paints the final value immediately with reduced motion',
        (tester) async {
      await pumpSamApp(
        tester,
        const Center(child: ArcGauge(progress: 0.78)),
        disableAnimations: true,
      );

      expect(_painterProgress(tester), 0.78);
      await tester.pump(const Duration(milliseconds: 700));
      expect(_painterProgress(tester), 0.78);
    });

    testWidgets('honours custom semanticsLabel and roundCaps painter config',
        (tester) async {
      final handle = tester.ensureSemantics();
      await pumpSamApp(
        tester,
        const Center(
          child: ArcGauge(
            progress: 0.5,
            size: 120,
            strokeWidth: 10,
            roundCaps: false,
            semanticsLabel: 'Armonía personalizada',
          ),
        ),
        disableAnimations: true,
      );

      expect(find.bySemanticsLabel('Armonía personalizada'), findsOneWidget);
      expect(tester.getSize(find.byType(ArcGauge)), const Size(120, 120));
      final customPaint =
          tester.widget<CustomPaint>(find.byKey(ArcGauge.painterKey));
      final painter = customPaint.painter! as ArcGaugePainter;
      expect(painter.roundCaps, isFalse);
      expect(painter.strokeWidth, 10);
      handle.dispose();
    });
  });
}
