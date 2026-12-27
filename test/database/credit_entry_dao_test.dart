import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vessel_app/database/database.dart';

void main() {
  group('CreditEntryDao', () {
    late AppDatabase db;

    setUp(() {
      db = AppDatabase(NativeDatabase.memory());
    });

    tearDown(() async {
      await db.close();
    });

    CreditEntriesCompanion entry({
      required int amount,
      required String reason,
      required String sourceKey,
      required DateTime createdAt,
    }) {
      return CreditEntriesCompanion.insert(
        amount: amount,
        reason: reason,
        sourceKey: sourceKey,
        createdAt: createdAt,
      );
    }

    test('insertEntry y allEntries ordena por createdAt descendente', () async {
      final olderId = await db.creditEntryDao.insertEntry(
        entry(
          amount: 5,
          reason: 'Racha de 7 días',
          sourceKey: 'streak:2026-W10',
          createdAt: DateTime(2026, 3, 2, 9),
        ),
      );
      final newerId = await db.creditEntryDao.insertEntry(
        entry(
          amount: 2,
          reason: 'Diario',
          sourceKey: 'diary:2026-03-03',
          createdAt: DateTime(2026, 3, 3, 20),
        ),
      );

      expect(olderId, isNot(equals(newerId)));

      final entries = await db.creditEntryDao.allEntries();
      expect(entries.map((e) => e.sourceKey).toList(), [
        'diary:2026-03-03',
        'streak:2026-W10',
      ]);
    });

    test('balance devuelve 0 vacío y luego la suma de los movimientos', () async {
      expect(await db.creditEntryDao.balance(), 0);

      await db.creditEntryDao.insertEntry(
        entry(
          amount: 10,
          reason: 'Crédito',
          sourceKey: 'a',
          createdAt: DateTime(2026, 3, 1),
        ),
      );
      await db.creditEntryDao.insertEntry(
        entry(
          amount: -3,
          reason: 'Compra',
          sourceKey: 'b',
          createdAt: DateTime(2026, 3, 2),
        ),
      );

      expect(await db.creditEntryDao.balance(), 7);
    });

    test('hasSourceKey detecta llaves existentes', () async {
      expect(await db.creditEntryDao.hasSourceKey('focus:1'), isFalse);

      await db.creditEntryDao.insertEntry(
        entry(
          amount: 1,
          reason: 'Enfoque',
          sourceKey: 'focus:1',
          createdAt: DateTime(2026, 3, 1),
        ),
      );

      expect(await db.creditEntryDao.hasSourceKey('focus:1'), isTrue);
      expect(await db.creditEntryDao.hasSourceKey('focus:2'), isFalse);
    });

    test('unique constraint impide duplicar sourceKey', () async {
      await db.creditEntryDao.insertEntry(
        entry(
          amount: 1,
          reason: 'Enfoque',
          sourceKey: 'focus:1',
          createdAt: DateTime(2026, 3, 1),
        ),
      );

      expect(
        () => db.creditEntryDao.insertEntry(
          entry(
            amount: 5,
            reason: 'Duplicado',
            sourceKey: 'focus:1',
            createdAt: DateTime(2026, 3, 2),
          ),
        ),
        throwsA(isA<SqliteException>()),
      );
      expect(await db.creditEntryDao.balance(), 1);
      expect(await db.creditEntryDao.allEntries(), hasLength(1));
    });

    test('constraints impiden amount 0 y reason vacío', () async {
      expect(
        () => db.creditEntryDao.insertEntry(
          entry(
            amount: 0,
            reason: 'Inválido',
            sourceKey: 'zero',
            createdAt: DateTime(2026, 3, 1),
          ),
        ),
        throwsA(isA<SqliteException>()),
      );
      expect(
        () => db.creditEntryDao.insertEntry(
          entry(
            amount: 1,
            reason: '',
            sourceKey: 'empty-reason',
            createdAt: DateTime(2026, 3, 1),
          ),
        ),
        throwsA(isA<SqliteException>()),
      );
    });

    test('entriesSince filtra por fecha mínima', () async {
      await db.creditEntryDao.insertEntry(
        entry(
          amount: 1,
          reason: 'Viejo',
          sourceKey: 'old',
          createdAt: DateTime(2026, 3, 1, 8),
        ),
      );
      await db.creditEntryDao.insertEntry(
        entry(
          amount: 1,
          reason: 'Nuevo',
          sourceKey: 'new',
          createdAt: DateTime(2026, 3, 5, 8),
        ),
      );

      final entries = await db.creditEntryDao.entriesSince(
        DateTime(2026, 3, 4),
      );
      expect(entries.map((e) => e.sourceKey).toList(), ['new']);
    });
  });
}
