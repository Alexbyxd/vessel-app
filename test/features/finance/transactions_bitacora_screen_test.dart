import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vessel_app/database/database.dart';
import 'package:vessel_app/features/dashboard/view/widgets/faro_loading.dart';
import 'package:vessel_app/features/finance/view/transactions_bitacora_screen.dart';
import 'package:vessel_app/features/finance/view/widgets/faro_finance_primitives.dart';
import 'package:vessel_app/features/finance/viewmodel/finance_vm.dart';

import '../../helpers/pump_app.dart';

class _FakeFinanceVm extends FinanceVm {
  _FakeFinanceVm(this.onBuild);

  final Future<FinanceState> Function() onBuild;
  int refreshCalls = 0;

  @override
  Future<FinanceState> build() => onBuild();

  @override
  Future<void> refresh() async {
    refreshCalls++;
  }
}

Future<void> _pumpBitacora(
  WidgetTester tester, {
  FinanceState? state,
  _FakeFinanceVm? vm,
}) async {
  final effectiveVm = vm ?? _FakeFinanceVm(() async => state!);
  await pumpSamApp(
    tester,
    ProviderScope(
      overrides: [
        financeVmProvider.overrideWith(() => effectiveVm),
      ],
      child: const TransactionsBitacoraScreen(),
    ),
  );
}

FinanceState _richState() {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  return FinanceState(
    balances: const Balance(
      id: 1,
      cashBalance: 1240.0,
      cardBalance: 900.5,
      stormLimit: 2500.0,
    ),
    transactions: <Transaction>[
      Transaction(
        id: 1,
        categoryId: 1,
        amount: 85.0,
        type: 'expense',
        paymentMethod: 'cash',
        description: 'Almuerzo',
        timestamp: today.add(const Duration(hours: 12, minutes: 40)),
      ),
      Transaction(
        id: 2,
        categoryId: 2,
        amount: 650.0,
        type: 'income',
        paymentMethod: 'card',
        description: 'Sueldo quincenal',
        timestamp: today.add(const Duration(hours: 9)),
      ),
    ],
    categories: const <Category>[
      Category(
        id: 1,
        name: 'Comida',
        type: 'expense',
        icon: 'food',
        color: 0xFF9C3F59,
      ),
      Category(
        id: 2,
        name: 'Salario',
        type: 'income',
        icon: 'salary',
        color: 0xFF2A6767,
      ),
    ],
    goals: const <SavingsGoal>[],
    userProfile: null,
    isLoading: false,
  );
}

void main() {
  group('TransactionsBitacoraScreen', () {
    testWidgets(
        'renders Faro header, summary, daily totals, rows and type filters',
        (tester) async {
      tester.view.physicalSize = const Size(1200, 2000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await _pumpBitacora(tester, state: _richState());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 700));

      final scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
      expect(scaffold.extendBody, isTrue);

      // Header.
      expect(find.text('Bitácora de Transacciones'), findsOneWidget);
      expect(
        find.text('Historial completo de tu navegación financiera'),
        findsOneWidget,
      );

      // Summary cards.
      expect(find.text('Ingresos'), findsWidgets);
      expect(find.text('Gastos'), findsWidgets);
      expect(find.text('Neto'), findsOneWidget);
      expect(find.text('+Bs. 565,00'), findsOneWidget);

      // Day header with totals.
      expect(find.text('Hoy'), findsOneWidget);
      expect(find.text('+Bs. 650,00'), findsWidgets);
      expect(find.text('−Bs. 85,00'), findsWidgets);

      // Faro movement rows.
      expect(find.byType(FaroFinanceMovementRow), findsNWidgets(2));
      final expenseRow = find.byKey(const ValueKey('movement_1'));
      expect(expenseRow, findsOneWidget);
      expect(
        find.descendant(of: expenseRow, matching: find.text('Almuerzo')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: expenseRow,
          matching: find.text('Comida · 12:40'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(of: expenseRow, matching: find.text('Efectivo')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: expenseRow,
          matching: find.text('−Bs. 85,00'),
        ),
        findsOneWidget,
      );

      final incomeRow = find.byKey(const ValueKey('movement_2'));
      expect(incomeRow, findsOneWidget);
      expect(
        find.descendant(of: incomeRow, matching: find.text('Tarjeta')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: incomeRow,
          matching: find.text('Salario · 09:00'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: incomeRow,
          matching: find.text('+Bs. 650,00'),
        ),
        findsOneWidget,
      );

      // Filters.
      expect(find.text('Todos'), findsOneWidget);
      expect(find.text('Todas'), findsOneWidget);
      expect(find.text('Filtrar por fecha'), findsOneWidget);

      await tester.ensureVisible(
        find.byKey(const ValueKey('bitacora_type_expense')),
      );
      await tester.tap(find.byKey(const ValueKey('bitacora_type_expense')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Almuerzo'), findsOneWidget);
      expect(find.text('Sueldo quincenal'), findsNothing);

      await tester.ensureVisible(
        find.byKey(const ValueKey('bitacora_type_all')),
      );
      await tester.tap(find.byKey(const ValueKey('bitacora_type_all')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Sueldo quincenal'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
    });

    testWidgets('shows Mar en Calma empty state and clears filters',
        (tester) async {
      tester.view.physicalSize = const Size(1200, 2000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await _pumpBitacora(tester, state: _richState());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 700));

      await tester.ensureVisible(
        find.byKey(const ValueKey('bitacora_type_expense')),
      );
      await tester.tap(find.byKey(const ValueKey('bitacora_type_expense')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      await tester.ensureVisible(
        find.byKey(const ValueKey('bitacora_category_2')),
      );
      await tester.tap(find.byKey(const ValueKey('bitacora_category_2')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.text('Mar en Calma'), findsOneWidget);
      expect(
        find.text(
          'No se encontraron transacciones con los filtros seleccionados.',
        ),
        findsOneWidget,
      );
      expect(find.byType(FaroFinanceMovementRow), findsNothing);
      expect(find.text('Limpiar filtros'), findsOneWidget);

      await tester.ensureVisible(find.text('Limpiar filtros'));
      await tester.tap(find.text('Limpiar filtros'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.byType(FaroFinanceMovementRow), findsNWidgets(2));
      expect(find.text('Almuerzo'), findsOneWidget);
      expect(find.text('Sueldo quincenal'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
    });

    testWidgets('shows empty state when there are no transactions at all',
        (tester) async {
      final state = FinanceState(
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
      );
      await _pumpBitacora(tester, state: state);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 700));

      expect(find.text('Mar en Calma'), findsOneWidget);
      expect(
        find.text(
          'No se encontraron transacciones con los filtros seleccionados.',
        ),
        findsOneWidget,
      );
      expect(find.byType(FaroFinanceMovementRow), findsNothing);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
    });

    testWidgets('shows Faro shimmer while loading', (tester) async {
      final completer = Completer<FinanceState>();
      final vm = _FakeFinanceVm(() => completer.future);
      await _pumpBitacora(tester, vm: vm);
      await tester.pump();

      expect(
        find.bySemanticsLabel('Cargando bitácora de transacciones'),
        findsOneWidget,
      );
      expect(find.byType(FaroShimmerBlock), findsWidgets);

      completer.complete(_richState());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 700));

      expect(find.byType(FaroShimmerBlock), findsNothing);
      expect(find.text('Almuerzo'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
    });

    testWidgets('shows Faro error and retries', (tester) async {
      final vm = _FakeFinanceVm(() async => throw StateError('db down'));
      await _pumpBitacora(tester, vm: vm);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.text('No pudimos cargar tu bitácora.'), findsOneWidget);
      await tester.tap(find.text('Reintentar'));
      await tester.pump();
      expect(vm.refreshCalls, greaterThan(0));

      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
    });

    testWidgets('applies a date range and clears the active range chip',
        (tester) async {
      tester.view.physicalSize = const Size(1200, 2000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final base = _richState();
      final state = base.copyWith(
        transactions: <Transaction>[
          ...base.transactions,
          Transaction(
            id: 3,
            categoryId: 1,
            amount: 40.0,
            type: 'expense',
            paymentMethod: 'cash',
            description: 'Cena de ayer',
            timestamp: today
                .subtract(const Duration(days: 1))
                .add(const Duration(hours: 20)),
          ),
        ],
      );
      await _pumpBitacora(tester, state: state);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 700));

      expect(find.text('Cena de ayer'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('bitacora_date_filter')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.byType(DateRangePickerDialog), findsOneWidget);

      const months = <String>[
        'enero',
        'febrero',
        'marzo',
        'abril',
        'mayo',
        'junio',
        'julio',
        'agosto',
        'septiembre',
        'octubre',
        'noviembre',
        'diciembre',
      ];
      final startDay = today.day >= 4 ? today.day - 3 : today.day + 1;
      final endDay = startDay + 1;
      Finder dayCell(int day) => find.byWidgetPredicate((widget) {
            if (widget is! Semantics) return false;
            final label = widget.properties.label ?? '';
            return label.startsWith('$day, ') &&
                label.contains(
                  '$day de ${months[today.month - 1]} de ${today.year}',
                );
          });
      expect(dayCell(startDay), findsOneWidget);
      await tester.tap(dayCell(startDay));
      await tester.pump();
      expect(dayCell(endDay), findsOneWidget);
      await tester.tap(dayCell(endDay));
      await tester.pump();

      await tester.tap(find.text('Aplicar rango'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      final rangeLabel =
          '$startDay/${today.month}/${today.year} - '
          '$endDay/${today.month}/${today.year}';
      expect(find.text(rangeLabel), findsOneWidget);
      expect(find.byKey(const ValueKey('bitacora_date_clear')), findsOneWidget);
      expect(find.text('Cena de ayer'), findsNothing);
      expect(find.text('Almuerzo'), findsNothing);
      expect(find.text('Mar en Calma'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('bitacora_date_clear')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.text(rangeLabel), findsNothing);
      expect(find.text('Cena de ayer'), findsOneWidget);
      expect(find.text('Almuerzo'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
    });

    testWidgets('tapping a movement opens the Faro detail modal',
        (tester) async {
      tester.view.physicalSize = const Size(1200, 2000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await _pumpBitacora(tester, state: _richState());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 700));

      final row = find.byKey(const ValueKey('movement_1'));
      await tester.ensureVisible(row);
      await tester.tap(row);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));

      expect(
        find.byKey(const ValueKey('transaction_detail_sheet')),
        findsOneWidget,
      );
      expect(find.text('Detalle de transacción'), findsOneWidget);
      expect(find.text('Almuerzo'), findsWidgets);
      expect(find.text('12:40'), findsOneWidget);
      expect(find.text('−Bs. 85,00'), findsWidgets);

      await tester.tap(find.byKey(const ValueKey('transaction_detail_close')));
      await tester.pump();
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('transaction_detail_sheet')),
        findsNothing,
      );

      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
    });

    testWidgets('pull to refresh triggers the finance notifier refresh',
        (tester) async {
      tester.view.physicalSize = const Size(430, 932);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final vm = _FakeFinanceVm(() async => _richState());
      await _pumpBitacora(tester, vm: vm);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 700));

      await tester.drag(
        find.byType(ListView).first,
        const Offset(0, 500),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();

      expect(vm.refreshCalls, greaterThan(0));

      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
    });
  });
}
