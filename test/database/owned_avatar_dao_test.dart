import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vessel_app/database/database.dart';

void main() {
  group('OwnedAvatarDao', () {
    late AppDatabase db;

    setUp(() {
      db = AppDatabase(NativeDatabase.memory());
    });

    tearDown(() async {
      await db.close();
    });

    test('ownedIds arranca vacío y refleja las prendas desbloqueadas', () async {
      expect(await db.ownedAvatarDao.ownedIds(), isEmpty);
      expect(await db.ownedAvatarDao.isOwned('top_hoodie_negro'), isFalse);

      await db.ownedAvatarDao.own('top_hoodie_negro');
      await db.ownedAvatarDao.own('body_fem');

      expect(await db.ownedAvatarDao.isOwned('top_hoodie_negro'), isTrue);
      expect(await db.ownedAvatarDao.isOwned('body_fem'), isTrue);
      expect(
        await db.ownedAvatarDao.ownedIds(),
        containsAll(['top_hoodie_negro', 'body_fem']),
      );
      expect(await db.ownedAvatarDao.ownedIds(), hasLength(2));
    });

    test('own es idempotente y conserva la fecha original', () async {
      await db.ownedAvatarDao.own('body_fem');
      final before = await db.select(db.ownedAvatarItems).getSingle();

      await db.ownedAvatarDao.own('body_fem');
      final after = await db.select(db.ownedAvatarItems).get();

      expect(after, hasLength(1));
      expect(after.single.unlockedAt, before.unlockedAt);
    });
  });
}
