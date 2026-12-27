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
    if (await _db.creditEntryDao.hasSourceKey(sourceKey)) return null;

    final timestamp = _now();
    await _db.creditEntryDao.insertEntry(
      CreditEntriesCompanion.insert(
        amount: amount,
        reason: reason,
        sourceKey: sourceKey,
        createdAt: timestamp,
      ),
    );

    await _maybeAwardStreak(timestamp);

    final balance = await _db.creditEntryDao.balance();
    return RewardEvent(amount: amount, reason: reason, balance: balance);
  }

  Future<int> balance() => _db.creditEntryDao.balance();

  Future<void> _maybeAwardStreak(DateTime now) async {
    final current = DateTime(now.year, now.month, now.day);
    final weekKey = 'streak:${_isoWeekKey(current)}';
    if (await _db.creditEntryDao.hasSourceKey(weekKey)) return;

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
      if (!activeDays.contains(day)) return;
    }

    await _db.creditEntryDao.insertEntry(
      CreditEntriesCompanion.insert(
        amount: creditsForStreak,
        reason: 'Racha de 7 días',
        sourceKey: weekKey,
        createdAt: now,
      ),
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
