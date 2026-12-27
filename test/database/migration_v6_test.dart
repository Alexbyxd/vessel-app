import 'dart:io';

import 'package:drift/drift.dart'
    show OpeningDetails, QueryExecutor, QueryExecutorUser, Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vessel_app/database/database.dart';

/// Crea un archivo de base con el esquema v5 mínimo (user_profiles sin
/// avatar_json, sin las tablas de créditos) y user_version = 5.
Future<File> _createV5Database(Directory dir) async {
  final file = File('${dir.path}/vessel_v5.sqlite');
  final executor = NativeDatabase(file);
  await executor.ensureOpen(_NoopUser());
  await executor.runCustom(
    'CREATE TABLE "user_profiles" ('
    '"id" INTEGER NOT NULL CHECK (id = 1), '
    '"full_name" TEXT NOT NULL, '
    '"age" INTEGER NOT NULL CHECK (age >= 0), '
    '"birthday" TEXT NOT NULL, '
    'PRIMARY KEY ("id"))',
    const [],
  );
  await executor.runCustom('PRAGMA user_version = 5', const []);
  await executor.close();
  return file;
}

class _NoopUser extends QueryExecutorUser {
  @override
  int get schemaVersion => 5;

  @override
  Future<void> beforeOpen(
    QueryExecutor executor,
    OpeningDetails details,
  ) async {}
}

void main() {
  group('Migración drift v5 → v6', () {
    late Directory dir;

    setUp(() => dir = Directory.systemTemp.createTempSync('vessel_mig_v6_'));
    tearDown(() {
      if (dir.existsSync()) dir.deleteSync(recursive: true);
    });

    test('agrega avatar_json y crea las tablas de créditos y prendas', () async {
      final file = await _createV5Database(dir);

      final db = AppDatabase(NativeDatabase(file));
      addTearDown(db.close);

      // La columna nueva existe y acepta un perfil con avatar.
      await db.userProfileDao.upsertUserProfile(
        UserProfilesCompanion.insert(
          id: const Value(1),
          fullName: 'Capitana',
          age: 30,
          birthday: DateTime(1995, 6, 15),
          avatarJson: const Value('{"body":"body_fem"}'),
        ),
      );
      final user = await db.userProfileDao.getUserProfile();
      expect(user!.avatarJson, '{"body":"body_fem"}');

      // Las tablas nuevas existen y funcionan.
      expect(await db.creditEntryDao.balance(), 0);
      await db.creditEntryDao.insertEntry(
        CreditEntriesCompanion.insert(
          amount: 2,
          reason: 'Entrada de diario',
          sourceKey: 'diary:2026-05-04',
          createdAt: DateTime(2026, 5, 4, 9),
        ),
      );
      expect(await db.creditEntryDao.balance(), 2);

      expect(await db.ownedAvatarDao.ownedIds(), isEmpty);
      await db.ownedAvatarDao.own('hat_gorro_lana');
      expect(await db.ownedAvatarDao.ownedIds(), ['hat_gorro_lana']);

      final columns = await db
          .customSelect('PRAGMA table_info("user_profiles")')
          .get();
      final names = columns.map((row) => row.read<String>('name')).toSet();
      expect(names, contains('avatar_json'));
    });
  });
}
