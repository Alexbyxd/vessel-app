import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:vessel_app/core/providers.dart';
import 'package:vessel_app/database/database.dart';
import 'package:vessel_app/features/dashboard/view/dashboard_screen.dart';
import 'package:vessel_app/features/dashboard/viewmodel/dashboard_vm.dart';
import 'package:vessel_app/shared/avatar/faro_avatar.dart';
import 'package:vessel_app/shared/ui/faro_tokens.dart';

import '../../helpers/pump_app.dart';

const _defaultWeekSpending = <double>[10, 20, 30, 50, 40, 20, 0];
const _defaultMonthSpending = <double>[100, 40, 60, 20, 0];
const _defaultWeekMoods = <String?>[
  'calm',
  'happy',
  'neutral',
  'stressed',
  null,
  null,
  'calm',
];

List<Activity> _defaultActivities() => <Activity>[
      Activity(
        id: 1,
        title: 'Reunión de equipo',
        activityTime: DateTime(2026, 1, 1, 9, 0),
        isCompleted: true,
      ),
      Activity(
        id: 2,
        title: 'Examen de Cálculo',
        activityTime: DateTime(2026, 1, 1, 14, 30),
        isCompleted: false,
      ),
    ];

DashboardState _state({
  double pazMentalScore = 78,
  double todaySpending = 125,
  double monthlySpending = 420,
  double monthlyBudgetLimit = 1000,
  int activeFocusSessionsCount = 3,
  int completedFocusSessionsCount = 2,
  int totalFocusMinutesToday = 90,
  String latestMood = 'calm',
  DiaryEntry? latestDiaryEntry,
  int monthlyDiaryCount = 4,
  int todayActivitiesCount = 2,
  int completedActivitiesCount = 1,
  List<Transaction> todayTransactions = const <Transaction>[],
  List<Activity>? todayActivities,
  FocusSession? lastSession,
  UserProfile? userProfile,
  bool isLoading = false,
  List<double> weekSpending = _defaultWeekSpending,
  double weekPreviousTotal = 130,
  List<double> monthSpendingByWeek = _defaultMonthSpending,
  double monthPreviousTotal = 190,
  double weekCashShare = 0.68,
  double weekCardShare = 0.32,
  List<String?> weekMoods = _defaultWeekMoods,
}) {
  return DashboardState(
    pazMentalScore: pazMentalScore,
    todaySpending: todaySpending,
    monthlySpending: monthlySpending,
    monthlyBudgetLimit: monthlyBudgetLimit,
    activeFocusSessionsCount: activeFocusSessionsCount,
    completedFocusSessionsCount: completedFocusSessionsCount,
    totalFocusMinutesToday: totalFocusMinutesToday,
    latestMood: latestMood,
    latestDiaryEntry: latestDiaryEntry,
    monthlyDiaryCount: monthlyDiaryCount,
    todayActivitiesCount: todayActivitiesCount,
    completedActivitiesCount: completedActivitiesCount,
    todayTransactions: todayTransactions,
    todayActivities: todayActivities ?? _defaultActivities(),
    lastSession: lastSession,
    userProfile: userProfile ??
        UserProfile(
          id: 1,
          fullName: 'Alex Vance',
          age: 28,
          birthday: DateTime(1996, 5, 20),
        ),
    isLoading: isLoading,
    weekSpending: weekSpending,
    weekPreviousTotal: weekPreviousTotal,
    monthSpendingByWeek: monthSpendingByWeek,
    monthPreviousTotal: monthPreviousTotal,
    weekCashShare: weekCashShare,
    weekCardShare: weekCardShare,
    weekMoods: weekMoods,
  );
}

class _FakeDashboardVm extends DashboardVm {
  _FakeDashboardVm(this.onBuild);

  final Future<DashboardState> Function() onBuild;
  int buildCalls = 0;
  int refreshCalls = 0;

  @override
  Future<DashboardState> build() {
    buildCalls++;
    return onBuild();
  }

  @override
  Future<void> refresh() async {
    refreshCalls++;
  }
}

String _spanishToday() {
  const weekdays = <String>[
    'lunes',
    'martes',
    'miércoles',
    'jueves',
    'viernes',
    'sábado',
    'domingo',
  ];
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
  final now = DateTime.now();
  return '${weekdays[now.weekday - 1]}, ${now.day} de ${months[now.month - 1]}';
}

GoRouter _buildTestRouter() {
  return GoRouter(
    initialLocation: '/home',
    routes: <RouteBase>[
      GoRoute(path: '/home', builder: (_, __) => const SizedBox.shrink()),
      GoRoute(path: '/settings', builder: (_, __) => const SizedBox.shrink()),
      GoRoute(path: '/finance', builder: (_, __) => const SizedBox.shrink()),
      GoRoute(path: '/focus', builder: (_, __) => const SizedBox.shrink()),
      GoRoute(path: '/diary', builder: (_, __) => const SizedBox.shrink()),
      GoRoute(path: '/calendar', builder: (_, __) => const SizedBox.shrink()),
    ],
  );
}

Future<void> _pumpDashboard(
  WidgetTester tester,
  _FakeDashboardVm vm, {
  GoRouter? router,
  bool disableAnimations = false,
}) async {
  final db = AppDatabase(NativeDatabase.memory());
  addTearDown(db.close);
  final scope = ProviderScope(
    key: UniqueKey(),
    overrides: [
      dbProvider.overrideWithValue(db),
      dashboardVmProvider.overrideWith(() => vm),
    ],
    child: const DashboardScreen(),
  );
  await pumpSamApp(
    tester,
    router == null
        ? scope
        : InheritedGoRouter(goRouter: router, child: scope),
    disableAnimations: disableAnimations,
  );
  await tester.pump();
}

Future<void> _tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pump();
  await tester.tap(finder);
  await tester.pump();
}

void main() {
  group('DashboardScreen Faro Pastel', () {
    testWidgets('renders greeting, harmony line, date and title pill',
        (tester) async {
      final handle = tester.ensureSemantics();
      final vm = _FakeDashboardVm(() async => _state());
      await _pumpDashboard(tester, vm);
      await tester.pump(const Duration(milliseconds: 700));

      expect(find.text('Hola, Alex Vance 👋'), findsOneWidget);
      expect(
        find.text('⚡ Armonía: 78% · ${_spanishToday()}'),
        findsOneWidget,
      );
      expect(find.text('Tu puerto hoy'), findsOneWidget);
      expect(find.text('EN TIEMPO REAL'), findsOneWidget);
      expect(find.bySemanticsLabel('Ajustes y perfil'), findsOneWidget);
      final avatar = tester.widget<FaroAvatar>(find.byType(FaroAvatar));
      expect(avatar.size, 46);
      expect(avatar.outfit.bodyId, 'body_fem');
      handle.dispose();
    });

    testWidgets('hero shows score, all estado branches and monthly chip',
        (tester) async {
      final cases = <double, String>{
        32: 'Con estrés',
        55: 'En equilibrio',
        78: 'Tranquilo y calmo',
      };
      for (final entry in cases.entries) {
        final handle = tester.ensureSemantics();
        final vm = _FakeDashboardVm(
          () async => _state(pazMentalScore: entry.key),
        );
        await _pumpDashboard(tester, vm);
        await tester.pump(const Duration(milliseconds: 700));

        expect(
          find.bySemanticsLabel(
            'Nivel de armonía: ${entry.key.round()} por ciento',
          ),
          findsOneWidget,
        );
        expect(find.text(entry.value), findsOneWidget);
        expect(find.text('NIVEL DE ARMONÍA'), findsOneWidget);
        expect(find.text('Faro de Paz Mental'), findsOneWidget);
        expect(find.text('Gastos, enfoque y agenda en orden.'), findsOneWidget);
        expect(find.text('Bs. 420,00'), findsOneWidget);
        expect(
          find.bySemanticsLabel('Abrir Faro de Paz Mental'),
          findsOneWidget,
        );
        handle.dispose();
      }
    });

    testWidgets('renders the two pastel tiles with real values',
        (tester) async {
      final vm = _FakeDashboardVm(
        () async => _state(
          todaySpending: 125,
          activeFocusSessionsCount: 3,
        ),
      );
      await _pumpDashboard(tester, vm);

      expect(find.text('Gastos de hoy'), findsOneWidget);
      expect(find.text('Bs. 125,00'), findsOneWidget);
      expect(find.text('Enfoque hoy'), findsOneWidget);
      expect(find.text('3 sesiones'), findsOneWidget);
    });

    testWidgets(
        'weekly chart shows total, callout, bubbles, legend and toggles to Mes',
        (tester) async {
      final vm = _FakeDashboardVm(() async => _state());
      await _pumpDashboard(tester, vm);

      expect(find.text('Gastos de la semana'), findsOneWidget);
      expect(find.text('Bs. 170,00'), findsOneWidget);
      expect(find.text('+Bs. 40 vs. semana pasada'), findsOneWidget);
      expect(find.text('Bs. 50'), findsOneWidget);
      expect(find.text('+Bs. 20'), findsOneWidget);
      expect(find.text('−Bs. 20'), findsOneWidget);
      expect(find.text('Efectivo 68%'), findsOneWidget);
      expect(find.text('Tarjeta 32%'), findsOneWidget);
      for (final day in <String>[
        'Lun',
        'Mar',
        'Mié',
        'Jue',
        'Vie',
        'Sáb',
        'Dom',
      ]) {
        expect(find.text(day), findsWidgets);
      }

      var semana = tester.widget<Semantics>(
        find.byKey(const ValueKey('dashboard_range_semana')),
      );
      var mes = tester.widget<Semantics>(
        find.byKey(const ValueKey('dashboard_range_mes')),
      );
      expect(semana.properties.selected, isTrue);
      expect(mes.properties.selected, isFalse);

      await _tapVisible(
        tester,
        find.byKey(const ValueKey('dashboard_range_mes')),
      );
      await tester.pump(const Duration(milliseconds: 900));

      expect(find.text('Bs. 220,00'), findsOneWidget);
      expect(find.text('+Bs. 30 vs. mes pasado'), findsOneWidget);
      expect(find.text('Bs. 100'), findsOneWidget);
      expect(find.text('+Bs. 20'), findsOneWidget);
      expect(find.text('−Bs. 60'), findsOneWidget);
      for (final label in <String>['S1', 'S2', 'S3', 'S4', 'S5']) {
        expect(find.text(label), findsOneWidget);
      }

      semana = tester.widget<Semantics>(
        find.byKey(const ValueKey('dashboard_range_semana')),
      );
      mes = tester.widget<Semantics>(
        find.byKey(const ValueKey('dashboard_range_mes')),
      );
      expect(semana.properties.selected, isFalse);
      expect(mes.properties.selected, isTrue);
    });

    testWidgets('chart shows empty state without callout when no spending',
        (tester) async {
      final vm = _FakeDashboardVm(
        () async => _state(
          weekSpending: const <double>[0, 0, 0, 0, 0, 0, 0],
          weekPreviousTotal: 0,
          monthSpendingByWeek: const <double>[0, 0, 0, 0, 0],
          monthPreviousTotal: 0,
          weekCashShare: 0,
          weekCardShare: 0,
        ),
      );
      await _pumpDashboard(tester, vm);

      expect(find.text('Sin gastos esta semana'), findsOneWidget);
      expect(find.byKey(const ValueKey('dashboard_callout')), findsNothing);
      expect(find.text('Efectivo 0%'), findsOneWidget);
      expect(find.text('Tarjeta 0%'), findsOneWidget);
    });

    testWidgets('mood card shows label, cookie tag, caption and 7-day strip',
        (tester) async {
      final vm = _FakeDashboardVm(() async => _state());
      await _pumpDashboard(tester, vm);

      expect(find.text('Estado de ánimo'), findsOneWidget);
      expect(find.text('Calmado'), findsOneWidget);
      expect(find.text('Estable'), findsOneWidget);
      expect(find.text('Tu ánimo se mantiene estable.'), findsOneWidget);
      for (final day in <String>[
        'Lun',
        'Mar',
        'Mié',
        'Jue',
        'Vie',
        'Sáb',
        'Dom',
      ]) {
        expect(find.text(day), findsWidgets);
      }

      final todayIndex = DateTime.now().weekday - 1;
      for (var i = 0; i < 7; i++) {
        expect(
          find.byKey(ValueKey('dashboard_mood_day_$i')),
          findsOneWidget,
        );
      }
      final todayPill = tester.widget<Container>(
        find.byKey(ValueKey('dashboard_mood_day_$todayIndex')),
      );
      final decoration = todayPill.decoration! as BoxDecoration;
      expect(
        decoration.boxShadow?.any((shadow) => shadow.color == FaroColors.ink),
        isTrue,
        reason: 'today mood pill should be ringed with ink',
      );
    });

    testWidgets('mood card handles attention and empty moods', (tester) async {
      final stressed = _FakeDashboardVm(
        () async => _state(latestMood: 'stressed'),
      );
      await _pumpDashboard(tester, stressed);
      expect(find.text('Estresado'), findsOneWidget);
      expect(find.text('Atención'), findsOneWidget);
      expect(find.text('Tu ánimo se mantiene estable.'), findsOneWidget);

      final empty = _FakeDashboardVm(
        () async => _state(
          latestMood: 'Sin registros',
          weekMoods: const <String?>[null, null, null, null, null, null, null],
        ),
      );
      await _pumpDashboard(tester, empty);
      expect(find.text('Sin registros'), findsOneWidget);
      expect(find.text('Registrá cómo te sentís hoy.'), findsOneWidget);
    });

    testWidgets('agenda card shows ring, completion count and task rows',
        (tester) async {
      final vm = _FakeDashboardVm(() async => _state());
      await _pumpDashboard(tester, vm);

      expect(find.text('50%'), findsOneWidget);
      expect(find.text('1 de 2'), findsOneWidget);
      expect(find.text('Actividades de hoy'), findsOneWidget);
      expect(find.text('1 de 2 completadas'), findsOneWidget);
      expect(find.text('Reunión de equipo'), findsOneWidget);
      expect(find.text('Examen de Cálculo'), findsOneWidget);
      expect(find.text('09:00'), findsOneWidget);
      expect(find.text('14:30'), findsOneWidget);
      expect(find.text('Ver agenda →'), findsOneWidget);
    });

    testWidgets('agenda card shows empty copy when there are no activities',
        (tester) async {
      final vm = _FakeDashboardVm(
        () async => _state(
          todayActivities: const <Activity>[],
          todayActivitiesCount: 0,
          completedActivitiesCount: 0,
        ),
      );
      await _pumpDashboard(tester, vm);

      expect(find.text('0%'), findsOneWidget);
      expect(find.text('Sin actividades'), findsOneWidget);
      expect(find.text('Sin actividades agendadas hoy'), findsOneWidget);
    });

    testWidgets('bell toggles its toggled semantics and dot', (tester) async {
      final vm = _FakeDashboardVm(() async => _state());
      await _pumpDashboard(tester, vm);

      var bell = tester.widget<Semantics>(
        find.byKey(const ValueKey('dashboard_bell')),
      );
      expect(bell.properties.toggled, isTrue);
      expect(bell.properties.button, isTrue);
      var dot = tester.widget<AnimatedOpacity>(
        find.byKey(const ValueKey('dashboard_bell_dot')),
      );
      expect(dot.opacity, 1.0);

      await _tapVisible(tester, find.byKey(const ValueKey('dashboard_bell')));
      await tester.pump(const Duration(milliseconds: 500));

      bell = tester.widget<Semantics>(
        find.byKey(const ValueKey('dashboard_bell')),
      );
      expect(bell.properties.toggled, isFalse);
      dot = tester.widget<AnimatedOpacity>(
        find.byKey(const ValueKey('dashboard_bell_dot')),
      );
      expect(dot.opacity, 0.0);
    });

    testWidgets('avatar, mood, agenda and FAB navigate to their routes',
        (tester) async {
      final router = _buildTestRouter();
      addTearDown(router.dispose);
      final vm = _FakeDashboardVm(() async => _state());
      await _pumpDashboard(tester, vm, router: router);

      await _tapVisible(tester, find.byKey(const ValueKey('dashboard_avatar')));
      expect(router.routeInformationProvider.value.uri.path, '/settings');

      await _tapVisible(
        tester,
        find.byKey(const ValueKey('dashboard_mood_card')),
      );
      expect(router.routeInformationProvider.value.uri.path, '/diary');

      await _tapVisible(
        tester,
        find.byKey(const ValueKey('dashboard_agenda_card')),
      );
      expect(router.routeInformationProvider.value.uri.path, '/calendar');

      await _tapVisible(tester, find.byKey(const ValueKey('dashboard_fab')));
      expect(router.routeInformationProvider.value.uri.path, '/finance');
    });

    testWidgets('hero arrow, spending tile and focus tile open detail sheets',
        (tester) async {
      final router = _buildTestRouter();
      addTearDown(router.dispose);
      final now = DateTime.now();
      final vm = _FakeDashboardVm(
        () async => _state(
          todayTransactions: <Transaction>[
            Transaction(
              id: 1,
              categoryId: 1,
              amount: 85,
              type: 'expense',
              description: 'Almuerzo',
              paymentMethod: 'cash',
              timestamp: now,
            ),
          ],
        ),
      );
      await _pumpDashboard(tester, vm, router: router);

      await _tapVisible(
        tester,
        find.byKey(const ValueKey('dashboard_hero_open')),
      );
      await tester.pump(const Duration(milliseconds: 450));
      expect(find.byKey(const ValueKey('FaroDetailSheet')), findsOneWidget);
      expect(find.text('Nivel de Armonía'), findsOneWidget);
      // Close the modal before opening the next one.
      Navigator.of(tester.element(find.byKey(const ValueKey('FaroDetailSheet'))))
          .pop();
      await tester.pump(const Duration(milliseconds: 450));

      await _tapVisible(
        tester,
        find.byKey(const ValueKey('dashboard_tile_spending')),
      );
      await tester.pump(const Duration(milliseconds: 450));
      expect(find.byKey(const ValueKey('FaroDetailSheet')), findsOneWidget);
      expect(find.text('Detalle de Finanzas'), findsOneWidget);
      expect(find.text('Movimientos de hoy'), findsOneWidget);
      expect(find.text('Almuerzo'), findsOneWidget);
      Navigator.of(tester.element(find.byKey(const ValueKey('FaroDetailSheet'))))
          .pop();
      await tester.pump(const Duration(milliseconds: 450));

      await _tapVisible(
        tester,
        find.byKey(const ValueKey('dashboard_tile_focus')),
      );
      await tester.pump(const Duration(milliseconds: 450));
      expect(find.byKey(const ValueKey('FaroDetailSheet')), findsOneWidget);
      expect(find.text('Faro de Concentración'), findsOneWidget);
      expect(find.text('Sesiones de Hoy'), findsOneWidget);
    });

    testWidgets('mood and agenda detail sheets still open without a router',
        (tester) async {
      final now = DateTime.now();
      final vm = _FakeDashboardVm(
        () async => _state(
          latestDiaryEntry: DiaryEntry(
            id: 1,
            title: 'Mi día',
            content: 'Todo bien',
            mood: 'calm',
            date: now,
          ),
        ),
      );
      await _pumpDashboard(tester, vm);

      await _tapVisible(
        tester,
        find.byKey(const ValueKey('dashboard_mood_card')),
      );
      await tester.pump(const Duration(milliseconds: 450));
      expect(find.byKey(const ValueKey('FaroDetailSheet')), findsOneWidget);
      expect(find.text('Diario de Ánimo'), findsOneWidget);
      expect(find.text('Mi día'), findsOneWidget);
      Navigator.of(tester.element(find.byKey(const ValueKey('FaroDetailSheet'))))
          .pop();
      await tester.pump(const Duration(milliseconds: 450));

      await _tapVisible(
        tester,
        find.byKey(const ValueKey('dashboard_agenda_card')),
      );
      await tester.pump(const Duration(milliseconds: 450));
      expect(find.byKey(const ValueKey('FaroDetailSheet')), findsOneWidget);
      expect(find.text('Agenda y Actividades'), findsOneWidget);
      expect(find.text('Lista de Actividades'), findsOneWidget);
    });

    testWidgets('loading branch renders local Faro shimmer cards',
        (tester) async {
      final pending = Completer<DashboardState>();
      final vm = _FakeDashboardVm(() => pending.future);
      await _pumpDashboard(tester, vm);

      expect(find.byKey(const ValueKey('faro_loading')), findsOneWidget);
      expect(
        find.byWidgetPredicate(
          (widget) => widget.key is ValueKey<String> &&
              (widget.key! as ValueKey<String>).value.startsWith('faro_shimmer_'),
        ),
        findsAtLeastNWidgets(3),
      );
    });

    testWidgets('error branch shows pink card and Reintentar re-reads provider',
        (tester) async {
      final vm = _FakeDashboardVm(
        () async => throw StateError('fallo de prueba'),
      );
      await _pumpDashboard(tester, vm);
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.byKey(const ValueKey('dashboard_error')), findsOneWidget);
      expect(
        find.textContaining('Error al cargar el panel:'),
        findsOneWidget,
      );
      expect(find.text('Reintentar'), findsOneWidget);
      final card = tester.widget<Container>(
        find.byKey(const ValueKey('dashboard_error')),
      );
      final decoration = card.decoration! as BoxDecoration;
      expect(decoration.color, FaroColors.pinkSoft);

      final before = vm.refreshCalls;
      await _tapVisible(
        tester,
        find.byKey(const ValueKey('dashboard_retry')),
      );
      expect(vm.refreshCalls, greaterThan(before));
    });

    testWidgets('reduced motion renders the same data with final values',
        (tester) async {
      final handle = tester.ensureSemantics();
      final vm = _FakeDashboardVm(() async => _state());
      await _pumpDashboard(tester, vm, disableAnimations: true);

      expect(find.text('Hola, Alex Vance 👋'), findsOneWidget);
      expect(find.text('EN TIEMPO REAL'), findsOneWidget);
      expect(find.text('Tranquilo y calmo'), findsOneWidget);
      expect(find.text('Bs. 420,00'), findsOneWidget);
      expect(find.text('Bs. 170,00'), findsOneWidget);
      expect(find.text('Bs. 50'), findsOneWidget);
      expect(find.text('Calmado'), findsOneWidget);
      expect(find.text('Estable'), findsOneWidget);
      expect(find.text('50%'), findsOneWidget);
      expect(find.bySemanticsLabel('Nuevo gasto'), findsOneWidget);

      for (var i = 0; i <= 6; i++) {
        final fade = tester.widget<FadeTransition>(
          find.byKey(ValueKey('faro_reveal_$i')),
        );
        expect(
          fade.opacity.value,
          1.0,
          reason: 'reveal $i should snap to final opacity',
        );
      }
      handle.dispose();
    });
  });

  testWidgets('loads real dashboard data from the database smoke path',
      (tester) async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    await db.into(db.userProfiles).insert(
          UserProfilesCompanion.insert(
            fullName: 'Alex Vance',
            age: 28,
            birthday: DateTime(1996, 5, 20),
          ),
        );

    await pumpSamApp(
      tester,
      ProviderScope(
        overrides: [dbProvider.overrideWithValue(db)],
        child: const DashboardScreen(),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('Hola, Alex Vance 👋'), findsOneWidget);
    expect(find.text('Tu puerto hoy'), findsOneWidget);
    expect(find.text('Sin gastos esta semana'), findsOneWidget);
  });
}
