import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vessel_app/core/providers.dart';
import 'package:vessel_app/database/database.dart';
import 'package:vessel_app/features/focus/viewmodel/focus_vm.dart';
import 'package:vessel_app/features/rewards/credit_rules.dart';
import 'package:vessel_app/features/rewards/rewards_providers.dart';

/// Completa una sesión de enfoque real (1 min de estudio + 1 min de descanso)
/// y verifica el hook de créditos `focus:<sessionId>` a nivel de viewmodel.
void main() {
  testWidgets('Enfoque: completar una sesión paga créditos una vez', (
    tester,
  ) async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final container = ProviderContainer(
      overrides: [dbProvider.overrideWithValue(db)],
    );
    addTearDown(container.dispose);

    final vm = container.read(focusVmProvider.notifier);
    expect(container.read(focusVmProvider).phase, FocusPhase.idle);

    // 1 min de estudio + 1 min de descanso: al vencer el descanso la sesión
    // se marca completada y se dispara el hook de recompensa.
    vm.setDurations(1, 1);
    vm.start();
    expect(container.read(focusVmProvider).phase, FocusPhase.study);

    for (var i = 0; i < 130; i++) {
      await tester.pump(const Duration(seconds: 1));
    }
    await tester.pump();

    final entries = await db.creditEntryDao.allEntries();
    final focusEntries =
        entries.where((e) => e.sourceKey.startsWith('focus:')).toList();
    expect(focusEntries, hasLength(1));
    expect(focusEntries.single.sourceKey, startsWith('focus:'));
    expect(focusEntries.single.amount, creditsForFocus(60));
    expect(focusEntries.single.reason, 'Sesión de enfoque completada');

    final sessions = await db.focusSessionDao.getFocusSessions();
    expect(sessions, hasLength(1));
    expect(sessions.single.wasCompleted, isTrue);

    final balance = await db.creditEntryDao.balance();
    expect(balance, greaterThanOrEqualTo(creditsForFocus(60)));
    expect(container.read(rewardFeedProvider)?.amount, creditsForFocus(60));
  });

  testWidgets('Enfoque: una sesión abandonada no paga créditos', (
    tester,
  ) async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final container = ProviderContainer(
      overrides: [dbProvider.overrideWithValue(db)],
    );
    addTearDown(container.dispose);

    final vm = container.read(focusVmProvider.notifier);
    vm.setDurations(1, 1);
    vm.start();
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(seconds: 1));
    }
    await vm.cancel();
    await tester.pump();

    final entries = await db.creditEntryDao.allEntries();
    expect(entries.where((e) => e.sourceKey.startsWith('focus:')), isEmpty);
    expect(await db.creditEntryDao.balance(), 0);
  });
}
