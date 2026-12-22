import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vessel_app/core/providers.dart';
import 'package:vessel_app/database/database.dart';
import 'package:vessel_app/features/focus/view/focus_screen.dart';
import 'package:vessel_app/features/focus/viewmodel/focus_vm.dart';
import 'package:vessel_app/shared/ui/app_alert.dart';
import 'package:vessel_app/shared/ui/app_button.dart';
import 'package:vessel_app/shared/ui/arc_gauge.dart';
import 'package:vessel_app/shared/ui/shimmer_skeleton.dart';

import '../../helpers/pump_app.dart';

Future<void> _seedSession(
  AppDatabase db, {
  required bool completed,
  required int plannedMinutes,
  required int actualMinutes,
  required int restMinutes,
  required DateTime timestamp,
}) {
  return db.focusSessionDao.insertFocusSession(
    FocusSessionsCompanion.insert(
      plannedDurationSecs: plannedMinutes * 60,
      actualDurationSecs: actualMinutes * 60,
      restDurationSecs: restMinutes * 60,
      wasCompleted: completed,
      timestamp: timestamp,
    ),
  );
}

class _FakeFocusVm extends FocusVm {
  _FakeFocusVm(this._onLoad);

  final Future<void> Function(_FakeFocusVm vm) _onLoad;
  int loadCalls = 0;

  @override
  FocusState build() => FocusState.initial();

  @override
  Future<void> loadInitialData() async {
    loadCalls++;
    await _onLoad(this);
  }

  void setLoaded({
    List<FocusSession> history = const <FocusSession>[],
    UserProfile? profile,
  }) {
    state = state.copyWith(history: history, userProfile: profile);
  }
}

Future<void> _pumpFocus(
  WidgetTester tester, {
  required AppDatabase db,
  bool disableAnimations = false,
  FocusVm? fakeVm,
}) async {
  await pumpSamApp(
    tester,
    ProviderScope(
      key: UniqueKey(),
      overrides: [
        dbProvider.overrideWithValue(db),
        if (fakeVm != null) focusVmProvider.overrideWith(() => fakeVm),
      ],
      child: const FocusScreen(),
    ),
    disableAnimations: disableAnimations,
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 450));
  await tester.pump(const Duration(milliseconds: 50));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('FocusVm Logic & State Management Tests', () {
    late AppDatabase db;
    late ProviderContainer container;

    setUp(() async {
      db = AppDatabase(NativeDatabase.memory());
      // Insert user profile for dynamic greeting test
      await db.userProfileDao.upsertUserProfile(
        UserProfilesCompanion.insert(
          fullName: 'Elena Rostova',
          age: 28,
          birthday: DateTime(1996, 5, 12),
        ),
      );

      container = ProviderContainer(
        overrides: [
          dbProvider.overrideWithValue(db),
        ],
      );
      container.read(focusVmProvider);
      await pumpEventQueue();
    });

    tearDown(() async {
      await pumpEventQueue();
      container.dispose();
      await db.close();
    });

    test('Initial state has default study 25min and rest 5min and idle phase', () async {
      final state = container.read(focusVmProvider);
      expect(state.phase, equals(FocusPhase.idle));
      expect(state.studyMinutes, equals(25));
      expect(state.restMinutes, equals(5));
      expect(state.remainingSeconds, equals(25 * 60));
      expect(state.isPaused, isFalse);
    });

    test('setDurations updates durations when idle', () async {
      final notifier = container.read(focusVmProvider.notifier);
      notifier.setDurations(45, 10);

      final state = container.read(focusVmProvider);
      expect(state.studyMinutes, equals(45));
      expect(state.restMinutes, equals(10));
      expect(state.remainingSeconds, equals(45 * 60));
    });

    test('start, pause, resume transitions lifecycle properly', () async {
      final notifier = container.read(focusVmProvider.notifier);
      notifier.start();

      var state = container.read(focusVmProvider);
      expect(state.phase, equals(FocusPhase.study));
      expect(state.isPaused, isFalse);

      notifier.pause();
      state = container.read(focusVmProvider);
      expect(state.isPaused, isTrue);

      notifier.resume();
      state = container.read(focusVmProvider);
      expect(state.isPaused, isFalse);
    });

    test('cancel saves aborted session to database and resets to idle', () async {
      final notifier = container.read(focusVmProvider.notifier);
      notifier.start();
      await notifier.cancel();

      final state = container.read(focusVmProvider);
      expect(state.phase, equals(FocusPhase.idle));
      expect(state.history.length, equals(1));
      expect(state.history.first.wasCompleted, isFalse);
    });
  });

  group('FocusScreen Widget & Design System Tests', () {
    late AppDatabase db;

    setUp(() async {
      db = AppDatabase(NativeDatabase.memory());
      await db.userProfileDao.upsertUserProfile(
        UserProfilesCompanion.insert(
          fullName: 'Elena Rostova',
          age: 28,
          birthday: DateTime(1996, 5, 12),
        ),
      );
    });

    tearDown(() async {
      await db.close();
    });

    testWidgets('renders masthead, hero timer, stats and sliders',
        (tester) async {
      await _pumpFocus(tester, db: db);

      // Masthead structure.
      expect(find.text('MAREA DE ENFOQUE'), findsOneWidget);
      expect(find.text('Enfoque'), findsOneWidget);
      expect(find.text('Tu faro de concentración.'), findsOneWidget);
      expect(find.textContaining('Elena Rostova'), findsOneWidget);
      expect(
        find.byWidgetPredicate(
          (widget) => widget is Semantics && widget.properties.label == 'Ajustes',
        ),
        findsOneWidget,
      );

      // Hero timer and break time.
      expect(find.text('25:00'), findsOneWidget);
      expect(find.textContaining('Descanso 05:00'), findsOneWidget);
      expect(find.byType(ArcGauge), findsOneWidget);
      expect(find.text('Iniciar'), findsOneWidget);
      expect(find.byType(AppButton), findsOneWidget);

      // Stats tiles.
      expect(find.text('Tiempo Enfocado'), findsOneWidget);
      expect(find.text('Tasa de Éxito'), findsOneWidget);

      // Duration sliders.
      expect(find.text('Tiempo de Enfoque'), findsOneWidget);
      expect(find.text('Tiempo de Descanso'), findsOneWidget);
      expect(find.byType(Slider), findsNWidgets(2));
      expect(find.text('25 min'), findsOneWidget);
      expect(find.text('5 min'), findsOneWidget);

      // Sessions section.
      expect(find.text('Sesiones de hoy'), findsOneWidget);
    });

    testWidgets('sliders update the idle durations', (tester) async {
      await _pumpFocus(tester, db: db);

      await tester.ensureVisible(find.byType(Slider).first);
      await tester.pump();
      await tester.drag(find.byType(Slider).first, const Offset(500, 0));
      await tester.pump();
      expect(find.text('60 min'), findsOneWidget);
      expect(find.text('60:00'), findsOneWidget);

      await tester.ensureVisible(find.byType(Slider).last);
      await tester.pump();
      await tester.drag(find.byType(Slider).last, const Offset(500, 0));
      await tester.pump();
      expect(find.text('20 min'), findsOneWidget);
      expect(find.textContaining('Descanso 20:00'), findsOneWidget);
    });

    testWidgets('start, pause and resume work through the controls',
        (tester) async {
      await _pumpFocus(tester, db: db);

      await tester.tap(find.text('Iniciar'));
      await tester.pump();
      expect(find.text('Pausar'), findsOneWidget);
      expect(find.text('Abandonar'), findsOneWidget);

      await tester.pump(const Duration(seconds: 1));
      await tester.pump();
      expect(find.text('24:59'), findsOneWidget);

      await tester.tap(find.text('Pausar'));
      await tester.pump();
      expect(find.text('Reanudar'), findsOneWidget);

      await tester.tap(find.text('Reanudar'));
      await tester.pump();
      expect(find.text('Pausar'), findsOneWidget);

      // Unmount so the periodic VM timer is disposed.
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    });

    testWidgets('cancel asks for confirmation and saves an interrupted session',
        (tester) async {
      await _pumpFocus(tester, db: db, disableAnimations: true);

      await tester.tap(find.text('Iniciar'));
      await tester.pump();
      await tester.tap(find.text('Abandonar'));
      await tester.pump();

      expect(find.text('¿Abandonar barco?'), findsOneWidget);
      expect(find.text('Seguir navegando'), findsOneWidget);

      // Dismissing keeps the session running.
      await tester.tap(find.text('Seguir navegando'));
      await tester.pump();
      expect(find.text('¿Abandonar barco?'), findsNothing);
      expect(find.text('Pausar'), findsOneWidget);

      await tester.tap(find.text('Abandonar'));
      await tester.pump();
      await tester.tap(find.text('Abandonar barco'));
      await tester.pump();

      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 50));
        if (find.text('Iniciar').evaluate().isNotEmpty) break;
      }

      expect(find.text('Iniciar'), findsOneWidget);
      expect(find.text('Sesión interrumpida'), findsOneWidget);
      expect(find.text('0/25 min'), findsOneWidget);
    });

    testWidgets('renders enriched session rows and computed stats',
        (tester) async {
      final now = DateTime.now();
      await _seedSession(
        db,
        completed: true,
        plannedMinutes: 30,
        actualMinutes: 30,
        restMinutes: 5,
        timestamp: now.subtract(const Duration(minutes: 30)),
      );
      await _seedSession(
        db,
        completed: true,
        plannedMinutes: 30,
        actualMinutes: 30,
        restMinutes: 5,
        timestamp: now.subtract(const Duration(minutes: 60)),
      );
      await _seedSession(
        db,
        completed: false,
        plannedMinutes: 30,
        actualMinutes: 12,
        restMinutes: 5,
        timestamp: now.subtract(const Duration(minutes: 90)),
      );

      await _pumpFocus(tester, db: db, disableAnimations: true);

      expect(find.text('1 h 12 min'), findsOneWidget);
      expect(find.text('67%'), findsOneWidget);
      expect(find.text('2 de 3 sesiones'), findsOneWidget);
      expect(find.text('3 SESIONES'), findsOneWidget);
      expect(find.text('Sesión completada'), findsNWidgets(2));
      expect(find.text('Sesión interrumpida'), findsOneWidget);
      expect(find.text('30/30 min'), findsNWidgets(2));
      expect(find.text('12/30 min'), findsOneWidget);
      expect(find.text('Descanso 5 min'), findsNWidgets(3));
    });

    testWidgets('loading branch renders ShimmerSkeleton blocks',
        (tester) async {
      final completer = Completer<void>();
      final fakeVm = _FakeFocusVm((vm) async {
        await completer.future;
        vm.setLoaded();
      });

      await _pumpFocus(
        tester,
        db: db,
        fakeVm: fakeVm,
      );

      expect(find.byType(ShimmerSkeleton), findsAtLeastNWidgets(1));

      completer.complete();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.byType(ShimmerSkeleton), findsNothing);
      expect(find.text('Tiempo Enfocado'), findsOneWidget);
    });

    testWidgets('error branch shows AppAlert and retries with AppButton',
        (tester) async {
      var attempts = 0;
      final fakeVm = _FakeFocusVm((vm) async {
        attempts++;
        if (attempts == 1) {
          throw Exception('sin conexión');
        }
        vm.setLoaded();
      });

      await _pumpFocus(
        tester,
        db: db,
        fakeVm: fakeVm,
      );

      expect(find.byType(AppAlert), findsOneWidget);
      expect(find.textContaining('sin conexión'), findsOneWidget);
      expect(find.widgetWithText(AppButton, 'Reintentar'), findsOneWidget);

      await tester.tap(find.text('Reintentar'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 450));

      expect(attempts, 2);
      expect(find.byType(AppAlert), findsNothing);
      expect(find.text('Tiempo Enfocado'), findsOneWidget);
    });

    testWidgets('reduced motion snaps every animation to its final state',
        (tester) async {
      final now = DateTime.now();
      await _seedSession(
        db,
        completed: true,
        plannedMinutes: 25,
        actualMinutes: 25,
        restMinutes: 5,
        timestamp: now.subtract(const Duration(minutes: 10)),
      );

      await _pumpFocus(tester, db: db, disableAnimations: true);

      expect(find.text('MAREA DE ENFOQUE'), findsOneWidget);
      expect(find.text('25:00'), findsOneWidget);
      expect(find.text('Tiempo Enfocado'), findsOneWidget);
      expect(find.text('Sesión completada'), findsOneWidget);
      expect(tester.binding.transientCallbackCount, 0);
    });
  });
}
