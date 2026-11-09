import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:vessel_app/features/shared/widgets/salomon_shell.dart';

void main() {
  group('SalomonShell Active Tab Highlight Tests', () {
    Widget buildTestWidget(GoRouter router) {
      return MaterialApp.router(
        routerConfig: router,
      );
    }

    GoRouter createTestRouter() {
      return GoRouter(
        initialLocation: '/home',
        routes: [
          ShellRoute(
            builder: (context, state, child) => SalomonShell(child: child),
            routes: [
              GoRoute(
                path: '/home',
                builder: (context, state) => const Scaffold(body: Text('Home')),
              ),
              GoRoute(
                path: '/finance',
                builder: (context, state) => const Scaffold(body: Text('Finance')),
              ),
              GoRoute(
                path: '/focus',
                builder: (context, state) => const Scaffold(body: Text('Focus')),
              ),
              GoRoute(
                path: '/diary',
                builder: (context, state) => const Scaffold(body: Text('Diary')),
              ),
              GoRoute(
                path: '/calendar',
                builder: (context, state) => const Scaffold(body: Text('Calendar')),
              ),
            ],
          ),
        ],
      );
    }

    Future<Color> getActiveTabColor(WidgetTester tester, String labelText) async {
      final containerFinder = find.ancestor(
        of: find.text(labelText),
        matching: find.byWidgetPredicate(
          (widget) => widget is AnimatedContainer && widget.decoration is BoxDecoration,
        ),
      ).first;
      final container = tester.widget<AnimatedContainer>(containerFinder);
      final decoration = container.decoration as BoxDecoration;
      return decoration.color!;
    }

    testWidgets('Active tab /home (index 0) highlight is Berry', (tester) async {
      final router = createTestRouter();
      await tester.pumpWidget(buildTestWidget(router));
      await tester.pumpAndSettle();

      final color = await getActiveTabColor(tester, 'Inicio');
      expect(color, equals(const Color(0xFF9C3F59)));
    });

    testWidgets('Active tab /finance (index 1) highlight is Teal', (tester) async {
      final router = createTestRouter();
      await tester.pumpWidget(buildTestWidget(router));
      await tester.pumpAndSettle();

      router.go('/finance');
      await tester.pumpAndSettle();

      final color = await getActiveTabColor(tester, 'Finanzas');
      expect(color, equals(const Color(0xFF2A6767)));
    });

    testWidgets('Active tab /focus (index 2) highlight is Teal', (tester) async {
      final router = createTestRouter();
      await tester.pumpWidget(buildTestWidget(router));
      await tester.pumpAndSettle();

      router.go('/focus');
      await tester.pumpAndSettle();

      final color = await getActiveTabColor(tester, 'Enfoque');
      expect(color, equals(const Color(0xFF2A6767)));
    });

    testWidgets('Active tab /diary (index 3) highlight is Berry', (tester) async {
      final router = createTestRouter();
      await tester.pumpWidget(buildTestWidget(router));
      await tester.pumpAndSettle();

      router.go('/diary');
      await tester.pumpAndSettle();

      final color = await getActiveTabColor(tester, 'Diario');
      expect(color, equals(const Color(0xFF9C3F59)));
    });

    testWidgets('Active tab /calendar (index 4) highlight is Berry', (tester) async {
      final router = createTestRouter();
      await tester.pumpWidget(buildTestWidget(router));
      await tester.pumpAndSettle();

      router.go('/calendar');
      await tester.pumpAndSettle();

      final color = await getActiveTabColor(tester, 'Agenda');
      expect(color, equals(const Color(0xFF9C3F59)));
    });
  });
}
