import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vessel_app/database/database.dart';
import 'package:vessel_app/features/rewards/credit_rules.dart';
import 'package:vessel_app/features/rewards/rewards_service.dart';

void main() {
  group('RewardsService', () {
    late AppDatabase db;

    setUp(() {
      db = AppDatabase(NativeDatabase.memory());
    });

    tearDown(() async {
      await db.close();
    });

    Future<void> seedEntry(
      int amount,
      String sourceKey,
      DateTime createdAt,
    ) {
      return db.creditEntryDao.insertEntry(
        CreditEntriesCompanion.insert(
          amount: amount,
          reason: 'seed',
          sourceKey: sourceKey,
          createdAt: createdAt,
        ),
      );
    }

    test('award es idempotente por sourceKey', () async {
      final service = RewardsService(
        db,
        now: () => DateTime(2026, 3, 10, 12),
      );

      final first = await service.award(
        amount: 1,
        reason: 'Enfoque',
        sourceKey: 'focus:1',
      );
      expect(first, isNotNull);
      expect(first!.amount, 1);
      expect(first.reason, 'Enfoque');
      expect(first.balance, 1);

      final second = await service.award(
        amount: 1,
        reason: 'Enfoque',
        sourceKey: 'focus:1',
      );
      expect(second, isNull);

      final entries = await db.creditEntryDao.allEntries();
      expect(entries, hasLength(1));
      expect(await service.balance(), 1);
    });

    test('balance suma todos los movimientos del libro', () async {
      final service = RewardsService(
        db,
        now: () => DateTime(2026, 3, 10, 12),
      );

      final first = await service.award(
        amount: 3,
        reason: 'Meta',
        sourceKey: 'goal:1',
      );
      expect(first!.balance, 3);

      final second = await service.award(
        amount: 4,
        reason: 'Diario',
        sourceKey: 'diary:2026-03-10',
      );
      expect(second!.balance, 7);
      expect(await service.balance(), 7);
    });

    test('racha de 7 días otorga +5 una sola vez por semana ISO', () async {
      final now = DateTime(2026, 3, 10, 12); // martes de 2026-W11
      for (var offset = 6; offset >= 1; offset--) {
        await seedEntry(
          1,
          'seed:$offset',
          DateTime(2026, 3, 10 - offset, 10),
        );
      }

      final service = RewardsService(db, now: () => now);
      final event = await service.award(
        amount: 1,
        reason: 'Enfoque',
        sourceKey: 'focus:42',
      );

      expect(event, isNotNull);
      // 6 seeds + 1 enfoque + 5 de racha.
      expect(event!.balance, 12);

      final entries = await db.creditEntryDao.allEntries();
      final streaks =
          entries.where((e) => e.sourceKey.startsWith('streak:')).toList();
      expect(streaks, hasLength(1));
      expect(streaks.first.sourceKey, 'streak:2026-W11');
      expect(streaks.first.amount, 5);
      expect(streaks.first.reason, 'Racha de 7 días');

      // Otro movimiento en la misma semana ISO no vuelve a pagar la racha.
      final second = await service.award(
        amount: 2,
        reason: 'Diario',
        sourceKey: 'diary:2026-03-10',
      );
      expect(second!.balance, 14);
      final entriesAfter = await db.creditEntryDao.allEntries();
      expect(
        entriesAfter.where((e) => e.sourceKey.startsWith('streak:')),
        hasLength(1),
      );
      expect(await service.balance(), 14);
    });

    test('racha incompleta no otorga créditos', () async {
      // Faltan el día -4: la racha de 7 días calendario está cortada.
      for (final offset in [6, 5, 3, 2, 1]) {
        await seedEntry(
          1,
          'seed:$offset',
          DateTime(2026, 3, 10 - offset, 10),
        );
      }

      final service = RewardsService(
        db,
        now: () => DateTime(2026, 3, 10, 12),
      );
      final event = await service.award(
        amount: 1,
        reason: 'Enfoque',
        sourceKey: 'focus:7',
      );

      expect(event!.balance, 6);
      final entries = await db.creditEntryDao.allEntries();
      expect(
        entries.where((e) => e.sourceKey.startsWith('streak:')),
        isEmpty,
      );
    });
  });

  group('RewardsService.awardActivity', () {
    late AppDatabase db;

    setUp(() => db = AppDatabase(NativeDatabase.memory()));
    tearDown(() => db.close());

    test('paga una vez por actividad y respeta el tope diario de 8', () async {
      final service = RewardsService(db, now: () => DateTime(2026, 3, 10, 12));

      for (var id = 1; id <= maxActivitiesPerDay + 2; id++) {
        await service.awardActivity(activityId: id, reason: 'Actividad completada');
      }

      final entries = await db.creditEntryDao.allEntries();
      final activityEntries =
          entries.where((e) => e.sourceKey.startsWith('activity:'));
      expect(activityEntries, hasLength(maxActivitiesPerDay));
      expect(await service.balance(), maxActivitiesPerDay * creditsForActivity);

      // Repetir una ya pagada devuelve null y no inserta nada nuevo.
      final again =
          await service.awardActivity(activityId: 1, reason: 'Actividad completada');
      expect(again, isNull);
      expect(await service.balance(), maxActivitiesPerDay * creditsForActivity);
    });
  });
}
