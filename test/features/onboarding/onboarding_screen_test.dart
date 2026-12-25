import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:vessel_app/core/providers.dart';
import 'package:vessel_app/database/database.dart';
import 'package:vessel_app/features/onboarding/view/onboarding_screen.dart';
import 'package:vessel_app/features/onboarding/view/widgets/faro_onboarding_primitives.dart';
import 'package:vessel_app/shared/ui/faro_tokens.dart';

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
      final pills = find.byType(OnboardingProgressPills);
      expect(
        find.descendant(of: pills, matching: find.text('Perfil')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: pills, matching: find.text('Tesorería')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: pills, matching: find.text('Bitácora')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byType(FaroOnboardingConstellation),
          matching: find.text('Perfil'),
        ),
        findsOneWidget,
      );

      expect(find.text('NOMBRE COMPLETO'), findsOneWidget);
      expect(find.text('EDAD (AÑOS)'), findsOneWidget);
      expect(find.text('FECHA DE NACIMIENTO'), findsOneWidget);
      expect(find.byType(FaroOnboardingTextField), findsNWidgets(2));
      expect(find.text('Continuar'), findsOneWidget);
      expect(find.text('Atrás'), findsNothing);

      final progress = tester.widget<OnboardingProgressPills>(
        find.byType(OnboardingProgressPills),
      );
      expect(progress.currentStep, 0);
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
        FaroColors.mint,
      );
      expect((now.decoration! as BoxDecoration).color, FaroColors.purple);
      expect(
        (pending.decoration! as BoxDecoration).color,
        FaroColors.paper,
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
      expect(
        find.descendant(
          of: find.byType(FaroOnboardingBalanceField),
          matching: find.text('Bs.'),
        ),
        findsNWidgets(2),
      );
      expect(find.text('SE CREAN TUS CATEGORÍAS BASE'), findsOneWidget);
      // Cada categoría base aparece dos veces: auto-etiqueta de la card héroe
      // + chip de la fila compacta `SE CREAN TUS CATEGORÍAS BASE`.
      expect(find.text('Comida'), findsNWidgets(2));
      expect(find.text('Transporte'), findsNWidgets(2));
      expect(find.text('Entretenimiento'), findsNWidgets(2));
      expect(find.text('Servicios'), findsNWidgets(2));
      expect(find.text('Salud'), findsNWidgets(2));
      expect(find.text('Salario'), findsNWidgets(2));
      expect(find.text('Freelance'), findsNWidgets(2));
      expect(find.text('Atrás'), findsOneWidget);
      expect(find.text('Continuar'), findsOneWidget);

      await tester.tap(find.text('Atrás'));
      await tester.pumpAndSettle();
      expect(find.text('PASO 1 DE 3'), findsOneWidget);
      expect(find.text('Perfil del Capitán'), findsOneWidget);
    });

    testWidgets('shows a live-region Faro alert when profile validation fails',
        (tester) async {
      final handle = tester.ensureSemantics();
      await _pumpOnboarding(tester, disableAnimations: true);
      await tester.pump();

      await tester.tap(find.text('Continuar'));
      await tester.pumpAndSettle();

      expect(find.byType(FaroOnboardingAlert), findsOneWidget);
      expect(find.text('El nombre no puede estar vacío.'), findsOneWidget);

      final node = tester.getSemantics(
        find.byKey(FaroOnboardingAlert.semanticsKey),
      );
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
      expect(
        find.descendant(
          of: find.byKey(OnboardingScreen.reviewCardKey),
          matching: find.text('NOMBRE'),
        ),
        findsOneWidget,
      );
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
      expect(find.byType(FaroOnboardingGlass), findsNothing);

      // Pose estática ensamblada: nada en opacidad 0 inicial.
      final opacities = tester.widgetList<Opacity>(
        find.descendant(
          of: find.byType(FaroOnboardingConstellation),
          matching: find.byType(Opacity),
        ),
      );
      expect(opacities, isNotEmpty);
      for (final opacity in opacities) {
        expect(opacity.opacity, greaterThan(0));
      }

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
      // La constelación corre bucles ambientales lentos (órbita/sheen/latido),
      // así que se avanza con pumps acotados en vez de pumpAndSettle.
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 900));

      expect(find.byType(FaroOnboardingGlass), findsOneWidget);
      expect(find.byType(FaroOnboardingButton), findsWidgets);
    });
  });
}
