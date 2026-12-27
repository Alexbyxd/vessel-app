import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vessel_app/core/providers.dart';
import 'package:vessel_app/database/database.dart';
import 'package:vessel_app/features/focus/view/focus_screen.dart';
import 'package:vessel_app/features/focus/view/widgets/faro_focus_primitives.dart';
import 'package:vessel_app/features/focus/viewmodel/focus_vm.dart';
import 'package:vessel_app/features/focus/widgets/vessel_travel_widget.dart';
import 'package:vessel_app/shared/avatar/faro_avatar.dart';
import 'package:vessel_app/shared/ui/app_alert.dart';
import 'package:vessel_app/shared/ui/app_button.dart';
import 'package:vessel_app/shared/ui/arc_gauge.dart';
import 'package:vessel_app/shared/ui/faro_tokens.dart';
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

class _StaticFocusVm extends FocusVm {
  _StaticFocusVm(this._initial);

  final FocusState _initial;

  @override
  FocusState build() => _initial;

  @override
  Future<void> loadInitialData() async {}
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
  await tester.pump(const Duration(milliseconds: 950));
  await tester.pump(const Duration(milliseconds: 50));
}

Color? _heroFirstColor(WidgetTester tester) {
  final box = tester.widget<DecoratedBox>(
    find.byKey(const ValueKey<String>('focus_hero')),
  );
  final decoration = box.decoration as BoxDecoration;
  final gradient = decoration.gradient as LinearGradient;
  return gradient.colors.first;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('FocusVm Logic & State Management Tests', () {
    late AppDatabase db;
    late ProviderContainer container;

    setUp(() async {
      db = AppDatabase(NativeDatabase.memory());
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

    test('initial state has default study 25min and rest 5min and idle phase',
        () async {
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

    test('cancel saves aborted session to database and resets to idle',
        () async {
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

    testWidgets('renders idle masthead, hero, stats, avatar, sliders and empty',
        (tester) async {
      await _pumpFocus(tester, db: db);

      // Masthead.
      expect(find.text('MAREA DE ENFOQUE'), findsOneWidget);
      expect(find.text('Enfoque'), findsOneWidget);
      expect(find.text('Tu faro de concentración.'), findsOneWidget);
      expect(find.textContaining('Elena Rostova'), findsOneWidget);
      expect(
        find.byWidgetPredicate(
          (widget) =>
              widget is Semantics && widget.properties.label == 'Ajustes',
        ),
        findsOneWidget,
      );

      // Chips.
      expect(find.text('Faro de Paz Mental'), findsOneWidget);
      expect(find.text('EN TIEMPO REAL'), findsOneWidget);

      // Hero in idle (purple Faro).
      expect(find.text('BLOQUE DE ENFOQUE'), findsOneWidget);
      expect(find.text('Listo para zarpar'), findsOneWidget);
      expect(find.text('25:00'), findsOneWidget);
      expect(find.text('minutos de concentración profunda'), findsOneWidget);
      expect(find.text('Descanso 05:00'), findsOneWidget);
      expect(find.text('min en puerto'), findsOneWidget);
      expect(find.byType(ArcGauge), findsOneWidget);
      expect(find.text('Iniciar'), findsOneWidget);
      expect(find.byType(AppButton), findsOneWidget);
      expect(_heroFirstColor(tester), equals(FaroColors.purple));

      // Stats (empty history).
      expect(find.text('Tiempo Enfocado'), findsOneWidget);
      expect(find.text('0 min'), findsOneWidget);
      expect(find.text('Hoy · 0 sesiones'), findsOneWidget);
      expect(find.text('Tasa de Éxito'), findsOneWidget);
      expect(find.text('—'), findsOneWidget);
      expect(find.text('Aún sin sesiones'), findsOneWidget);

      // Avatar card: masthead 48 + card 78, both with the shared FaroAvatar.
      final avatars = tester
          .widgetList<FaroAvatar>(find.byType(FaroAvatar))
          .map((avatar) => avatar.size)
          .toList();
      expect(avatars, containsAll(<double>[48, 78]));
      expect(find.text('AVATAR PIXEL-ART'), findsOneWidget);
      expect(find.byType(VesselTravelWidget), findsWidgets);
      expect(find.text('Tu capitán en la travesía'), findsOneWidget);
      expect(
        find.text('Este velero te acompaña en cada bloque de enfoque.'),
        findsOneWidget,
      );

      // Slider config.
      expect(find.text('Configuración de la travesía'), findsOneWidget);
      expect(
        find.text('Personalizá tus tiempos de enfoque y descanso.'),
        findsOneWidget,
      );
      expect(find.text('Tiempo de Enfoque'), findsOneWidget);
      expect(find.text('Navegación activa'), findsOneWidget);
      expect(find.text('25 min'), findsOneWidget);
      expect(find.text('Tiempo de Descanso'), findsOneWidget);
      expect(find.text('Recarga en puerto'), findsOneWidget);
      expect(find.text('5 min'), findsOneWidget);
      expect(find.byType(Slider), findsNWidgets(2));

      // Empty sessions section.
      expect(find.text('Sesiones de hoy'), findsOneWidget);
      expect(find.text('No hay sesiones registradas hoy.'), findsOneWidget);
      expect(
        find.text('Iniciá un bloque para ver tu primera sesión acá.'),
        findsOneWidget,
      );
      expect(find.text('Ver todo'), findsNothing);
    });

    testWidgets('sliders update idle durations and hero values',
        (tester) async {
      await _pumpFocus(tester, db: db);

      await tester.ensureVisible(find.byType(Slider).first);
      await tester.pump();
      await tester.drag(find.byType(Slider).first, const Offset(500, 0));
      await tester.pump();
      expect(find.text('60 min'), findsOneWidget);
      expect(find.text('60:00'), findsOneWidget);
      expect(find.text('Descanso 05:00'), findsOneWidget);

      await tester.ensureVisible(find.byType(Slider).last);
      await tester.pump();
      await tester.drag(find.byType(Slider).last, const Offset(500, 0));
      await tester.pump();
      expect(find.text('20 min'), findsOneWidget);
      expect(find.text('Descanso 20:00'), findsOneWidget);
    });

    testWidgets('Navegando state shows phase copy and hides sliders',
        (tester) async {
      final vm = _StaticFocusVm(
        FocusState.initial().copyWith(
          phase: FocusPhase.study,
          remainingSeconds: 18 * 60 + 42,
        ),
      );
      await _pumpFocus(tester, db: db, fakeVm: vm, disableAnimations: true);

      expect(find.text('Navegando'), findsOneWidget);
      expect(find.text('18:42'), findsOneWidget);
      expect(find.text('minutos de concentración profunda'), findsOneWidget);
      expect(find.text('Pausar'), findsOneWidget);
      expect(find.text('Abandonar'), findsOneWidget);
      expect(find.text('Iniciar'), findsNothing);
      expect(find.text('Configuración de la travesía'), findsNothing);
      expect(find.byType(Slider), findsNothing);
    });

    testWidgets('En pausa state shows Reanudar and frozen copy',
        (tester) async {
      final vm = _StaticFocusVm(
        FocusState.initial().copyWith(
          phase: FocusPhase.study,
          isPaused: true,
          remainingSeconds: 18 * 60 + 42,
        ),
      );
      await _pumpFocus(tester, db: db, fakeVm: vm, disableAnimations: true);

      expect(find.text('En pausa'), findsOneWidget);
      expect(find.text('18:42'), findsOneWidget);
      expect(find.text('minutos de concentración profunda'), findsOneWidget);
      expect(find.text('Reanudar'), findsOneWidget);
      expect(find.text('Abandonar'), findsOneWidget);
      expect(find.text('Pausar'), findsNothing);
      expect(find.text('Configuración de la travesía'), findsNothing);
    });

    testWidgets('En descanso state uses mint hero and rest copy',
        (tester) async {
      final vm = _StaticFocusVm(
        FocusState.initial().copyWith(
          phase: FocusPhase.rest,
          remainingSeconds: 4 * 60 + 12,
          elapsedSeconds: 25 * 60,
        ),
      );
      await _pumpFocus(tester, db: db, fakeVm: vm, disableAnimations: true);

      expect(find.text('En descanso'), findsOneWidget);
      expect(find.text('04:12'), findsOneWidget);
      expect(find.text('minutos de descanso en puerto'), findsOneWidget);
      expect(find.text('Descanso 05:00'), findsOneWidget);
      expect(find.text('Pausar'), findsOneWidget);
      expect(find.text('Abandonar'), findsOneWidget);
      expect(find.text('Configuración de la travesía'), findsNothing);
      expect(_heroFirstColor(tester), equals(FaroColors.mint));
    });

    testWidgets('Tormenta appears during the 2500ms sinking and completes cancel',
        (tester) async {
      await _pumpFocus(tester, db: db);

      await tester.tap(find.text('Iniciar'));
      await tester.pump();
      await tester.tap(find.text('Abandonar'));
      await tester.pump();

      expect(find.text('¿Abandonar barco?'), findsOneWidget);
      await tester.tap(find.text('Abandonar barco'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.text('Tormenta'), findsOneWidget);
      expect(find.text('La travesía se está hundiendo...'), findsOneWidget);
      expect(_heroFirstColor(tester), equals(FaroColors.purpleDeep));
      final pauseButton = tester.widget<AppButton>(
        find.widgetWithText(AppButton, 'Pausar'),
      );
      final abandonButton = tester.widget<AppButton>(
        find.widgetWithText(AppButton, 'Abandonar'),
      );
      expect(pauseButton.onPressed, isNull);
      expect(abandonButton.onPressed, isNull);

      for (var i = 0; i < 40; i++) {
        await tester.pump(const Duration(milliseconds: 100));
        if (find.text('Iniciar').evaluate().isNotEmpty) break;
      }

      expect(find.text('Iniciar'), findsOneWidget);
      expect(find.text('Sesión interrumpida'), findsOneWidget);
      expect(find.text('0/25 min'), findsOneWidget);
    });

    testWidgets('start, pause and resume work through the controls',
        (tester) async {
      await _pumpFocus(tester, db: db, disableAnimations: true);

      await tester.tap(find.text('Iniciar'));
      await tester.pump();
      expect(find.text('Pausar'), findsOneWidget);
      expect(find.text('Abandonar'), findsOneWidget);
      expect(find.text('Navegando'), findsOneWidget);

      await tester.pump(const Duration(seconds: 1));
      await tester.pump();
      expect(find.text('24:59'), findsOneWidget);

      await tester.tap(find.text('Pausar'));
      await tester.pump();
      expect(find.text('Reanudar'), findsOneWidget);
      expect(find.text('En pausa'), findsOneWidget);

      await tester.pump(const Duration(seconds: 2));
      await tester.pump();
      expect(find.text('24:59'), findsOneWidget);

      await tester.tap(find.text('Reanudar'));
      await tester.pump();
      expect(find.text('Pausar'), findsOneWidget);
      expect(find.text('Navegando'), findsOneWidget);

      // Unmount so the periodic VM timer is disposed.
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    });

    testWidgets('cancel dialog keeps session on Seguir navegando and cancels',
        (tester) async {
      await _pumpFocus(tester, db: db, disableAnimations: true);

      await tester.tap(find.text('Iniciar'));
      await tester.pump();
      await tester.tap(find.text('Abandonar'));
      await tester.pump();

      expect(find.text('¿Abandonar barco?'), findsOneWidget);
      expect(
        find.text(
          '¿Estás seguro de que deseas abandonar la travesía actual? '
          'Perderás el progreso y se registrará como un viaje '
          'interrumpido en tu bitácora.',
        ),
        findsOneWidget,
      );
      expect(find.text('Seguir navegando'), findsOneWidget);
      expect(find.text('Abandonar barco'), findsOneWidget);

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
      expect(find.text('1 SESIÓN'), findsOneWidget);
    });

    testWidgets('renders enriched session rows and computed stats',
        (tester) async {
      final now = DateTime.now();
      final base = DateTime(now.year, now.month, now.day, 12);
      await _seedSession(
        db,
        completed: true,
        plannedMinutes: 30,
        actualMinutes: 30,
        restMinutes: 5,
        timestamp: base.subtract(const Duration(minutes: 30)),
      );
      await _seedSession(
        db,
        completed: true,
        plannedMinutes: 30,
        actualMinutes: 30,
        restMinutes: 5,
        timestamp: base.subtract(const Duration(minutes: 60)),
      );
      await _seedSession(
        db,
        completed: false,
        plannedMinutes: 30,
        actualMinutes: 12,
        restMinutes: 5,
        timestamp: base.subtract(const Duration(minutes: 90)),
      );

      await _pumpFocus(tester, db: db, disableAnimations: true);

      expect(find.text('1 h 12 min'), findsOneWidget);
      expect(find.text('67%'), findsOneWidget);
      expect(find.text('2 de 3 sesiones'), findsOneWidget);
      expect(find.text('Hoy · 3 sesiones'), findsOneWidget);
      expect(find.text('3 SESIONES'), findsOneWidget);
      expect(find.text('Sesión completada'), findsNWidgets(2));
      expect(find.text('Sesión interrumpida'), findsOneWidget);
      expect(find.text('30/30 min'), findsNWidgets(2));
      expect(find.text('12/30 min'), findsOneWidget);
      expect(find.text('Descanso 5 min'), findsNWidgets(3));
      expect(find.text('Ver todo'), findsOneWidget);
    });

    testWidgets('Bitácora completa sheet lists history and empty copy',
        (tester) async {
      await _seedSession(
        db,
        completed: true,
        plannedMinutes: 25,
        actualMinutes: 25,
        restMinutes: 5,
        timestamp: DateTime(2026, 12, 20, 14, 30),
      );
      await _seedSession(
        db,
        completed: false,
        plannedMinutes: 25,
        actualMinutes: 12,
        restMinutes: 5,
        timestamp: DateTime(2026, 12, 20, 11, 20),
      );

      await _pumpFocus(tester, db: db, disableAnimations: true);

      expect(find.text('No hay sesiones registradas hoy.'), findsOneWidget);
      await tester.ensureVisible(find.text('Ver todo'));
      await tester.pump();
      await tester.tap(find.text('Ver todo'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(find.text('Bitácora completa'), findsOneWidget);
      expect(find.text('Sesión completada'), findsOneWidget);
      expect(find.text('Sesión interrumpida'), findsOneWidget);
      expect(find.text('25/25 min'), findsOneWidget);
      expect(find.text('12/25 min'), findsOneWidget);
      expect(find.text('14:30'), findsOneWidget);

      await tester.tap(find.bySemanticsLabel('Cerrar bitácora completa'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.text('Bitácora completa'), findsNothing);

      // Empty state of the same sheet, opened through the public surface.
      final context = tester.element(find.byType(FocusScreen));
      unawaited(
        showFaroFocusBitacoraSheet(
          context,
          const <FocusSession>[],
          reduceMotion: true,
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.text('Bitácora completa'), findsOneWidget);
      expect(find.text('Aún no hay travesías registradas.'), findsOneWidget);
    });

    testWidgets('session detail dialog covers completed and interrupted copy',
        (tester) async {
      await _seedSession(
        db,
        completed: true,
        plannedMinutes: 25,
        actualMinutes: 25,
        restMinutes: 5,
        timestamp: DateTime(2026, 12, 20, 14, 30),
      );
      await _seedSession(
        db,
        completed: false,
        plannedMinutes: 25,
        actualMinutes: 12,
        restMinutes: 5,
        timestamp: DateTime(2026, 12, 20, 11, 20),
      );

      await _pumpFocus(tester, db: db, disableAnimations: true);
      await tester.ensureVisible(find.text('Ver todo'));
      await tester.pump();
      await tester.tap(find.text('Ver todo'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      await tester.tap(find.text('Sesión completada'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(find.text('Fecha del zarpe'), findsOneWidget);
      expect(find.text('2026-12-20'), findsOneWidget);
      expect(
        tester
            .widgetList<FaroAvatar>(find.byType(FaroAvatar))
            .any((avatar) => avatar.size == 140),
        isTrue,
      );
      expect(
        find.descendant(
          of: find.byType(Dialog),
          matching: find.byType(VesselTravelWidget),
        ),
        findsOneWidget,
      );
      expect(find.text('Tiempo navegado'), findsOneWidget);
      expect(find.text('25 min (Planeado: 25 min)'), findsOneWidget);
      expect(find.text('Tiempo de descanso en puerto'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(Dialog),
          matching: find.text('5 min'),
        ),
        findsOneWidget,
      );
      expect(find.text('Estado final del velero'), findsOneWidget);
      expect(
        find.text('Nave amarrada a salvo en el muelle'),
        findsOneWidget,
      );
      expect(find.text('Cerrar bitácora'), findsOneWidget);

      await tester.ensureVisible(find.text('Cerrar bitácora'));
      await tester.pump();
      await tester.tap(find.text('Cerrar bitácora'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.text('Fecha del zarpe'), findsNothing);

      await tester.tap(find.text('Sesión interrumpida'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(find.text('Fecha del zarpe'), findsOneWidget);
      expect(find.text('12 min (Planeado: 25 min)'), findsOneWidget);
      expect(find.text('Tiempo de descanso en puerto'), findsOneWidget);
      expect(find.text('Estado final del velero'), findsOneWidget);
      expect(find.text('Zozobró en medio de la tormenta'), findsOneWidget);
      expect(find.text('Cerrar bitácora'), findsOneWidget);
    });

    testWidgets('loading branch renders shimmer skeletons', (tester) async {
      final completer = Completer<void>();
      final fakeVm = _FakeFocusVm((vm) async {
        await completer.future;
        vm.setLoaded();
      });

      await _pumpFocus(
        tester,
        db: db,
        fakeVm: fakeVm,
        disableAnimations: true,
      );

      expect(find.byType(ShimmerSkeleton), findsNWidgets(6));

      completer.complete();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 120));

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

      await _pumpFocus(tester, db: db, fakeVm: fakeVm);

      expect(find.byType(AppAlert), findsOneWidget);
      expect(
        find.textContaining('No se pudo cargar tu bitácora:'),
        findsOneWidget,
      );
      expect(find.textContaining('sin conexión'), findsOneWidget);
      expect(find.widgetWithText(AppButton, 'Reintentar'), findsOneWidget);

      await tester.ensureVisible(find.text('Reintentar'));
      await tester.pump();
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
        timestamp: DateTime(
          now.year,
          now.month,
          now.day,
          now.hour,
          now.minute,
        ).subtract(const Duration(minutes: 10)),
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
