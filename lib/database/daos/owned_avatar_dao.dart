import 'package:drift/drift.dart';
import '../database.dart';

part 'owned_avatar_dao.g.dart';

@DriftAccessor(tables: [OwnedAvatarItems])
class OwnedAvatarDao extends DatabaseAccessor<AppDatabase>
    with _$OwnedAvatarDaoMixin {
  OwnedAvatarDao(super.db);

  Future<List<String>> ownedIds() async {
    final rows = await select(ownedAvatarItems).get();
    return rows.map((row) => row.itemId).toList();
  }

  /// Registra la prenda como desbloqueada; si ya existía conserva su fecha.
  Future<void> own(String itemId) async {
    await into(ownedAvatarItems).insert(
      OwnedAvatarItemsCompanion.insert(
        itemId: itemId,
        unlockedAt: DateTime.now(),
      ),
      mode: InsertMode.insertOrIgnore,
    );
  }

  Future<bool> isOwned(String itemId) async {
    final rows = await (select(ownedAvatarItems)
          ..where((t) => t.itemId.equals(itemId))
          ..limit(1))
        .get();
    return rows.isNotEmpty;
  }
}
