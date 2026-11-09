import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vessel_app/database/database.dart';
import 'alarm_service.dart';

final dbProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase(openConnection());
  ref.onDispose(() => db.close());
  return db;
});

final alarmServiceProvider = Provider<AlarmService>((ref) {
  final db = ref.watch(dbProvider);
  return AlarmService(db.alarmDao);
});

/// T6: perfil actual cacheado. El `redirect` del router lo lee sin I/O por
/// navegación; solo va a DB la primera vez (o tras invalidación).
/// Se invalida únicamente al completar el onboarding.
final currentUserProvider = FutureProvider<UserProfile?>((ref) async {
  final db = ref.watch(dbProvider);
  return db.userProfileDao.getUserProfile();
});
