import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:drift/native.dart';
import 'package:vessel_app/database/database.dart';
import 'package:vessel_app/core/providers.dart';
import 'package:vessel_app/features/focus/viewmodel/focus_vm.dart';
import 'package:vessel_app/features/focus/view/focus_screen.dart';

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

    testWidgets('FocusScreen renders Luxury Header, Headline, and Timer Controls', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            dbProvider.overrideWithValue(db),
          ],
          child: const MaterialApp(
            home: FocusScreen(),
          ),
        ),
      );

      // Pump initial frame + microtasks
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // Check Editorial Headline
      expect(find.textContaining('Navega en aguas de'), findsOneWidget);
      expect(find.textContaining('concentración profunda.'), findsOneWidget);

      // Check Start Button
      expect(find.text('Iniciar Travesía'), findsOneWidget);

      // Check Sliders Card
      expect(find.text('Configuración de la Travesía'), findsOneWidget);
      expect(find.text('Tiempo de Enfoque'), findsOneWidget);
      expect(find.text('Tiempo de Descanso'), findsOneWidget);

      // Check Bitácora Header
      expect(find.text('Bitácora de Viaje'), findsOneWidget);
    });
  });
}
