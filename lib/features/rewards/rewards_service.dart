import 'package:vessel_app/database/database.dart';
import 'package:vessel_app/features/rewards/credit_rules.dart';
import 'package:vessel_app/features/rewards/models/reward_event.dart';

class RewardsService {
  RewardsService(this._db, {DateTime Function()? now})
      : _now = now ?? DateTime.now;

  final AppDatabase _db;
  final DateTime Function() _now;

  /// Otorga [amount] créditos por [reason] una sola vez por [sourceKey].
  ///
  /// Devuelve `null` si [sourceKey] ya estaba registrado. Tras insertar,
  /// evalúa la racha de 7 días y otorga +5 una vez por semana ISO.
  Future<RewardEvent?> award({
    required int amount,
    required String reason,
    required String sourceKey,
  }) async {
    final timestamp = _now();
    final inserted = await _insertOnce(
      amount: amount,
      reason: reason,
      sourceKey: sourceKey,
      createdAt: timestamp,
    );
    if (!inserted) return null;

    await _maybeAwardStreak(timestamp);

    final balance = await _db.creditEntryDao.balance();
    return RewardEvent(amount: amount, reason: reason, balance: balance);
  }

  /// Paga una actividad completada: 1 crédito por actividad, con tope diario.
  ///
  /// La comprobación del tope y el alta corren en una sola transacción, así
  /// dos finalizaciones concurrentes no pueden pasar el tope a la vez.
  Future<RewardEvent?> awardActivity({
    required int activityId,
    required String reason,
  }) async {
    final timestamp = _now();
    final sourceKey = 'activity:$activityId';

    final inserted = await _inTransaction(() async {
      if (await _db.creditEntryDao.hasSourceKey(sourceKey)) return false;
      final startOfDay = DateTime(
        timestamp.year,
        timestamp.month,
        timestamp.day,
      );
      final todayEntries = await _db.creditEntryDao.entriesSince(startOfDay);
      final rewardedToday = todayEntries
          .where((entry) =>
              entry.sourceKey.startsWith('activity:') && entry.amount > 0)
          .length;
      if (rewardedToday >= maxActivitiesPerDay) return false;
      await _db.creditEntryDao.insertEntry(
        CreditEntriesCompanion.insert(
          amount: creditsForActivity,
          reason: reason,
          sourceKey: sourceKey,
          createdAt: timestamp,
        ),
      );
      return true;
    });
    if (!inserted) return null;

    await _maybeAwardStreak(timestamp);

    final balance = await _db.creditEntryDao.balance();
    return RewardEvent(
      amount: creditsForActivity,
      reason: reason,
      balance: balance,
    );
  }

  /// Inserta el movimiento una sola vez: check + insert dentro de una
  /// transacción, y si el índice único igual choca (otra conexión ganó la
  /// carrera), devuelve false en vez de propagar la excepción.
  Future<bool> _insertOnce({
    required int amount,
    required String reason,
    required String sourceKey,
    required DateTime createdAt,
  }) async {
    final companion = CreditEntriesCompanion.insert(
      amount: amount,
      reason: reason,
      sourceKey: sourceKey,
      createdAt: createdAt,
    );
    return _inTransaction(() async {
      if (await _db.creditEntryDao.hasSourceKey(sourceKey)) return false;
      await _db.creditEntryDao.insertEntry(companion);
      return true;
    });
  }

  Future<bool> _inTransaction(Future<bool> Function() action) async {
    try {
      return await _db.transaction(action);
    } catch (_) {
      return false;
    }
  }

  Future<int> balance() => _db.creditEntryDao.balance();

  Future<void> _maybeAwardStreak(DateTime now) async {
    final current = DateTime(now.year, now.month, now.day);
    final weekKey = 'streak:${_isoWeekKey(current)}';

    final eligible = await _inTransaction(() async {
      if (await _db.creditEntryDao.hasSourceKey(weekKey)) return false;
      final since = DateTime(
        current.year,
        current.month,
        current.day - (streakDays - 1),
      );
      final entries = await _db.creditEntryDao.entriesSince(since);
      final activeDays = <DateTime>{
        for (final entry in entries)
          DateTime(
            entry.createdAt.year,
            entry.createdAt.month,
            entry.createdAt.day,
          ),
      };
      for (var offset = 0; offset < streakDays; offset++) {
        final day = DateTime(current.year, current.month, current.day - offset);
        if (!activeDays.contains(day)) return false;
      }
      return true;
    });
    if (!eligible) return;

    await _insertOnce(
      amount: creditsForStreak,
      reason: 'Racha de 7 días',
      sourceKey: weekKey,
      createdAt: now,
    );
  }

  /// Clave de semana ISO 8601 con formato `yyyy-Www`.
  static String _isoWeekKey(DateTime date) {
    final day = DateTime.utc(date.year, date.month, date.day);
    final thursday = day.add(Duration(days: 4 - day.weekday));
    final year = thursday.year;
    final jan1 = DateTime.utc(year, 1, 1);
    final week = (thursday.difference(jan1).inDays ~/ 7) + 1;
    return '$year-W${week.toString().padLeft(2, '0')}';
  }
}
