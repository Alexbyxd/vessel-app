import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:drift/drift.dart';
import 'package:vessel_app/database/database.dart';
import 'package:vessel_app/core/providers.dart';

class OnboardingState {
  final int step;
  final String name;
  final int? age;
  final DateTime? birthday;
  final double cashBalance;
  final double cardBalance;
  final bool isSaving;
  final String? errorMessage;

  OnboardingState({
    this.step = 0,
    this.name = '',
    this.age,
    this.birthday,
    this.cashBalance = 0.0,
    this.cardBalance = 0.0,
    this.isSaving = false,
    this.errorMessage,
  });

  OnboardingState copyWith({
    int? step,
    String? name,
    int? age,
    DateTime? birthday,
    double? cashBalance,
    double? cardBalance,
    bool? isSaving,
    String? errorMessage,
  }) {
    return OnboardingState(
      step: step ?? this.step,
      name: name ?? this.name,
      age: age ?? this.age,
      birthday: birthday ?? this.birthday,
      cashBalance: cashBalance ?? this.cashBalance,
      cardBalance: cardBalance ?? this.cardBalance,
      isSaving: isSaving ?? this.isSaving,
      errorMessage: errorMessage ?? this.errorMessage,
    );
  }
}

class OnboardingVm extends Notifier<OnboardingState> {
  @override
  OnboardingState build() {
    return OnboardingState();
  }

  void updateName(String name) {
    state = state.copyWith(name: name, errorMessage: null);
  }

  void updateAge(int? age) {
    state = state.copyWith(age: age, errorMessage: null);
  }

  void updateBirthday(DateTime? birthday) {
    state = state.copyWith(birthday: birthday, errorMessage: null);
  }

  void updateCashBalance(double cash) {
    state = state.copyWith(cashBalance: cash);
  }

  void updateCardBalance(double card) {
    state = state.copyWith(cardBalance: card);
  }

  bool nextStep() {
    if (state.step == 0) {
      // Validate profile
      if (state.name.trim().isEmpty) {
        state = state.copyWith(errorMessage: 'Name cannot be empty.');
        return false;
      }
      if (state.age == null) {
        state = state.copyWith(errorMessage: 'Age is required.');
        return false;
      }
      if (state.age! < 0) {
        state = state.copyWith(errorMessage: 'Age cannot be negative.');
        return false;
      }
      if (state.birthday == null) {
        state = state.copyWith(errorMessage: 'Birthday is required.');
        return false;
      }
      state = state.copyWith(step: 1, errorMessage: null);
      return true;
    } else if (state.step == 1) {
      state = state.copyWith(step: 2, errorMessage: null);
      return true;
    }
    return false;
  }

  void previousStep() {
    if (state.step > 0) {
      state = state.copyWith(step: state.step - 1, errorMessage: null);
    }
  }

  Future<bool> completeOnboarding() async {
    state = state.copyWith(isSaving: true, errorMessage: null);
    try {
      final db = ref.read(dbProvider);

      // Save user profile
      await db.userProfileDao.upsertUserProfile(
        UserProfilesCompanion.insert(
          id: const Value(1),
          fullName: state.name,
          age: state.age!,
          birthday: state.birthday!,
        ),
      );

      // Save initial balances
      await db.balanceDao.updateBalances(
        Balance(
          id: 1,
          cashBalance: state.cashBalance,
          cardBalance: state.cardBalance,
          stormLimit: 1000.0,
        ),
      );

      // Seed categories (Comida, Transporte, Entretenimiento, Servicios, Salud, Salario, Freelance)
      final existingCategories = await db.categoryDao.getCategories();
      if (existingCategories.isEmpty) {
        final defaults = [
          CategoriesCompanion.insert(name: 'Comida', color: const Value(0xFFF44336), icon: const Value('mgc_shopping_bag_1_line'), type: 'expense'),
          CategoriesCompanion.insert(name: 'Transporte', color: const Value(0xFF2196F3), icon: const Value('mgc_car_line'), type: 'expense'),
          CategoriesCompanion.insert(name: 'Entretenimiento', color: const Value(0xFF9C27B0), icon: const Value('mgc_game_2_line'), type: 'expense'),
          CategoriesCompanion.insert(name: 'Servicios', color: const Value(0xFFFF9800), icon: const Value('mgc_tag_line'), type: 'expense'),
          CategoriesCompanion.insert(name: 'Salud', color: const Value(0xFF4CAF50), icon: const Value('mgc_heart_line'), type: 'expense'),
          CategoriesCompanion.insert(name: 'Salario', color: const Value(0xFF8BC34A), icon: const Value('mgc_coin_line'), type: 'income'),
          CategoriesCompanion.insert(name: 'Freelance', color: const Value(0xFF00BCD4), icon: const Value('mgc_computer_line'), type: 'income'),
        ];
        for (final category in defaults) {
          await db.categoryDao.insertCategory(category);
        }
      }

      state = state.copyWith(isSaving: false);
      // T6: el perfil cambió → invalidar el caché que lee el router.
      ref.invalidate(currentUserProvider);
      return true;
    } catch (e) {
      state = state.copyWith(isSaving: false, errorMessage: 'Failed to complete onboarding: $e');
      return false;
    }
  }
}

final onboardingVmProvider = NotifierProvider<OnboardingVm, OnboardingState>(() {
  return OnboardingVm();
});
