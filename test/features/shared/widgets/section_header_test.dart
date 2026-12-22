import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ming_cute_icons/ming_cute_icons.dart';
import 'package:vessel_app/features/shared/widgets/section_header.dart';
import 'package:vessel_app/shared/ui/tokens.dart';

import '../../../helpers/pump_app.dart';

void main() {
  group('SectionHeader Unit & Widget Tests', () {
    test('preferredSize height calculation without bottom', () {
      const header = SectionHeader(title: 'Test Title');
      expect(header.preferredSize.height, equals(64.0));
    });

    test('preferredSize height calculation with bottom', () {
      final header = SectionHeader(
        title: 'Test Title',
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(48.0),
          child: Container(),
        ),
      );
      expect(header.preferredSize.height, equals(112.0));
    });

    testWidgets('renders title with glass bar tokens by default',
        (tester) async {
      await pumpSamApp(
        tester,
        const Scaffold(
          appBar: SectionHeader(title: 'Paz Mental'),
        ),
      );

      expect(find.text('Paz Mental'), findsOneWidget);
      expect(find.byType(BackdropFilter), findsOneWidget);
      expect(find.byKey(const ValueKey('section_header_specular')), findsOneWidget);

      final surface = tester.widget<Container>(
        find.byKey(const ValueKey('section_header_surface')),
      );
      final decoration = surface.decoration! as BoxDecoration;
      final gradient = decoration.gradient! as LinearGradient;
      expect(gradient.colors, [
        AppGlass.standard.tintTop,
        AppGlass.standard.tintBottom,
      ]);
      final border = decoration.border! as Border;
      expect(border.top.color, AppGlass.standard.border);

      final text = tester.widget<Text>(find.text('Paz Mental'));
      expect(text.style?.color, const Color(0xFF9C3F59));
      expect(text.style?.color, AppColors.primary);
    });

    testWidgets('falls back to the opaque surface token with reduced motion',
        (tester) async {
      await pumpSamApp(
        tester,
        const Scaffold(
          appBar: SectionHeader(title: 'Paz Mental'),
        ),
        disableAnimations: true,
      );

      expect(find.byType(BackdropFilter), findsNothing);
      final surface = tester.widget<Container>(
        find.byKey(const ValueKey('section_header_surface')),
      );
      final decoration = surface.decoration! as BoxDecoration;
      expect(decoration.color, const Color(0xFFFCF9F8));
      expect(decoration.color, AppColors.surface);
      expect(decoration.color!.a, 1.0);
    });

    testWidgets('Renders text in Teal color when isTealTheme is true',
        (tester) async {
      await pumpSamApp(
        tester,
        const Scaffold(
          appBar: SectionHeader(title: 'Gestor de Finanzas', isTealTheme: true),
        ),
      );

      final text = tester.widget<Text>(find.text('Gestor de Finanzas'));
      expect(text.style?.color, const Color(0xFF2A6767));
      expect(text.style?.color, AppColors.tertiary);
    });

    testWidgets('Renders more icon with semantics when Navigator cannot pop',
        (tester) async {
      final handle = tester.ensureSemantics();
      await pumpSamApp(
        tester,
        const Scaffold(
          appBar: SectionHeader(title: 'Test Title'),
        ),
      );

      expect(find.byIcon(MingCuteIcons.mgc_more_2_line), findsOneWidget);
      expect(find.byIcon(MingCuteIcons.mgc_settings_3_line), findsNothing);
      expect(find.byIcon(MingCuteIcons.mgc_arrow_left_line), findsNothing);
      expect(find.bySemanticsLabel('Más opciones'), findsOneWidget);
      expect(find.bySemanticsLabel('Abrir menú'), findsOneWidget);
      handle.dispose();
    });

    testWidgets('Renders back icon with semantics when Navigator can pop',
        (tester) async {
      final handle = tester.ensureSemantics();
      await pumpSamApp(
        tester,
        Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const Scaffold(
                      appBar: SectionHeader(title: 'Details'),
                    ),
                  ),
                );
              },
              child: const Text('Go'),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Go'));
      await tester.pumpAndSettle();

      expect(find.byIcon(MingCuteIcons.mgc_arrow_left_line), findsOneWidget);
      expect(find.byIcon(MingCuteIcons.mgc_more_2_line), findsOneWidget);
      expect(find.byIcon(MingCuteIcons.mgc_settings_3_line), findsNothing);
      expect(find.bySemanticsLabel('Volver'), findsOneWidget);
      handle.dispose();
    });
  });
}
