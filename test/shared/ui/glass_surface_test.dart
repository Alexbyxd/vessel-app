import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vessel_app/shared/ui/glass_surface.dart';
import 'package:vessel_app/shared/ui/tokens.dart';

import '../../helpers/pump_app.dart';

BoxDecoration _glassSurfaceDecoration(WidgetTester tester) {
  final decorations = tester
      .widgetList<DecoratedBox>(
        find.descendant(
          of: find.byType(GlassSurface),
          matching: find.byType(DecoratedBox),
        ),
      )
      .map((box) => box.decoration)
      .whereType<BoxDecoration>()
      .where((decoration) => decoration.border != null)
      .toList();
  expect(decorations, hasLength(1));
  return decorations.single;
}

void main() {
  group('GlassSurface', () {
    testWidgets('renders blur, vertical tint gradient, border and specular',
        (tester) async {
      await pumpSamApp(
        tester,
        const GlassSurface(child: Text('Contenido de vidrio')),
      );

      expect(find.text('Contenido de vidrio'), findsOneWidget);
      expect(find.byType(BackdropFilter), findsOneWidget);

      final decoration = _glassSurfaceDecoration(tester);
      expect(decoration.color, isNull);
      final gradient = decoration.gradient! as LinearGradient;
      expect(gradient.begin, Alignment.topCenter);
      expect(gradient.end, Alignment.bottomCenter);
      expect(
        gradient.colors,
        <Color>[AppGlass.standard.tintTop, AppGlass.standard.tintBottom],
      );

      final border = decoration.border! as Border;
      expect(border.top.width, 1);
      expect(border.top.color, AppGlass.standard.border);

      final specular = find.byKey(GlassSurface.specularKey);
      expect(specular, findsOneWidget);
      final specularBox = tester.widget<Container>(specular);
      expect(specularBox.color, AppGlass.standard.specular);
    });

    testWidgets('falls back to an opaque tonal surface with reduced motion',
        (tester) async {
      await pumpSamApp(
        tester,
        const GlassSurface(child: Text('Contenido de vidrio')),
        disableAnimations: true,
      );

      expect(find.text('Contenido de vidrio'), findsOneWidget);
      expect(find.byType(BackdropFilter), findsNothing);

      final decoration = _glassSurfaceDecoration(tester);
      expect(decoration.gradient, isNull);
      expect(decoration.color, AppColors.surfaceContainerLowest);
      expect(decoration.color!.a, 1.0);
      expect(find.byKey(GlassSurface.specularKey), findsOneWidget);
    });

    testWidgets('forwards semantics label and tap callback', (tester) async {
      final handle = tester.ensureSemantics();
      var taps = 0;
      await pumpSamApp(
        tester,
        GlassSurface(
          semanticLabel: 'Panel flotante',
          onTap: () => taps++,
          child: const Text('Tocar'),
        ),
      );

      expect(find.bySemanticsLabel('Panel flotante'), findsOneWidget);
      await tester.tap(find.text('Tocar'));
      expect(taps, 1);
      handle.dispose();
    });

    testWidgets('hides the specular line when showSpecular is false',
        (tester) async {
      await pumpSamApp(
        tester,
        const GlassSurface(showSpecular: false, child: Text('Sin brillo')),
      );

      expect(find.byKey(GlassSurface.specularKey), findsNothing);
    });
  });
}
