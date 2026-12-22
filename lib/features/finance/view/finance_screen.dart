import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show SystemUiOverlayStyle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vessel_app/database/database.dart';
import 'package:vessel_app/features/dashboard/view/widgets/faro_loading.dart';
import 'package:vessel_app/features/dashboard/view/widgets/faro_ui.dart';
import 'package:vessel_app/features/finance/view/goals_archipelago_screen.dart';
import 'package:vessel_app/features/finance/view/transactions_bitacora_screen.dart';
import 'package:vessel_app/features/finance/view/widgets/faro_finance_balance_modals.dart';
import 'package:vessel_app/features/finance/view/widgets/faro_finance_category_modal.dart';
import 'package:vessel_app/features/finance/view/widgets/faro_finance_goal_modals.dart';
import 'package:vessel_app/features/finance/view/widgets/faro_finance_sections.dart';
import 'package:vessel_app/features/finance/view/widgets/faro_finance_transaction_modals.dart';
import 'package:vessel_app/features/finance/viewmodel/finance_vm.dart';
import 'package:vessel_app/features/finance/widgets/transaction_detail_modal.dart';
import 'package:vessel_app/shared/ui/app_system_ui.dart';
import 'package:vessel_app/shared/ui/faro_tokens.dart';

class FinanceScreen extends ConsumerStatefulWidget {
  const FinanceScreen({super.key});

  @override
  ConsumerState<FinanceScreen> createState() => _FinanceScreenState();
}

class _FinanceScreenState extends ConsumerState<FinanceScreen> {
  int _tabIndex = 0;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  int? _newlyCreatedGoalId;

  @override
  void initState() {
    super.initState();
    _searchController.addListener(() {
      if (!mounted) return;
      setState(() {
        _searchQuery = _searchController.text;
      });
    });
    Future.microtask(() {
      if (mounted) {
        ref.read(financeVmProvider.notifier).refresh();
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _openAddTransaction(
    BuildContext context,
    FinanceState state,
  ) async {
    await showFaroAddTransactionSheet(
      context,
      ref,
      onRegistered: ({
        required double amount,
        required String type,
        required String categoryName,
        required String paymentMethod,
      }) {
        if (!mounted) return;
        showFaroTransactionCelebration(
          context,
          amount: amount,
          type: type,
          categoryName: categoryName,
          paymentMethod: paymentMethod,
        );
      },
    );
  }

  Future<void> _openNewGoal(BuildContext context) async {
    await showFaroAddGoalSheet(
      context,
      ref,
      onCreated: (newGoalId) {
        if (!mounted) return;
        setState(() => _newlyCreatedGoalId = newGoalId);
      },
    );
  }

  Future<void> _openAllocate(BuildContext context, SavingsGoal goal) {
    return showFaroAllocateSheet(context, ref, goal);
  }

  Future<void> _openWithdraw(BuildContext context, SavingsGoal goal) {
    return showFaroWithdrawSheet(context, ref, goal);
  }

  Future<void> _openDelete(BuildContext context, SavingsGoal goal) {
    return showFaroDeleteGoalDialog(context, ref, goal);
  }

  Future<void> _openCategory(BuildContext context) {
    return showFaroAddCategorySheet(context);
  }

  Future<void> _openStormLimit(BuildContext context, FinanceState state) {
    return showFaroStormLimitSheet(context, ref, state);
  }

  Future<void> _openTransfer(BuildContext context, FinanceState state) {
    return showFaroTransferSheet(context, ref, state);
  }

  Future<void> _openAdjust(BuildContext context, FinanceState state) {
    return showFaroAdjustSheet(context, ref, state);
  }

  Future<void> _openTide(
    BuildContext context,
    FinanceState state, {
    required bool isIncome,
  }) {
    return showFaroTideDetailSheet(context, state, isIncome: isIncome);
  }

  Future<void> _openTransactionDetail(
    BuildContext context,
    Transaction tx,
    Category category,
  ) {
    return showTransactionDetailModal(context, tx, category);
  }

  void _pushFinanceScreen(BuildContext context, Widget screen) {
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    Navigator.of(context).push(
      PageRouteBuilder<void>(
        transitionDuration: reduce ? Duration.zero : FaroMotion.page,
        reverseTransitionDuration: reduce ? Duration.zero : FaroMotion.page,
        pageBuilder: (_, _, _) => screen,
        transitionsBuilder: (_, animation, _, child) {
          if (reduce) return child;
          final curved = CurvedAnimation(
            parent: animation,
            curve: FaroMotion.ease,
          );
          return FadeTransition(
            opacity: curved,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0.04, 0),
                end: Offset.zero,
              ).animate(curved),
              child: child,
            ),
          );
        },
      ),
    );
  }

  void _retry() {
    ref.read(financeVmProvider.notifier).refresh();
  }

  @override
  Widget build(BuildContext context) {
    final stateAsync = ref.watch(financeVmProvider);
    final brightness = Theme.of(context).brightness;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppSystemUi.of(brightness),
      child: Scaffold(
        extendBody: true,
        backgroundColor: FaroColors.surface,
        body: Stack(
          children: <Widget>[
            const Positioned.fill(child: FaroBackdrop()),
            Positioned.fill(
              child: stateAsync.when(
                data: (state) => _buildData(context, state),
                loading: () => const FaroFinanceLoadingView(),
                error: (error, stackTrace) => FaroErrorView(
                  error: const _FaroFinanceLoadError(),
                  onRetry: _retry,
                  prefix: '',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildData(BuildContext context, FinanceState state) {
    final padding = MediaQuery.paddingOf(context);
    final rawName = state.userProfile?.fullName.trim() ?? '';
    final userName = rawName.isEmpty ? 'Capitán' : rawName;
    final searchHint = _tabIndex == 0
        ? 'Buscar transacciones...'
        : 'Buscar metas de ahorro...';

    return RefreshIndicator(
      onRefresh: () => ref.read(financeVmProvider.notifier).refresh(),
      color: FaroColors.lavenderDeep,
      backgroundColor: FaroColors.paper,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(
          16,
          padding.top + 14,
          16,
          padding.bottom + 96,
        ),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                FaroReveal(
                  index: 0,
                  child: FaroFinanceMasthead(
                    userName: userName,
                    onAddTransaction: () =>
                        _openAddTransaction(context, state),
                  ),
                ),
                const SizedBox(height: 10),
                FaroReveal(
                  index: 1,
                  child: FaroFinanceSearchPill(
                    controller: _searchController,
                    hint: searchHint,
                    hasQuery: _searchQuery.isNotEmpty,
                    onClear: _searchController.clear,
                  ),
                ),
                const SizedBox(height: 10),
                FaroReveal(
                  index: 2,
                  child: FaroFinanceTabs(
                    index: _tabIndex,
                    onChanged: (value) => setState(() => _tabIndex = value),
                  ),
                ),
                const SizedBox(height: 12),
                FaroFinanceTabPanels(
                  index: _tabIndex,
                  transactionsPanel: _buildTransactionsPanel(context, state),
                  goalsPanel: _buildGoalsPanel(context, state),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTransactionsPanel(BuildContext context, FinanceState state) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        FaroReveal(
          index: 3,
          child: FaroFinanceHeroCard(
            state: state,
            onLimitTap: () => _openStormLimit(context, state),
            onIncomeTap: () =>
                _openTide(context, state, isIncome: true),
            onExpenseTap: () =>
                _openTide(context, state, isIncome: false),
          ),
        ),
        const SizedBox(height: 12),
        FaroReveal(
          index: 4,
          child: FaroFinancePazMentalCard(
            state: state,
            onAdjustLimit: () => _openStormLimit(context, state),
          ),
        ),
        const SizedBox(height: 10),
        FaroReveal(
          index: 5,
          child: FaroFinanceGoalSpotlight(
            state: state,
            onAssign: (goal) => _openAllocate(context, goal),
            onOpenArchipelago: () => _pushFinanceScreen(
              context,
              const GoalsArchipelagoScreen(),
            ),
            onCreateGoal: () => _openNewGoal(context),
          ),
        ),
        const SizedBox(height: 12),
        FaroReveal(
          index: 6,
          child: FaroFinanceCategoriesCard(
            state: state,
            onAddCategory: () => _openCategory(context),
          ),
        ),
        const SizedBox(height: 12),
        FaroReveal(
          index: 7,
          child: FaroFinanceQuickActions(
            onTransaction: () => _openAddTransaction(context, state),
            onCategory: () => _openCategory(context),
            onTransfer: () => _openTransfer(context, state),
            onAdjust: () => _openAdjust(context, state),
          ),
        ),
        const SizedBox(height: 16),
        FaroReveal(
          index: 8,
          child: FaroFinanceMovementsSection(
            state: state,
            searchQuery: _searchQuery,
            onOpenBitacora: () => _pushFinanceScreen(
              context,
              const TransactionsBitacoraScreen(),
            ),
            onOpenTransaction: (tx, category) =>
                _openTransactionDetail(context, tx, category),
            onAddTransaction: () => _openAddTransaction(context, state),
          ),
        ),
        const SizedBox(height: 12),
        FaroReveal(
          index: 9,
          child: FaroFinanceCaptainCard(
            state: state,
            onSecureSavings: () => _pushFinanceScreen(
              context,
              const GoalsArchipelagoScreen(),
            ),
            onAdjustSails: () => _pushFinanceScreen(
              context,
              const TransactionsBitacoraScreen(),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildGoalsPanel(BuildContext context, FinanceState state) {
    return FaroReveal(
      index: 3,
      child: FaroFinanceGoalsTab(
        state: state,
        searchQuery: _searchQuery,
        newlyCreatedGoalId: _newlyCreatedGoalId,
        onNewGoal: () => _openNewGoal(context),
        onOpenArchipelago: () => _pushFinanceScreen(
          context,
          const GoalsArchipelagoScreen(),
        ),
        onAllocate: (goal) => _openAllocate(context, goal),
        onWithdraw: (goal) => _openWithdraw(context, goal),
        onDelete: (goal) => _openDelete(context, goal),
        onLaunchAnimationComplete: (goalId) {
          if (_newlyCreatedGoalId == goalId) {
            setState(() => _newlyCreatedGoalId = null);
          }
        },
      ),
    );
  }
}

class _FaroFinanceLoadError {
  const _FaroFinanceLoadError();

  @override
  String toString() => 'No pudimos cargar tus finanzas.';
}
