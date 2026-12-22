import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show SystemUiOverlayStyle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:ming_cute_icons/ming_cute_icons.dart';
import 'package:vessel_app/features/dashboard/view/widgets/faro_agenda_card.dart';
import 'package:vessel_app/features/dashboard/view/widgets/faro_header.dart';
import 'package:vessel_app/features/dashboard/view/widgets/faro_hero.dart';
import 'package:vessel_app/features/dashboard/view/widgets/faro_loading.dart';
import 'package:vessel_app/features/dashboard/view/widgets/faro_mood_card.dart';
import 'package:vessel_app/features/dashboard/view/widgets/faro_sheets.dart';
import 'package:vessel_app/features/dashboard/view/widgets/faro_spending_chart.dart';
import 'package:vessel_app/features/dashboard/view/widgets/faro_tiles.dart';
import 'package:vessel_app/features/dashboard/view/widgets/faro_ui.dart';
import 'package:vessel_app/shared/ui/app_system_ui.dart';
import 'package:vessel_app/shared/ui/faro_tokens.dart';
import '../viewmodel/dashboard_vm.dart';

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (!mounted) return;
      ref.read(dashboardVmProvider.notifier).refresh();
    });
  }

  void _retry() {
    ref.read(dashboardVmProvider.notifier).refresh();
  }

  void _go(BuildContext context, String route) {
    GoRouter.maybeOf(context)?.go(route);
  }

  void _push(BuildContext context, String route) {
    final router = GoRouter.maybeOf(context);
    if (router != null) router.push(route);
  }

  void _openMood(BuildContext context, DashboardState state) {
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      router.push('/diary');
    } else {
      FaroDetailSheets.showMood(context, state);
    }
  }

  void _openAgenda(BuildContext context, DashboardState state) {
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      router.push('/calendar');
    } else {
      FaroDetailSheets.showActivities(context, state);
    }
  }

  @override
  Widget build(BuildContext context) {
    final stateAsync = ref.watch(dashboardVmProvider);
    final brightness = Theme.of(context).brightness;
    final viewPadding = MediaQuery.viewPaddingOf(context);
    final screenWidth = MediaQuery.sizeOf(context).width;
    final contentInset = screenWidth > 512
        ? ((screenWidth - 480) / 2) + 16
        : 16.0;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppSystemUi.of(brightness),
      child: Scaffold(
        backgroundColor: FaroColors.surface,
        extendBody: true,
        body: Stack(
          children: <Widget>[
            const Positioned.fill(child: FaroBackdrop()),
            Positioned.fill(
              child: stateAsync.when(
                data: (state) => _buildData(context, state),
                loading: () => const FaroLoadingView(),
                error: (error, stackTrace) =>
                    FaroErrorView(error: error, onRetry: _retry),
              ),
            ),
            if (stateAsync.asData != null)
              Positioned(
                right: contentInset,
                bottom: 16 + viewPadding.bottom + 64 + 12,
                child: _FaroFab(onTap: () => _go(context, '/finance')),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildData(BuildContext context, DashboardState state) {
    final padding = MediaQuery.paddingOf(context);
    final name = state.userProfile?.fullName.trim() ?? '';
    final userName = name.isEmpty ? 'Capitán' : name;

    return SingleChildScrollView(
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
                child: FaroHeader(
                  userName: userName,
                  score: state.pazMentalScore,
                  onAvatarTap: () => _push(context, '/settings'),
                ),
              ),
              const SizedBox(height: 8),
              const FaroReveal(index: 1, child: _TitleRow()),
              const SizedBox(height: 12),
              FaroReveal(
                index: 2,
                child: FaroHeroCard(
                  score: state.pazMentalScore,
                  monthlySpending: state.monthlySpending,
                  onOpen: () => FaroDetailSheets.showHarmony(context, state),
                ),
              ),
              const SizedBox(height: 10),
              FaroReveal(
                index: 3,
                child: FaroTiles(
                  todaySpending: state.todaySpending,
                  focusSessions: state.activeFocusSessionsCount,
                  onSpendingTap: () =>
                      FaroDetailSheets.showFinance(context, state),
                  onFocusTap: () => FaroDetailSheets.showFocus(context, state),
                ),
              ),
              const SizedBox(height: 12),
              FaroReveal(
                index: 4,
                child: FaroSpendingChart(
                  weekSpending: state.weekSpending,
                  weekPreviousTotal: state.weekPreviousTotal,
                  monthSpendingByWeek: state.monthSpendingByWeek,
                  monthPreviousTotal: state.monthPreviousTotal,
                  weekCashShare: state.weekCashShare,
                  weekCardShare: state.weekCardShare,
                ),
              ),
              const SizedBox(height: 12),
              FaroReveal(
                index: 5,
                child: FaroMoodCard(
                  latestMood: state.latestMood,
                  weekMoods: state.weekMoods,
                  onTap: () => _openMood(context, state),
                ),
              ),
              const SizedBox(height: 12),
              FaroReveal(
                index: 6,
                child: FaroAgendaCard(
                  completedCount: state.completedActivitiesCount,
                  totalCount: state.todayActivitiesCount,
                  activities: state.todayActivities,
                  onTap: () => _openAgenda(context, state),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TitleRow extends StatelessWidget {
  const _TitleRow();

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: <Widget>[
        Expanded(
          child: Text(
            'Tu puerto hoy',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: FaroText.headlineXl.copyWith(color: FaroColors.ink),
          ),
        ),
        const SizedBox(width: 8),
        const _LivePill(),
      ],
    );
  }
}

class _LivePill extends StatefulWidget {
  const _LivePill();

  @override
  State<_LivePill> createState() => _LivePillState();
}

class _LivePillState extends State<_LivePill>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (_reduceMotion != reduce) {
      _reduceMotion = reduce;
      if (_reduceMotion) {
        _controller.stop();
        _controller.value = 1;
      } else {
        _controller.repeat(reverse: true);
      }
    } else if (!_reduceMotion && !_controller.isAnimating) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return faroBackdropBlur(
      sigma: 14,
      borderRadius: BorderRadius.circular(FaroRadii.full),
      child: Container(
        height: 26,
        padding: const EdgeInsets.symmetric(horizontal: 11),
        decoration: BoxDecoration(
          color: FaroColors.paper.withValues(alpha: 0.48),
          borderRadius: BorderRadius.circular(FaroRadii.full),
          border: Border.all(color: FaroColors.paper.withValues(alpha: 0.92)),
          boxShadow: <BoxShadow>[
            BoxShadow(
              color: FaroColors.ink.withValues(alpha: 0.16),
              blurRadius: 12,
              spreadRadius: -10,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            AnimatedBuilder(
              animation: _controller,
              builder: (context, child) {
                final opacity = _reduceMotion
                    ? 1.0
                    : 0.3 + 0.7 * _controller.value;
                return Opacity(opacity: opacity, child: child);
              },
              child: Container(
                width: 6,
                height: 6,
                decoration: const BoxDecoration(
                  color: FaroColors.mintDeep,
                  shape: BoxShape.circle,
                ),
              ),
            ),
            const SizedBox(width: 6),
            Text(
              'EN TIEMPO REAL',
              style: FaroText.bodySm.copyWith(
                fontSize: 10,
                height: 1,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.4,
                color: FaroColors.ink,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FaroFab extends StatelessWidget {
  const _FaroFab({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return FaroPressable(
      key: const ValueKey('dashboard_fab'),
      semanticLabel: 'Nuevo gasto',
      scale: 0.96,
      onTap: onTap,
      child: Container(
        width: 56,
        height: 56,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(FaroRadii.squircle),
          boxShadow: <BoxShadow>[
            BoxShadow(
              color: FaroColors.lavenderDeep.withValues(alpha: 0.9),
              blurRadius: 24,
              spreadRadius: -12,
              offset: const Offset(0, 14),
            ),
            BoxShadow(
              color: FaroColors.ink.withValues(alpha: 0.25),
              blurRadius: 6,
              spreadRadius: -2,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(FaroRadii.squircle),
          child: faroBackdropBlur(
            sigma: FaroGlass.blurMedium,
            borderRadius: BorderRadius.circular(FaroRadii.squircle),
            child: Stack(
              alignment: Alignment.center,
              children: <Widget>[
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: FaroGlass.lavenderTint,
                    borderRadius: BorderRadius.circular(FaroRadii.squircle),
                    border: Border.all(
                      color: FaroColors.paper.withValues(alpha: 0.28),
                    ),
                  ),
                ),
                Positioned(
                  top: 1,
                  left: 8,
                  right: 8,
                  child: Container(
                    height: 1,
                    decoration: BoxDecoration(
                      color: FaroColors.paper.withValues(alpha: 0.55),
                      borderRadius: BorderRadius.circular(FaroRadii.full),
                    ),
                  ),
                ),
                const Icon(
                  MingCuteIcons.mgc_add_line,
                  size: 24,
                  color: FaroColors.paper,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
