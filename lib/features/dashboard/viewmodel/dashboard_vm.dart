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
  });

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
    );
  }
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
    );
  }
}

final dashboardVmProvider = AsyncNotifierProvider<DashboardVm, DashboardState>(() {
  return DashboardVm();
});
