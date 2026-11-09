import 'package:drift/drift.dart';
import '../database.dart';

part 'user_profile_dao.g.dart';

@DriftAccessor(tables: [UserProfiles])
class UserProfileDao extends DatabaseAccessor<AppDatabase>
    with _$UserProfileDaoMixin {
  UserProfileDao(super.db);

  Future<int> upsertUserProfile(UserProfilesCompanion entry) async {
    if (entry.id.present && entry.id.value != 1) {
      throw ArgumentError('UserProfile id must be 1 (singleton constraint)');
    }
    final toInsert = entry.copyWith(id: const Value(1));
    return into(userProfiles).insertOnConflictUpdate(toInsert);
  }

  Future<UserProfile?> getUserProfile() {
    return (select(
      userProfiles,
    )..where((t) => t.id.equals(1))).getSingleOrNull();
  }
}
