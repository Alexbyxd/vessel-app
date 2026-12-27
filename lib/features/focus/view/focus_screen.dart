import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show SystemUiOverlayStyle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:vessel_app/database/database.dart';
import 'package:vessel_app/features/dashboard/view/widgets/faro_ui.dart';
import 'package:vessel_app/features/focus/view/widgets/faro_focus_primitives.dart';
import 'package:vessel_app/features/focus/viewmodel/focus_vm.dart';
import 'package:vessel_app/features/focus/widgets/vessel_travel_widget.dart';
import 'package:vessel_app/shared/avatar/avatar_catalog.dart';
import 'package:vessel_app/shared/avatar/avatar_composer.dart';
import 'package:vessel_app/shared/avatar/avatar_providers.dart';
import 'package:vessel_app/shared/avatar/faro_avatar.dart';
import 'package:vessel_app/shared/ui/app_alert.dart';
import 'package:vessel_app/shared/ui/app_button.dart';
import 'package:vessel_app/shared/ui/app_system_ui.dart';
import 'package:vessel_app/shared/ui/arc_gauge.dart';
import 'package:vessel_app/shared/ui/faro_tokens.dart';
import 'package:vessel_app/shared/ui/press_scale.dart';
import 'package:vessel_app/shared/ui/shimmer_skeleton.dart';

class FocusScreen extends ConsumerStatefulWidget {
  const FocusScreen({super.key});

  @override
  ConsumerState<FocusScreen> createState() => _FocusScreenState();
}

class _FocusScreenState extends ConsumerState<FocusScreen>
    with TickerProviderStateMixin {
  static const Duration _sinkingDuration = Duration(milliseconds: 2500);

  bool _isSinking = false;
  bool _isLoading = true;
  String? _loadError;
  late AnimationController _sinkingController;

  @override
  void initState() {
    super.initState();
    _sinkingController = AnimationController(
      vsync: this,
      duration: _sinkingDuration,
    );
    _loadData();
  }

  @override
  void dispose() {
    _sinkingController.dispose();
    super.dispose();
  }

  Future<void> _loadData({bool showLoading = false}) async {
    if (showLoading && mounted) {
      setState(() {
        _isLoading = true;
        _loadError = null;
      });
    }
    try {
      await ref.read(focusVmProvider.notifier).loadInitialData();
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _loadError = null;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _loadError = error.toString();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(focusVmProvider);
    final vm = ref.read(focusVmProvider.notifier);
    final brightness = Theme.of(context).brightness;
    final padding = MediaQuery.paddingOf(context);
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final outfit =
        ref.watch(avatarOutfitProvider).value ?? defaultOutfit('body_fem');

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppSystemUi.of(brightness),
      child: Scaffold(
        backgroundColor: FaroColors.surface,
        extendBody: true,
        body: Stack(
          children: <Widget>[
            const Positioned.fill(child: FaroBackdrop()),
            Positioned.fill(
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(
                  16,
                  padding.top + 16,
                  16,
                  padding.bottom + 96,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    FaroReveal(
                      index: 0,
                      child: _buildMasthead(context, state, outfit),
                    ),
                    const SizedBox(height: 8),
                    FaroReveal(index: 1, child: _buildBadges()),
                    const SizedBox(height: 10),
                    FaroReveal(
                      index: 2,
                      child: _buildHero(
                        context,
                        state,
                        vm,
                        reduceMotion,
                      ),
                    ),
                    const SizedBox(height: 10),
                    ..._buildDataSections(
                      context,
                      state,
                      vm,
                      reduceMotion,
                      outfit,
                    ),
                    const SizedBox(height: 8),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Masthead & chips
  // ---------------------------------------------------------------------------

  Widget _buildMasthead(
    BuildContext context,
    FocusState state,
    AvatarOutfit outfit,
  ) {
    final userName = (state.userProfile?.fullName.trim().isNotEmpty ?? false)
        ? state.userProfile!.fullName.trim()
        : 'Capitán';
    final greeting =
        '${faroFocusGreeting(DateTime.now().hour)}, $userName';

    return Semantics(
      header: true,
      container: true,
      explicitChildNodes: true,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(FaroRadii.xl),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: <Color>[
              FaroColors.lavender.withValues(alpha: 0.78),
              FaroColors.mint.withValues(alpha: 0.28),
              FaroColors.paper.withValues(alpha: 0.42),
            ],
            stops: const <double>[0, 0.58, 1],
          ),
          border: Border.all(
            color: FaroColors.paper.withValues(alpha: 0.88),
          ),
          boxShadow: <BoxShadow>[
            BoxShadow(
              color: FaroColors.lavenderDeep.withValues(alpha: 0.55),
              offset: const Offset(0, 18),
              blurRadius: 34,
              spreadRadius: -24,
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(FaroRadii.xl),
          child: Stack(
            children: <Widget>[
              const Positioned(
                right: -10,
                bottom: -34,
                width: 150,
                height: 150,
                child: IgnorePointer(
                  child: ExcludeSemantics(
                    child: CustomPaint(painter: _FocusMastheadMarkPainter()),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    _AvatarBadge(outfit: outfit),
                    const SizedBox(width: 11),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            'MAREA DE ENFOQUE',
                            style: FaroText.microLabel.copyWith(
                              fontSize: 10,
                              height: 12.5 / 10,
                              letterSpacing: 1.8,
                              color: FaroColors.purpleInk,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Enfoque',
                            style: FaroText.headlineXl.copyWith(
                              color: FaroColors.ink,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            greeting,
                            style: FaroText.bodyMd.copyWith(
                              fontSize: 11.5,
                              height: 14 / 11.5,
                              fontWeight: FontWeight.w700,
                              color: FaroColors.muted,
                            ),
                          ),
                          const SizedBox(height: 1),
                          Text(
                            'Tu faro de concentración.',
                            style: FaroText.bodyMd.copyWith(
                              fontSize: 11.5,
                              height: 15 / 11.5,
                              fontWeight: FontWeight.w600,
                              color: FaroColors.ink.withValues(alpha: 0.66),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    _SettingsButton(
                      onTap: () => _openSettings(context),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBadges() {
    return Row(
      children: <Widget>[
        Container(
          height: 28,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: <Color>[
                FaroColors.lavender.withValues(alpha: 0.86),
                FaroColors.lavender.withValues(alpha: 0.62),
              ],
            ),
            borderRadius: BorderRadius.circular(FaroRadii.full),
            border: Border.all(
              color: FaroColors.lavenderDeep.withValues(alpha: 0.24),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              const Icon(
                Icons.explore_rounded,
                size: 14,
                color: FaroColors.purpleInk,
              ),
              const SizedBox(width: 6),
              Text(
                'Faro de Paz Mental',
                style: FaroText.bodySm.copyWith(
                  fontSize: 11,
                  height: 14 / 11,
                  fontWeight: FontWeight.w800,
                  color: FaroColors.purpleInk,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        faroBackdropBlur(
          sigma: FaroGlass.blurSmall,
          borderRadius: BorderRadius.circular(FaroRadii.full),
          child: Container(
            height: 28,
            padding: const EdgeInsets.symmetric(horizontal: 11),
            decoration: BoxDecoration(
              color: FaroGlass.lightTint,
              borderRadius: BorderRadius.circular(FaroRadii.full),
              border: Border.all(color: FaroGlass.borderLight),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                const _LiveDot(),
                const SizedBox(width: 6),
                Text(
                  'EN TIEMPO REAL',
                  style: FaroText.microLabel.copyWith(
                    fontSize: 10,
                    height: 13 / 10,
                    letterSpacing: 0.4,
                    color: FaroColors.muted,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // Hero del bloque
  // ---------------------------------------------------------------------------

  Widget _buildHero(
    BuildContext context,
    FocusState state,
    FocusVm vm,
    bool reduceMotion,
  ) {
    final isRest = state.phase == FocusPhase.rest;
    final palette = _HeroPalette.of(isRest: isRest, storm: _isSinking);
    final timerText = faroFocusFormatTimer(state.remainingSeconds);
    final totalSeconds = (isRest ? state.restMinutes : state.studyMinutes) * 60;
    final progress = totalSeconds > 0
        ? (state.remainingSeconds / totalSeconds).clamp(0.0, 1.0)
        : 0.0;
    final status = _statusFor(state, _isSinking);
    final caption = _isSinking
        ? 'La travesía se está hundiendo...'
        : isRest
            ? 'minutos de descanso en puerto'
            : 'minutos de concentración profunda';
    final timerStyle = FaroText.displayScore.copyWith(
      fontSize: 68,
      height: 0.96,
      letterSpacing: -3.4,
      color: palette.timer,
      fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
    );

    final hero = DecoratedBox(
      key: const ValueKey<String>('focus_hero'),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(FaroRadii.hero),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: palette.gradient,
          stops: const <double>[0, 0.62, 1],
        ),
        boxShadow: <BoxShadow>[palette.shadow],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(FaroRadii.hero),
        child: Stack(
          children: <Widget>[
            Positioned(
              right: -58,
              top: -72,
              width: 230,
              height: 230,
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: <Color>[
                        palette.glowTop,
                        palette.glowTop.withValues(alpha: 0),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              left: -48,
              bottom: -70,
              width: 190,
              height: 190,
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: <Color>[
                        palette.glowBottom,
                        palette.glowBottom.withValues(alpha: 0),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const Positioned(
              right: -22,
              top: 38,
              width: 168,
              height: 168,
              child: IgnorePointer(
                child: ExcludeSemantics(
                  child: CustomPaint(painter: _HeroFaroPainter()),
                ),
              ),
            ),
            Positioned.fill(
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: <Color>[
                        FaroColors.paper.withValues(alpha: 0.18),
                        FaroColors.paper.withValues(alpha: 0.07),
                        FaroColors.paper.withValues(alpha: 0),
                      ],
                      stops: const <double>[0, 0.24, 0.46],
                    ),
                  ),
                ),
              ),
            ),
            Positioned.fill(
              child: _HeroSheenSweep(reduceMotion: reduceMotion),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 14, 18, 15),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          'BLOQUE DE ENFOQUE',
                          style: FaroText.microLabel.copyWith(
                            color: palette.eyebrow,
                          ),
                        ),
                      ),
                      _StatusChip(
                        label: status.label,
                        icon: status.icon,
                        palette: palette,
                        reduceMotion: reduceMotion,
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            _TimerPop(
                              text: timerText,
                              style: timerStyle,
                              reduceMotion: reduceMotion,
                              animationKey:
                                  '${state.phase.name}-${state.isPaused}-$_isSinking',
                            ),
                            const SizedBox(height: 5),
                            _CaptionFade(
                              text: caption,
                              style: FaroText.bodySm.copyWith(
                                fontSize: 10.5,
                                height: 14 / 10.5,
                                fontWeight: FontWeight.w700,
                                color: palette.caption,
                              ),
                              reduceMotion: reduceMotion,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: <Widget>[
                          Stack(
                            alignment: Alignment.center,
                            children: <Widget>[
                              ArcGauge(
                                progress: progress,
                                size: 72,
                                strokeWidth: 7,
                                color: palette.arc,
                                trackColor: palette.arcTrack,
                                duration: FaroMotion.ring,
                                curve: FaroMotion.barsCurve,
                                semanticsLabel:
                                    'Progreso del bloque de enfoque',
                              ),
                              Icon(
                                status.icon,
                                size: 22,
                                color: palette.icon,
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          _BreakChip(
                            restMinutes: state.restMinutes,
                            palette: palette,
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _buildControls(context, state, vm, reduceMotion, palette),
                ],
              ),
            ),
          ],
        ),
      ),
    );

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: reduceMotion ? Duration.zero : FaroMotion.page,
      curve: FaroMotion.ease,
      builder: (context, t, child) {
        return Transform.scale(scale: 0.975 + 0.025 * t, child: child);
      },
      child: hero,
    );
  }

  Widget _buildControls(
    BuildContext context,
    FocusState state,
    FocusVm vm,
    bool reduceMotion,
    _HeroPalette palette,
  ) {
    if (state.phase == FocusPhase.idle) {
      return FaroFocusButton(
        label: 'Iniciar',
        icon: Icons.play_arrow_rounded,
        variant: AppButtonVariant.filled,
        background: FaroColors.ink,
        foreground: FaroColors.paper,
        semanticLabel: 'Iniciar bloque de enfoque',
        onPressed: vm.start,
      );
    }

    final paused = state.isPaused;
    final enabled = !_isSinking;
    final isRest = state.phase == FocusPhase.rest;
    final primaryVariant =
        paused ? AppButtonVariant.filled : AppButtonVariant.tonal;
    final primaryBackground = paused
        ? FaroColors.ink
        : isRest
            ? FaroColors.paper.withValues(alpha: 0.66)
            : FaroColors.lavender;
    final primaryForeground = paused
        ? FaroColors.paper
        : isRest
            ? FaroColors.mintInk
            : FaroColors.purpleInk;

    return Row(
      children: <Widget>[
        Expanded(
          child: FaroFocusButton(
            label: paused ? 'Reanudar' : 'Pausar',
            icon: paused
                ? Icons.play_arrow_rounded
                : Icons.pause_rounded,
            variant: primaryVariant,
            background: primaryBackground,
            foreground: primaryForeground,
            semanticLabel: paused
                ? 'Reanudar sesión de enfoque'
                : 'Pausar sesión de enfoque',
            onPressed: enabled ? (paused ? vm.resume : vm.pause) : null,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: FaroFocusButton(
            label: 'Abandonar',
            icon: Icons.close_rounded,
            variant: AppButtonVariant.outlined,
            foreground: palette.outlinedText,
            outline: palette.outlinedBorder,
            semanticLabel: 'Abandonar sesión de enfoque',
            onPressed: enabled
                ? () => _confirmCancel(context, vm, reduceMotion)
                : null,
          ),
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // Data sections
  // ---------------------------------------------------------------------------

  List<Widget> _buildDataSections(
    BuildContext context,
    FocusState state,
    FocusVm vm,
    bool reduceMotion,
    AvatarOutfit outfit,
  ) {
    if (_isLoading) {
      return <Widget>[
        FaroReveal(index: 3, child: _buildStatsLoading()),
        const SizedBox(height: 10),
        FaroReveal(index: 4, child: _buildSessionsLoading()),
      ];
    }

    if (_loadError != null) {
      return <Widget>[
        FaroReveal(
          index: 3,
          child: _buildErrorPanel(reduceMotion),
        ),
      ];
    }

    final now = DateTime.now();
    final todaySessions = state.history
        .where((session) => faroFocusIsSameDay(session.timestamp, now))
        .toList();

    return <Widget>[
      FaroReveal(index: 3, child: _buildStats(state, todaySessions)),
      const SizedBox(height: 10),
      FaroReveal(index: 4, child: _buildAvatarCard(state, outfit)),
      const SizedBox(height: 10),
      if (state.phase == FocusPhase.idle) ...<Widget>[
        FaroReveal(index: 5, child: _buildSliders(state, vm)),
        const SizedBox(height: 10),
      ],
      FaroReveal(
        index: state.phase == FocusPhase.idle ? 6 : 5,
        child: _buildSessions(state, todaySessions),
      ),
    ];
  }

  Widget _buildStatsLoading() {
    return Row(
      children: <Widget>[
        Expanded(
          child: ShimmerSkeleton.box(
            height: 86,
            radius: FaroRadii.xl,
            semanticLabel: 'Cargando tiempo enfocado',
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: ShimmerSkeleton.box(
            height: 86,
            radius: FaroRadii.xl,
            semanticLabel: 'Cargando tasa de éxito',
          ),
        ),
      ],
    );
  }

  Widget _buildSessionsLoading() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Align(
          alignment: Alignment.centerLeft,
          child: ShimmerSkeleton.box(
            width: 150,
            height: 22,
            radius: FaroRadii.sm,
            semanticLabel: 'Cargando sesiones de hoy',
          ),
        ),
        const SizedBox(height: 8),
        for (int i = 0; i < 3; i++) ...<Widget>[
          ShimmerSkeleton.box(
            height: 62,
            radius: FaroRadii.squircle,
            semanticLabel: 'Cargando sesión',
          ),
          if (i < 2) const SizedBox(height: 8),
        ],
      ],
    );
  }

  Widget _buildErrorPanel(bool reduceMotion) {
    final base = Theme.of(context);
    final alertTheme = base.copyWith(
      colorScheme: base.colorScheme.copyWith(
        errorContainer: FaroColors.pinkSoft,
        onErrorContainer: FaroColors.pinkInk,
      ),
    );
    return FaroFocusErrorShake(
      reduceMotion: reduceMotion,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Theme(
            data: alertTheme,
            child: AppAlert(
              tone: AppAlertTone.error,
              message: 'No se pudo cargar tu bitácora: ${_loadError ?? ''}',
            ),
          ),
          const SizedBox(height: 12),
          FaroFocusButton(
            label: 'Reintentar',
            icon: Icons.refresh_rounded,
            variant: AppButtonVariant.tonal,
            background: FaroColors.lavender,
            foreground: FaroColors.purpleInk,
            semanticLabel: 'Reintentar carga de la bitácora',
            onPressed: () => _loadData(showLoading: true),
          ),
        ],
      ),
    );
  }

  Widget _buildStats(
    FocusState state,
    List<FocusSession> todaySessions,
  ) {
    final focusedSeconds = todaySessions.fold<int>(
      0,
      (sum, session) => sum + session.actualDurationSecs,
    );
    final focusedMinutes = focusedSeconds ~/ 60;
    final total = state.history.length;
    final completed = state.history.where((s) => s.wasCompleted).length;
    final rate = total == 0 ? 0 : ((completed / total) * 100).round();
    final todayCount = todaySessions.length;

    return Row(
      children: <Widget>[
        Expanded(
          child: FaroFocusStatTile(
            icon: Icons.timer_outlined,
            label: 'Tiempo Enfocado',
            value: faroFocusFormatDurationMinutes(focusedMinutes),
            caption:
                'Hoy · $todayCount ${todayCount == 1 ? 'sesión' : 'sesiones'}',
            iconBackground: FaroColors.mint,
            iconForeground: FaroColors.mintInk,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: FaroFocusStatTile(
            icon: Icons.check_circle_outline_rounded,
            label: 'Tasa de Éxito',
            value: total == 0 ? '—' : '$rate%',
            caption: total == 0
                ? 'Aún sin sesiones'
                : '$completed de $total ${total == 1 ? 'sesión' : 'sesiones'}',
            iconBackground: FaroColors.lavender,
            iconForeground: FaroColors.purpleInk,
          ),
        ),
      ],
    );
  }

  Widget _buildAvatarCard(FocusState state, AvatarOutfit outfit) {
    return Semantics(
      container: true,
      label: 'Avatar pixel-art de tu velero',
      child: Container(
        padding: const EdgeInsets.fromLTRB(10, 10, 12, 10),
        decoration: BoxDecoration(
          color: FaroColors.paper,
          borderRadius: BorderRadius.circular(FaroRadii.xl),
          border: Border.all(
            color: FaroColors.hairline.withValues(alpha: 0.9),
          ),
          boxShadow: FaroShadows.card,
        ),
        child: Row(
          children: <Widget>[
            Container(
              width: 78,
              height: 78,
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: FaroColors.paper,
                borderRadius: BorderRadius.circular(FaroRadii.squircle),
                border: Border.all(
                  color: FaroColors.hairline.withValues(alpha: 0.95),
                  width: 1.5,
                ),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: AnimatedBuilder(
                  animation: _sinkingController,
                  builder: (context, _) => VesselTravelWidget(
                    phase: state.phase,
                    isPaused: state.isPaused,
                    isSinking: _isSinking,
                    sinkingProgress: _sinkingController.value,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            SizedBox(
              width: 78,
              height: 78,
              child: FittedBox(
                fit: BoxFit.contain,
                child: FaroAvatar(outfit: outfit, size: 78),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    'AVATAR PIXEL-ART',
                    style: FaroText.microLabel.copyWith(
                      color: FaroColors.muted,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Tu capitán en la travesía',
                    style: FaroText.titleSection.copyWith(
                      fontSize: 15,
                      height: 1.15,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.375,
                      color: FaroColors.ink,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Este velero te acompaña en cada bloque de enfoque.',
                    style: FaroText.bodyMd.copyWith(
                      fontSize: 10.5,
                      height: 13.5 / 10.5,
                      fontWeight: FontWeight.w700,
                      color: FaroColors.muted,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSliders(FocusState state, FocusVm vm) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: FaroColors.paper,
        borderRadius: BorderRadius.circular(FaroRadii.card),
        border: Border.all(
          color: FaroColors.paper.withValues(alpha: 0.9),
        ),
        boxShadow: FaroShadows.card,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: FaroColors.lavender,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.tune_rounded,
                  size: 17,
                  color: FaroColors.purpleInk,
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  'Configuración de la travesía',
                  style: FaroText.bodyMd.copyWith(
                    fontSize: 15,
                    height: 20 / 15,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.225,
                    color: FaroColors.ink,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Personalizá tus tiempos de enfoque y descanso.',
            style: FaroText.bodyMd.copyWith(
              fontSize: 11.5,
              height: 16 / 11.5,
              fontWeight: FontWeight.w700,
              color: FaroColors.muted,
            ),
          ),
          const SizedBox(height: 10),
          _SliderCard(
            icon: Icons.sailing_rounded,
            iconBackground: FaroColors.mint,
            iconForeground: FaroColors.mintInk,
            title: 'Tiempo de Enfoque',
            subtitle: 'Navegación activa',
            valueLabel: '${state.studyMinutes} min',
            valueForeground: FaroColors.mintInk,
            valueBackground: FaroColors.mint.withValues(alpha: 0.64),
            valueBorder: FaroColors.mintDeep.withValues(alpha: 0.22),
            slider: SliderTheme(
              data: _sliderTheme(context, FaroColors.mintDeep),
              child: Slider(
                value: state.studyMinutes.toDouble(),
                min: 5,
                max: 60,
                divisions: 11,
                label: '${state.studyMinutes} min',
                semanticFormatterCallback: (value) =>
                    '${value.round()} minutos de enfoque',
                onChanged: (value) {
                  vm.setDurations(value.round(), state.restMinutes);
                },
              ),
            ),
          ),
          const SizedBox(height: 10),
          _SliderCard(
            icon: Icons.local_cafe_rounded,
            iconBackground: FaroColors.lavender,
            iconForeground: FaroColors.purpleInk,
            title: 'Tiempo de Descanso',
            subtitle: 'Recarga en puerto',
            valueLabel: '${state.restMinutes} min',
            valueForeground: FaroColors.purpleInk,
            valueBackground: FaroColors.lavender.withValues(alpha: 0.62),
            valueBorder: FaroColors.lavenderDeep.withValues(alpha: 0.24),
            slider: SliderTheme(
              data: _sliderTheme(context, FaroColors.lavenderDeep),
              child: Slider(
                value: state.restMinutes.toDouble(),
                min: 1,
                max: 20,
                divisions: 19,
                label: '${state.restMinutes} min',
                semanticFormatterCallback: (value) =>
                    '${value.round()} minutos de descanso',
                onChanged: (value) {
                  vm.setDurations(state.studyMinutes, value.round());
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  SliderThemeData _sliderTheme(BuildContext context, Color active) {
    return SliderTheme.of(context).copyWith(
      activeTrackColor: active,
      inactiveTrackColor: FaroColors.ink.withValues(alpha: 0.12),
      thumbColor: active,
      overlayColor: active.withValues(alpha: 0.12),
      trackHeight: 5,
      thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 9),
      valueIndicatorColor: active,
      valueIndicatorTextStyle: FaroText.bodySm.copyWith(
        fontWeight: FontWeight.w800,
        color: FaroColors.paper,
      ),
      activeTickMarkColor: active.withValues(alpha: 0.3),
      inactiveTickMarkColor: FaroColors.ink.withValues(alpha: 0.22),
    );
  }

  Widget _buildSessions(
    FocusState state,
    List<FocusSession> todaySessions,
  ) {
    final history = state.history;
    final display = todaySessions.length > 5
        ? todaySessions.sublist(0, 5)
        : todaySessions;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(
              child: Text(
                'Sesiones de hoy',
                style: FaroText.titleSection.copyWith(
                  fontSize: 16,
                  height: 22 / 16,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.32,
                  color: FaroColors.ink,
                ),
              ),
            ),
            if (todaySessions.isNotEmpty)
              Container(
                height: 22,
                padding: const EdgeInsets.symmetric(horizontal: 9),
                decoration: BoxDecoration(
                  color: FaroColors.lavender.withValues(alpha: 0.62),
                  borderRadius: BorderRadius.circular(FaroRadii.full),
                ),
                child: Center(
                  child: Text(
                    '${todaySessions.length} '
                    '${todaySessions.length == 1 ? 'SESIÓN' : 'SESIONES'}',
                    style: FaroText.labelXs.copyWith(
                      fontSize: 9.5,
                      height: 12 / 9.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.95,
                      color: FaroColors.purpleInk,
                    ),
                  ),
                ),
              ),
            if (history.isNotEmpty) ...<Widget>[
              const SizedBox(width: 6),
              PressScale(
                semanticLabel: 'Ver la bitácora completa',
                onTap: () => _showAllHistory(history),
                scale: 0.985,
                child: ConstrainedBox(
                  constraints:
                      const BoxConstraints(minHeight: 44, minWidth: 44),
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Text(
                            'Ver todo',
                            style: FaroText.bodySm.copyWith(
                              fontSize: 11,
                              height: 14 / 11,
                              fontWeight: FontWeight.w800,
                              color: FaroColors.purpleInk,
                            ),
                          ),
                          const SizedBox(width: 2),
                          const Icon(
                            Icons.chevron_right_rounded,
                            size: 16,
                            color: FaroColors.purpleInk,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 8),
        if (todaySessions.isEmpty)
          const FaroFocusEmptySessionsCard()
        else
          for (int i = 0; i < display.length; i++) ...<Widget>[
            FaroReveal(
              index: 7 + i,
              child: FaroFocusSessionRow(
                session: display[i],
                onTap: () => _showSessionDetails(display[i]),
              ),
            ),
            if (i < display.length - 1) const SizedBox(height: 8),
          ],
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // Dialog / sheet flows
  // ---------------------------------------------------------------------------

  void _openSettings(BuildContext context) {
    final router = GoRouter.maybeOf(context);
    router?.push('/settings');
  }

  void _confirmCancel(
    BuildContext context,
    FocusVm vm,
    bool reduceMotion,
  ) {
    showDialog<void>(
      context: context,
      useRootNavigator: true,
      barrierColor: FaroColors.ink.withValues(alpha: 0.32),
      animationStyle: AnimationStyle(
        duration: reduceMotion ? Duration.zero : FaroMotion.sheet,
        reverseDuration:
            reduceMotion ? Duration.zero : FaroMotion.state,
      ),
      builder: (dialogContext) {
        return Semantics(
          scopesRoute: true,
          namesRoute: true,
          explicitChildNodes: true,
          label: '¿Abandonar barco?',
          child: Dialog(
            backgroundColor: Colors.transparent,
            elevation: 0,
            insetPadding: const EdgeInsets.symmetric(
              horizontal: 24,
              vertical: 24,
            ),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 382),
                child: Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: FaroColors.paper,
                    borderRadius: BorderRadius.circular(FaroRadii.card),
                    boxShadow: FaroShadows.card,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: FaroColors.pinkSoft,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(
                              Icons.warning_amber_rounded,
                              size: 20,
                              color: FaroColors.pinkInk,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              '¿Abandonar barco?',
                              style: FaroText.titleScreen.copyWith(
                                fontSize: 19,
                                fontWeight: FontWeight.w900,
                                color: FaroColors.ink,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Text(
                        '¿Estás seguro de que deseas abandonar la travesía actual? '
                        'Perderás el progreso y se registrará como un viaje '
                        'interrumpido en tu bitácora.',
                        style: FaroText.bodyMd.copyWith(
                          fontSize: 12.5,
                          height: 1.42,
                          fontWeight: FontWeight.w600,
                          color: FaroColors.muted,
                        ),
                      ),
                      const SizedBox(height: 18),
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: FaroFocusButton(
                              label: 'Seguir navegando',
                              variant: AppButtonVariant.tonal,
                              background: FaroColors.paperPill,
                              foreground: FaroColors.ink,
                              onPressed: () =>
                                  Navigator.of(dialogContext).pop(),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: FaroFocusButton(
                              label: 'Abandonar barco',
                              variant: AppButtonVariant.danger,
                              background: FaroColors.pinkSoft,
                              foreground: FaroColors.pinkInk,
                              onPressed: () {
                                Navigator.of(dialogContext).pop();
                                _runCancel(vm, reduceMotion);
                              },
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Future<void> _runCancel(FocusVm vm, bool reduceMotion) async {
    if (reduceMotion) {
      await vm.cancel();
      return;
    }
    if (!mounted) return;
    setState(() => _isSinking = true);
    try {
      await _sinkingController.forward(from: 0.0);
      if (!mounted) return;
      await vm.cancel();
    } finally {
      if (mounted) {
        setState(() => _isSinking = false);
      }
    }
  }

  void _showSessionDetails(FocusSession session) {
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final wasCompleted = session.wasCompleted;
    final plannedMin = session.plannedDurationSecs ~/ 60;
    final actualMin = session.actualDurationSecs ~/ 60;
    final restMin = session.restDurationSecs ~/ 60;
    final dateStr = faroFocusFormatDate(session.timestamp);
    final statusColor =
        wasCompleted ? FaroColors.mintInk : FaroColors.pinkInk;
    final outfit =
        ref.read(avatarOutfitProvider).value ?? defaultOutfit('body_fem');

    showDialog<void>(
      context: context,
      useRootNavigator: true,
      barrierColor: FaroColors.ink.withValues(alpha: 0.32),
      animationStyle: AnimationStyle(
        duration: reduceMotion ? Duration.zero : FaroMotion.sheet,
        reverseDuration:
            reduceMotion ? Duration.zero : FaroMotion.state,
      ),
      builder: (dialogContext) {
        return Semantics(
          scopesRoute: true,
          namesRoute: true,
          explicitChildNodes: true,
          label: wasCompleted ? 'Sesión completada' : 'Sesión interrumpida',
          child: Dialog(
            backgroundColor: Colors.transparent,
            elevation: 0,
            insetPadding: const EdgeInsets.symmetric(
              horizontal: 24,
              vertical: 24,
            ),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 382),
                child: Container(
                  decoration: BoxDecoration(
                    color: FaroColors.paper,
                    borderRadius: BorderRadius.circular(FaroRadii.card),
                    boxShadow: FaroShadows.card,
                  ),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      maxHeight:
                          MediaQuery.sizeOf(dialogContext).height * 0.82,
                    ),
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          SizedBox(
                            height: 140,
                            child: Row(
                              children: <Widget>[
                                Expanded(
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(
                                      FaroRadii.squircle,
                                    ),
                                    child: ColoredBox(
                                      color: wasCompleted
                                          ? FaroColors.mint
                                              .withValues(alpha: 0.55)
                                          : FaroColors.pinkSoft
                                              .withValues(alpha: 0.55),
                                      child: VesselTravelWidget(
                                        phase: wasCompleted
                                            ? FocusPhase.rest
                                            : FocusPhase.study,
                                        isPaused: false,
                                        isSinking: !wasCompleted,
                                        sinkingProgress:
                                            wasCompleted ? 0.0 : 1.0,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                SizedBox(
                                  width: 140,
                                  height: 140,
                                  child: FittedBox(
                                    fit: BoxFit.contain,
                                    child: FaroAvatar(
                                      outfit: outfit,
                                      size: 140,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 18),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: <Widget>[
                              FaroFocusBounce(
                                reduceMotion: reduceMotion,
                                enabled: wasCompleted,
                                child: Icon(
                                  wasCompleted
                                      ? Icons.check_circle_rounded
                                      : Icons.close_rounded,
                                  color: statusColor,
                                  size: 22,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                wasCompleted
                                    ? 'Sesión completada'
                                    : 'Sesión interrumpida',
                                style: FaroText.titleScreen.copyWith(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w900,
                                  color: statusColor,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          const Divider(
                            height: 1,
                            thickness: 1,
                            color: FaroColors.hairline,
                          ),
                          const SizedBox(height: 14),
                          FaroFocusDetailRow(
                            icon: Icons.calendar_today_rounded,
                            label: 'Fecha del zarpe',
                            value: dateStr,
                            iconBackground: FaroColors.lavender,
                            iconForeground: FaroColors.lavenderDeep,
                          ),
                          const SizedBox(height: 12),
                          FaroFocusDetailRow(
                            icon: Icons.sailing_rounded,
                            label: 'Tiempo navegado',
                            value:
                                '$actualMin min (Planeado: $plannedMin min)',
                            iconBackground: FaroColors.peach,
                            iconForeground: FaroColors.orangeDeep,
                          ),
                          const SizedBox(height: 12),
                          FaroFocusDetailRow(
                            icon: Icons.local_cafe_rounded,
                            label: 'Tiempo de descanso en puerto',
                            value: '$restMin min',
                            iconBackground: FaroColors.mint,
                            iconForeground: FaroColors.mintInk,
                          ),
                          const SizedBox(height: 12),
                          FaroFocusDetailRow(
                            icon: Icons.anchor_rounded,
                            label: 'Estado final del velero',
                            value: wasCompleted
                                ? 'Nave amarrada a salvo en el muelle'
                                : 'Zozobró en medio de la tormenta',
                            iconBackground: FaroColors.butter,
                            iconForeground: FaroColors.pinkInk,
                          ),
                          const SizedBox(height: 22),
                          FaroFocusButton(
                            label: 'Cerrar bitácora',
                            variant: AppButtonVariant.filled,
                            background: FaroColors.ink,
                            foreground: FaroColors.paper,
                            onPressed: () =>
                                Navigator.of(dialogContext).pop(),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  void _showAllHistory(List<FocusSession> history) {
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    unawaited(
      showFaroFocusBitacoraSheet(
        context,
        history,
        reduceMotion: reduceMotion,
        onSelectSession: _showSessionDetails,
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// Small widgets
// -----------------------------------------------------------------------------

class _StatusInfo {
  const _StatusInfo({required this.label, required this.icon});

  final String label;
  final IconData icon;
}

_StatusInfo _statusFor(FocusState state, bool isSinking) {
  if (isSinking) {
    return const _StatusInfo(
      label: 'Tormenta',
      icon: Icons.warning_amber_rounded,
    );
  }
  if (state.phase == FocusPhase.study) {
    if (state.isPaused) {
      return const _StatusInfo(
        label: 'En pausa',
        icon: Icons.anchor_rounded,
      );
    }
    return const _StatusInfo(
      label: 'Navegando',
      icon: Icons.sailing_rounded,
    );
  }
  if (state.phase == FocusPhase.rest) {
    return const _StatusInfo(
      label: 'En descanso',
      icon: Icons.local_cafe_rounded,
    );
  }
  return const _StatusInfo(
    label: 'Listo para zarpar',
    icon: Icons.sailing_rounded,
  );
}

class _HeroPalette {
  const _HeroPalette({
    required this.gradient,
    required this.shadow,
    required this.eyebrow,
    required this.timer,
    required this.caption,
    required this.icon,
    required this.arc,
    required this.arcTrack,
    required this.statusBg,
    required this.statusBorder,
    required this.statusText,
    required this.breakBg,
    required this.breakBorder,
    required this.breakStrong,
    required this.breakSoft,
    required this.outlinedText,
    required this.outlinedBorder,
    required this.glowTop,
    required this.glowBottom,
  });

  factory _HeroPalette.of({required bool isRest, required bool storm}) {
    if (isRest) {
      return _HeroPalette(
        gradient: <Color>[
          FaroColors.mint,
          FaroColors.mint.withValues(alpha: 0.92),
          FaroColors.paperWarm,
        ],
        shadow: BoxShadow(
          color: FaroColors.mintDeep.withValues(alpha: 0.75),
          offset: const Offset(0, 22),
          blurRadius: 34,
          spreadRadius: -22,
        ),
        eyebrow: FaroColors.mintInk,
        timer: FaroColors.mintInk,
        caption: FaroColors.mintInk.withValues(alpha: 0.86),
        icon: FaroColors.mintInk,
        arc: FaroColors.mintDeep,
        arcTrack: FaroColors.mintInk.withValues(alpha: 0.16),
        statusBg: FaroColors.paper.withValues(alpha: 0.62),
        statusBorder: FaroColors.paper.withValues(alpha: 0.92),
        statusText: FaroColors.mintInk,
        breakBg: FaroColors.paper.withValues(alpha: 0.56),
        breakBorder: FaroColors.paper.withValues(alpha: 0.88),
        breakStrong: FaroColors.mintInk,
        breakSoft: FaroColors.mintInk.withValues(alpha: 0.76),
        outlinedText: FaroColors.mintInk,
        outlinedBorder: FaroColors.mintInk.withValues(alpha: 0.38),
        glowTop: FaroColors.paper.withValues(alpha: 0.62),
        glowBottom: FaroColors.purpleTint.withValues(alpha: 0.44),
      );
    }
    final gradient = storm
        ? <Color>[
            FaroColors.purpleDeep,
            FaroColors.purpleDeepest,
            FaroColors.ink,
          ]
        : <Color>[
            FaroColors.purple,
            FaroColors.purpleDeep,
            FaroColors.purpleDeepest,
          ];
    return _HeroPalette(
      gradient: gradient,
      shadow: storm
          ? BoxShadow(
              color: FaroColors.ink.withValues(alpha: 0.9),
              offset: const Offset(0, 22),
              blurRadius: 34,
              spreadRadius: -22,
            )
          : FaroShadows.hero.first,
      eyebrow: FaroColors.paper.withValues(alpha: 0.9),
      timer: FaroColors.paper,
      caption: FaroColors.paper.withValues(alpha: 0.9),
      icon: FaroColors.paper,
      arc: FaroColors.spark,
      arcTrack: FaroColors.paper.withValues(alpha: 0.22),
      statusBg: FaroColors.paper.withValues(alpha: storm ? 0.14 : 0.18),
      statusBorder: FaroColors.paper.withValues(alpha: storm ? 0.30 : 0.32),
      statusText: FaroColors.paper,
      breakBg: FaroColors.paper.withValues(alpha: 0.18),
      breakBorder: FaroColors.paper.withValues(alpha: 0.32),
      breakStrong: FaroColors.paper,
      breakSoft: FaroColors.paper.withValues(alpha: 0.82),
      outlinedText: FaroColors.paper,
      outlinedBorder: FaroColors.paper.withValues(alpha: 0.62),
      glowTop: FaroColors.paper.withValues(alpha: 0.2),
      glowBottom: FaroColors.pinkSoft.withValues(alpha: 0.2),
    );
  }

  final List<Color> gradient;
  final BoxShadow shadow;
  final Color eyebrow;
  final Color timer;
  final Color caption;
  final Color icon;
  final Color arc;
  final Color arcTrack;
  final Color statusBg;
  final Color statusBorder;
  final Color statusText;
  final Color breakBg;
  final Color breakBorder;
  final Color breakStrong;
  final Color breakSoft;
  final Color outlinedText;
  final Color outlinedBorder;
  final Color glowTop;
  final Color glowBottom;
}

class _AvatarBadge extends StatelessWidget {
  const _AvatarBadge({required this.outfit});

  final AvatarOutfit outfit;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[FaroColors.lavender, FaroColors.mint],
        ),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: FaroColors.paper.withValues(alpha: 0.85),
            offset: Offset.zero,
            spreadRadius: 0.8,
          ),
          BoxShadow(
            color: FaroColors.lavenderDeep.withValues(alpha: 0.7),
            offset: const Offset(0, 10),
            blurRadius: 20,
            spreadRadius: -14,
          ),
        ],
      ),
      child: Center(
        child: FittedBox(
          fit: BoxFit.contain,
          child: FaroAvatar(outfit: outfit, size: 48),
        ),
      ),
    );
  }
}

class _SettingsButton extends StatelessWidget {
  const _SettingsButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return PressScale(
      onTap: onTap,
      scale: 0.96,
      semanticLabel: 'Ajustes',
      child: ExcludeSemantics(
        child: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: FaroGlass.lightTint,
            border: Border.all(color: FaroGlass.borderLight),
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: FaroColors.ink.withValues(alpha: 0.35),
                offset: const Offset(0, 8),
                blurRadius: 16,
                spreadRadius: -12,
              ),
            ],
          ),
          child: const Icon(
            Icons.tune_rounded,
            size: 19,
            color: FaroColors.ink,
          ),
        ),
      ),
    );
  }
}

class _LiveDot extends StatefulWidget {
  const _LiveDot();

  @override
  State<_LiveDot> createState() => _LiveDotState();
}

class _LiveDotState extends State<_LiveDot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  bool? _reduceMotion;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 1),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (_reduceMotion == reduce) return;
    _reduceMotion = reduce;
    if (reduce) {
      _controller.stop();
      _controller.value = 1;
    } else if (!_controller.isAnimating) {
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
    final reduce = _reduceMotion ?? false;
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final t = reduce ? 1.0 : 0.45 + 0.55 * _controller.value;
        final scale = reduce ? 1.0 : 0.82 + 0.18 * _controller.value;
        return Opacity(
          opacity: t,
          child: Transform.scale(scale: scale, child: child),
        );
      },
      child: Container(
        width: 6,
        height: 6,
        decoration: BoxDecoration(
          color: FaroColors.mintDeep,
          shape: BoxShape.circle,
          boxShadow: <BoxShadow>[
            BoxShadow(
              color: FaroColors.mint.withValues(alpha: 0.55),
              spreadRadius: 3,
            ),
          ],
        ),
      ),
    );
  }
}

class _HeroSheenSweep extends StatefulWidget {
  const _HeroSheenSweep({required this.reduceMotion});

  final bool reduceMotion;

  @override
  State<_HeroSheenSweep> createState() => _HeroSheenSweepState();
}

class _HeroSheenSweepState extends State<_HeroSheenSweep>
    with SingleTickerProviderStateMixin {
  static const Duration _sheenDuration = Duration(milliseconds: 1500);
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: _sheenDuration,
    );
    if (!widget.reduceMotion) {
      _controller.forward();
    }
  }

  @override
  void didUpdateWidget(covariant _HeroSheenSweep oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.reduceMotion == oldWidget.reduceMotion) return;
    if (widget.reduceMotion) {
      _controller
        ..stop()
        ..value = 0;
    } else if (_controller.value == 0) {
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.reduceMotion) {
      return const IgnorePointer(child: SizedBox.expand());
    }
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          final t = FaroMotion.ease.transform(_controller.value);
          final dx = -0.7 + 1.4 * t;
          final opacity = t <= 0.22
              ? (t / 0.22) * 0.9
              : (1 - ((t - 0.22) / 0.78).clamp(0.0, 1.0)) * 0.9;
          return Opacity(
            opacity: opacity.clamp(0.0, 0.9),
            child: FractionalTranslation(
              translation: Offset(dx, 0),
              child: Transform.rotate(
                angle: 16 * math.pi / 180,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                      colors: <Color>[
                        FaroColors.paper.withValues(alpha: 0),
                        FaroColors.paper.withValues(alpha: 0.22),
                        FaroColors.paper.withValues(alpha: 0.36),
                        FaroColors.paper.withValues(alpha: 0.22),
                        FaroColors.paper.withValues(alpha: 0),
                      ],
                      stops: const <double>[0, 0.44, 0.5, 0.56, 1],
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({
    required this.label,
    required this.icon,
    required this.palette,
    required this.reduceMotion,
  });

  final String label;
  final IconData icon;
  final _HeroPalette palette;
  final bool reduceMotion;

  @override
  Widget build(BuildContext context) {
    final chip = faroBackdropBlur(
      sigma: FaroGlass.blurSmall,
      borderRadius: BorderRadius.circular(FaroRadii.full),
      child: Container(
        height: 26,
        padding: const EdgeInsets.symmetric(horizontal: 11),
        decoration: BoxDecoration(
          color: palette.statusBg,
          borderRadius: BorderRadius.circular(FaroRadii.full),
          border: Border.all(color: palette.statusBorder),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(icon, size: 13, color: palette.statusText),
            const SizedBox(width: 5),
            Text(
              label,
              style: FaroText.bodySm.copyWith(
                fontSize: 10.5,
                height: 13 / 10.5,
                fontWeight: FontWeight.w800,
                color: palette.statusText,
              ),
            ),
          ],
        ),
      ),
    );

    return TweenAnimationBuilder<double>(
      key: ValueKey<String>('focus_status_$label'),
      tween: Tween<double>(begin: 0, end: 1),
      duration: reduceMotion ? Duration.zero : FaroMotion.spring,
      curve: FaroMotion.springCurve,
      builder: (context, value, child) {
        return Opacity(
          opacity: value.clamp(0.0, 1.0),
          child: Transform.scale(
            scale: 0.88 + 0.12 * value,
            child: child,
          ),
        );
      },
      child: chip,
    );
  }
}

class _TimerPop extends StatelessWidget {
  const _TimerPop({
    required this.text,
    required this.style,
    required this.reduceMotion,
    required this.animationKey,
  });

  final String text;
  final TextStyle style;
  final bool reduceMotion;
  final String animationKey;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      key: ValueKey<String>('focus_timer_$animationKey'),
      tween: Tween<double>(begin: 0, end: 1),
      duration: reduceMotion ? Duration.zero : FaroMotion.page,
      curve: FaroMotion.ease,
      builder: (context, t, child) {
        final opacity = (0.4 + 0.6 * (t * 2).clamp(0.0, 1.0));
        final scale =
            0.94 + 0.06 * t + 0.05 * math.sin(math.pi * t);
        return Opacity(
          opacity: opacity,
          child: Transform.scale(scale: scale, child: child),
        );
      },
      child: Text(text, style: style),
    );
  }
}

class _CaptionFade extends StatelessWidget {
  const _CaptionFade({
    required this.text,
    required this.style,
    required this.reduceMotion,
  });

  final String text;
  final TextStyle style;
  final bool reduceMotion;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      key: ValueKey<String>('focus_caption_$text'),
      tween: Tween<double>(begin: 0, end: 1),
      duration: reduceMotion ? Duration.zero : FaroMotion.state,
      curve: FaroMotion.ease,
      builder: (context, t, child) {
        return Opacity(
          opacity: t,
          child: Transform.translate(
            offset: Offset(0, (1 - t) * 3),
            child: child,
          ),
        );
      },
      child: Text(text, style: style),
    );
  }
}

class _BreakChip extends StatelessWidget {
  const _BreakChip({required this.restMinutes, required this.palette});

  final int restMinutes;
  final _HeroPalette palette;

  @override
  Widget build(BuildContext context) {
    return faroBackdropBlur(
      sigma: FaroGlass.blurSmall,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.fromLTRB(10, 5, 10, 6),
        decoration: BoxDecoration(
          color: palette.breakBg,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: palette.breakBorder),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Text(
              'Descanso ${faroFocusFormatRest(restMinutes)}',
              style: FaroText.bodySm.copyWith(
                fontSize: 11,
                height: 14 / 11,
                fontWeight: FontWeight.w800,
                color: palette.breakStrong,
              ),
            ),
            const SizedBox(height: 1),
            Text(
              'min en puerto',
              style: FaroText.microLabel.copyWith(
                fontSize: 9,
                height: 11 / 9,
                letterSpacing: 0.18,
                color: palette.breakSoft,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SliderCard extends StatelessWidget {
  const _SliderCard({
    required this.icon,
    required this.iconBackground,
    required this.iconForeground,
    required this.title,
    required this.subtitle,
    required this.valueLabel,
    required this.valueForeground,
    required this.valueBackground,
    required this.valueBorder,
    required this.slider,
  });

  final IconData icon;
  final Color iconBackground;
  final Color iconForeground;
  final String title;
  final String subtitle;
  final String valueLabel;
  final Color valueForeground;
  final Color valueBackground;
  final Color valueBorder;
  final Widget slider;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
      decoration: BoxDecoration(
        color: FaroColors.surfaceContainer,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: FaroColors.hairline.withValues(alpha: 0.85),
        ),
      ),
      child: Column(
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: iconBackground,
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(icon, size: 18, color: iconForeground),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      title,
                      style: FaroText.bodyMd.copyWith(
                        fontSize: 13,
                        height: 17 / 13,
                        fontWeight: FontWeight.w800,
                        color: FaroColors.ink,
                      ),
                    ),
                    Text(
                      subtitle,
                      style: FaroText.bodyMd.copyWith(
                        fontSize: 11,
                        height: 14 / 11,
                        fontWeight: FontWeight.w600,
                        color: FaroColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                height: 26,
                padding: const EdgeInsets.symmetric(horizontal: 10),
                decoration: BoxDecoration(
                  color: valueBackground,
                  borderRadius: BorderRadius.circular(FaroRadii.full),
                  border: Border.all(color: valueBorder),
                ),
                child: Center(
                  child: Text(
                    valueLabel,
                    style: FaroText.bodyMd.copyWith(
                      fontSize: 13,
                      height: 16 / 13,
                      fontWeight: FontWeight.w800,
                      color: valueForeground,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          slider,
        ],
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// Painters
// -----------------------------------------------------------------------------

class _FocusMastheadMarkPainter extends CustomPainter {
  const _FocusMastheadMarkPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / 160;
    final center = Offset(80 * scale, 80 * scale);

    // Beam wedge.
    final beamRadius = 74 * scale;
    final p1 = center +
        Offset(math.cos(-0.2094), math.sin(-0.2094)) * beamRadius;
    final p2 = center +
        Offset(math.cos(-0.3837), math.sin(-0.3837)) * beamRadius;
    final wedge = Path()
      ..moveTo(center.dx, center.dy)
      ..lineTo(p1.dx, p1.dy)
      ..arcTo(
        Rect.fromCircle(center: center, radius: beamRadius),
        -0.2094,
        -0.1743,
        false,
      )
      ..lineTo(p2.dx, p2.dy)
      ..close();
    canvas.drawPath(
      wedge,
      Paint()..color = FaroColors.lavenderDeep.withValues(alpha: 0.12),
    );
    canvas.drawPath(
      wedge,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1 * scale
        ..color = FaroColors.lavenderDeep.withValues(alpha: 0.22),
    );

    // Dashed outer ring.
    final dashedPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2 * scale
      ..color = FaroColors.hairline.withValues(alpha: 0.55);
    final dashedRect = Rect.fromCircle(center: center, radius: 62 * scale);
    const step = 7.5 / 62;
    for (double angle = 0; angle < 2 * math.pi; angle += step) {
      canvas.drawArc(dashedRect, angle, 2.5 / 62, false, dashedPaint);
    }

    // Concentric rings.
    canvas.drawCircle(
      center,
      44 * scale,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4 * scale
        ..color = FaroColors.lavenderDeep.withValues(alpha: 0.38),
    );
    canvas.drawCircle(
      center,
      26 * scale,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6 * scale
        ..color = FaroColors.lavenderDeep.withValues(alpha: 0.5),
    );

    // Lamp core.
    canvas.drawCircle(
      center,
      7 * scale,
      Paint()..color = FaroColors.spark.withValues(alpha: 0.85),
    );
  }

  @override
  bool shouldRepaint(covariant _FocusMastheadMarkPainter oldDelegate) => false;
}

class _HeroFaroPainter extends CustomPainter {
  const _HeroFaroPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 168;
    Offset p(double x, double y) => Offset(x * s, y * s);
    Path path(List<List<double>> pts) {
      final result = Path();
      for (var i = 0; i < pts.length; i++) {
        final pt = p(pts[i][0], pts[i][1]);
        if (i == 0) {
          result.moveTo(pt.dx, pt.dy);
        } else {
          result.lineTo(pt.dx, pt.dy);
        }
      }
      result.close();
      return result;
    }

    final inkPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.2 * s
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round
      ..color = FaroColors.ink;

    // Soft halo.
    canvas.drawCircle(
      p(84, 86),
      62 * s,
      Paint()..color = FaroColors.purpleSoft.withValues(alpha: 0.42),
    );

    // Beams.
    canvas.drawPath(
      path(<List<double>>[
        <double>[84, 62],
        <double>[18, 38],
        <double>[28, 72],
      ]),
      Paint()..color = FaroColors.spark.withValues(alpha: 0.55),
    );
    canvas.drawPath(
      path(<List<double>>[
        <double>[84, 62],
        <double>[150, 38],
        <double>[140, 72],
      ]),
      Paint()..color = FaroColors.spark.withValues(alpha: 0.38),
    );

    // Tower.
    final tower = path(<List<double>>[
      <double>[66, 132],
      <double>[74, 76],
      <double>[94, 76],
      <double>[102, 132],
    ]);
    canvas.drawPath(tower, Paint()..color = FaroColors.butter);
    canvas.drawPath(tower, inkPaint);

    // Orange stripes.
    final stripePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6 * s
      ..color = FaroColors.orange;
    canvas.drawLine(p(72, 94), p(96, 94), stripePaint);
    canvas.drawLine(p(69, 114), p(99, 114), stripePaint);

    // Lantern room.
    final lantern = RRect.fromRectAndRadius(
      Rect.fromPoints(p(73, 58), p(95, 76)),
      Radius.circular(4 * s),
    );
    canvas.drawRRect(lantern, Paint()..color = FaroColors.butter);
    canvas.drawRRect(lantern, inkPaint);

    // Roof.
    final roof = path(<List<double>>[
      <double>[70, 58],
      <double>[84, 42],
      <double>[98, 58],
    ]);
    canvas.drawPath(roof, Paint()..color = FaroColors.pink);
    canvas.drawPath(roof, inkPaint);

    // Base rock.
    final base = path(<List<double>>[
      <double>[52, 140],
      <double>[68, 136],
      <double>[100, 132],
      <double>[132, 136],
      <double>[128, 148],
      <double>[94, 151],
      <double>[65, 149],
    ]);
    canvas.drawPath(base, Paint()..color = FaroColors.butter);
    canvas.drawPath(base, inkPaint);

    // Star & dots.
    final star = path(<List<double>>[
      <double>[128, 62],
      <double>[131, 68],
      <double>[137, 71],
      <double>[131, 74],
      <double>[128, 80],
      <double>[125, 74],
      <double>[119, 71],
      <double>[125, 68],
    ]);
    canvas.drawPath(star, Paint()..color = FaroColors.spark);
    canvas.drawCircle(p(34, 106), 5 * s, Paint()..color = FaroColors.spark);
    canvas.drawCircle(p(136, 110), 4 * s, Paint()..color = FaroColors.butter);
  }

  @override
  bool shouldRepaint(covariant _HeroFaroPainter oldDelegate) => false;
}
