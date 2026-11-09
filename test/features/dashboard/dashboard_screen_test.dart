import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' show ShadcnApp;
import 'package:drift/native.dart';
import 'package:vessel_app/database/database.dart';
import 'package:vessel_app/core/providers.dart';
import 'package:vessel_app/features/dashboard/view/dashboard_screen.dart';

void main() {
  group('DashboardScreen Widget Tests', () {
    late AppDatabase db;

    setUp(() {
      db = AppDatabase(NativeDatabase.memory());
    });

    tearDown(() async {
      await db.close();
    });

    testWidgets('Renders luxury header, gauge card, and 4 summary cards',
        (tester) async {
      await db.into(db.userProfiles).insert(
            UserProfilesCompanion.insert(
              fullName: 'Alex Vance',
              age: 28,
              birthday: DateTime(1996, 5, 20),
            ),
          );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            dbProvider.overrideWithValue(db),
          ],
          child: const ShadcnApp(
            home: DashboardScreen(),
          ),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));

      // Check header
      expect(find.text('Alex Vance'), findsOneWidget);
      expect(find.text('Puerto principal\ny faro de control.'), findsOneWidget);

      // Check Harmony Card
      expect(find.text('Faro de Paz Mental'), findsOneWidget);
      expect(find.text('NIVEL DE ARMONÍA'), findsOneWidget);
      expect(find.text('Finanzas'), findsOneWidget);
      expect(find.text('Enfoque'), findsOneWidget);
      expect(find.text('Agenda'), findsOneWidget);

      // Check 4 Summary Cards
      expect(find.text('Resumen de Navegación'), findsOneWidget);
      expect(find.text('Gastos de Hoy'), findsOneWidget);
      expect(find.text('Sesiones Enfoque'), findsOneWidget);
      expect(find.text('Estado de Ánimo'), findsOneWidget);
      expect(find.text('Actividades'), findsOneWidget);
    });

    testWidgets('Tapping on a summary card opens native detail bottom sheet',
        (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            dbProvider.overrideWithValue(db),
          ],
          child: const ShadcnApp(
            home: DashboardScreen(),
          ),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));

      // Scroll to 'Gastos de Hoy' and tap
      await tester.ensureVisible(find.text('Gastos de Hoy'));
      await tester.pump();
      await tester.tap(find.text('Gastos de Hoy'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));

      // Verify modal sheet appeared
      expect(find.text('Detalle de Finanzas'), findsOneWidget);
      expect(find.text('Movimientos de hoy'), findsOneWidget);
    });
  });
}
