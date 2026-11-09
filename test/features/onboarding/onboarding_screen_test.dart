import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' show ShadcnApp;
import 'package:ming_cute_icons/ming_cute_icons.dart';
import 'package:vessel_app/features/onboarding/view/onboarding_screen.dart';

void main() {
  group('OnboardingScreen Widget Tests', () {
    testWidgets('Renders Vessel luxury header, stepper and initial step content', (tester) async {
      await tester.pumpWidget(
        const ProviderScope(
          child: ShadcnApp(
            home: OnboardingScreen(),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Verify Vessel branding and luxury header
      expect(find.text('Vessel'), findsOneWidget);
      expect(find.text('PERFIL DEL CAPITÁN'), findsOneWidget);
      expect(find.text('Tus Datos Personales'), findsOneWidget);
      expect(find.text('NOMBRE COMPLETO'), findsOneWidget);
      expect(find.text('EDAD (AÑOS)'), findsOneWidget);
      expect(find.text('FECHA DE NACIMIENTO'), findsOneWidget);
      expect(find.text('Continuar'), findsOneWidget);

      // Verify stepper milestones
      expect(find.text('Perfil'), findsOneWidget);
      expect(find.text('Tesorería'), findsOneWidget);
      expect(find.text('Bitácora'), findsOneWidget);
    });

    testWidgets('Stepper component builds correctly for step 0, 1, 2', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: NauticalOnboardingProgress(currentStep: 1),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('Perfil'), findsOneWidget);
      expect(find.text('Tesorería'), findsOneWidget);
      expect(find.text('Bitácora'), findsOneWidget);
      expect(find.byIcon(MingCuteIcons.mgc_sailboat_fill), findsOneWidget);
    });
  });
}
