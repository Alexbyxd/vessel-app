import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vessel_app/database/database.dart';
import 'package:vessel_app/features/calendar/view/calendar_screen.dart';
import 'package:vessel_app/features/calendar/viewmodel/calendar_vm.dart';
import 'package:vessel_app/shared/avatar/faro_avatar.dart';
import 'package:vessel_app/shared/ui/app_alert.dart';
import 'package:vessel_app/shared/ui/glass_surface.dart';
import 'package:vessel_app/shared/ui/shimmer_skeleton.dart';
import 'package:vessel_app/shared/ui/faro_tokens.dart';

import '../../helpers/pump_app.dart';

class _FakeCalendarVm extends CalendarVm {
  _FakeCalendarVm(this.onBuild);

  final Future<CalendarState> Function() onBuild;
  int refreshCalls = 0;
  int rescheduleCalls = 0;
  final List<(int, bool)> toggleCalls = <(int, bool)>[];
  final List<int> deleteCalls = <int>[];
  final List<DateTime> selectedDays = <DateTime>[];
  final List<DateTime> changedMonths = <DateTime>[];

  @override
  Future<CalendarState> build() => onBuild();

  @override
  Future<void> refresh() async {
    refreshCalls++;
  }

  @override
  Future<int> rescheduleOnStartup() async {
    rescheduleCalls++;
    return 0;
  }

  @override
  Future<bool> toggleActivityCompletion(int id, bool currentStatus) async {
    toggleCalls.add((id, currentStatus));
    return true;
  }

  @override
  Future<bool> deleteActivity(int id) async {
    deleteCalls.add(id);
    return true;
  }

  @override
  void selectDay(DateTime day) {
    selectedDays.add(day);
    final current = state.value;
    if (current == null) return;
    state = AsyncValue.data(
      current.copyWith(selectedDay: DateTime(day.year, day.month, day.day)),
    );
  }

  @override
  void changeMonth(DateTime month) {
    changedMonths.add(month);
    final current = state.value;
    if (current == null) return;
    state = AsyncValue.data(
      current.copyWith(focusedMonth: DateTime(month.year, month.month, 1)),
    );
  }
}

CalendarState _state({
  List<Activity> activities = const <Activity>[],
  DateTime? selectedDay,
  DateTime? focusedMonth,
  UserProfile? userProfile,
}) {
  final now = DateTime.now();
  final day = selectedDay ?? DateTime(now.year, now.month, now.day);
  return CalendarState(
    activities: activities,
    selectedDay: DateTime(day.year, day.month, day.day),
    focusedMonth: focusedMonth ?? DateTime(day.year, day.month, 1),
    isLoading: false,
    userProfile: userProfile ??
        UserProfile(
          id: 1,
          fullName: 'Capitán',
          age: 30,
          birthday: DateTime(1990, 1, 1),
        ),
  );
}

Activity _activity({
  required int id,
  required String title,
  required DateTime time,
  String? location,
  int? color,
  String? icon,
  bool isCompleted = false,
  String? description,
  String? alarmsJson,
}) {
  return Activity(
    id: id,
    title: title,
    activityTime: time,
    description: description,
    location: location,
    color: color ?? FaroColors.purple.toARGB32(),
    icon: icon ?? 'sailboat',
    isCompleted: isCompleted,
    alarmsJson: alarmsJson,
  );
}

Future<void> _pumpCalendar(
  WidgetTester tester,
  _FakeCalendarVm vm, {
  bool disableAnimations = false,
}) async {
  await pumpSamApp(
    tester,
    ProviderScope(
      key: UniqueKey(),
      overrides: [
        calendarVmProvider.overrideWith(() => vm),
      ],
      child: const CalendarScreen(),
    ),
    disableAnimations: disableAnimations,
  );
}

String _weekKey(DateTime day) =>
    'week_day_${day.year}_${day.month}_${day.day}';

void main() {
  group('CalendarScreen', () {
    testWidgets('renders the masthead with eyebrow, title, greeting and actions',
        (tester) async {
      final handle = tester.ensureSemantics();
      final vm = _FakeCalendarVm(() async => _state());
      await _pumpCalendar(tester, vm);
      await tester.pump();

      expect(find.text('Agenda'), findsOneWidget);
      final avatar = tester.widget<FaroAvatar>(find.byType(FaroAvatar));
      expect(avatar.size, 52);
      expect(avatar.outfit.bodyId, 'body_fem');
      expect(find.text('Organizá tu día de manera consciente.'), findsOneWidget);
      expect(find.textContaining('Buen'), findsOneWidget);
      expect(find.textContaining('Capitán'), findsOneWidget);

      final eyebrow = tester.widget<Text>(
        find.byKey(const ValueKey('agenda_date_eyebrow')),
      );
      expect(
        eyebrow.data,
        matches(RegExp(r'^[A-ZÁÉÍÓÚ]+ · \d{1,2} DE [A-ZÁÉÍÓÚ]+$')),
      );
      expect(find.bySemanticsLabel('Ajustes'), findsOneWidget);
      handle.dispose();
    });

    testWidgets('week strip shows day labels with today selected',
        (tester) async {
      final handle = tester.ensureSemantics();
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final vm = _FakeCalendarVm(() async => _state(selectedDay: today));
      await _pumpCalendar(tester, vm);
      await tester.pump();

      final monday = today.subtract(Duration(days: today.weekday - 1));
      const shortDays = <String>[
        'Lun',
        'Mar',
        'Mié',
        'Jue',
        'Vie',
        'Sáb',
        'Dom',
      ];

      for (int i = 0; i < 7; i++) {
        final day = monday.add(Duration(days: i));
        final dayFinder = find.byKey(ValueKey(_weekKey(day)));
        expect(dayFinder, findsOneWidget);
        expect(
          find.descendant(of: dayFinder, matching: find.text(shortDays[i])),
          findsOneWidget,
        );
        expect(
          find.descendant(of: dayFinder, matching: find.text('${day.day}')),
          findsOneWidget,
        );
      }

      final todayFinder = find.byKey(ValueKey(_weekKey(today)));
      final todayLabel = tester
          .getSemantics(todayFinder)
          .label;
      expect(todayLabel.toLowerCase(), contains('hoy'));

      final boxKey = ValueKey(
        'week_day_box_${today.year}_${today.month}_${today.day}',
      );
      final box = tester.widget<Container>(find.byKey(boxKey));
      final decoration = box.decoration! as BoxDecoration;
      expect(decoration.color, FaroColors.purple);

      expect(find.bySemanticsLabel('Mes anterior'), findsOneWidget);
      expect(find.bySemanticsLabel('Mes siguiente'), findsOneWidget);
      expect(find.textContaining('SEMANA '), findsOneWidget);
      handle.dispose();
    });

    testWidgets('progress card shows the percentage, chips and progress bar',
        (tester) async {
      final handle = tester.ensureSemantics();
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final activities = <Activity>[
        _activity(
          id: 1,
          title: 'Revisar gastos del día',
          time: DateTime(today.year, today.month, today.day, 8),
          isCompleted: true,
        ),
        _activity(
          id: 2,
          title: 'Bloque de enfoque',
          time: DateTime(today.year, today.month, today.day, 10, 30),
          isCompleted: true,
        ),
        _activity(
          id: 3,
          title: 'Caminata por la costanera',
          time: DateTime(today.year, today.month, today.day, 14),
        ),
        _activity(
          id: 4,
          title: 'Cena y bitácora',
          time: DateTime(today.year, today.month, today.day, 19, 30),
        ),
      ];
      final vm = _FakeCalendarVm(() async => _state(activities: activities));
      await _pumpCalendar(tester, vm);
      await tester.pump();

      expect(find.text('Progreso de Hoy'), findsOneWidget);
      expect(find.text('50%'), findsOneWidget);
      expect(find.text('completado'), findsOneWidget);
      expect(find.text('2 de 4 logradas'), findsOneWidget);
      expect(find.text('Paz Mental · 78%'), findsOneWidget);
      expect(
        find.bySemanticsLabel('Progreso de Hoy: 50 por ciento completado'),
        findsOneWidget,
      );

      final bar = tester.widget<LinearProgressIndicator>(
        find.byKey(const ValueKey('agenda_progress_bar')),
      );
      expect(bar.value, closeTo(0.5, 0.001));
      expect(bar.backgroundColor, FaroColors.surfaceContainerHighest);
      expect(bar.color, FaroColors.orangeDeep);
      handle.dispose();
    });

    testWidgets('activity rows show hour, title, place and ticking calls the VM',
        (tester) async {
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final activities = <Activity>[
        _activity(
          id: 1,
          title: 'Revisar gastos del día',
          time: DateTime(today.year, today.month, today.day, 8),
          location: 'Escritorio',
          color: FaroColors.purple.toARGB32(),
          isCompleted: true,
        ),
        _activity(
          id: 2,
          title: 'Caminata por la costanera',
          time: DateTime(today.year, today.month, today.day, 14),
          location: 'Costanera',
          color: FaroColors.orangeDeep.toARGB32(),
        ),
      ];
      final vm = _FakeCalendarVm(() async => _state(activities: activities));
      await _pumpCalendar(tester, vm);
      await tester.pump();

      expect(find.text('Actividades de Hoy'), findsOneWidget);
      expect(find.text('08:00'), findsOneWidget);
      expect(find.text('Revisar gastos del día'), findsOneWidget);
      expect(find.text('Lugar: Escritorio'), findsOneWidget);
      expect(find.text('14:00'), findsOneWidget);
      expect(find.text('Caminata por la costanera'), findsOneWidget);
      expect(find.text('Lugar: Costanera'), findsOneWidget);

      final completedTitle = tester.widget<Text>(
        find.text('Revisar gastos del día'),
      );
      expect(completedTitle.style?.decoration, TextDecoration.lineThrough);

      final tick = find.byKey(const ValueKey('activity_tick_2'));
      await tester.ensureVisible(tick);
      await tester.pump();
      await tester.tap(tick);
      await tester.pump();

      expect(vm.toggleCalls, <(int, bool)>[(2, false)]);
    });

    testWidgets('activity rows stamp the next pending activity and later ones',
        (tester) async {
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final activities = <Activity>[
        _activity(
          id: 1,
          title: 'Revisar gastos del día',
          time: DateTime(today.year, today.month, today.day, 8),
          isCompleted: true,
        ),
        _activity(
          id: 2,
          title: 'Bloque de enfoque',
          time: DateTime(today.year, today.month, today.day, 10, 30),
        ),
        _activity(
          id: 3,
          title: 'Caminata por la costanera',
          time: DateTime(today.year, today.month, today.day, 14),
        ),
      ];
      final vm = _FakeCalendarVm(() async => _state(activities: activities));
      await _pumpCalendar(tester, vm);
      await tester.pump();

      expect(find.text('Próxima'), findsOneWidget);
      expect(find.text('Más tarde'), findsOneWidget);
    });

    testWidgets('renders the glass FAB with semantics', (tester) async {
      final handle = tester.ensureSemantics();
      final vm = _FakeCalendarVm(() async => _state());
      await _pumpCalendar(tester, vm);
      await tester.pump();

      expect(find.bySemanticsLabel('Nueva actividad'), findsOneWidget);
      expect(find.text('Nueva actividad'), findsOneWidget);
      final glass = tester.widget<GlassSurface>(
        find.ancestor(
          of: find.text('Nueva actividad'),
          matching: find.byType(GlassSurface),
        ),
      );
      expect(glass.height, 56);
      handle.dispose();
    });

    testWidgets('loading branch renders ShimmerSkeleton blocks',
        (tester) async {
      final pending = Completer<CalendarState>();
      final vm = _FakeCalendarVm(() => pending.future);
      await _pumpCalendar(tester, vm);
      await tester.pump();

      expect(find.byType(ShimmerSkeleton), findsAtLeastNWidgets(3));
    });

    testWidgets('error branch shows AppAlert and Reintentar refreshes',
        (tester) async {
      final vm = _FakeCalendarVm(
        () async => throw StateError('fallo de prueba'),
      );
      await _pumpCalendar(tester, vm);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.byType(AppAlert), findsOneWidget);
      expect(find.textContaining('Error al cargar la agenda:'), findsOneWidget);
      expect(find.text('Reintentar'), findsOneWidget);

      final before = vm.refreshCalls;
      await tester.tap(find.text('Reintentar'));
      await tester.pump();
      expect(vm.refreshCalls, greaterThan(before));
    });

    testWidgets('selecting a day and navigating months updates the VM',
        (tester) async {
      final selected = DateTime(2026, 12, 20);
      final vm = _FakeCalendarVm(
        () async => _state(
          selectedDay: selected,
          focusedMonth: DateTime(2026, 12, 1),
        ),
      );
      await _pumpCalendar(tester, vm);
      await tester.pump();

      final monday = selected.subtract(Duration(days: selected.weekday - 1));
      final tuesday = monday.add(const Duration(days: 1));
      await tester.tap(find.byKey(ValueKey(_weekKey(tuesday))));
      await tester.pump();
      expect(vm.selectedDays.last, tuesday);

      await tester.tap(find.byKey(const ValueKey('week_next_month')));
      await tester.pump();
      expect(vm.changedMonths.last, DateTime(2027, 1, 1));
      expect(find.text('Enero 2027'), findsOneWidget);
    });

    testWidgets('reduced motion renders the same information with end state',
        (tester) async {
      final handle = tester.ensureSemantics();
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final vm = _FakeCalendarVm(
        () async => _state(
          activities: <Activity>[
            _activity(
              id: 2,
              title: 'Caminata por la costanera',
              time: DateTime(today.year, today.month, today.day, 14),
              location: 'Costanera',
            ),
          ],
        ),
      );
      await _pumpCalendar(tester, vm, disableAnimations: true);
      await tester.pump();

      expect(find.text('Agenda'), findsOneWidget);
      final avatar = tester.widget<FaroAvatar>(find.byType(FaroAvatar));
      expect(avatar.size, 52);
      expect(avatar.outfit.bodyId, 'body_fem');
      expect(find.text('Organizá tu día de manera consciente.'), findsOneWidget);
      expect(find.text('Caminata por la costanera'), findsOneWidget);
      expect(find.text('Lugar: Costanera'), findsOneWidget);
      expect(find.text('0%'), findsOneWidget);
      expect(find.byType(ShimmerSkeleton), findsNothing);

      final fades = tester.widgetList<FadeTransition>(
        find.descendant(
          of: find.byType(CalendarScreen),
          matching: find.byType(FadeTransition),
        ),
      );
      for (final fade in fades) {
        expect(fade.opacity.value, 1.0);
      }

      final tick = find.byKey(const ValueKey('activity_tick_2'));
      await tester.ensureVisible(tick);
      await tester.pump();
      await tester.tap(tick);
      await tester.pump();
      expect(vm.toggleCalls, <(int, bool)>[(2, false)]);
      handle.dispose();
    });
  });
}
