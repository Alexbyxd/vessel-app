import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show SystemUiOverlayStyle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:vessel_app/core/providers.dart';
import 'package:vessel_app/database/database.dart';
import 'package:vessel_app/features/dashboard/view/widgets/faro_loading.dart';
import 'package:vessel_app/features/finance/view/finance_screen.dart';
import 'package:vessel_app/features/finance/view/goals_archipelago_screen.dart';
import 'package:vessel_app/features/finance/view/transactions_bitacora_screen.dart';
import 'package:vessel_app/features/finance/viewmodel/finance_vm.dart';
import 'package:vessel_app/shared/avatar/faro_avatar.dart';
import 'package:vessel_app/shared/ui/app_system_ui.dart';

import '../../helpers/pump_app.dart';

class _FakeFinanceVm extends FinanceVm {
  _FakeFinanceVm(this.onBuild);

  final Future<FinanceState> Function() onBuild;
  int buildCalls = 0;
  int refreshCalls = 0;

  @override
  Future<FinanceState> build() {
    buildCalls++;
    return onBuild();
  }

  @override
  Future<void> refresh() async {
    refreshCalls++;
  }
}

Future<void> _pumpFinance(
  WidgetTester tester, {
  FinanceState? state,
  _FakeFinanceVm? vm,
  AppDatabase? database,
  bool disableAnimations = false,
}) async {
  final effectiveVm = vm ?? _FakeFinanceVm(() async => state!);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        if (database != null) dbProvider.overrideWithValue(database),
        financeVmProvider.overrideWith(() => effectiveVm),
      ],
      child: samAppWrapper(
        const FinanceScreen(),
        disableAnimations: disableAnimations,
      ),
    ),
  );
}

String _expectedEyebrow() {
  const weekdays = <String>[
    'LUNES',
    'MARTES',
    'MIÉRCOLES',
    'JUEVES',
    'VIERNES',
    'SÁBADO',
    'DOMINGO',
  ];
  const months = <String>[
    'ENERO',
    'FEBRERO',
    'MARZO',
    'ABRIL',
    'MAYO',
    'JUNIO',
    'JULIO',
    'AGOSTO',
    'SEPTIEMBRE',
    'OCTUBRE',
    'NOVIEMBRE',
    'DICIEMBRE',
  ];
  final now = DateTime.now();
  return '${weekdays[now.weekday - 1]} · ${now.day} DE ${months[now.month - 1]}';
}

FinanceState _richState() {
  final reference = DateTime(2026, 12, 20, 15, 0);
  final today = DateTime(2026, 12, 20);
  return FinanceState(
    now: reference,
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
        categoryId: 3,
        amount: 650.0,
        type: 'income',
        paymentMethod: 'card',
        description: 'Sueldo quincenal',
        timestamp: today.add(const Duration(hours: 9, minutes: 5)),
      ),
      Transaction(
        id: 3,
        categoryId: 1,
        amount: 50.0,
        type: 'expense',
        paymentMethod: 'cash',
        description: 'Cena noviembre',
        timestamp: DateTime(2026, 11, 15, 20, 0),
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
        name: 'Transporte',
        type: 'expense',
        icon: 'transport',
        color: 0xFF2A6767,
      ),
      Category(
        id: 3,
        name: 'Salario',
        type: 'income',
        icon: 'salary',
        color: 0xFF7FBBBA,
      ),
    ],
    goals: <SavingsGoal>[
      SavingsGoal(
        id: 1,
        name: 'Fondo de emergencia',
        targetAmount: 2000.0,
        savedAmount: 1200.0,
        targetDate: DateTime(2027, 1, 19),
      ),
    ],
    userProfile: UserProfile(
      id: 1,
      fullName: 'Capitán',
      age: 40,
      birthday: DateTime(1985, 1, 1),
    ),
    isLoading: false,
  );
}

FinanceState _emptyState() {
  return FinanceState(
    now: DateTime(2026, 12, 20, 15, 0),
    balances: const Balance(
      id: 1,
      cashBalance: 0.0,
      cardBalance: 0.0,
      stormLimit: 1000.0,
    ),
    transactions: const <Transaction>[],
    categories: const <Category>[],
    goals: const <SavingsGoal>[],
    userProfile: null,
    isLoading: false,
  );
}

void main() {
  group('FinanceScreen Faro composition', () {
    testWidgets(
        'renders masthead, hero, Paz Mental, spotlight goal, categories ranking, quick actions, movements and Captain lighthouse',
        (tester) async {
      await _pumpFinance(tester, state: _richState());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1400));

      // Edge-to-edge contract.
      final scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
      expect(scaffold.extendBody, isTrue);
      final region = tester.widget<AnnotatedRegion<SystemUiOverlayStyle>>(
        find.byType(AnnotatedRegion<SystemUiOverlayStyle>).first,
      );
      expect(region.value, AppSystemUi.of(Brightness.light));

      // Masthead: avatar, title, greeting, date eyebrow, glass add button.
      expect(find.text('Finanzas'), findsOneWidget);
      final avatar = tester.widget<FaroAvatar>(find.byType(FaroAvatar));
      expect(avatar.size, 46);
      expect(avatar.outfit.bodyId, 'body_fem');
      final eyebrow = tester.widget<Text>(
        find.byKey(const ValueKey('finance_date_eyebrow')),
      );
      expect(eyebrow.data, _expectedEyebrow());
      final greeting = tester.widget<Text>(
        find.byKey(const ValueKey('finance_greeting')),
      );
      expect(greeting.data, contains('Capitán'));
      expect(greeting.data, startsWith('Buen'));
      expect(
        find.byKey(const ValueKey('add_transaction_button')),
        findsOneWidget,
      );

      // Search pill with decorative mic.
      expect(find.byKey(const ValueKey('finance_search_field')), findsOneWidget);
      expect(find.byKey(const ValueKey('finance_mic_button')), findsOneWidget);

      // Tabs.
      expect(find.text('Transacciones'), findsOneWidget);
      expect(find.text('Metas de Ahorro'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('finance_tab_transactions')),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('finance_tab_goals')), findsOneWidget);

      // Hero balance: total, variation chip, 7-day bars, split and limit ring.
      expect(find.text('SALDO TOTAL'), findsOneWidget);
      expect(find.byKey(const ValueKey('finance_total_balance')), findsOneWidget);
      expect(find.text('2.140,50'), findsOneWidget);
      expect(find.textContaining('+Bs. 35,00'), findsOneWidget);
      expect(find.textContaining('70,0 %'), findsOneWidget);
      expect(find.byKey(const ValueKey('finance_week_bars')), findsOneWidget);
      expect(find.text('Efectivo'), findsWidgets);
      expect(find.text('Tarjeta'), findsWidgets);
      expect(find.text('Bs. 1.240,00'), findsOneWidget);
      expect(find.text('Bs. 900,50'), findsOneWidget);
      expect(find.textContaining('% del límite mensual'), findsOneWidget);
      expect(find.text('Ingresos'), findsOneWidget);
      expect(find.text('Gastos'), findsOneWidget);

      // Paz Mental + monthly limit.
      expect(find.text('Paz Mental'), findsOneWidget);
      expect(find.text('Al día'), findsOneWidget);
      expect(find.text('Bs. 85,00 de Bs. 2.500,00'), findsOneWidget);
      expect(find.byKey(const ValueKey('finance_limit_progress')), findsOneWidget);
      expect(find.text('Ajustar límite'), findsOneWidget);

      // Spotlight goal.
      expect(find.textContaining('Metas de ahorro'), findsOneWidget);
      expect(find.text('Fondo de emergencia'), findsOneWidget);
      expect(find.text('60%'), findsOneWidget);
      expect(find.text('Bs. 1.200,00 de Bs. 2.000,00'), findsOneWidget);
      expect(find.text('Asignar fondos'), findsOneWidget);
      expect(find.text('Archipiélago'), findsOneWidget);

      // Categories ranking card.
      expect(find.text('Categorías'), findsOneWidget);
      expect(find.text('2 categorías de gasto · 1 de ingreso'), findsOneWidget);
      expect(find.text('Comida'), findsWidgets);
      expect(find.text('1 movimiento'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('finance_categories_card')),
          matching: find.text('Bs. 85,00'),
        ),
        findsOneWidget,
      );

      // Quick actions (no FAB).
      expect(find.text('Transacción'), findsOneWidget);
      expect(find.text('Categoría'), findsWidgets);
      expect(find.text('Transferir'), findsOneWidget);
      expect(find.text('Ajustar Saldo'), findsOneWidget);

      // Recent movements grouped by day with chips and signed rows.
      expect(find.text('Movimientos recientes'), findsOneWidget);
      expect(find.text('Ver bitácora'), findsOneWidget);
      expect(find.text('Hoy'), findsOneWidget);
      expect(find.text('Almuerzo'), findsOneWidget);
      expect(find.text('Sueldo quincenal'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('movement_1')),
          matching: find.text('−Bs. 85,00'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('movement_2')),
          matching: find.text('+Bs. 650,00'),
        ),
        findsOneWidget,
      );
      expect(find.text('+Bs. 650,00'), findsWidgets);
      expect(find.byKey(const ValueKey('day_chip_expense_0')), findsOneWidget);

      // Captain lighthouse card.
      expect(find.text('El Faro del Capitán'), findsOneWidget);
      expect(find.text('Marea al 3% del límite'), findsOneWidget);
      expect(find.text('Gastado'), findsOneWidget);
      expect(find.text('Límite'), findsOneWidget);
      expect(find.text('Quedan'), findsOneWidget);
      expect(find.text('Asegurar Ahorro'), findsOneWidget);
      expect(find.text('Ajustar Velas'), findsOneWidget);
    });

    testWidgets('shows empty states for transactions, categories and goals',
        (tester) async {
      await _pumpFinance(tester, state: _emptyState());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1200));

      expect(find.text('Aún no hay transacciones.'), findsOneWidget);
      expect(find.text('Sin categorías aún'), findsOneWidget);
      expect(find.text('Creá tu primera meta de ahorro'), findsOneWidget);
      final greeting = tester.widget<Text>(
        find.byKey(const ValueKey('finance_greeting')),
      );
      expect(greeting.data, contains('Capitán'));

      await tester.tap(find.byKey(const ValueKey('finance_tab_goals')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.text('No tenés metas de ahorro aún.'), findsOneWidget);
      expect(find.text('Nueva Meta'), findsOneWidget);
    });

    testWidgets('shows Faro shimmer loading state', (tester) async {
      final completer = Completer<FinanceState>();
      final vm = _FakeFinanceVm(() => completer.future);
      await _pumpFinance(tester, vm: vm);
      await tester.pump();

      expect(find.byType(FaroShimmerBlock), findsWidgets);
      expect(find.text('Cargando finanzas'), findsOneWidget);

      completer.complete(_richState());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1200));
      expect(find.byType(FaroShimmerBlock), findsNothing);
      expect(find.text('Finanzas'), findsOneWidget);
    });

    testWidgets('shows Faro error view and retries', (tester) async {
      final vm = _FakeFinanceVm(() async => throw StateError('db down'));
      await _pumpFinance(tester, vm: vm);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.byType(FaroErrorView), findsOneWidget);
      expect(
        find.textContaining('No pudimos cargar tus finanzas.'),
        findsOneWidget,
      );
      expect(find.text('Reintentar'), findsOneWidget);
      await tester.tap(find.text('Reintentar'));
      await tester.pump();
      expect(vm.refreshCalls, greaterThan(0));
    });

    testWidgets('renders final state immediately with reduced motion',
        (tester) async {
      await _pumpFinance(
        tester,
        state: _richState(),
        disableAnimations: true,
      );
      await tester.pump();
      await tester.pump();

      expect(find.text('Finanzas'), findsOneWidget);
      expect(find.text('2.140,50'), findsOneWidget);
      expect(find.text('Almuerzo'), findsOneWidget);
      expect(find.text('60%'), findsOneWidget);
      expect(find.text('Ajustar límite'), findsOneWidget);
    });

    testWidgets('filters movements by description/category and clears search',
        (tester) async {
      await _pumpFinance(tester, state: _richState());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1400));

      await tester.enterText(
        find.byKey(const ValueKey('finance_search_field')),
        'almuerzo',
      );
      await tester.pump();
      expect(find.byKey(const ValueKey('movement_1')), findsOneWidget);
      expect(find.byKey(const ValueKey('movement_2')), findsNothing);

      await tester.tap(find.byKey(const ValueKey('finance_search_clear')));
      await tester.pump();
      expect(find.byKey(const ValueKey('movement_1')), findsOneWidget);
      expect(find.byKey(const ValueKey('movement_2')), findsOneWidget);
    });
  });

  group('FinanceScreen interactions and modals', () {
    late AppDatabase db;

    setUp(() {
      db = AppDatabase(NativeDatabase.memory());
    });

    tearDown(() async {
      await db.close();
    });

    testWidgets('creates a transaction from the Faro sheet and shows celebration',
        (tester) async {
      await db.into(db.balances).insert(
            BalancesCompanion.insert(
              id: const Value(1),
              cashBalance: const Value(500.0),
              cardBalance: const Value(200.0),
              stormLimit: const Value(1000.0),
            ),
          );
      final catId = await db.into(db.categories).insert(
            CategoriesCompanion.insert(
              name: 'Comida',
              type: 'expense',
              icon: const Value('food'),
              color: const Value(0xFF9C3F59),
            ),
          );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [dbProvider.overrideWithValue(db)],
          child: samAppWrapper(const FinanceScreen()),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1200));

      await tester.tap(find.byKey(const ValueKey('add_transaction_button')));
      await tester.pumpAndSettle();

      expect(find.text('Nueva Transacción'), findsOneWidget);
      expect(find.text('Gasto'), findsWidgets);
      expect(find.text('Ingreso'), findsWidgets);
      expect(find.text('Efectivo'), findsWidgets);
      expect(find.text('Tarjeta'), findsWidgets);
      expect(find.text('Comida'), findsWidgets);
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('bubble_button')),
          matching: find.text('Agregar Transacción'),
        ),
        findsOneWidget,
      );

      await tester.enterText(
        find.byKey(const ValueKey('tx_amount_field')),
        '45',
      );
      await tester.enterText(
        find.byKey(const ValueKey('tx_description_field')),
        'Café',
      );
      await tester.pump();
      await tester.ensureVisible(find.byKey(const ValueKey('bubble_button')));
      await tester.tap(find.byKey(const ValueKey('bubble_button')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 900));

      expect(
        find.byKey(const ValueKey('finance_celebration')),
        findsOneWidget,
      );
      expect(find.text('¡Gasto Registrado!'), findsOneWidget);
      expect(find.text('Bitácora financiera actualizada'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('finance_celebration')),
          matching: find.text('Bs. 45,00'),
        ),
        findsOneWidget,
      );

      final stored = await db.transactionDao.getTransactions();
      expect(stored, hasLength(1));
      expect(stored.first.categoryId, catId);
      expect(stored.first.amount, 45.0);

      await tester.pump(const Duration(seconds: 3));
      expect(
        find.byKey(const ValueKey('finance_celebration')),
        findsNothing,
      );
      expect(find.text('Café'), findsOneWidget);
    });

    testWidgets('opens tide detail from hero and toggles 3/6 months',
        (tester) async {
      await _pumpFinance(tester, state: _richState());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1400));

      await tester.ensureVisible(
        find.byKey(const ValueKey('finance_income_flow')),
      );
      await tester.tap(find.byKey(const ValueKey('finance_income_flow')));
      await tester.pumpAndSettle();

      expect(find.text('Ingresos'), findsWidgets);
      expect(find.text('Este mes'), findsOneWidget);
      expect(find.text('Mes anterior'), findsOneWidget);
      expect(find.text('Diferencia'), findsOneWidget);
      expect(find.text('Top categorías'), findsOneWidget);
      expect(find.text('3 meses'), findsOneWidget);
      expect(find.text('6 meses'), findsOneWidget);

      await tester.tap(find.text('6 meses'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byKey(const ValueKey('tide_chart')), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('finance_sheet_close')));
      await tester.pumpAndSettle();
    });

    testWidgets('keeps sheet validations intact', (tester) async {
      await _pumpFinance(tester, state: _richState());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1400));

      // Allocate above remaining deficit.
      await tester.ensureVisible(find.text('Asignar fondos'));
      await tester.tap(find.text('Asignar fondos'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.byKey(const ValueKey('allocate_amount_field')),
      );
      await tester.enterText(
        find.byKey(const ValueKey('allocate_amount_field')),
        '9999',
      );
      await tester.ensureVisible(
        find.byKey(const ValueKey('allocate_submit_button')),
      );
      await tester.tap(find.byKey(const ValueKey('allocate_submit_button')));
      await tester.pump();
      expect(
        find.textContaining('No podés asignar más de lo requerido'),
        findsOneWidget,
      );
      await tester.ensureVisible(find.text('Cancelar'));
      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();

      // Transfer above available cash.
      await tester.ensureVisible(find.byKey(const ValueKey('quick_transfer')));
      await tester.tap(find.byKey(const ValueKey('quick_transfer')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.byKey(const ValueKey('transfer_amount_field')),
      );
      await tester.enterText(
        find.byKey(const ValueKey('transfer_amount_field')),
        '99999',
      );
      await tester.ensureVisible(
        find.byKey(const ValueKey('transfer_submit_button')),
      );
      await tester.tap(find.byKey(const ValueKey('transfer_submit_button')));
      await tester.pump();
      expect(find.textContaining('Saldo insuficiente en Efectivo'), findsOneWidget);
      await tester.ensureVisible(find.text('Cancelar'));
      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();

      // Adjust negative balance.
      await tester.ensureVisible(find.byKey(const ValueKey('quick_adjust')));
      await tester.tap(find.byKey(const ValueKey('quick_adjust')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.byKey(const ValueKey('adjust_cash_field')),
      );
      await tester.enterText(
        find.byKey(const ValueKey('adjust_cash_field')),
        '-5',
      );
      await tester.ensureVisible(
        find.byKey(const ValueKey('adjust_submit_button')),
      );
      await tester.tap(find.byKey(const ValueKey('adjust_submit_button')));
      await tester.pump();
      expect(
        find.text('Ingresá montos válidos mayores o iguales a 0.'),
        findsOneWidget,
      );
      await tester.ensureVisible(find.text('Cancelar'));
      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();

      // Negative storm limit.
      await tester.ensureVisible(find.text('Ajustar límite'));
      await tester.tap(find.text('Ajustar límite'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.byKey(const ValueKey('storm_limit_field')),
      );
      await tester.enterText(
        find.byKey(const ValueKey('storm_limit_field')),
        '-1',
      );
      await tester.ensureVisible(
        find.byKey(const ValueKey('storm_limit_submit')),
      );
      await tester.tap(find.byKey(const ValueKey('storm_limit_submit')));
      await tester.pump();
      expect(find.text('Debe ser un número válido >= 0'), findsOneWidget);
      await tester.ensureVisible(find.text('Cancelar'));
      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();
    });

    testWidgets('creates a category from the Faro sheet', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [dbProvider.overrideWithValue(db)],
          child: samAppWrapper(const FinanceScreen()),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1000));

      await tester.ensureVisible(find.byKey(const ValueKey('quick_category')));
      await tester.tap(find.byKey(const ValueKey('quick_category')));
      await tester.pumpAndSettle();

      await tester.ensureVisible(
        find.byKey(const ValueKey('category_submit_button')),
      );
      await tester.tap(find.byKey(const ValueKey('category_submit_button')));
      await tester.pump();
      expect(find.text('El nombre es requerido'), findsOneWidget);

      await tester.ensureVisible(
        find.byKey(const ValueKey('category_name_field')),
      );
      await tester.enterText(
        find.byKey(const ValueKey('category_name_field')),
        'Mascotas',
      );
      await tester.ensureVisible(
        find.byKey(const ValueKey('category_color_Rosa')),
      );
      await tester.tap(find.byKey(const ValueKey('category_color_Rosa')));
      await tester.ensureVisible(
        find.byKey(const ValueKey('category_submit_button')),
      );
      await tester.tap(find.byKey(const ValueKey('category_submit_button')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));

      final stored = await db.categoryDao.getCategories();
      expect(stored.any((c) => c.name == 'Mascotas'), isTrue);
    });

    testWidgets('opens Faro delete goal dialog', (tester) async {
      await _pumpFinance(tester, state: _richState());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1400));

      await tester.ensureVisible(
        find.byKey(const ValueKey('finance_tab_goals')),
      );
      await tester.tap(find.byKey(const ValueKey('finance_tab_goals')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 700));

      await tester.ensureVisible(find.byKey(const ValueKey('delete_goal_1')));
      await tester.tap(find.byKey(const ValueKey('delete_goal_1')));
      await tester.pumpAndSettle();

      expect(find.text('¿Eliminar Meta?'), findsOneWidget);
      expect(
        find.textContaining('Se devolverán Bs. 1.200,00'),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const ValueKey('delete_goal_cancel')));
      await tester.pumpAndSettle();
      expect(find.text('¿Eliminar Meta?'), findsNothing);
    });

    testWidgets('opens quick-action sheets, limit, savings sheets and navigates',
        (tester) async {
      await _pumpFinance(tester, state: _richState());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1400));

      // Transfer sheet.
      await tester.ensureVisible(find.byKey(const ValueKey('quick_transfer')));
      await tester.tap(find.byKey(const ValueKey('quick_transfer')));
      await tester.pumpAndSettle();
      expect(find.text('Transferir Fondos'), findsOneWidget);
      expect(find.text('Cancelar'), findsOneWidget);
      await tester.ensureVisible(find.text('Cancelar'));
      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();

      // Adjust balances sheet.
      await tester.ensureVisible(find.byKey(const ValueKey('quick_adjust')));
      await tester.tap(find.byKey(const ValueKey('quick_adjust')));
      await tester.pumpAndSettle();
      expect(find.text('Ajustar Saldos'), findsOneWidget);
      expect(find.text('Guardar'), findsOneWidget);
      await tester.ensureVisible(find.text('Cancelar'));
      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();

      // New category sheet.
      await tester.ensureVisible(find.byKey(const ValueKey('quick_category')));
      await tester.tap(find.byKey(const ValueKey('quick_category')));
      await tester.pumpAndSettle();
      expect(find.text('Nueva Categoría'), findsOneWidget);
      expect(find.text('Agregar Categoría'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('finance_sheet_close')));
      await tester.pumpAndSettle();

      // Storm limit sheet.
      await tester.ensureVisible(find.text('Ajustar límite'));
      await tester.tap(find.text('Ajustar límite'));
      await tester.pumpAndSettle();
      expect(find.text('Límite de la Tormenta'), findsOneWidget);
      expect(find.text('Guardar Límite'), findsOneWidget);
      await tester.ensureVisible(find.text('Cancelar'));
      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();

      // Allocate funds sheet from spotlight.
      await tester.ensureVisible(find.text('Asignar fondos'));
      await tester.tap(find.text('Asignar fondos'));
      await tester.pumpAndSettle();
      expect(find.text('Asignar a Fondo de emergencia'), findsOneWidget);
      await tester.ensureVisible(find.text('Cancelar'));
      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();

      // Goals tab: new goal sheet and withdraw sheet.
      await tester.ensureVisible(
        find.byKey(const ValueKey('finance_tab_goals')),
      );
      await tester.tap(find.byKey(const ValueKey('finance_tab_goals')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.text('Nueva Meta'), findsOneWidget);

      await tester.tap(find.text('Nueva Meta'));
      await tester.pumpAndSettle();
      expect(find.text('Nueva Meta de Ahorro'), findsOneWidget);
      expect(find.text('Crear Meta'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('finance_sheet_close')));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.byKey(const ValueKey('withdraw_goal_1')));
      await tester.tap(find.byKey(const ValueKey('withdraw_goal_1')));
      await tester.pumpAndSettle();
      expect(find.text('Retirar de Fondo de emergencia'), findsOneWidget);
      await tester.ensureVisible(find.text('Cancelar'));
      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();

      // Back to transactions tab and navigate to Bitácora.
      await tester.ensureVisible(
        find.byKey(const ValueKey('finance_tab_transactions')),
      );
      await tester.tap(find.byKey(const ValueKey('finance_tab_transactions')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));

      await tester.ensureVisible(find.byKey(const Key('ver_bitacora_btn')));
      await tester.tap(find.byKey(const Key('ver_bitacora_btn')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.byType(TransactionsBitacoraScreen), findsOneWidget);

      Navigator.of(tester.element(find.byType(TransactionsBitacoraScreen))).pop();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));

      // Navigate to Archipiélago from spotlight.
      await tester.ensureVisible(find.text('Archipiélago'));
      await tester.tap(find.text('Archipiélago'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.byType(GoalsArchipelagoScreen), findsOneWidget);
    });
  });
}
