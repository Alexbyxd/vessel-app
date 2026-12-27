import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vessel_app/database/database.dart';
import 'package:vessel_app/core/providers.dart';
import 'package:vessel_app/features/rewards/credit_rules.dart';
import 'package:vessel_app/features/rewards/rewards_providers.dart';

enum FocusPhase { idle, study, rest }

class FocusState {
  final FocusPhase phase;
  final int studyMinutes;
  final int restMinutes;
  final int remainingSeconds;
  final bool isPaused;
  final int elapsedSeconds;
  final List<FocusSession> history;
  final UserProfile? userProfile;

  FocusState({
    required this.phase,
    required this.studyMinutes,
    required this.restMinutes,
    required this.remainingSeconds,
    required this.isPaused,
    required this.elapsedSeconds,
    required this.history,
    this.userProfile,
  });

  factory FocusState.initial() {
    return FocusState(
      phase: FocusPhase.idle,
      studyMinutes: 25,
      restMinutes: 5,
      remainingSeconds: 25 * 60,
      isPaused: false,
      elapsedSeconds: 0,
      history: [],
      userProfile: null,
    );
  }

  FocusState copyWith({
    FocusPhase? phase,
    int? studyMinutes,
    int? restMinutes,
    int? remainingSeconds,
    bool? isPaused,
    int? elapsedSeconds,
    List<FocusSession>? history,
    UserProfile? userProfile,
  }) {
    return FocusState(
      phase: phase ?? this.phase,
      studyMinutes: studyMinutes ?? this.studyMinutes,
      restMinutes: restMinutes ?? this.restMinutes,
      remainingSeconds: remainingSeconds ?? this.remainingSeconds,
      isPaused: isPaused ?? this.isPaused,
      elapsedSeconds: elapsedSeconds ?? this.elapsedSeconds,
      history: history ?? this.history,
      userProfile: userProfile ?? this.userProfile,
    );
  }
}

class FocusVm extends Notifier<FocusState> {
  Timer? _timer;

  @override
  FocusState build() {
    // Start history and profile loading
    Future.microtask(() => loadInitialData());
    ref.onDispose(() {
      _timer?.cancel();
    });
    return FocusState.initial();
  }

  Future<void> loadInitialData() async {
    final db = ref.read(dbProvider);
    final user = await db.userProfileDao.getUserProfile();
    final list = await db.focusSessionDao.getFocusSessions();
    list.sort((a, b) => b.timestamp.compareTo(a.timestamp));
    if (!ref.mounted) return;
    state = state.copyWith(history: list, userProfile: user);
  }

  Future<void> loadHistory() async {
    final db = ref.read(dbProvider);
    final list = await db.focusSessionDao.getFocusSessions();
    list.sort((a, b) => b.timestamp.compareTo(a.timestamp));
    if (!ref.mounted) return;
    state = state.copyWith(history: list);
  }

  void setDurations(int study, int rest) {
    if (state.phase != FocusPhase.idle) return;
    state = state.copyWith(
      studyMinutes: study,
      restMinutes: rest,
      remainingSeconds: study * 60,
    );
  }

  void start() {
    if (_timer != null) return;
    state = state.copyWith(
      phase: FocusPhase.study,
      remainingSeconds: state.studyMinutes * 60,
      isPaused: false,
      elapsedSeconds: 0,
    );

    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      _tick();
    });
  }

  void pause() {
    if (state.phase == FocusPhase.idle) return;
    state = state.copyWith(isPaused: true);
  }

  void resume() {
    if (state.phase == FocusPhase.idle) return;
    state = state.copyWith(isPaused: false);
  }

  Future<void> cancel() async {
    if (state.phase == FocusPhase.idle) return;
    _timer?.cancel();
    _timer = null;

    final db = ref.read(dbProvider);
    final plannedSecs = state.studyMinutes * 60;
    final actualSecs = state.elapsedSeconds;
    final restSecs = state.restMinutes * 60;

    await db.focusSessionDao.insertFocusSession(
      FocusSessionsCompanion.insert(
        plannedDurationSecs: plannedSecs,
        actualDurationSecs: actualSecs,
        restDurationSecs: restSecs,
        wasCompleted: false,
        timestamp: DateTime.now(),
      ),
    );

    if (!ref.mounted) return;
    state = state.copyWith(
      phase: FocusPhase.idle,
      remainingSeconds: state.studyMinutes * 60,
      isPaused: false,
      elapsedSeconds: 0,
    );
    await loadHistory();
  }

  Future<void> _tick() async {
    if (!ref.mounted || state.isPaused) return;

    if (state.remainingSeconds > 0) {
      final newRemaining = state.remainingSeconds - 1;
      final newElapsed = state.phase == FocusPhase.study
          ? state.elapsedSeconds + 1
          : state.elapsedSeconds;
      state = state.copyWith(
        remainingSeconds: newRemaining,
        elapsedSeconds: newElapsed,
      );
    } else {
      if (state.phase == FocusPhase.study) {
        // Transition to rest phase
        state = state.copyWith(
          phase: FocusPhase.rest,
          remainingSeconds: state.restMinutes * 60,
        );
      } else if (state.phase == FocusPhase.rest) {
        // Full completion
        _timer?.cancel();
        _timer = null;

        final db = ref.read(dbProvider);
        final plannedSecs = state.studyMinutes * 60;
        final actualSecs = plannedSecs; // equal on success
        final restSecs = state.restMinutes * 60;

        final sessionId = await db.focusSessionDao.insertFocusSession(
          FocusSessionsCompanion.insert(
            plannedDurationSecs: plannedSecs,
            actualDurationSecs: actualSecs,
            restDurationSecs: restSecs,
            wasCompleted: true,
            timestamp: DateTime.now(),
          ),
        );
        await _awardCompletedSession(sessionId, plannedSecs);

        if (!ref.mounted) return;
        state = state.copyWith(
          phase: FocusPhase.idle,
          remainingSeconds: state.studyMinutes * 60,
          isPaused: false,
          elapsedSeconds: 0,
        );
        await loadHistory();
      }
    }
  }

  Future<void> _awardCompletedSession(int sessionId, int plannedSecs) async {
    try {
      final ev = await ref.read(rewardsServiceProvider).award(
            amount: creditsForFocus(plannedSecs),
            reason: 'Sesión de enfoque completada',
            sourceKey: 'focus:$sessionId',
          );
      if (ev != null && ref.mounted) {
        ref.read(rewardFeedProvider.notifier).state = ev;
      }
    } catch (_) {
      // Los créditos son un extra: nunca rompen la sesión de enfoque.
    }
  }
}

final focusVmProvider = NotifierProvider<FocusVm, FocusState>(() {
  return FocusVm();
});
