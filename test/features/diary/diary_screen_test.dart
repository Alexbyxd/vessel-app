import 'dart:async';
import 'dart:ui' show Tristate;

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vessel_app/core/providers.dart';
import 'package:vessel_app/database/database.dart';
import 'package:vessel_app/features/dashboard/view/widgets/faro_loading.dart';
import 'package:vessel_app/features/diary/view/diary_screen.dart';
import 'package:vessel_app/features/diary/view/views/diary_shared.dart';
import 'package:vessel_app/features/diary/viewmodel/diary_vm.dart';
import 'package:vessel_app/shared/avatar/faro_avatar.dart';

import '../../helpers/pump_app.dart';

DiaryEntry _entry({
  int id = 1,
  String title = 'Viento en popa en el puerto',
  String content =
      'Hoy solté amarras temprano: ordené mis finanzas y completé dos bloques de enfoque.',
  String mood = 'calm',
  DateTime? date,
}) {
  return DiaryEntry(
    id: id,
    title: title,
    content: content,
    mood: mood,
    date: date ?? DateTime.now(),
  );
}

DiaryState _state({
  List<DiaryEntry> entries = const <DiaryEntry>[],
  DateTime? selectedFilterDate,
  UserProfile? userProfile,
  bool isLoading = false,
}) {
  return DiaryState(
    entries: entries,
    selectedFilterDate: selectedFilterDate ?? DateTime.now(),
    isLoading: isLoading,
    userProfile: userProfile ??
        UserProfile(
          id: 1,
          fullName: 'Alex Vance',
          age: 28,
          birthday: DateTime(1996, 5, 20),
        ),
  );
}

typedef _AddEntryFn = Future<bool> Function({
  required String title,
  required String content,
  required String mood,
  required DateTime date,
});

typedef _DeleteEntryFn = Future<bool> Function(int id);

class _FakeDiaryVm extends DiaryVm {
  _FakeDiaryVm(
    this.onBuild, {
    this.onAdd,
    this.onDelete,
  });

  final Future<DiaryState> Function() onBuild;
  final _AddEntryFn? onAdd;
  final _DeleteEntryFn? onDelete;
  int buildCalls = 0;
  int refreshCalls = 0;
  int addCalls = 0;
  int updateCalls = 0;
  int deleteCalls = 0;

  @override
  Future<DiaryState> build() {
    buildCalls++;
    return onBuild();
  }

  @override
  Future<void> refresh() async {
    refreshCalls++;
  }

  @override
  Future<bool> addEntry({
    required String title,
    required String content,
    required String mood,
    required DateTime date,
  }) async {
    addCalls++;
    final callback = onAdd;
    if (callback != null) {
      return callback(
        title: title,
        content: content,
        mood: mood,
        date: date,
      );
    }
    return true;
  }

  @override
  Future<bool> updateEntry({
    required int id,
    required String title,
    required String content,
    required String mood,
    required DateTime date,
  }) async {
    updateCalls++;
    return true;
  }

  @override
  Future<bool> deleteEntry(int id) async {
    deleteCalls++;
    final callback = onDelete;
    if (callback != null) {
      return callback(id);
    }
    return true;
  }
}

Future<void> _pumpDiary(
  WidgetTester tester,
  _FakeDiaryVm vm, {
  bool disableAnimations = false,
}) async {
  final db = AppDatabase(NativeDatabase.memory());
  addTearDown(db.close);
  await tester.pumpWidget(
    ProviderScope(
      key: UniqueKey(),
      overrides: [
        dbProvider.overrideWithValue(db),
        diaryVmProvider.overrideWith(() => vm),
      ],
      child: samAppWrapper(
        const DiaryScreen(),
        disableAnimations: disableAnimations,
      ),
    ),
  );
  await tester.pump();
}

Future<void> _pumpReadyData(
  WidgetTester tester,
  DiaryState state, {
  bool disableAnimations = false,
}) async {
  final vm = _FakeDiaryVm(() async => state);
  await _pumpDiary(tester, vm, disableAnimations: disableAnimations);
  await tester.pump(const Duration(milliseconds: 900));
}

Future<void> _drainSnack(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: 5));
  await tester.pump();
}

Future<void> _openEntryRow(WidgetTester tester, int id) async {
  final row = find.byKey(ValueKey('diary_entry_row_$id'));
  await tester.ensureVisible(row);
  await tester.pump();
  await tester.tap(row);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
}

void main() {
  group('DiaryScreen', () {
    testWidgets('renders masthead title, eyebrow, greeting and subtitle',
        (tester) async {
      final handle = tester.ensureSemantics();
      await _pumpReadyData(tester, _state());

      expect(find.text('Diario'), findsOneWidget);
      final avatar = tester.widget<FaroAvatar>(find.byType(FaroAvatar));
      expect(avatar.size, 52);
      expect(avatar.outfit.bodyId, 'body_fem');
      expect(find.text('Tu bitácora de viaje interior.'), findsOneWidget);
      expect(find.textContaining('Alex Vance'), findsOneWidget);

      final eyebrow = tester.widget<Text>(
        find.byKey(const ValueKey('diary_eyebrow')),
      );
      expect(eyebrow.data, 'MAREA DE DIARIO');

      final dateLabel = tester.widget<Text>(
        find.byKey(const ValueKey('diary_date_eyebrow')),
      );
      expect(
        dateLabel.data,
        matches(RegExp(r'^[A-ZÁÉÍÓÚ]+ · \d{1,2} DE [A-ZÁÉÍÓÚ]+$')),
      );

      expect(
        find.bySemanticsLabel('Ajustes'),
        findsOneWidget,
      );
      expect(find.text('Faro de Paz Mental'), findsOneWidget);
      expect(find.text('EN TIEMPO REAL'), findsOneWidget);
      handle.dispose();
    });

    testWidgets('today card shows the entry title and snippet',
        (tester) async {
      await _pumpReadyData(
        tester,
        _state(
          entries: <DiaryEntry>[
            _entry(
              title: 'Viento en popa en el puerto',
              content:
                  'Hoy solté amarras temprano y respiré hondo antes de escribir.',
            ),
          ],
        ),
      );

      expect(find.byKey(const ValueKey('diary_today_card')), findsOneWidget);
      expect(find.text('Entrada de hoy'), findsOneWidget);
      expect(find.text('Viento en popa en el puerto'), findsWidgets);
      expect(
        find.text(
          'Hoy solté amarras temprano y respiré hondo antes de escribir.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('today card shows the empty state copy without today entry',
        (tester) async {
      await _pumpReadyData(
        tester,
        _state(
          entries: <DiaryEntry>[
            _entry(
              id: 2,
              title: 'Ayer',
              date: DateTime.now().subtract(const Duration(days: 2)),
            ),
          ],
        ),
      );

      expect(find.text('Entrada de hoy'), findsOneWidget);
      expect(find.text('Aún no registraste tu día'), findsOneWidget);
      expect(
        find.text(
          'Escribir en el diario aclara tus ideas y relaja la mente.',
        ),
        findsOneWidget,
      );
    });

    testWidgets(
        'renders six mood chips, marks the latest mood selected and updates on LikeBounce press',
        (tester) async {
      final handle = tester.ensureSemantics();
      await _pumpReadyData(
        tester,
        _state(entries: <DiaryEntry>[_entry(mood: 'calm')]),
      );

      for (final label in const <String>[
        'Feliz',
        'Triste',
        'Neutral',
        'Estresado',
        'Ansioso',
        'Calmado',
      ]) {
        expect(find.text(label), findsWidgets);
      }

      expect(
        tester
            .getSemantics(find.byKey(const ValueKey('diary_mood_chip_calm')))
            .flagsCollection
            .isSelected,
        Tristate.isTrue,
      );
      expect(
        tester
            .getSemantics(find.byKey(const ValueKey('diary_mood_chip_happy')))
            .flagsCollection
            .isSelected,
        Tristate.isFalse,
      );

      await tester.tap(
        find.byKey(const ValueKey('diary_mood_chip_happy')),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 70));

      expect(
        tester
            .getSemantics(find.byKey(const ValueKey('diary_mood_chip_happy')))
            .flagsCollection
            .isSelected,
        Tristate.isTrue,
      );
      expect(
        tester
            .getSemantics(find.byKey(const ValueKey('diary_mood_chip_calm')))
            .flagsCollection
            .isSelected,
        Tristate.isFalse,
      );

      final bounce = tester.widget<Transform>(
        find.byKey(const ValueKey('diary_mood_bounce_happy')),
      );
      expect(bounce.transform.storage[0], greaterThan(1.0));

      await tester.pump(const Duration(milliseconds: 420));
      final settled = tester.widget<Transform>(
        find.byKey(const ValueKey('diary_mood_bounce_happy')),
      );
      expect(settled.transform.storage[0], closeTo(1.0, 0.01));
      handle.dispose();
    });

    testWidgets('Escribir opens the entry editor', (tester) async {
      final handle = tester.ensureSemantics();
      await _pumpReadyData(tester, _state());

      await tester.tap(find.text('Escribir'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.text('Nueva bitácora'), findsOneWidget);
      expect(find.text('Registrá tu navegación interior'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('diary_editor_title_field')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('diary_editor_content_field')),
        findsOneWidget,
      );
      expect(find.text('Guardar'), findsOneWidget);
      expect(find.text('Cancelar'), findsOneWidget);
      expect(find.text('Cerrar'), findsOneWidget);
      for (final emotion in const <String>[
        'Feliz',
        'Triste',
        'Neutral',
        'Estresado',
        'Ansioso',
        'Calmado',
      ]) {
        expect(
          find.bySemanticsLabel('Elegir ánimo $emotion'),
          findsOneWidget,
        );
      }
      handle.dispose();
    });

    testWidgets('renders enriched recent entries rows', (tester) async {
      final now = DateTime.now();
      await _pumpReadyData(
        tester,
        _state(
          entries: <DiaryEntry>[
            _entry(
              id: 11,
              title: 'Brisa ligera antes de dormir',
              content:
                  'Cerré el día con una caminata corta y la cabeza tranquila.',
              mood: 'neutral',
              date: now.subtract(const Duration(days: 1)),
            ),
            _entry(
              id: 12,
              title: 'Remando contra la marea',
              content: 'Tuve mucho trabajo, pero marqué prioridades.',
              mood: 'stressed',
              date: now.subtract(const Duration(days: 3)),
            ),
          ],
        ),
      );

      await tester.ensureVisible(find.text('Entradas Recientes'));
      await tester.pump();

      expect(find.byKey(const ValueKey('diary_entry_row_11')), findsOneWidget);
      expect(find.byKey(const ValueKey('diary_entry_row_12')), findsOneWidget);
      expect(find.text('Brisa ligera antes de dormir'), findsOneWidget);
      expect(find.text('Remando contra la marea'), findsOneWidget);
      expect(
        find.text('Cerré el día con una caminata corta y la cabeza tranquila.'),
        findsOneWidget,
      );
    });

    testWidgets('timeline keeps date grouping and mood filtering',
        (tester) async {
      final now = DateTime.now();
      await _pumpReadyData(
        tester,
        _state(
          entries: <DiaryEntry>[
            _entry(
              id: 21,
              title: 'Viento en popa en el puerto',
              mood: 'calm',
              date: now,
            ),
            _entry(
              id: 22,
              title: 'Remando contra la marea',
              mood: 'stressed',
              date: now.subtract(const Duration(days: 1)),
            ),
          ],
        ),
      );

      await tester.tap(find.text('Línea de Tiempo'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.text('Hoy'), findsOneWidget);
      expect(find.text('Ayer'), findsOneWidget);
      expect(find.text('Viento en popa en el puerto'), findsOneWidget);
      expect(find.text('Remando contra la marea'), findsOneWidget);

      await tester.tap(find.text('Estresado').first);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Hoy'), findsNothing);
      expect(find.text('Viento en popa en el puerto'), findsNothing);
      expect(find.text('Remando contra la marea'), findsOneWidget);
    });

    testWidgets('loading branch renders Faro shimmer blocks',
        (tester) async {
      final pending = Completer<DiaryState>();
      final vm = _FakeDiaryVm(() => pending.future);
      await _pumpDiary(tester, vm);
      await tester.pump();

      expect(find.text('Diario'), findsOneWidget);
      expect(find.byType(FaroShimmerBlock), findsAtLeastNWidgets(2));
    });

    testWidgets('error branch shows Faro error panel and Reintentar re-reads provider',
        (tester) async {
      final vm = _FakeDiaryVm(
        () async => throw StateError('fallo de prueba'),
      );
      await _pumpDiary(tester, vm);
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.byKey(const ValueKey('diary_error_panel')), findsOneWidget);
      expect(
        find.textContaining('Error al cargar la bitácora:'),
        findsOneWidget,
      );
      expect(find.text('Reintentar'), findsOneWidget);

      final before = vm.refreshCalls;
      await tester.tap(find.text('Reintentar'));
      await tester.pump();
      expect(vm.refreshCalls, greaterThan(before));
    });

    testWidgets('reduced motion renders the same information with final state',
        (tester) async {
      final handle = tester.ensureSemantics();
      await _pumpReadyData(
        tester,
        _state(
          entries: <DiaryEntry>[
            _entry(
              title: 'Sol en la cubierta',
              content: 'Terminé el bloque de enfoque y celebré con un mate.',
              mood: 'happy',
            ),
          ],
        ),
        disableAnimations: true,
      );

      expect(find.text('Diario'), findsOneWidget);
      expect(find.byKey(const ValueKey('diary_date_eyebrow')), findsOneWidget);
      expect(find.text('Sol en la cubierta'), findsWidgets);
      expect(find.text('Entradas del Mes'), findsOneWidget);
      expect(find.text('Ánimo Actual'), findsOneWidget);
      expect(find.text('Entradas Recientes'), findsOneWidget);
      expect(find.text('Escribir'), findsOneWidget);

      final fades = tester
          .widgetList<FadeTransition>(
            find.descendant(
              of: find.byType(DiaryScreen),
              matching: find.byType(FadeTransition),
            ),
          )
          .toList();
      for (final fade in fades) {
        expect(fade.opacity.value, 1.0);
      }

      for (final mood in const <String>[
        'happy',
        'sad',
        'neutral',
        'stressed',
        'anxious',
        'calm',
      ]) {
        final bounce = tester.widget<Transform>(
          find.byKey(ValueKey('diary_mood_bounce_$mood')),
        );
        expect(bounce.transform.storage[0], closeTo(1.0, 0.001));
      }

      expect(
        tester
            .getSemantics(find.byKey(const ValueKey('diary_mood_chip_happy')))
            .flagsCollection
            .isSelected,
        Tristate.isTrue,
      );

      await tester.tap(find.text('Escribir'));
      await tester.pump();
      expect(find.text('Nueva bitácora'), findsOneWidget);
      await tester.tap(find.text('Cerrar'));
      await tester.pump();
      expect(find.text('Nueva bitácora'), findsNothing);
      handle.dispose();
    });

    testWidgets('editor validates required fields and saves with success snack',
        (tester) async {
      String? savedTitle;
      String? savedContent;
      String? savedMood;
      final vm = _FakeDiaryVm(
        () async => _state(),
        onAdd: ({
          required String title,
          required String content,
          required String mood,
          required DateTime date,
        }) async {
          savedTitle = title;
          savedContent = content;
          savedMood = mood;
          return true;
        },
      );
      await _pumpDiary(tester, vm);
      await tester.pump(const Duration(milliseconds: 900));

      await tester.tap(find.text('Escribir'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      await tester.tap(find.text('Guardar'));
      await tester.pump();
      // Con título y contenido vacíos se reportan los dos errores a la vez.
      expect(find.text('El título es obligatorio'), findsOneWidget);
      expect(find.text('El contenido es obligatorio'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('diary_title_shake_1')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('diary_content_shake_1')),
        findsOneWidget,
      );
      expect(vm.addCalls, 0);

      await tester.enterText(
        find.byKey(const ValueKey('diary_editor_title_field')),
        'Nuevo día en cubierta',
      );
      await tester.pump();
      expect(find.text('El título es obligatorio'), findsNothing);
      expect(find.text('El contenido es obligatorio'), findsOneWidget);

      await tester.enterText(
        find.byKey(const ValueKey('diary_editor_content_field')),
        'Hoy respiré hondo y escribí.',
      );
      await tester.pump();
      expect(find.text('5 palabras'), findsOneWidget);
      expect(find.text('El contenido es obligatorio'), findsNothing);
      expect(find.text('El título es obligatorio'), findsNothing);

      await tester.tap(find.text('Guardar'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(vm.addCalls, 1);
      expect(savedTitle, 'Nuevo día en cubierta');
      expect(savedContent, 'Hoy respiré hondo y escribí.');
      expect(savedMood, 'happy');
      expect(find.text('Nueva bitácora'), findsNothing);
      expect(find.text('¡Bitácora guardada con éxito!'), findsOneWidget);
      await _drainSnack(tester);
    });

    testWidgets('detail shows mood badge, date, content chips and actions',
        (tester) async {
      final date = DateTime.now().subtract(const Duration(days: 1));
      await _pumpReadyData(
        tester,
        _state(
          entries: <DiaryEntry>[
            _entry(
              id: 11,
              title: 'Viento en popa en el puerto',
              content:
                  'Hoy solté amarras temprano y respiré hondo antes de escribir.',
              mood: 'happy',
              date: date,
            ),
          ],
        ),
      );

      await _openEntryRow(tester, 11);

      expect(find.text('Mar Calmo y Soleado'), findsWidgets);
      expect(find.text(formatDiaryDate(date)), findsOneWidget);
      expect(find.text('Viento en popa en el puerto'), findsWidgets);
      expect(find.text('10 palabras'), findsOneWidget);
      expect(find.text('Lectura de 3 seg'), findsOneWidget);
      expect(find.text('Feliz'), findsWidgets);
      expect(find.text('Editar bitácora'), findsOneWidget);
      expect(find.text('Eliminar registro'), findsOneWidget);
      expect(find.text('Cerrar'), findsOneWidget);

      await tester.tap(find.text('Cerrar'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('Eliminar registro'), findsNothing);
    });

    testWidgets('edit flow updates an entry and shows updated snack',
        (tester) async {
      final vm = _FakeDiaryVm(
        () async => _state(
          entries: <DiaryEntry>[
            _entry(
              id: 11,
              title: 'Viento en popa en el puerto',
              mood: 'calm',
              date: DateTime.now().subtract(const Duration(days: 1)),
            ),
          ],
        ),
      );
      await _pumpDiary(tester, vm);
      await tester.pump(const Duration(milliseconds: 900));

      await _openEntryRow(tester, 11);

      await tester.tap(find.text('Editar bitácora'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.text('Editar bitácora'), findsOneWidget);
      expect(find.text('Modificá tu apunte de viaje'), findsOneWidget);

      await tester.enterText(
        find.byKey(const ValueKey('diary_editor_title_field')),
        'Viento en popa al atardecer',
      );
      await tester.tap(find.text('Guardar'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(vm.updateCalls, 1);
      expect(find.text('Editar bitácora'), findsNothing);
      expect(find.text('¡Bitácora actualizada!'), findsOneWidget);
      await _drainSnack(tester);
    });

    testWidgets('delete confirmation cancels and deletes with snack',
        (tester) async {
      final vm = _FakeDiaryVm(
        () async => _state(
          entries: <DiaryEntry>[
            _entry(
              id: 11,
              title: 'Viento en popa en el puerto',
              mood: 'calm',
              date: DateTime.now().subtract(const Duration(days: 1)),
            ),
          ],
        ),
      );
      await _pumpDiary(tester, vm);
      await tester.pump(const Duration(milliseconds: 900));

      await _openEntryRow(tester, 11);
      await tester.tap(find.text('Eliminar registro'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.text('¿Eliminar bitácora?'), findsOneWidget);
      expect(
        find.text(
          '¿Estás seguro de que quieres eliminar esta entrada de la bitácora?',
        ),
        findsOneWidget,
      );
      expect(find.text('Cancelar'), findsOneWidget);
      expect(find.text('Eliminar'), findsOneWidget);

      await tester.tap(find.text('Cancelar'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('¿Eliminar bitácora?'), findsNothing);
      expect(vm.deleteCalls, 0);

      await _openEntryRow(tester, 11);
      await tester.tap(find.text('Eliminar registro'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      await tester.tap(find.text('Eliminar'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(vm.deleteCalls, 1);
      expect(find.text('¿Eliminar bitácora?'), findsNothing);
      expect(find.text('Entrada eliminada.'), findsOneWidget);
      await _drainSnack(tester);
    });

    testWidgets('save and delete failures show error snacks',
        (tester) async {
      final vm = _FakeDiaryVm(
        () async => _state(
          entries: <DiaryEntry>[
            _entry(
              id: 11,
              title: 'Viento en popa en el puerto',
              mood: 'calm',
              date: DateTime.now().subtract(const Duration(days: 1)),
            ),
          ],
        ),
        onAdd: ({
          required String title,
          required String content,
          required String mood,
          required DateTime date,
        }) async =>
            false,
        onDelete: (id) async => false,
      );
      await _pumpDiary(tester, vm);
      await tester.pump(const Duration(milliseconds: 900));

      await tester.tap(find.text('Escribir'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      await tester.enterText(
        find.byKey(const ValueKey('diary_editor_title_field')),
        'Bitácora fallida',
      );
      await tester.enterText(
        find.byKey(const ValueKey('diary_editor_content_field')),
        'Contenido que no se guarda.',
      );
      await tester.tap(find.text('Guardar'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(vm.addCalls, 1);
      expect(find.text('Nueva bitácora'), findsOneWidget);
      expect(find.text('Ocurrió un error al guardar.'), findsOneWidget);

      await tester.tap(find.text('Cerrar'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('Nueva bitácora'), findsNothing);

      await _openEntryRow(tester, 11);
      await tester.tap(find.text('Eliminar registro'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      await tester.tap(find.text('Eliminar'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(vm.deleteCalls, 1);
      expect(find.text('Ocurrió un error al eliminar.'), findsOneWidget);
      await _drainSnack(tester);
    });
  });
}
