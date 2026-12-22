import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vessel_app/shared/ui/custom_loader.dart';
import 'package:vessel_app/shared/ui/tokens.dart';

import '../../helpers/pump_app.dart';

Finder _loaderPaintFinder() => find.byWidgetPredicate(
      (widget) =>
          widget is CustomPaint && widget.painter is CustomLoaderPainter,
    );

CustomLoaderPainter _painterOf(WidgetTester tester) {
  final customPaint = tester.widget<CustomPaint>(_loaderPaintFinder());
  return customPaint.painter! as CustomLoaderPainter;
}

void main() {
  group('CustomLoader', () {
    testWidgets('renders with default semantics label and no exceptions',
        (tester) async {
      final handle = tester.ensureSemantics();
      await pumpSamApp(tester, const Center(child: CustomLoader()));
      await tester.pump();

      expect(find.byType(CustomLoader), findsOneWidget);
      expect(tester.takeException(), isNull);
      final semantics = tester.widget<Semantics>(
        find
            .descendant(
              of: find.byType(CustomLoader),
              matching: find.byType(Semantics),
            )
            .first,
      );
      expect(semantics.properties.label, 'Cargando');
      expect(find.bySemanticsLabel('Cargando'), findsOneWidget);
      handle.dispose();
    });

    testWidgets('honours a custom semantics label and size', (tester) async {
      await pumpSamApp(
        tester,
        const Center(
          child: CustomLoader(size: 232, semanticsLabel: 'Cargando tu bitácora'),
        ),
      );
      await tester.pump();

      final semantics = tester.widget<Semantics>(
        find
            .descendant(
              of: find.byType(CustomLoader),
              matching: find.byType(Semantics),
            )
            .first,
      );
      expect(semantics.properties.label, 'Cargando tu bitácora');
      final size = tester.getSize(find.byType(CustomLoader));
      expect(size.width, 232);
      expect(size.height, 232);
    });

    testWidgets('reduced-motion frame is static (arc 62%, beam 0°)',
        (tester) async {
      await pumpSamApp(
        tester,
        const Center(child: CustomLoader()),
        disableAnimations: true,
      );
      await tester.pump();

      final first = _painterOf(tester);
      expect(first.arcProgress, closeTo(0.62, 0.0001));
      expect(first.beamAngle, 0);

      await tester.pump(const Duration(milliseconds: 700));
      final second = _painterOf(tester);
      expect(second.arcProgress, first.arcProgress);
      expect(second.beamAngle, first.beamAngle);
    });

    testWidgets('uses only AppColors token colors', (tester) async {
      await pumpSamApp(tester, const Center(child: CustomLoader()));
      await tester.pump();

      final painter = _painterOf(tester);
      final tokens = AppColors.all.values.toSet();
      expect(tokens, contains(painter.arcStartColor));
      expect(tokens, contains(painter.arcEndColor));
      expect(tokens, contains(painter.ringColor));
      expect(tokens, contains(painter.beamColor));
    });
  });
}
