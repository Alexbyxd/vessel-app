import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:vessel_app/core/providers.dart';
import 'package:vessel_app/database/database.dart';
import 'package:vessel_app/features/dashboard/view/widgets/faro_loading.dart';
import 'package:vessel_app/features/finance/view/goals_archipelago_screen.dart';
import 'package:vessel_app/features/finance/viewmodel/finance_vm.dart';

import '../../helpers/pump_app.dart';

class _FakeFinanceVm extends FinanceVm {
  _FakeFinanceVm(this.onBuild);

  final Future<FinanceState> Function() onBuild;
  int refreshCalls = 0;
  int deleteCalls = 0;
  int? deletedGoalId;

  @override
  Future<FinanceState> build() => onBuild();

  @override
  Future<void> refresh() async {
    refreshCalls++;
  }

  @override
  Future<String?> deleteSavingsGoal(int goalId) async {
    deleteCalls++;
    deletedGoalId = goalId;
    return null;
  }
}

FinanceState _twoGoalsState() {
  return FinanceState(
    balances: const Balance(
      id: 1,
      cashBalance: 500.0,
      cardBalance: 500.0,
    ),
    transactions: const <Transaction>[],
    categories: const <Category>[],
    goals: <SavingsGoal>[
      SavingsGoal(
        id: 1,
        name: 'Nautical Trip',
        targetAmount: 1000.0,
        savedAmount: 600.0,
        targetDate: DateTime.now().add(const Duration(days: 30)),
      ),
      SavingsGoal(
        id: 2,
        name: 'Puerto Seguro',
        targetAmount: 500.0,
        savedAmount: 500.0,
        targetDate: DateTime.now().add(const Duration(days: 10)),
      ),
    ],
    userProfile: null,
    isLoading: false,
  );
}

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
          savedAmount: const Value(800.0),
        ),
      );

      await pumpSamApp(
        tester,
        ProviderScope(
          overrides: [
            dbProvider.overrideWithValue(db),
          ],
          child: const GoalsArchipelagoScreen(),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 700));

      expect(find.text('Nautical Trip'), findsOneWidget);

      final allocateBtn = find.text('Asignar fondos');
      expect(allocateBtn, findsOneWidget);
      await tester.ensureVisible(allocateBtn);
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(allocateBtn);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));

      expect(find.text('Asignar a Nautical Trip'), findsOneWidget);

      final amountField = find.byKey(const ValueKey('allocate_amount_field'));
      expect(amountField, findsOneWidget);

      await tester.enterText(amountField, '250');
      await tester.pump();

      final warningFinder = find.byKey(const Key('allocation_warning_link'));
      expect(warningFinder, findsOneWidget);
      final textFinder = find.descendant(
        of: warningFinder,
        matching: find.byType(Text),
      );
      expect(
        tester.widget<Text>(textFinder).data,
        contains(
          'No podés asignar Bs. 250 ya que sobrepasa el objetivo. ¿Querés asignar Bs. 200 en su lugar?',
        ),
      );

      await tester.tap(warningFinder);
      await tester.pump();

      expect(find.byKey(const Key('allocation_warning_link')), findsNothing);
      expect(
        tester.widget<TextField>(amountField).controller?.text,
        equals('200'),
      );

      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
    });

    testWidgets('renders masthead, pastel stats, island cards and port tab',
        (tester) async {
      tester.view.physicalSize = const Size(1200, 2000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await pumpSamApp(
        tester,
        ProviderScope(
          overrides: [
            financeVmProvider.overrideWith(
              () => _FakeFinanceVm(() async => _twoGoalsState()),
            ),
          ],
          child: const GoalsArchipelagoScreen(),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 700));

      final scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
      expect(scaffold.extendBody, isTrue);
      expect(find.text('Archipiélago de Metas'), findsOneWidget);
      expect(
        find.text('Islas y destinos de tu travesía de ahorro'),
        findsOneWidget,
      );
      expect(find.bySemanticsLabel('Nueva Meta'), findsOneWidget);
      expect(find.text('Total Ahorrado'), findsOneWidget);
      expect(find.text('Metas Activas'), findsOneWidget);
      expect(find.text('Completadas'), findsOneWidget);
      expect(find.text('Bs. 1.100,00'), findsOneWidget);
      expect(find.text('En Alta Mar'), findsOneWidget);
      expect(find.text('En Puerto'), findsOneWidget);
      expect(find.text('Nautical Trip'), findsOneWidget);
      expect(find.byKey(const ValueKey('goal_card_1')), findsOneWidget);
      expect(find.text('60%'), findsWidgets);
      expect(find.text('Bs. 600,00 de Bs. 1.000,00'), findsOneWidget);
      expect(find.textContaining('Faltan Bs. 400,00'), findsOneWidget);
      expect(find.text('Bitácora del Cofre'), findsOneWidget);

      await tester.tap(find.text('En Puerto'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.byKey(const ValueKey('goal_card_2')), findsOneWidget);
      expect(find.text('Puerto Seguro'), findsOneWidget);
      expect(find.text('Nautical Trip'), findsNothing);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
    });

    testWidgets('shows Faro shimmer while loading', (tester) async {
      final completer = Completer<FinanceState>();
      await pumpSamApp(
        tester,
        ProviderScope(
          overrides: [
            financeVmProvider.overrideWith(
              () => _FakeFinanceVm(() => completer.future),
            ),
          ],
          child: const GoalsArchipelagoScreen(),
        ),
      );
      await tester.pump();

      expect(find.bySemanticsLabel('Cargando metas de ahorro'), findsOneWidget);
      expect(find.byType(FaroShimmerBlock), findsWidgets);

      completer.complete(
        FinanceState(
          balances: const Balance(
            id: 1,
            cashBalance: 0.0,
            cardBalance: 0.0,
          ),
          transactions: const <Transaction>[],
          categories: const <Category>[],
          goals: const <SavingsGoal>[],
          userProfile: null,
          isLoading: false,
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 700));

      expect(find.byType(FaroShimmerBlock), findsNothing);
      expect(find.text('No hay metas en alta mar'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
    });

    testWidgets('shows empty state per tab', (tester) async {
      final state = FinanceState(
        balances: const Balance(id: 1, cashBalance: 0.0, cardBalance: 0.0),
        transactions: const <Transaction>[],
        categories: const <Category>[],
        goals: const <SavingsGoal>[],
        userProfile: null,
        isLoading: false,
      );
      await pumpSamApp(
        tester,
        ProviderScope(
          overrides: [
            financeVmProvider.overrideWith(
              () => _FakeFinanceVm(() async => state),
            ),
          ],
          child: const GoalsArchipelagoScreen(),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 700));

      expect(find.text('No hay metas en alta mar'), findsOneWidget);
      await tester.tap(find.text('En Puerto'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('No hay metas en el puerto'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
    });

    testWidgets('shows Faro error and retries', (tester) async {
      final vm = _FakeFinanceVm(() async => throw StateError('db down'));
      await pumpSamApp(
        tester,
        ProviderScope(
          overrides: [
            financeVmProvider.overrideWith(() => vm),
          ],
          child: const GoalsArchipelagoScreen(),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      expect(
        find.text('No pudimos cargar tus metas de ahorro.'),
        findsOneWidget,
      );
      await tester.tap(find.text('Reintentar'));
      await tester.pump();
      expect(vm.refreshCalls, greaterThan(0));

      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
    });

    testWidgets('delete action asks for confirmation before removing goal',
        (tester) async {
      tester.view.physicalSize = const Size(1200, 2000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final vm = _FakeFinanceVm(() async => _twoGoalsState());
      await pumpSamApp(
        tester,
        ProviderScope(
          overrides: [
            financeVmProvider.overrideWith(() => vm),
          ],
          child: const GoalsArchipelagoScreen(),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 700));

      final deleteButton = find.byKey(const ValueKey('delete_goal_1'));
      expect(deleteButton, findsOneWidget);
      await tester.ensureVisible(deleteButton);
      await tester.tap(deleteButton);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.text('¿Eliminar Meta?'), findsOneWidget);
      expect(find.textContaining('Nautical Trip'), findsWidgets);

      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();
      expect(find.text('¿Eliminar Meta?'), findsNothing);
      expect(vm.deleteCalls, 0);

      await tester.tap(deleteButton);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      await tester.tap(find.text('Eliminar'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(vm.deleteCalls, 1);
      expect(vm.deletedGoalId, 1);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
    });
  });
}
