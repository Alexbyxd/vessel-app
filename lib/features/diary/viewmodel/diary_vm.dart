import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vessel_app/database/database.dart';
import 'package:vessel_app/core/providers.dart';
import 'package:vessel_app/features/rewards/credit_rules.dart';
import 'package:vessel_app/features/rewards/rewards_providers.dart';

class DiaryState {
  final List<DiaryEntry> entries;
  final DateTime selectedFilterDate;
  final bool isLoading;
  final UserProfile? userProfile;
  final String? errorMessage;

  DiaryState({
    required this.entries,
    required this.selectedFilterDate,
    required this.isLoading,
    this.userProfile,
    this.errorMessage,
  });

  String get userName => userProfile?.fullName ?? 'Sam';

  factory DiaryState.initial() {
    return DiaryState(
      entries: [],
      selectedFilterDate: DateTime.now(),
      isLoading: true,
      userProfile: null,
    );
  }

  DiaryState copyWith({
    List<DiaryEntry>? entries,
    DateTime? selectedFilterDate,
    bool? isLoading,
    UserProfile? userProfile,
    String? errorMessage,
    bool clearErrorMessage = false,
  }) {
    return DiaryState(
      entries: entries ?? this.entries,
      selectedFilterDate: selectedFilterDate ?? this.selectedFilterDate,
      isLoading: isLoading ?? this.isLoading,
      userProfile: userProfile ?? this.userProfile,
      errorMessage: clearErrorMessage ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class DiaryVm extends AsyncNotifier<DiaryState> {
  @override
  FutureOr<DiaryState> build() async {
    return _fetchData(DateTime.now());
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() => _fetchData(state.value?.selectedFilterDate ?? DateTime.now()));
  }

  Future<DiaryState> _fetchData(DateTime filterDate) async {
    final db = ref.read(dbProvider);
    final entries = await db.diaryEntryDao.getDiaryEntries();
    final user = await db.userProfileDao.getUserProfile();

    // Sort by date descending
    entries.sort((a, b) => b.date.compareTo(a.date));

    return DiaryState(
      entries: entries,
      selectedFilterDate: filterDate,
      isLoading: false,
      userProfile: user,
    );
  }

  void setFilterDate(DateTime date) {
    if (state.value == null) return;
    state = AsyncValue.data(state.value!.copyWith(selectedFilterDate: date));
  }

  /// Records a business/validation error WITHOUT destroying the loaded
  /// list: the previous [DiaryState] data is preserved and only
  /// [DiaryState.errorMessage] is set. Screens show it with a snackbar.
  /// [AsyncValue.error] is reserved for catastrophic initial-load failures.
  void _setError(String message) {
    final current = state.value;
    if (current == null) return;
    state = AsyncValue.data(current.copyWith(errorMessage: message));
  }

  /// Clears the last business error, keeping all loaded data intact.
  void clearError() {
    final current = state.value;
    if (current == null || current.errorMessage == null) return;
    state = AsyncValue.data(current.copyWith(clearErrorMessage: true));
  }

  Future<bool> addEntry({
    required String title,
    required String content,
    required String mood,
    required DateTime date,
  }) async {
    if (title.trim().isEmpty || content.trim().isEmpty) {
      _setError('El título y el contenido no pueden estar vacíos.');
      return false;
    }

    try {
      final db = ref.read(dbProvider);
      await db.diaryEntryDao.insertDiaryEntry(
        DiaryEntriesCompanion.insert(
          title: title.trim(),
          content: content.trim(),
          mood: mood,
          date: date,
        ),
      );
      await _awardDiaryEntry();
      await refresh();
      return true;
    } catch (e) {
      _setError('Error al guardar la entrada: $e');
      return false;
    }
  }

  Future<bool> updateEntry({
    required int id,
    required String title,
    required String content,
    required String mood,
    required DateTime date,
  }) async {
    if (title.trim().isEmpty || content.trim().isEmpty) {
      _setError('El título y el contenido no pueden estar vacíos.');
      return false;
    }

    try {
      final db = ref.read(dbProvider);
      final entry = DiaryEntry(
        id: id,
        title: title.trim(),
        content: content.trim(),
        mood: mood,
        date: date,
      );
      
      await (db.update(db.diaryEntries)..where((t) => t.id.equals(id))).write(entry);
      await refresh();
      return true;
    } catch (e) {
      _setError('Error al actualizar la entrada: $e');
      return false;
    }
  }

  Future<void> _awardDiaryEntry() async {
    try {
      // La llave usa el día de creación del crédito (no la fecha de la
      // entrada) para que cargar entradas retroactivas no acumule premios
      // de días distintos en el mismo día.
      final day = _formatIsoDate(DateTime.now());
      final ev = await ref.read(rewardsServiceProvider).award(
            amount: creditsForDiary,
            reason: 'Entrada de diario',
            sourceKey: 'diary:$day',
          );
      if (ev != null && ref.mounted) {
        ref.read(rewardFeedProvider.notifier).state = ev;
      }
    } catch (_) {
      // Los créditos son un extra: nunca rompen el guardado del diario.
    }
  }

  String _formatIsoDate(DateTime date) {
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '${date.year}-$month-$day';
  }

  Future<bool> deleteEntry(int id) async {
    try {
      final db = ref.read(dbProvider);
      await (db.delete(db.diaryEntries)..where((t) => t.id.equals(id))).go();
      await refresh();
      return true;
    } catch (e) {
      _setError('Error al eliminar la entrada: $e');
      return false;
    }
  }
}

final diaryVmProvider = AsyncNotifierProvider<DiaryVm, DiaryState>(() {
  return DiaryVm();
});
