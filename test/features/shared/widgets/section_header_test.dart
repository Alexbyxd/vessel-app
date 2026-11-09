import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ming_cute_icons/ming_cute_icons.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' show ShadcnApp;
import 'package:vessel_app/features/shared/widgets/section_header.dart';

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

    testWidgets('Renders title and glassmorphic background by default', (tester) async {
      await tester.pumpWidget(
        const ShadcnApp(
          home: Scaffold(
            appBar: SectionHeader(title: 'Paz Mental'),
          ),
        ),
      );

      expect(find.text('Paz Mental'), findsOneWidget);

      // Verify Glassmorphic Color (0xFFFCF9F8 with 0.8 alpha)
      final containerFinder = find.byWidgetPredicate(
        (widget) => widget is Container && widget.decoration is BoxDecoration,
      ).first;
      final container = tester.widget<Container>(containerFinder);
      final decoration = container.decoration as BoxDecoration;
      expect(decoration.color, equals(const Color(0xFFFCF9F8).withValues(alpha: 0.8)));

      // Verify text color is Berry (0xFF9C3F59)
      final text = tester.widget<Text>(find.text('Paz Mental'));
      expect(text.style?.color, equals(const Color(0xFF9C3F59)));
    });

    testWidgets('Renders text in Teal color when isTealTheme is true', (tester) async {
      await tester.pumpWidget(
        const ShadcnApp(
          home: Scaffold(
            appBar: SectionHeader(title: 'Gestor de Finanzas', isTealTheme: true),
          ),
        ),
      );

      // Verify text color is Teal (0xFF2A6767)
      final text = tester.widget<Text>(find.text('Gestor de Finanzas'));
      expect(text.style?.color, equals(const Color(0xFF2A6767)));
    });

    testWidgets('Renders more (3 dots vertical) icon on the right when Navigator cannot pop', (tester) async {
      await tester.pumpWidget(
        const ShadcnApp(
          home: Scaffold(
            appBar: SectionHeader(title: 'Test Title'),
          ),
        ),
      );

      expect(find.byIcon(MingCuteIcons.mgc_more_2_line), findsOneWidget);
      expect(find.byIcon(MingCuteIcons.mgc_settings_3_line), findsNothing);
      expect(find.byIcon(MingCuteIcons.mgc_arrow_left_line), findsNothing);
    });

    testWidgets('Renders back icon on the left when Navigator can pop', (tester) async {
      await tester.pumpWidget(
        ShadcnApp(
          home: Scaffold(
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
        ),
      );

      await tester.tap(find.text('Go'));
      await tester.pumpAndSettle();

      expect(find.byIcon(MingCuteIcons.mgc_arrow_left_line), findsOneWidget);
      expect(find.byIcon(MingCuteIcons.mgc_more_2_line), findsOneWidget);
      expect(find.byIcon(MingCuteIcons.mgc_settings_3_line), findsNothing);
    });
  });
}
