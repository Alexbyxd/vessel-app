import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:vessel_app/core/providers.dart';
import 'package:vessel_app/database/database.dart';
import 'package:vessel_app/features/splash/view/splash_screen.dart';
import 'package:vessel_app/shared/ui/custom_loader.dart';

import '../../helpers/pump_app.dart';

Future<GoRouter> _pumpSplash(
  WidgetTester tester, {
  bool disableAnimations = false,
  AppDatabase? database,
}) async {
  final db = database ?? AppDatabase(NativeDatabase.memory());
  addTearDown(db.close);

  final router = GoRouter(
    initialLocation: '/splash',
    routes: [
      GoRoute(
        path: '/splash',
        builder: (context, state) => const SizedBox.shrink(),
      ),
      GoRoute(
        path: '/onboarding',
        builder: (context, state) => const Text('onboarding'),
      ),
      GoRoute(
        path: '/home',
        builder: (context, state) => const Text('home'),
      ),
    ],
  );
  addTearDown(router.dispose);

  await pumpSamApp(
    tester,
    ProviderScope(
      overrides: [dbProvider.overrideWithValue(db)],
      child: InheritedGoRouter(
        goRouter: router,
        child: const SplashScreen(),
      ),
    ),
    disableAnimations: disableAnimations,
  );
  return router;
}

void main() {
  group('SplashScreen', () {
    testWidgets('renders wordmark, tagline and loader progress semantics',
        (tester) async {
      final handle = tester.ensureSemantics();
      await _pumpSplash(tester, disableAnimations: true);
      await tester.pump();

      expect(find.text('Vessel'), findsOneWidget);
      expect(
        find.text('Tu tesorería, tu diario y tu agenda, en puerto seguro.'),
        findsOneWidget,
      );
      expect(
        find.text('BITÁCORA & CONTROL DE NAVEGACIÓN'),
        findsOneWidget,
      );
      expect(find.text('Preparando tu puerto…'), findsOneWidget);
      expect(find.text('100% Local-First'), findsOneWidget);
      expect(
        find.text('Rumbo sereno · 34° 36′ S, 58° 22′ W'),
        findsOneWidget,
      );
      expect(find.bySemanticsLabel('Cargando tu bitácora'), findsOneWidget);

      final headers = tester
          .widgetList<Semantics>(
            find.descendant(
              of: find.byType(SplashScreen),
              matching: find.byType(Semantics),
            ),
          )
          .where((semantics) => semantics.properties.header == true)
          .toList();
      expect(headers, hasLength(1));

      final loader = tester.widget<CustomLoader>(find.byType(CustomLoader));
      expect(loader.size, 232);

      final annotated = tester.widget<AnnotatedRegion<SystemUiOverlayStyle>>(
        find.byType(AnnotatedRegion<SystemUiOverlayStyle>).first,
      );
      expect(annotated.value.statusBarColor, Colors.transparent);
      expect(annotated.value.systemNavigationBarColor, Colors.transparent);

      handle.dispose();

      await tester.pump(const Duration(milliseconds: 2800));
      await tester.pump();
    });

    testWidgets('with disableAnimations nothing is hidden', (tester) async {
      await _pumpSplash(tester, disableAnimations: true);
      await tester.pump();

      final fades = tester
          .widgetList<FadeTransition>(
            find.descendant(
              of: find.byType(SplashScreen),
              matching: find.byType(FadeTransition),
            ),
          )
          .toList();
      for (final fade in fades) {
        expect(fade.opacity.value, 1.0);
      }

      final loaderPainter = tester
          .widgetList<CustomPaint>(
            find.descendant(
              of: find.byType(SplashScreen),
              matching: find.byType(CustomPaint),
            ),
          )
          .map((paint) => paint.painter)
          .whereType<CustomLoaderPainter>()
          .single;
      expect(loaderPainter.arcProgress, closeTo(0.62, 0.0001));
      expect(loaderPainter.beamAngle, 0);

      await tester.pump(const Duration(milliseconds: 2800));
      await tester.pump();
    });

    testWidgets('navigates to /onboarding after timer when no profile exists',
        (tester) async {
      final router = await _pumpSplash(tester, disableAnimations: true);
      await tester.pump();

      await tester.pump(const Duration(milliseconds: 2800));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(
        router.routeInformationProvider.value.uri.path,
        '/onboarding',
      );
    });

    testWidgets('navigates to /home after timer when profile exists',
        (tester) async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      await db.into(db.userProfiles).insert(
            UserProfilesCompanion.insert(
              id: const Value(1),
              fullName: 'Capitán',
              age: 30,
              birthday: DateTime.utc(1990, 1, 1),
            ),
          );
      final router = await _pumpSplash(
        tester,
        disableAnimations: true,
        database: db,
      );
      await tester.pump();

      await tester.pump(const Duration(milliseconds: 2800));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(router.routeInformationProvider.value.uri.path, '/home');
    });
  });
}
