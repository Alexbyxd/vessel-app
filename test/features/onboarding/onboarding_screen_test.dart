import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:vessel_app/core/providers.dart';
import 'package:vessel_app/database/database.dart';
import 'package:vessel_app/features/onboarding/view/onboarding_screen.dart';
import 'package:vessel_app/shared/ui/app_alert.dart';
import 'package:vessel_app/shared/ui/app_button.dart';
import 'package:vessel_app/shared/ui/app_text_field.dart';
import 'package:vessel_app/shared/ui/glass_surface.dart';
import 'package:vessel_app/shared/ui/tokens.dart';

import '../../helpers/pump_app.dart';

Future<GoRouter> _pumpOnboarding(
  WidgetTester tester, {
  bool disableAnimations = false,
  AppDatabase? database,
}) async {
  final db = database ?? AppDatabase(NativeDatabase.memory());
  addTearDown(db.close);

  final router = GoRouter(
    initialLocation: '/onboarding',
    routes: [
      GoRoute(
        path: '/onboarding',
        builder: (context, state) => const SizedBox.shrink(),
      ),
      GoRoute(
        path: '/home',
        builder: (context, state) => const SizedBox.shrink(),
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
        child: const OnboardingScreen(),
      ),
    ),
    disableAnimations: disableAnimations,
  );
  return router;
}

Future<void> _pickBirthday(WidgetTester tester) async {
  await tester.ensureVisible(find.text('Seleccionar fecha'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Seleccionar fecha'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('ACEPTAR'));
  await tester.pumpAndSettle();
}

Future<void> _fillProfile(WidgetTester tester) async {
  await tester.enterText(find.byType(TextField).at(0), 'Alejandro Valdés');
  await tester.enterText(find.byType(TextField).at(1), '26');
  await _pickBirthday(tester);
}

void main() {
  group('OnboardingScreen', () {
    testWidgets('renders masthead, progress pills and step 0 fields',
        (tester) async {
      final handle = tester.ensureSemantics();
      await _pumpOnboarding(tester, disableAnimations: true);
      await tester.pump();

      expect(find.text('Vessel'), findsOneWidget);
      expect(find.text('PASO 1 DE 3'), findsOneWidget);
      expect(find.text('Perfil del Capitán'), findsOneWidget);
      expect(find.text('Perfil'), findsOneWidget);
      expect(find.text('Tesorería'), findsOneWidget);
      expect(find.text('Bitácora'), findsOneWidget);

      expect(find.text('NOMBRE COMPLETO'), findsOneWidget);
      expect(find.text('EDAD (AÑOS)'), findsOneWidget);
      expect(find.text('FECHA DE NACIMIENTO'), findsOneWidget);
      expect(find.byType(AppTextField), findsNWidgets(2));
      expect(find.text('Continuar'), findsOneWidget);
      expect(find.text('Atrás'), findsNothing);

      final pills = tester.widget<OnboardingProgressPills>(
        find.byType(OnboardingProgressPills),
      );
      expect(pills.currentStep, 0);
      for (var i = 0; i < 3; i++) {
        expect(find.byKey(OnboardingProgressPills.stepKey(i)), findsOneWidget);
      }

      final headers = tester
          .widgetList<Semantics>(
            find.descendant(
              of: find.byType(OnboardingScreen),
              matching: find.byType(Semantics),
            ),
          )
          .where((semantics) => semantics.properties.header == true)
          .toList();
      expect(headers, hasLength(1));
      handle.dispose();
    });

    testWidgets('renders the three progress pills with current/done token colors',
        (tester) async {
      await pumpSamApp(
        tester,
        const Scaffold(body: OnboardingProgressPills(currentStep: 1)),
      );

      expect(find.text('Perfil'), findsOneWidget);
      expect(find.text('Tesorería'), findsOneWidget);
      expect(find.text('Bitácora'), findsOneWidget);

      final done = tester.widget<AnimatedContainer>(
        find.byKey(OnboardingProgressPills.stepKey(0)),
      );
      final now = tester.widget<AnimatedContainer>(
        find.byKey(OnboardingProgressPills.stepKey(1)),
      );
      final pending = tester.widget<AnimatedContainer>(
        find.byKey(OnboardingProgressPills.stepKey(2)),
      );
      expect(
        (done.decoration! as BoxDecoration).color,
        AppColors.tertiaryFixed,
      );
      expect((now.decoration! as BoxDecoration).color, AppColors.primary);
      expect(
        (pending.decoration! as BoxDecoration).color,
        AppColors.surfaceContainerLowest,
      );
    });

    testWidgets('advances to Tesorería with Bs. fields and Atrás goes back',
        (tester) async {
      await _pumpOnboarding(tester, disableAnimations: true);
      await tester.pump();

      await _fillProfile(tester);
      await tester.tap(find.text('Continuar'));
      await tester.pumpAndSettle();

      expect(find.text('PASO 2 DE 3'), findsOneWidget);
      expect(find.text('Tesorería Inicial'), findsOneWidget);
      expect(find.text('Fondos de Apertura'), findsOneWidget);
      expect(find.text('Efectivo en Mano'), findsOneWidget);
      expect(find.text('Cuentas y Tarjetas'), findsOneWidget);
      expect(find.text('Bs.'), findsNWidgets(2));
      expect(find.text('Comida'), findsOneWidget);
      expect(find.text('Transporte'), findsOneWidget);
      expect(find.text('Entretenimiento'), findsOneWidget);
      expect(find.text('Servicios'), findsOneWidget);
      expect(find.text('Salud'), findsOneWidget);
      expect(find.text('Salario'), findsOneWidget);
      expect(find.text('Freelance'), findsOneWidget);
      expect(find.text('Atrás'), findsOneWidget);
      expect(find.text('Continuar'), findsOneWidget);

      await tester.tap(find.text('Atrás'));
      await tester.pumpAndSettle();
      expect(find.text('PASO 1 DE 3'), findsOneWidget);
      expect(find.text('Perfil del Capitán'), findsOneWidget);
    });

    testWidgets('shows a live-region AppAlert when profile validation fails',
        (tester) async {
      final handle = tester.ensureSemantics();
      await _pumpOnboarding(tester, disableAnimations: true);
      await tester.pump();

      await tester.tap(find.text('Continuar'));
      await tester.pumpAndSettle();

      expect(find.byType(AppAlert), findsOneWidget);
      expect(find.text('El nombre no puede estar vacío.'), findsOneWidget);

      final node = tester.getSemantics(find.byKey(AppAlert.semanticsKey));
      expect(node.flagsCollection.isLiveRegion, isTrue);
      handle.dispose();
    });

    testWidgets('completes onboarding, saves profile and navigates to /home',
        (tester) async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final router = await _pumpOnboarding(
        tester,
        disableAnimations: true,
        database: db,
      );
      await tester.pump();

      await _fillProfile(tester);
      await tester.tap(find.text('Continuar'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField).at(0), '1240');
      await tester.enterText(find.byType(TextField).at(1), '3860');
      await tester.tap(find.text('Continuar'));
      await tester.pumpAndSettle();

      expect(find.text('PASO 3 DE 3'), findsOneWidget);
      expect(find.text('Bitácora de Registro'), findsOneWidget);
      expect(find.text('NOMBRE'), findsOneWidget);
      expect(find.text('Alejandro Valdés'), findsWidgets);
      expect(find.text('Finalizar'), findsOneWidget);
      expect(find.text('Atrás'), findsOneWidget);

      await tester.tap(find.text('Finalizar'));
      await tester.pump();
      await tester.pump();
      await tester.pump(const Duration(seconds: 5));
      await tester.pump();

      expect(router.routeInformationProvider.value.uri.path, '/home');

      final profile = await db.userProfileDao.getUserProfile();
      expect(profile?.fullName, 'Alejandro Valdés');
      expect(profile?.age, 26);
      final balances = await db.balanceDao.getBalances();
      expect(balances.cashBalance, 1240);
      expect(balances.cardBalance, 3860);
    });

    testWidgets('reduced motion renders final state with a plain action row',
        (tester) async {
      await _pumpOnboarding(tester, disableAnimations: true);
      await tester.pump();

      expect(find.text('Perfil del Capitán'), findsOneWidget);
      expect(find.text('NOMBRE COMPLETO'), findsOneWidget);
      expect(find.byType(GlassSurface), findsNothing);

      final fades = tester.widgetList<FadeTransition>(
        find.descendant(
          of: find.byType(OnboardingScreen),
          matching: find.byType(FadeTransition),
        ),
      );
      for (final fade in fades) {
        expect(fade.opacity.value, 1.0);
      }
    });

    testWidgets('uses the glass footer strip when motion is enabled',
        (tester) async {
      await _pumpOnboarding(tester);
      await tester.pumpAndSettle();

      expect(find.byType(GlassSurface), findsOneWidget);
      expect(find.byType(AppButton), findsWidgets);
    });
  });
}
