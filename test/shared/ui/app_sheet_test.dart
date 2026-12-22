import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vessel_app/shared/ui/app_sheet.dart';
import 'package:vessel_app/shared/ui/glass_surface.dart';
import 'package:vessel_app/shared/ui/tokens.dart';

import '../../helpers/pump_app.dart';

void main() {
  group('AppSheet', () {
    testWidgets('opens with a glass header, handle, title and token surfaces',
        (tester) async {
      String? result;
      await pumpSamApp(
        tester,
        Scaffold(
          body: Builder(
            builder: (context) => Center(
              child: ElevatedButton(
                onPressed: () async {
                  result = await AppSheet.show<String>(
                    context,
                    title: 'Detalle de movimiento',
                    leadingIcon: Icons.receipt_long,
                    builder: (sheetContext) => Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Text('Contenido de la hoja'),
                          TextButton(
                            onPressed: () =>
                                Navigator.of(sheetContext).pop('ok'),
                            child: const Text('Cerrar'),
                          ),
                        ],
                      ),
                    ),
                  );
                },
                child: const Text('Abrir'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Abrir'));
      await tester.pumpAndSettle();

      expect(find.text('Detalle de movimiento'), findsOneWidget);
      expect(find.text('Contenido de la hoja'), findsOneWidget);
      expect(find.byIcon(Icons.receipt_long), findsOneWidget);
      expect(find.byType(GlassSurface), findsOneWidget);

      final handleFinder = find.byKey(AppSheet.handleKey);
      expect(handleFinder, findsOneWidget);
      expect(tester.getSize(handleFinder), const Size(36, 4));
      final handle = tester.widget<Container>(handleFinder);
      final handleDecoration = handle.decoration! as BoxDecoration;
      expect(handleDecoration.color, AppColors.outlineVariant);

      final sheetClip = tester.widget<ClipRRect>(find.byKey(AppSheet.sheetKey));
      expect(
        sheetClip.borderRadius,
        const BorderRadius.vertical(top: Radius.circular(28)),
      );

      final content = tester.widget<DecoratedBox>(
        find.byKey(AppSheet.contentKey),
      );
      final contentDecoration = content.decoration as BoxDecoration;
      expect(contentDecoration.color, AppColors.surfaceContainerLowest);

      await tester.tap(find.text('Cerrar'));
      await tester.pumpAndSettle();

      expect(result, 'ok');
      expect(find.text('Detalle de movimiento'), findsNothing);
    });

    testWidgets('renders without title or leading icon', (tester) async {
      await pumpSamApp(
        tester,
        Scaffold(
          body: Builder(
            builder: (context) => Center(
              child: ElevatedButton(
                onPressed: () {
                  AppSheet.show<void>(
                    context,
                    builder: (_) => const Padding(
                      padding: EdgeInsets.all(16),
                      child: Text('Solo contenido'),
                    ),
                  );
                },
                child: const Text('Abrir'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Abrir'));
      await tester.pumpAndSettle();

      expect(find.text('Solo contenido'), findsOneWidget);
      expect(find.byKey(AppSheet.handleKey), findsOneWidget);
      expect(find.byType(Icon), findsNothing);

      await tester.tapAt(const Offset(20, 20));
      await tester.pumpAndSettle();
      expect(find.text('Solo contenido'), findsNothing);
    });
  });
}
