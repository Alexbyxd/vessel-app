import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vessel_app/database/database.dart';
import 'package:vessel_app/core/providers.dart';

class DashboardState {
  final double pazMentalScore;
  final double todaySpending;
  final double monthlySpending;
  final double monthlyBudgetLimit;
  final int activeFocusSessionsCount;
  final int completedFocusSessionsCount;
  final int totalFocusMinutesToday;
  final String latestMood;
  final DiaryEntry? latestDiaryEntry;
  final int monthlyDiaryCount;
  final int todayActivitiesCount;
  final int completedActivitiesCount;
  final List<Transaction> todayTransactions;
  final List<Activity> todayActivities;
  final FocusSession? lastSession;
  final UserProfile? userProfile;
  final bool isLoading;

  /// Gasto (solo `expense`) por día de la semana actual Lun→Dom (7 valores).
  final List<double> weekSpending;

  /// Gasto total de la semana anterior (Lun→Dom), para el chip delta.
  final double weekPreviousTotal;

  /// Gasto por semana calendario del mes en curso (5 valores: días 1–7,
  /// 8–14, 15–21, 22–28 y 29–fin de mes).
  final List<double> monthSpendingByWeek;

  /// Gasto total del mes anterior, para el delta del rango Mes.
  final double monthPreviousTotal;

  /// Proporción (0..1) del gasto de la semana actual por método de pago.
  /// Suman 1 cuando hay gastos y 0 cuando no hay ninguno.
  final double weekCashShare;
  final double weekCardShare;

  /// Mood de la última entrada de diario de cada día Lun→Dom de la semana
  /// actual (`null` si ese día no tiene registro).
  final List<String?> weekMoods;

  DashboardState({
    required this.pazMentalScore,
    required this.todaySpending,
    required this.monthlySpending,
    required this.monthlyBudgetLimit,
    required this.activeFocusSessionsCount,
    required this.completedFocusSessionsCount,
    required this.totalFocusMinutesToday,
    required this.latestMood,
    this.latestDiaryEntry,
    required this.monthlyDiaryCount,
    required this.todayActivitiesCount,
    required this.completedActivitiesCount,
    required this.todayTransactions,
    required this.todayActivities,
    this.lastSession,
    this.userProfile,
    required this.isLoading,
    this.weekSpending = const <double>[0, 0, 0, 0, 0, 0, 0],
    this.weekPreviousTotal = 0,
    this.monthSpendingByWeek = const <double>[0, 0, 0, 0, 0],
    this.monthPreviousTotal = 0,
    this.weekCashShare = 0,
    this.weekCardShare = 0,
    this.weekMoods = const <String?>[null, null, null, null, null, null, null],
  });

  /// Total gastado en la semana actual (suma de [weekSpending]).
  double get weekTotal =>
      weekSpending.fold<double>(0, (sum, amount) => sum + amount);

  /// Diferencia contra la semana anterior (positiva = se gastó más).
  double get weekDelta => weekTotal - weekPreviousTotal;

  /// Total gastado en el mes en curso (suma de [monthSpendingByWeek]).
  double get monthTotal =>
      monthSpendingByWeek.fold<double>(0, (sum, amount) => sum + amount);

  /// Diferencia contra el mes anterior (positiva = se gastó más).
  double get monthDelta => monthTotal - monthPreviousTotal;

  factory DashboardState.initial() {
    return DashboardState(
      pazMentalScore: 100.0,
      todaySpending: 0.0,
      monthlySpending: 0.0,
      monthlyBudgetLimit: 0.0,
      activeFocusSessionsCount: 0,
      completedFocusSessionsCount: 0,
      totalFocusMinutesToday: 0,
      latestMood: 'Sin registros',
      latestDiaryEntry: null,
      monthlyDiaryCount: 0,
      todayActivitiesCount: 0,
      completedActivitiesCount: 0,
      todayTransactions: [],
      todayActivities: [],
      userProfile: null,
      isLoading: true,
    );
  }

  DashboardState copyWith({
    double? pazMentalScore,
    double? todaySpending,
    double? monthlySpending,
    double? monthlyBudgetLimit,
    int? activeFocusSessionsCount,
    int? completedFocusSessionsCount,
    int? totalFocusMinutesToday,
    String? latestMood,
    DiaryEntry? latestDiaryEntry,
    int? monthlyDiaryCount,
    int? todayActivitiesCount,
    int? completedActivitiesCount,
    List<Transaction>? todayTransactions,
    List<Activity>? todayActivities,
    FocusSession? lastSession,
    UserProfile? userProfile,
    bool? isLoading,
    List<double>? weekSpending,
    double? weekPreviousTotal,
    List<double>? monthSpendingByWeek,
    double? monthPreviousTotal,
    double? weekCashShare,
    double? weekCardShare,
    List<String?>? weekMoods,
  }) {
    return DashboardState(
      pazMentalScore: pazMentalScore ?? this.pazMentalScore,
      todaySpending: todaySpending ?? this.todaySpending,
      monthlySpending: monthlySpending ?? this.monthlySpending,
      monthlyBudgetLimit: monthlyBudgetLimit ?? this.monthlyBudgetLimit,
      activeFocusSessionsCount: activeFocusSessionsCount ?? this.activeFocusSessionsCount,
      completedFocusSessionsCount: completedFocusSessionsCount ?? this.completedFocusSessionsCount,
      totalFocusMinutesToday: totalFocusMinutesToday ?? this.totalFocusMinutesToday,
      latestMood: latestMood ?? this.latestMood,
      latestDiaryEntry: latestDiaryEntry ?? this.latestDiaryEntry,
      monthlyDiaryCount: monthlyDiaryCount ?? this.monthlyDiaryCount,
      todayActivitiesCount: todayActivitiesCount ?? this.todayActivitiesCount,
      completedActivitiesCount: completedActivitiesCount ?? this.completedActivitiesCount,
      todayTransactions: todayTransactions ?? this.todayTransactions,
      todayActivities: todayActivities ?? this.todayActivities,
      lastSession: lastSession ?? this.lastSession,
      userProfile: userProfile ?? this.userProfile,
      isLoading: isLoading ?? this.isLoading,
      weekSpending: weekSpending ?? this.weekSpending,
      weekPreviousTotal: weekPreviousTotal ?? this.weekPreviousTotal,
      monthSpendingByWeek: monthSpendingByWeek ?? this.monthSpendingByWeek,
      monthPreviousTotal: monthPreviousTotal ?? this.monthPreviousTotal,
      weekCashShare: weekCashShare ?? this.weekCashShare,
      weekCardShare: weekCardShare ?? this.weekCardShare,
      weekMoods: weekMoods ?? this.weekMoods,
    );
  }
}

DateTime _startOfWeek(DateTime date) {
  final day = DateTime(date.year, date.month, date.day);
  return day.subtract(Duration(days: day.weekday - DateTime.monday));
}

class DashboardVm extends AsyncNotifier<DashboardState> {
  @override
  FutureOr<DashboardState> build() async {
    return _fetchData();
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() => _fetchData());
  }

  Future<DashboardState> _fetchData() async {
    final db = ref.read(dbProvider);
    final now = DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day);
    final todayEnd = DateTime(now.year, now.month, now.day, 23, 59, 59);

    final monthStart = DateTime(now.year, now.month, 1);
    final monthEnd = DateTime(now.year, now.month + 1, 1).subtract(const Duration(seconds: 1));

    final user = await db.userProfileDao.getUserProfile();

    // 1. Transactions & Spending (T5: filtradas en SQL por rango)
    final monthTx = await db.transactionDao.getTransactionsBetween(monthStart, monthEnd);
    final todayTx = await db.transactionDao.getTransactionsBetween(todayStart, todayEnd);
    final todaySpend = todayTx
        .where((tx) => tx.type == 'expense')
        .fold<double>(0.0, (sum, tx) => sum + tx.amount);

    final monthExpenses = monthTx
        .where((tx) => tx.type == 'expense')
        .fold<double>(0.0, (sum, tx) => sum + tx.amount);

    // 2. Focus Sessions (T5: solo hoy + última, en SQL)
    final todaySessions = await db.focusSessionDao.getSessionsBetween(todayStart, todayEnd);
    final completedSessionsToday = todaySessions.where((s) => s.wasCompleted).length;
    final totalSessionsToday = todaySessions.length;
    final totalFocusMinutesToday = todaySessions.fold<int>(0, (sum, s) => sum + (s.actualDurationSecs ~/ 60));

    final lastSession = await db.focusSessionDao.getLatestSession();

    // 3. Diary Entries & Mood (T5: hoy + mes + última, en SQL)
    final todayDiary = await db.diaryEntryDao.getEntriesBetween(todayStart, todayEnd);

    final monthDiaryEntries = await db.diaryEntryDao.getEntriesBetween(monthStart, monthEnd);

    String latestMood = 'Sin registros';
    DiaryEntry? latestDiaryEntry;
    if (todayDiary.isNotEmpty) {
      latestMood = todayDiary.first.mood;
      latestDiaryEntry = todayDiary.first;
    } else {
      latestDiaryEntry = await db.diaryEntryDao.getLatestEntry();
    }

    // 4. Activities (T5: solo hoy, en SQL)
    final todayAct = await db.activityDao.getActivitiesBetween(todayStart, todayEnd);
    final completedActivitiesToday = todayAct.where((a) => a.isCompleted).length;

    // 5. Budget Adherence
    final budgetOpt = await db.monthlyBudgetDao.getBudgetFor(now.year, now.month);
    final double budgetLimit = budgetOpt?.limitAmount ?? 0.0;

    // Calculate Paz Mental Score components
    // Component 1: Budget Adherence (50% weight)
    double budgetScore = 50.0;
    if (budgetLimit > 0.0) {
      if (monthExpenses <= budgetLimit) {
        budgetScore = (1.0 - (monthExpenses / budgetLimit)) * 100.0;
      } else {
        budgetScore = 0.0;
      }
    } else {
      if (monthExpenses == 0.0) {
        budgetScore = 50.0;
      } else {
        budgetScore = (100.0 - (monthExpenses / 10.0)).clamp(0.0, 100.0);
      }
    }

    // Component 2: Focus Session (10% weight)
    double focusScore = 50.0;
    if (totalSessionsToday > 0) {
      focusScore = (completedSessionsToday / totalSessionsToday) * 100.0;
    } else {
      focusScore = 50.0;
    }

    // Component 3: Diary & Mood (20% weight)
    double diaryScore = 50.0;
    if (todayDiary.isNotEmpty) {
      switch (latestMood) {
        case 'happy':
        case 'calm':
          diaryScore = 100.0;
          break;
        case 'neutral':
          diaryScore = 85.0;
          break;
        case 'anxious':
        case 'sad':
        case 'stressed':
          diaryScore = 60.0;
          break;
        default:
          diaryScore = 100.0;
      }
    } else {
      diaryScore = 50.0; // Baseline for no entries
    }

    // Component 4: Activity Completion (20% weight)
    double activityScore = 50.0;
    if (todayAct.isNotEmpty) {
      activityScore = (completedActivitiesToday / todayAct.length) * 100.0;
    } else {
      activityScore = 50.0;
    }

    // Total Score (Ponderación 50% Presupuesto, 10% Enfoque, 20% Diario, 20% Agenda)
    final totalScore = (budgetScore * 0.5) +
        (focusScore * 0.1) +
        (diaryScore * 0.2) +
        (activityScore * 0.2);

    // 6. Datos extra de Inicio (Faro Pastel): series semanales/mensuales,
    // split de pago y ánimo de la semana. Todo sale de los DAOs existentes y
    // cualquier fallo deja ceros/listas vacías sin romper el panel.
    final weekSpending = List<double>.filled(7, 0.0, growable: true);
    final monthSpendingByWeek = List<double>.filled(5, 0.0, growable: true);
    final weekMoods = List<String?>.filled(7, null, growable: true);
    var weekPreviousTotal = 0.0;
    var monthPreviousTotal = 0.0;
    var weekCashShare = 0.0;
    var weekCardShare = 0.0;

    try {
      final weekStart = _startOfWeek(now);
      final weekEnd = DateTime(
        weekStart.year,
        weekStart.month,
        weekStart.day + 6,
        23,
        59,
        59,
      );
      final prevWeekStart = DateTime(
        weekStart.year,
        weekStart.month,
        weekStart.day - 7,
      );
      final prevWeekEnd = DateTime(
        weekStart.year,
        weekStart.month,
        weekStart.day - 1,
        23,
        59,
        59,
      );
      final prevMonthStart = DateTime(now.year, now.month - 1, 1);
      final prevMonthEnd = DateTime(
        now.year,
        now.month,
        1,
      ).subtract(const Duration(seconds: 1));

      final weekTx = await db.transactionDao.getTransactionsBetween(
        weekStart,
        weekEnd,
      );
      final prevWeekTx = await db.transactionDao.getTransactionsBetween(
        prevWeekStart,
        prevWeekEnd,
      );
      final prevMonthTx = await db.transactionDao.getTransactionsBetween(
        prevMonthStart,
        prevMonthEnd,
      );
      final weekDiary = await db.diaryEntryDao.getEntriesBetween(
        weekStart,
        weekEnd,
      );

      var cashTotal = 0.0;
      var cardTotal = 0.0;
      for (final tx in weekTx) {
        if (tx.type != 'expense') continue;
        final dayIndex = tx.timestamp.weekday - 1;
        if (dayIndex >= 0 && dayIndex < 7) {
          weekSpending[dayIndex] += tx.amount;
        }
        if (tx.paymentMethod == 'card') {
          cardTotal += tx.amount;
        } else if (tx.paymentMethod == 'cash') {
          cashTotal += tx.amount;
        }
      }
      final weekPaidTotal = cashTotal + cardTotal;
      if (weekPaidTotal > 0) {
        weekCashShare = cashTotal / weekPaidTotal;
        weekCardShare = cardTotal / weekPaidTotal;
      }

      weekPreviousTotal = prevWeekTx
          .where((tx) => tx.type == 'expense')
          .fold<double>(0.0, (sum, tx) => sum + tx.amount);

      // Criterio de buckets mensuales: bloques calendario fijos del mes en
      // curso — S1 días 1–7, S2 8–14, S3 15–21, S4 22–28, S5 29–fin.
      for (final tx in monthTx) {
        if (tx.type != 'expense') continue;
        final bucket = ((tx.timestamp.day - 1) ~/ 7).clamp(0, 4);
        monthSpendingByWeek[bucket] += tx.amount;
      }
      monthPreviousTotal = prevMonthTx
          .where((tx) => tx.type == 'expense')
          .fold<double>(0.0, (sum, tx) => sum + tx.amount);

      for (final entry in weekDiary) {
        final dayIndex = entry.date.weekday - 1;
        if (dayIndex < 0 || dayIndex >= 7) continue;
        // El DAO ordena por fecha descendente: la primera entrada de cada
        // día es la más reciente.
        weekMoods[dayIndex] ??= entry.mood;
      }
    } catch (_) {
      // Fallo o datos nulos -> ceros/listas vacías; nunca propagar.
    }

    return DashboardState(
      pazMentalScore: totalScore.clamp(0.0, 100.0),
      todaySpending: todaySpend,
      monthlySpending: monthExpenses,
      monthlyBudgetLimit: budgetLimit,
      activeFocusSessionsCount: totalSessionsToday,
      completedFocusSessionsCount: completedSessionsToday,
      totalFocusMinutesToday: totalFocusMinutesToday,
      latestMood: latestMood,
      latestDiaryEntry: latestDiaryEntry,
      monthlyDiaryCount: monthDiaryEntries.length,
      todayActivitiesCount: todayAct.length,
      completedActivitiesCount: completedActivitiesToday,
      todayTransactions: todayTx,
      todayActivities: todayAct,
      lastSession: lastSession,
      userProfile: user,
      isLoading: false,
      weekSpending: weekSpending,
      weekPreviousTotal: weekPreviousTotal,
      monthSpendingByWeek: monthSpendingByWeek,
      monthPreviousTotal: monthPreviousTotal,
      weekCashShare: weekCashShare,
      weekCardShare: weekCardShare,
      weekMoods: weekMoods,
    );
  }
}

final dashboardVmProvider = AsyncNotifierProvider<DashboardVm, DashboardState>(() {
  return DashboardVm();
});
