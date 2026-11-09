import 'package:flutter/material.dart' hide TextField;
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' show ShadcnApp, TextField;
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:vessel_app/database/database.dart';
import 'package:vessel_app/core/providers.dart';
import 'package:vessel_app/features/finance/view/goals_archipelago_screen.dart';

void main() {
  group('GoalsArchipelagoScreen Widget Tests', () {
    late AppDatabase db;

    setUp(() {
      db = AppDatabase(NativeDatabase.memory());
    });

    tearDown(() async {
      await db.close();
    });

    testWidgets('Allocation Dialog Warning and Auto-fill', (tester) async {
      tester.view.physicalSize = const Size(1200, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      // 1. Setup seed data in db
      await db.into(db.balances).insert(
            BalancesCompanion.insert(
              id: const Value(1),
              cashBalance: const Value(500.0),
              cardBalance: const Value(500.0),
            ),
          );

      await db.savingsDao.createGoal(
        SavingsGoalsCompanion.insert(
          name: 'Nautical Trip',
          targetAmount: 1000.0,
          targetDate: DateTime.now().add(const Duration(days: 30)),
          savedAmount: const Value(800.0), // Deficit is 200
        ),
      );

      // 2. Pump GoalsArchipelagoScreen wrapped in ProviderScope & MaterialApp
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            dbProvider.overrideWithValue(db),
          ],
          child: const ShadcnApp(
            home: Scaffold(
              body: GoalsArchipelagoScreen(),
            ),
          ),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      // Verify the goal is displayed on the screen
      expect(find.text('Nautical Trip'), findsOneWidget);

      // 3. Tap "Asignar" button
      final allocateBtn = find.text('Asignar fondos');
      expect(allocateBtn, findsOneWidget);
      await tester.ensureVisible(allocateBtn);
      await tester.pump(const Duration(milliseconds: 500));
      await tester.tap(allocateBtn);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      // Verify allocation dialog is open
      expect(find.text('Asignar a Nautical Trip'), findsOneWidget);

      // Find TextField
      final amountField = find.byType(TextField);
      expect(amountField, findsOneWidget);

      // 4. Enter 250 in the text field (exceeds deficit of 200)
      await tester.enterText(amountField, '250');
      await tester.pump(); // trigger onChanged

      // Verify warning text is displayed
      final warningFinder = find.byKey(const Key('allocation_warning_link'));
      expect(warningFinder, findsOneWidget);
      final textFinder = find.descendant(of: warningFinder, matching: find.byType(Text));
      expect(
        tester.widget<Text>(textFinder).data,
        contains('No podés asignar Bs. 250 ya que sobrepasa el objetivo. ¿Querés asignar Bs. 200 en su lugar?'),
      );

      // 5. Tap the warning link to auto-fill
      await tester.tap(warningFinder);
      await tester.pump();

      // Verify warning text is hidden and text field contains '200'
      expect(find.byKey(const Key('allocation_warning_link')), findsNothing);
      expect(tester.widget<TextField>(amountField).controller?.text, equals('200'));

      // Cleanup widget tree to dispose animation controllers
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
    });
  });
}
