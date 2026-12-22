import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vessel_app/shared/ui/app_text_field.dart';
import 'package:vessel_app/shared/ui/tokens.dart';

import '../../helpers/pump_app.dart';

Widget _host(Widget child) {
  return Scaffold(
    body: Padding(padding: const EdgeInsets.all(16), child: child),
  );
}

BoxDecoration _surfaceDecoration(WidgetTester tester) {
  final container = tester.widget<Container>(
    find.byKey(AppTextField.surfaceKey),
  );
  return container.decoration! as BoxDecoration;
}

Color _borderColor(WidgetTester tester) {
  return (_surfaceDecoration(tester).border! as Border).top.color;
}

void main() {
  group('AppTextField', () {
    testWidgets('renders label, hint and prefixText from tokens',
        (tester) async {
      await pumpSamApp(
        tester,
        _host(
          const AppTextField(
            label: 'Monto',
            hint: '0.00',
            prefixText: 'Bs.',
          ),
        ),
      );

      expect(find.text('Monto'), findsOneWidget);
      expect(find.text('0.00'), findsOneWidget);
      expect(find.text('Bs.'), findsOneWidget);

      final label = tester.widget<Text>(find.text('Monto'));
      expect(label.style?.color, AppColors.onSurfaceVariant);

      final decoration = _surfaceDecoration(tester);
      expect(decoration.color, AppColors.surfaceContainerLowest);
      expect(
        decoration.borderRadius,
        BorderRadius.circular(AppRadii.standard.lg),
      );
      expect(_borderColor(tester), AppColors.outlineVariant);
    });

    testWidgets('forwards onChanged and text input', (tester) async {
      String? changed;
      await pumpSamApp(
        tester,
        _host(
          AppTextField(
            label: 'Nombre',
            onChanged: (value) => changed = value,
          ),
        ),
      );

      await tester.enterText(find.byType(TextField), 'Alejandro');
      await tester.pump();

      expect(changed, 'Alejandro');
      expect(find.text('Alejandro'), findsOneWidget);
    });

    testWidgets('focus switches the border to primary and back',
        (tester) async {
      await pumpSamApp(
        tester,
        _host(const AppTextField(label: 'Nombre')),
      );
      expect(_borderColor(tester), AppColors.outlineVariant);

      await tester.tap(find.byType(TextField));
      await tester.pump();
      expect(_borderColor(tester), AppColors.primary);

      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pump();
      expect(_borderColor(tester), AppColors.outlineVariant);
    });

    testWidgets('errorText uses error color and announces as live region',
        (tester) async {
      final handle = tester.ensureSemantics();
      await pumpSamApp(
        tester,
        _host(
          const AppTextField(
            label: 'Nombre',
            errorText: 'El nombre no puede estar vacío.',
          ),
        ),
      );

      expect(find.text('El nombre no puede estar vacío.'), findsOneWidget);
      final error = tester.widget<Text>(
        find.text('El nombre no puede estar vacío.'),
      );
      expect(error.style?.color, AppColors.error);
      expect(_borderColor(tester), AppColors.error);

      final node = tester.getSemantics(find.byKey(AppTextField.errorKey));
      expect(node.flagsCollection.isLiveRegion, isTrue);
      handle.dispose();
    });

    testWidgets('forwards obscureText and maxLines', (tester) async {
      await pumpSamApp(
        tester,
        _host(const AppTextField(obscure: true)),
      );
      final obscured = tester.widget<TextField>(find.byType(TextField));
      expect(obscured.obscureText, isTrue);
      expect(obscured.maxLines, 1);

      await pumpSamApp(
        tester,
        _host(const AppTextField(maxLines: 3)),
      );
      final multiline = tester.widget<TextField>(find.byType(TextField));
      expect(multiline.obscureText, isFalse);
      expect(multiline.maxLines, 3);
    });
  });
}
