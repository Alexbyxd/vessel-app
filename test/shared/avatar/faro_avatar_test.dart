import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vessel_app/shared/avatar/avatar_catalog.dart';
import 'package:vessel_app/shared/avatar/avatar_composer.dart';
import 'package:vessel_app/shared/avatar/avatar_types.dart';
import 'package:vessel_app/shared/avatar/faro_avatar.dart';

void main() {
  Widget wrap(Widget child) => MaterialApp(
    home: Scaffold(body: Center(child: child)),
  );

  testWidgets('pinta con CustomPaint y respeta el aspecto 32:48', (
    tester,
  ) async {
    await tester.pumpWidget(
      wrap(
        FaroAvatar(
          outfit: defaultOutfit('body_fem'),
          size: 96,
          face: AvatarFace.happy,
          armsUp: true,
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    final customPaint = tester.widget<CustomPaint>(
      find.descendant(
        of: find.byType(FaroAvatar),
        matching: find.byType(CustomPaint),
      ),
    );
    expect(customPaint.painter, isNotNull);
    final size = tester.getSize(
      find.descendant(
        of: find.byType(FaroAvatar),
        matching: find.byType(CustomPaint),
      ),
    );
    expect(size, const Size(96, 144));
  });

  testWidgets('Semantics usa Capitana para body_fem y Capitán para body_masc', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    try {
      await tester.pumpWidget(
        wrap(FaroAvatar(outfit: defaultOutfit('body_fem'), size: 64)),
      );
      expect(find.bySemanticsLabel('Avatar de Capitana'), findsOneWidget);

      await tester.pumpWidget(
        wrap(FaroAvatar(outfit: defaultOutfit('body_masc'), size: 64)),
      );
      expect(find.bySemanticsLabel('Avatar de Capitán'), findsOneWidget);

      await tester.pumpWidget(
        wrap(
          FaroAvatar(
            outfit: defaultOutfit('body_fem'),
            size: 64,
            semanticLabel: 'Avatar personalizado',
          ),
        ),
      );
      expect(find.bySemanticsLabel('Avatar personalizado'), findsOneWidget);
    } finally {
      handle.dispose();
    }
  });

  testWidgets('dibuja varias capas sin lanzar', (tester) async {
    final outfit = AvatarOutfit(
      bodyId: 'body_fem',
      hairId: 'hair_ondulado_marino',
      topId: 'top_polera_monster_high',
      bottomId: 'bottom_falda_marinera',
      shoesId: 'shoes_botas_sirena',
      eyewearId: 'eyewear_lentes_faro',
      hatId: 'hat_gorra_pirata',
      accessoryId: 'acc_bufanda_faro',
    );
    for (final face in AvatarFace.values) {
      await tester.pumpWidget(wrap(FaroAvatar(outfit: outfit, size: 48, face: face)));
      expect(tester.takeException(), isNull);
    }
  });
}
