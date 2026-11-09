import 'package:vessel_app/database/database.dart';

class SettingsState {
  final UserProfile? userProfile;
  final Balance? balance;
  final MonthlyBudget? monthlyBudget;
  final String currencySymbol;
  final int dbSizeBytes;
  final bool isLoading;
  final String? errorMessage;
  final String? successMessage;

  const SettingsState({
    this.userProfile,
    this.balance,
    this.monthlyBudget,
    this.currencySymbol = 'Bs.',
    this.dbSizeBytes = 0,
    this.isLoading = false,
    this.errorMessage,
    this.successMessage,
  });

  factory SettingsState.initial() {
    return const SettingsState(
      userProfile: null,
      balance: null,
      monthlyBudget: null,
      currencySymbol: 'Bs.',
      dbSizeBytes: 0,
      isLoading: true,
      errorMessage: null,
      successMessage: null,
    );
  }

  String get formattedDbSize {
    if (dbSizeBytes < 1024) {
      return '$dbSizeBytes B';
    } else if (dbSizeBytes < 1024 * 1024) {
      return '${(dbSizeBytes / 1024).toStringAsFixed(1)} KB';
    } else {
      return '${(dbSizeBytes / (1024 * 1024)).toStringAsFixed(2)} MB';
    }
  }

  SettingsState copyWith({
    UserProfile? userProfile,
    Balance? balance,
    MonthlyBudget? monthlyBudget,
    String? currencySymbol,
    int? dbSizeBytes,
    bool? isLoading,
    String? errorMessage,
    String? successMessage,
    bool clearError = false,
    bool clearSuccess = false,
  }) {
    return SettingsState(
      userProfile: userProfile ?? this.userProfile,
      balance: balance ?? this.balance,
      monthlyBudget: monthlyBudget ?? this.monthlyBudget,
      currencySymbol: currencySymbol ?? this.currencySymbol,
      dbSizeBytes: dbSizeBytes ?? this.dbSizeBytes,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      successMessage: clearSuccess ? null : (successMessage ?? this.successMessage),
    );
  }
}
