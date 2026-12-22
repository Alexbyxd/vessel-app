import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show SystemUiOverlayStyle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:vessel_app/database/database.dart';
import 'package:vessel_app/shared/ui/app_alert.dart';
import 'package:vessel_app/shared/ui/app_button.dart';
import 'package:vessel_app/shared/ui/app_sheet.dart';
import 'package:vessel_app/shared/ui/app_system_ui.dart';
import 'package:vessel_app/shared/ui/arc_gauge.dart';
import 'package:vessel_app/shared/ui/press_scale.dart';
import 'package:vessel_app/shared/ui/shimmer_skeleton.dart';
import 'package:vessel_app/shared/ui/tokens.dart';
import '../viewmodel/focus_vm.dart';
import '../widgets/vessel_travel_widget.dart';

class FocusScreen extends ConsumerStatefulWidget {
  const FocusScreen({super.key});

  @override
  ConsumerState<FocusScreen> createState() => _FocusScreenState();
}

class _FocusScreenState extends ConsumerState<FocusScreen>
    with TickerProviderStateMixin {
  bool _isSinking = false;
  bool _isLoading = true;
  String? _loadError;
  late AnimationController _sinkingController;

  @override
  void initState() {
    super.initState();
    _sinkingController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2500),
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
    final reduceMotion = MediaQuery.maybeOf(context)?.disableAnimations ?? false;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppSystemUi.of(brightness),
      child: Scaffold(
        backgroundColor: AppColors.surface,
        extendBody: true,
        body: Stack(
          children: <Widget>[
            const Positioned.fill(
              child: IgnorePointer(
                child: CustomPaint(painter: _FocusBackdropPainter()),
              ),
            ),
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
                    _FocusFadeInUp(
                      index: 0,
                      child: _buildMasthead(context, state),
                    ),
                    const SizedBox(height: 8),
                    _FocusFadeInUp(
                      index: 1,
                      child: _buildBadges(),
                    ),
                    const SizedBox(height: 10),
                    _FocusFadeInUp(
                      index: 2,
                      child: _buildHero(context, state, vm, reduceMotion),
                    ),
                    const SizedBox(height: 10),
                    ..._buildDataSections(context, state, vm, reduceMotion),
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
  // Sections
  // ---------------------------------------------------------------------------

  Widget _buildMasthead(BuildContext context, FocusState state) {
    final userName = (state.userProfile?.fullName.trim().isNotEmpty ?? false)
        ? state.userProfile!.fullName.trim()
        : 'Capitán';
    final greeting = '${_greetingFor(DateTime.now().hour)}, $userName';

    return Semantics(
      header: true,
      container: true,
      explicitChildNodes: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppRadii.standard.card),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: <Color>[
              AppColors.tertiaryFixed.withValues(alpha: 0.78),
              AppColors.tertiaryContainer.withValues(alpha: 0.28),
              AppColors.surfaceContainerLowest.withValues(alpha: 0.36),
            ],
            stops: const <double>[0, 0.58, 1],
          ),
          border: Border.all(
            color: AppColors.surfaceContainerLowest.withValues(alpha: 0.88),
          ),
          boxShadow: <BoxShadow>[
            AppShadows.standard.specular,
            BoxShadow(
              color: AppColors.tertiary.withValues(alpha: 0.55),
              offset: const Offset(0, 18),
              blurRadius: 34,
              spreadRadius: -24,
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(AppRadii.standard.card),
          child: Stack(
            children: <Widget>[
              const Positioned(
                right: -6,
                bottom: -38,
                width: 156,
                height: 156,
                child: IgnorePointer(
                  child: ExcludeSemantics(
                    child: CustomPaint(painter: _FaroMarkPainter()),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 11, 14, 12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    const _AvatarBadge(),
                    const SizedBox(width: 11),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            'MAREA DE ENFOQUE',
                            style: AppTypography.microLabel.copyWith(
                              fontSize: 10,
                              height: 12.5 / 10,
                              color: AppColors.onTertiaryContainer,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Enfoque',
                            style: TextStyle(
                              fontFamily: AppTypography.fontFamily,
                              fontSize: 30,
                              height: 1.0,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.03 * 30,
                              color: AppColors.onSurface,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            greeting,
                            style: const TextStyle(
                              fontFamily: AppTypography.fontFamily,
                              fontSize: 11.5,
                              height: 14 / 11.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 1),
                          Text(
                            'Tu faro de concentración.',
                            style: AppTypography.bodyMd.copyWith(
                              color: AppColors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    _SettingsButton(onTap: () => _openSettings(context)),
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
            color: AppColors.primary.withValues(alpha: 0.09),
            borderRadius: BorderRadius.circular(AppRadii.standard.full),
            border: Border.all(
              color: AppColors.primary.withValues(alpha: 0.20),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              const Icon(
                Icons.explore_rounded,
                size: 14,
                color: AppColors.onPrimaryContainer,
              ),
              const SizedBox(width: 6),
              Text(
                'Faro de Paz Mental',
                style: AppTypography.labelSm.copyWith(
                  fontSize: 11,
                  height: 14 / 11,
                  color: AppColors.onPrimaryContainer,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Container(
          height: 28,
          padding: const EdgeInsets.symmetric(horizontal: 11),
          decoration: BoxDecoration(
            color: AppColors.surfaceContainerLowest.withValues(alpha: 0.72),
            borderRadius: BorderRadius.circular(AppRadii.standard.full),
            border: Border.all(
              color: AppColors.surfaceContainerLowest.withValues(alpha: 0.92),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              const _LiveDot(),
              const SizedBox(width: 6),
              Text(
                'EN TIEMPO REAL',
                style: AppTypography.microLabel.copyWith(
                  fontSize: 10.5,
                  height: 13 / 10.5,
                  letterSpacing: 0.04 * 10.5,
                  color: AppColors.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildHero(
    BuildContext context,
    FocusState state,
    FocusVm vm,
    bool reduceMotion,
  ) {
    final isRest = state.phase == FocusPhase.rest;
    final timerText = _formatTimer(state.remainingSeconds);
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

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadii.standard.card),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[
            AppColors.tertiaryFixed,
            AppColors.tertiaryFixedDim,
            AppColors.secondaryContainer,
          ],
          stops: <double>[0, 0.52, 1],
        ),
        boxShadow: <BoxShadow>[
          AppShadows.standard.specular,
          ...AppShadows.standard.card,
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppRadii.standard.card),
        child: Stack(
          children: <Widget>[
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: 120,
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      center: const Alignment(-0.35, -1.05),
                      radius: 1.0,
                      colors: <Color>[
                        AppColors.surfaceContainerLowest.withValues(alpha: 0.85),
                        AppColors.surfaceContainerLowest.withValues(alpha: 0),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              right: -34,
              bottom: -52,
              width: 150,
              height: 150,
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: AppColors.tertiary.withValues(alpha: 0.18),
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 12, 18, 13),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          'BLOQUE DE ENFOQUE',
                          style: AppTypography.microLabel.copyWith(
                            color: AppColors.onTertiaryContainer,
                          ),
                        ),
                      ),
                      _StatusChip(label: status.label, icon: status.icon),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              timerText,
                              style: TextStyle(
                                fontFamily: AppTypography.fontFamily,
                                fontSize: 68,
                                height: 1.0,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.05 * 68,
                                fontFeatures: const <FontFeature>[
                                  FontFeature.tabularFigures(),
                                ],
                                color: AppColors.onTertiaryContainer,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              caption,
                              style: AppTypography.labelSm.copyWith(
                                fontSize: 10.5,
                                height: 14 / 10.5,
                                color: AppColors.onTertiaryContainer
                                    .withValues(alpha: 0.86),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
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
                                color: AppColors.tertiary,
                                trackColor: AppColors.onSurface
                                    .withValues(alpha: 0.12),
                                semanticsLabel:
                                    'Progreso del bloque de enfoque',
                              ),
                              Icon(
                                status.icon,
                                size: 22,
                                color: AppColors.onTertiaryContainer,
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          _BreakChip(restMinutes: state.restMinutes),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  _buildControls(context, state, vm, reduceMotion),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildControls(
    BuildContext context,
    FocusState state,
    FocusVm vm,
    bool reduceMotion,
  ) {
    if (state.phase == FocusPhase.idle) {
      return AppButton(
        label: 'Iniciar',
        icon: Icons.play_arrow_rounded,
        variant: AppButtonVariant.filled,
        semanticLabel: 'Iniciar bloque de enfoque',
        onPressed: vm.start,
      );
    }

    final paused = state.isPaused;
    return Row(
      children: <Widget>[
        Expanded(
          child: AppButton(
            label: paused ? 'Reanudar' : 'Pausar',
            icon: paused
                ? Icons.play_arrow_rounded
                : Icons.pause_rounded,
            variant: paused ? AppButtonVariant.filled : AppButtonVariant.tonal,
            semanticLabel: paused
                ? 'Reanudar sesión de enfoque'
                : 'Pausar sesión de enfoque',
            onPressed: paused ? vm.resume : vm.pause,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: AppButton(
            label: 'Abandonar',
            icon: Icons.close_rounded,
            variant: AppButtonVariant.outlined,
            semanticLabel: 'Abandonar sesión de enfoque',
            onPressed: () => _confirmCancel(context, vm, reduceMotion),
          ),
        ),
      ],
    );
  }

  List<Widget> _buildDataSections(
    BuildContext context,
    FocusState state,
    FocusVm vm,
    bool reduceMotion,
  ) {
    if (_isLoading) {
      return <Widget>[
        _FocusFadeInUp(index: 3, child: _buildStatsLoading()),
        const SizedBox(height: 10),
        _FocusFadeInUp(index: 4, child: _buildSessionsLoading()),
      ];
    }

    if (_loadError != null) {
      return <Widget>[
        _FocusFadeInUp(index: 3, child: _buildErrorPanel()),
      ];
    }

    final now = DateTime.now();
    final todaySessions = state.history
        .where((session) => _isSameDay(session.timestamp, now))
        .toList();

    return <Widget>[
      _FocusFadeInUp(index: 3, child: _buildStats(state, todaySessions)),
      const SizedBox(height: 10),
      _FocusFadeInUp(
        index: 4,
        child: _buildAvatarCard(state, reduceMotion),
      ),
      const SizedBox(height: 10),
      if (state.phase == FocusPhase.idle) ...<Widget>[
        _FocusFadeInUp(index: 5, child: _buildSliders(state, vm)),
        const SizedBox(height: 10),
      ],
      _FocusFadeInUp(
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
            radius: AppRadii.standard.tile,
            semanticLabel: 'Cargando tiempo enfocado',
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: ShimmerSkeleton.box(
            height: 86,
            radius: AppRadii.standard.tile,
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
            radius: AppRadii.standard.sm,
            semanticLabel: 'Cargando sesiones de hoy',
          ),
        ),
        const SizedBox(height: 8),
        for (int i = 0; i < 3; i++) ...<Widget>[
          ShimmerSkeleton.box(
            height: 62,
            radius: 20,
            semanticLabel: 'Cargando sesión',
          ),
          if (i < 2) const SizedBox(height: 8),
        ],
      ],
    );
  }

  Widget _buildErrorPanel() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        AppAlert(
          tone: AppAlertTone.error,
          message: 'No se pudo cargar tu bitácora: ${_loadError ?? ''}',
        ),
        const SizedBox(height: 12),
        AppButton(
          label: 'Reintentar',
          icon: Icons.refresh_rounded,
          variant: AppButtonVariant.tonal,
          semanticLabel: 'Reintentar carga de la bitácora',
          onPressed: () => _loadData(showLoading: true),
        ),
      ],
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
          child: _StatTile(
            icon: Icons.timer_outlined,
            label: 'Tiempo Enfocado',
            value: _formatDurationMinutes(focusedMinutes),
            caption: 'Hoy · $todayCount ${todayCount == 1 ? 'sesión' : 'sesiones'}',
            iconBackground: AppColors.tertiaryFixed,
            iconForeground: AppColors.onTertiaryContainer,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _StatTile(
            icon: Icons.check_circle_outline_rounded,
            label: 'Tasa de Éxito',
            value: total == 0 ? '—' : '$rate%',
            caption: total == 0
                ? 'Aún sin sesiones'
                : '$completed de $total ${total == 1 ? 'sesión' : 'sesiones'}',
            iconBackground: AppColors.primaryFixed,
            iconForeground: AppColors.onPrimaryContainer,
          ),
        ),
      ],
    );
  }

  Widget _buildAvatarCard(FocusState state, bool reduceMotion) {
    return Semantics(
      container: true,
      label: 'Avatar pixel-art de tu velero',
      child: Container(
        padding: const EdgeInsets.fromLTRB(10, 11, 12, 11),
        decoration: BoxDecoration(
          color: AppColors.surfaceContainerLow,
          borderRadius: BorderRadius.circular(AppRadii.standard.tile),
          border: Border.all(color: AppColors.outlineVariant),
        ),
        child: Row(
          children: <Widget>[
            Container(
              width: 78,
              height: 78,
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: AppColors.surfaceContainerLowest,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: AppColors.outlineVariant,
                  width: 1.5,
                ),
              ),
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
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    'AVATAR PIXEL-ART',
                    style: AppTypography.microLabel.copyWith(
                      color: AppColors.onSecondaryFixedVariant,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Tu capitán en la travesía',
                    style: const TextStyle(
                      fontFamily: AppTypography.fontFamily,
                      fontSize: 15,
                      height: 1.15,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.025 * 15,
                      color: AppColors.onSurface,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Este velero te acompaña en cada bloque de enfoque.',
                    style: AppTypography.bodyMd.copyWith(
                      fontSize: 10.5,
                      height: 13.5 / 10.5,
                      color: AppColors.onSurfaceVariant,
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
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(AppRadii.standard.tile),
        border: Border.all(
          color: AppColors.surfaceContainerLowest.withValues(alpha: 0.9),
        ),
        boxShadow: <BoxShadow>[
          AppShadows.standard.specular,
          ...AppShadows.standard.card,
        ],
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
                  color: AppColors.secondaryContainer,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.tune_rounded,
                  size: 17,
                  color: AppColors.onSecondaryFixedVariant,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Configuración de la travesía',
                  style: AppTypography.headlineSm.copyWith(
                    fontSize: 16,
                    height: 20 / 16,
                    color: AppColors.onSurface,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Personalizá tus tiempos de enfoque y descanso.',
            style: AppTypography.bodyMd.copyWith(
              color: AppColors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 14),
          _SliderCard(
            icon: Icons.sailing_rounded,
            iconBackground: AppColors.tertiaryFixed,
            iconForeground: AppColors.onTertiaryContainer,
            title: 'Tiempo de Enfoque',
            subtitle: 'Navegación activa',
            valueLabel: '${state.studyMinutes} min',
            valueForeground: AppColors.onTertiaryContainer,
            valueBackground: AppColors.tertiary.withValues(alpha: 0.10),
            valueBorder: AppColors.tertiary.withValues(alpha: 0.20),
            slider: SliderTheme(
              data: _sliderTheme(context, AppColors.tertiary),
              child: Slider(
                value: state.studyMinutes.toDouble(),
                min: 5,
                max: 60,
                divisions: 11,
                label: '${state.studyMinutes} min',
                semanticFormatterCallback: (value) =>
                    '${value.round()} minutos de enfoque',
                onChanged: (value) {
                  vm.setDurations(value.toInt(), state.restMinutes);
                },
              ),
            ),
          ),
          const SizedBox(height: 12),
          _SliderCard(
            icon: Icons.local_cafe_rounded,
            iconBackground: AppColors.primaryFixed,
            iconForeground: AppColors.onPrimaryContainer,
            title: 'Tiempo de Descanso',
            subtitle: 'Recarga en puerto',
            valueLabel: '${state.restMinutes} min',
            valueForeground: AppColors.onPrimaryContainer,
            valueBackground: AppColors.primary.withValues(alpha: 0.10),
            valueBorder: AppColors.primary.withValues(alpha: 0.20),
            slider: SliderTheme(
              data: _sliderTheme(context, AppColors.primary),
              child: Slider(
                value: state.restMinutes.toDouble(),
                min: 1,
                max: 20,
                divisions: 19,
                label: '${state.restMinutes} min',
                semanticFormatterCallback: (value) =>
                    '${value.round()} minutos de descanso',
                onChanged: (value) {
                  vm.setDurations(state.studyMinutes, value.toInt());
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
      inactiveTrackColor: AppColors.onSurface.withValues(alpha: 0.12),
      thumbColor: active,
      overlayColor: active.withValues(alpha: 0.12),
      trackHeight: 5,
      thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 9),
      valueIndicatorColor: active,
      valueIndicatorTextStyle: AppTypography.labelSm.copyWith(
        color: AppColors.onPrimary,
      ),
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
                style: AppTypography.headlineSm.copyWith(
                  fontSize: 18,
                  height: 24 / 18,
                  color: AppColors.onSurface,
                ),
              ),
            ),
            if (todaySessions.isNotEmpty)
              Container(
                height: 22,
                padding: const EdgeInsets.symmetric(horizontal: 9),
                decoration: BoxDecoration(
                  color: AppColors.tertiary.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(AppRadii.standard.full),
                ),
                child: Center(
                  child: Text(
                    '${todaySessions.length} '
                    '${todaySessions.length == 1 ? 'SESIÓN' : 'SESIONES'}',
                    style: AppTypography.labelSm.copyWith(
                      fontSize: 9.5,
                      height: 12 / 9.5,
                      letterSpacing: 0.1 * 9.5,
                      color: AppColors.onTertiaryContainer,
                    ),
                  ),
                ),
              ),
            if (history.isNotEmpty) ...<Widget>[
              const SizedBox(width: 6),
              PressScale(
                semanticLabel: 'Ver bitácora completa',
                onTap: () => _showAllHistory(history),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 4,
                    vertical: 6,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Text(
                        'Ver todo',
                        style: AppTypography.labelSm.copyWith(
                          fontSize: 11,
                          height: 14 / 11,
                          color: AppColors.tertiary,
                        ),
                      ),
                      const SizedBox(width: 2),
                      const Icon(
                        Icons.chevron_right_rounded,
                        size: 16,
                        color: AppColors.tertiary,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 8),
        if (todaySessions.isEmpty)
          const _EmptySessionsCard()
        else
          for (int i = 0; i < display.length; i++) ...<Widget>[
            _SessionRow(
              session: display[i],
              onTap: () => _showSessionDetails(display[i]),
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
      barrierColor: AppColors.onSurface.withValues(alpha: 0.32),
      builder: (dialogContext) {
        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.symmetric(horizontal: 24),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: AppColors.surfaceContainerLowest,
              borderRadius: BorderRadius.circular(AppRadii.standard.card),
              boxShadow: <BoxShadow>[
                AppShadows.standard.specular,
                ...AppShadows.standard.card,
              ],
            ),
            child: Padding(
              padding: const EdgeInsets.all(20),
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
                          color: AppColors.errorContainer,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.warning_amber_rounded,
                          size: 20,
                          color: AppColors.error,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          '¿Abandonar barco?',
                          style: AppTypography.headlineSm.copyWith(
                            color: AppColors.onSurface,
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
                    style: AppTypography.bodyMd.copyWith(
                      color: AppColors.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: AppButton(
                          label: 'Seguir navegando',
                          variant: AppButtonVariant.text,
                          onPressed: () => Navigator.of(dialogContext).pop(),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: AppButton(
                          label: 'Abandonar barco',
                          variant: AppButtonVariant.danger,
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
        );
      },
    );
  }

  Future<void> _runCancel(FocusVm vm, bool reduceMotion) async {
    if (reduceMotion) {
      await vm.cancel();
      return;
    }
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
    final wasCompleted = session.wasCompleted;
    final plannedMin = session.plannedDurationSecs ~/ 60;
    final actualMin = session.actualDurationSecs ~/ 60;
    final restMin = session.restDurationSecs ~/ 60;
    final dateStr = _formatDate(session.timestamp);

    showDialog<void>(
      context: context,
      barrierColor: AppColors.onSurface.withValues(alpha: 0.32),
      builder: (dialogContext) {
        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: AppColors.surfaceContainerLowest,
              borderRadius: BorderRadius.circular(AppRadii.standard.card),
              boxShadow: <BoxShadow>[
                AppShadows.standard.specular,
                ...AppShadows.standard.card,
              ],
            ),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.sizeOf(dialogContext).height * 0.82,
              ),
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    SizedBox(
                      height: 140,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(20),
                        child: ColoredBox(
                          color: wasCompleted
                              ? AppColors.tertiaryFixed.withValues(alpha: 0.55)
                              : AppColors.primaryFixed.withValues(alpha: 0.55),
                          child: VesselTravelWidget(
                            phase: wasCompleted
                                ? FocusPhase.rest
                                : FocusPhase.study,
                            isPaused: false,
                            isSinking: !wasCompleted,
                            sinkingProgress: wasCompleted ? 0.0 : 1.0,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: <Widget>[
                        Icon(
                          wasCompleted
                              ? Icons.check_circle_rounded
                              : Icons.close_rounded,
                          color: wasCompleted
                              ? AppColors.tertiary
                              : AppColors.error,
                          size: 22,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          wasCompleted
                              ? 'Sesión completada'
                              : 'Sesión interrumpida',
                          style: AppTypography.headlineSm.copyWith(
                            color: wasCompleted
                                ? AppColors.tertiary
                                : AppColors.error,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    const Divider(height: 1, color: AppColors.outlineVariant),
                    const SizedBox(height: 14),
                    _DetailRow(
                      icon: Icons.calendar_today_rounded,
                      label: 'Fecha del zarpe',
                      value: dateStr,
                    ),
                    const SizedBox(height: 12),
                    _DetailRow(
                      icon: Icons.sailing_rounded,
                      label: 'Tiempo navegado',
                      value: '$actualMin min (Planeado: $plannedMin min)',
                    ),
                    const SizedBox(height: 12),
                    _DetailRow(
                      icon: Icons.local_cafe_rounded,
                      label: 'Tiempo de descanso en puerto',
                      value: '$restMin min',
                    ),
                    const SizedBox(height: 12),
                    _DetailRow(
                      icon: Icons.anchor_rounded,
                      label: 'Estado final del velero',
                      value: wasCompleted
                          ? 'Nave amarrada a salvo en el muelle'
                          : 'Zozobró en medio de la tormenta',
                    ),
                    const SizedBox(height: 22),
                    AppButton(
                      label: 'Cerrar bitácora',
                      variant: AppButtonVariant.filled,
                      onPressed: () => Navigator.of(dialogContext).pop(),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Future<void> _showAllHistory(List<FocusSession> history) {
    return AppSheet.show<void>(
      context,
      title: 'Bitácora completa',
      leadingIcon: Icons.history_rounded,
      builder: (sheetContext) {
        return ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(sheetContext).height * 0.68,
          ),
          child: history.isEmpty
              ? Padding(
                  padding: const EdgeInsets.all(24),
                  child: Center(
                    child: Text(
                      'Aún no hay travesías registradas.',
                      style: AppTypography.bodyMd.copyWith(
                        color: AppColors.onSurfaceVariant,
                      ),
                    ),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                  itemCount: history.length,
                  separatorBuilder: (context, index) =>
                      const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final session = history[index];
                    return _SessionRow(
                      session: session,
                      onTap: () => _showSessionDetails(session),
                    );
                  },
                ),
        );
      },
    );
  }
}

// -----------------------------------------------------------------------------
// Small components
// -----------------------------------------------------------------------------

class _StatusDesign {
  const _StatusDesign({required this.label, required this.icon});

  final String label;
  final IconData icon;
}

_StatusDesign _statusFor(FocusState state, bool isSinking) {
  if (isSinking) {
    return const _StatusDesign(
      label: 'Tormenta',
      icon: Icons.warning_amber_rounded,
    );
  }
  if (state.phase == FocusPhase.study) {
    if (state.isPaused) {
      return const _StatusDesign(
        label: 'En pausa',
        icon: Icons.anchor_rounded,
      );
    }
    return const _StatusDesign(
      label: 'Navegando',
      icon: Icons.sailing_rounded,
    );
  }
  if (state.phase == FocusPhase.rest) {
    return const _StatusDesign(
      label: 'En descanso',
      icon: Icons.local_cafe_rounded,
    );
  }
  return const _StatusDesign(
    label: 'Listo para zarpar',
    icon: Icons.sailing_rounded,
  );
}

String _greetingFor(int hour) {
  if (hour < 12) return 'Buen día';
  if (hour < 18) return 'Buenas tardes';
  return 'Buenas noches';
}

String _formatTimer(int totalSeconds) {
  final minutes = totalSeconds ~/ 60;
  final seconds = totalSeconds % 60;
  return '${minutes.toString().padLeft(2, '0')}:'
      '${seconds.toString().padLeft(2, '0')}';
}

String _formatRest(int minutes) {
  return '${minutes.toString().padLeft(2, '0')}:00';
}

String _formatDurationMinutes(int minutes) {
  if (minutes < 60) return '$minutes min';
  final hours = minutes ~/ 60;
  final remainder = minutes % 60;
  return remainder == 0 ? '$hours h' : '$hours h $remainder min';
}

String _formatDate(DateTime date) {
  return '${date.year}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';
}

String _formatClock(DateTime date) {
  return '${date.hour.toString().padLeft(2, '0')}:'
      '${date.minute.toString().padLeft(2, '0')}';
}

bool _isSameDay(DateTime a, DateTime b) {
  return a.year == b.year && a.month == b.month && a.day == b.day;
}

class _AvatarBadge extends StatelessWidget {
  const _AvatarBadge();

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
          colors: <Color>[AppColors.tertiaryFixed, AppColors.tertiaryFixedDim],
          stops: <double>[0, 0.76],
        ),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: AppColors.surfaceContainerLowest.withValues(alpha: 0.85),
            offset: const Offset(0, 0),
            spreadRadius: 0.8,
          ),
          BoxShadow(
            color: AppColors.tertiary.withValues(alpha: 0.55),
            offset: const Offset(0, 10),
            blurRadius: 20,
            spreadRadius: -14,
          ),
        ],
      ),
      child: const Center(
        child: Icon(
          Icons.explore_rounded,
          size: 25,
          color: AppColors.onTertiaryContainer,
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
    return Semantics(
      label: 'Ajustes',
      button: true,
      excludeSemantics: true,
      onTap: onTap,
      child: PressScale(
        onTap: onTap,
        scale: 0.96,
        child: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: AppColors.surfaceContainerLowest,
            borderRadius: BorderRadius.circular(AppRadii.standard.lg),
            border: Border.all(
              color: AppColors.surfaceContainerLowest.withValues(alpha: 0.9),
            ),
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: AppColors.onSurface.withValues(alpha: 0.22),
                offset: const Offset(0, 10),
                blurRadius: 20,
                spreadRadius: -14,
              ),
            ],
          ),
          child: const Center(
            child: Icon(
              Icons.tune_rounded,
              size: 20,
              color: AppColors.onSurface,
            ),
          ),
        ),
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.label, required this.icon});

  final String label;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 26,
      padding: const EdgeInsets.symmetric(horizontal: 11),
      decoration: BoxDecoration(
        color: AppColors.tertiary,
        borderRadius: BorderRadius.circular(AppRadii.standard.full),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: AppColors.tertiary.withValues(alpha: 0.7),
            offset: const Offset(0, 8),
            blurRadius: 16,
            spreadRadius: -8,
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: 13, color: AppColors.onTertiary),
          const SizedBox(width: 5),
          Text(
            label,
            style: AppTypography.labelSm.copyWith(
              fontSize: 10.5,
              height: 13 / 10.5,
              color: AppColors.onTertiary,
            ),
          ),
        ],
      ),
    );
  }
}

class _BreakChip extends StatelessWidget {
  const _BreakChip({required this.restMinutes});

  final int restMinutes;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest.withValues(alpha: 0.74),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.surfaceContainerLowest.withValues(alpha: 0.92),
        ),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: AppColors.tertiary.withValues(alpha: 0.55),
            offset: const Offset(0, 8),
            blurRadius: 16,
            spreadRadius: -14,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: <Widget>[
          Text(
            'Descanso ${_formatRest(restMinutes)}',
            style: AppTypography.labelSm.copyWith(
              fontSize: 11,
              height: 14 / 11,
              color: AppColors.onSurfaceVariant,
            ),
          ),
          Text(
            'min en puerto',
            style: AppTypography.microLabel.copyWith(
              fontSize: 9,
              height: 11 / 9,
              letterSpacing: 0.02 * 9,
              color: AppColors.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.caption,
    required this.iconBackground,
    required this.iconForeground,
  });

  final IconData icon;
  final String label;
  final String value;
  final String caption;
  final Color iconBackground;
  final Color iconForeground;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      label: '$label: $value',
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(AppRadii.standard.tile),
          border: Border.all(
            color: AppColors.surfaceContainerLowest.withValues(alpha: 0.9),
          ),
          boxShadow: <BoxShadow>[
            AppShadows.standard.specular,
            ...AppShadows.standard.card,
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(11, 11, 12, 11),
          child: Row(
            children: <Widget>[
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: iconBackground,
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(icon, size: 18, color: iconForeground),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.labelCard.copyWith(
                        fontSize: 10.5,
                        color: AppColors.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      value,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: AppTypography.fontFamily,
                        fontSize: 18,
                        height: 1.12,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.03 * 18,
                        fontFeatures: <FontFeature>[
                          FontFeature.tabularFigures(),
                        ],
                        color: AppColors.onSurface,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      caption,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.bodyMd.copyWith(
                        fontSize: 10,
                        height: 13 / 10,
                        color: AppColors.onSurfaceVariant,
                      ),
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
        color: AppColors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: AppColors.outlineVariant.withValues(alpha: 0.55),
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
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      title,
                      style: AppTypography.labelSm.copyWith(
                        fontSize: 14,
                        height: 18 / 14,
                        color: AppColors.onSurface,
                      ),
                    ),
                    Text(
                      subtitle,
                      style: AppTypography.bodyMd.copyWith(
                        fontSize: 11,
                        height: 14 / 11,
                        color: AppColors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: valueBackground,
                  borderRadius: BorderRadius.circular(AppRadii.standard.full),
                  border: Border.all(color: valueBorder),
                ),
                child: Text(
                  valueLabel,
                  style: AppTypography.labelSm.copyWith(
                    fontSize: 13,
                    height: 16 / 13,
                    color: valueForeground,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          slider,
        ],
      ),
    );
  }
}

class _SessionRow extends StatelessWidget {
  const _SessionRow({required this.session, required this.onTap});

  final FocusSession session;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final wasCompleted = session.wasCompleted;
    final plannedMin = session.plannedDurationSecs ~/ 60;
    final actualMin = session.actualDurationSecs ~/ 60;
    final restMin = session.restDurationSecs ~/ 60;
    final title = wasCompleted ? 'Sesión completada' : 'Sesión interrumpida';

    return PressScale(
      semanticLabel: '$title, $actualMin de $plannedMin minutos',
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.fromLTRB(11, 9, 11, 9),
        decoration: BoxDecoration(
          color: AppColors.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: AppColors.surfaceContainerLowest.withValues(alpha: 0.9),
          ),
          boxShadow: <BoxShadow>[
            AppShadows.standard.specular,
            ...AppShadows.standard.card,
          ],
        ),
        child: Row(
          children: <Widget>[
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: wasCompleted
                    ? AppColors.tertiaryFixed
                    : AppColors.errorContainer,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                wasCompleted
                    ? Icons.check_circle_rounded
                    : Icons.close_rounded,
                size: 19,
                color: wasCompleted
                    ? AppColors.onTertiaryContainer
                    : AppColors.error,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    title,
                    style: const TextStyle(
                      fontFamily: AppTypography.fontFamily,
                      fontSize: 13,
                      height: 1.2,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.015 * 13,
                      color: AppColors.onSurface,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 4,
                    runSpacing: 4,
                    children: <Widget>[
                      _MetaChip(
                        icon: Icons.timer_outlined,
                        text: '$actualMin/$plannedMin min',
                      ),
                      _MetaChip(
                        icon: Icons.local_cafe_rounded,
                        text: 'Descanso $restMin min',
                      ),
                      _MetaChip(
                        icon: Icons.schedule_rounded,
                        text: _formatClock(session.timestamp),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 6),
            const Icon(
              Icons.chevron_right_rounded,
              size: 18,
              color: AppColors.outlineVariant,
            ),
          ],
        ),
      ),
    );
  }
}

class _MetaChip extends StatelessWidget {
  const _MetaChip({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 18,
      padding: const EdgeInsets.symmetric(horizontal: 6),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(7),
        border: Border.all(
          color: AppColors.outlineVariant.withValues(alpha: 0.55),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: 10, color: AppColors.onSurfaceVariant),
          const SizedBox(width: 3),
          Text(
            text,
            style: AppTypography.labelSm.copyWith(
              fontSize: 9.5,
              height: 12 / 9.5,
              letterSpacing: 0,
              color: AppColors.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptySessionsCard extends StatelessWidget {
  const _EmptySessionsCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 18),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(AppRadii.standard.tile),
        border: Border.all(
          color: AppColors.outlineVariant.withValues(alpha: 0.6),
        ),
      ),
      child: Column(
        children: <Widget>[
          Container(
            width: 44,
            height: 44,
            decoration: const BoxDecoration(
              color: AppColors.tertiaryFixed,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.explore_rounded,
              color: AppColors.onTertiaryContainer,
              size: 22,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'No hay sesiones registradas hoy.',
            textAlign: TextAlign.center,
            style: AppTypography.labelSm.copyWith(
              color: AppColors.onSurface,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Iniciá un bloque para ver tu primera sesión acá.',
            textAlign: TextAlign.center,
            style: AppTypography.bodyMd.copyWith(
              fontSize: 12,
              height: 16 / 12,
              color: AppColors.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: AppColors.tertiaryFixed,
            borderRadius: BorderRadius.circular(11),
          ),
          child: Icon(icon, size: 16, color: AppColors.onTertiaryContainer),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                label,
                style: AppTypography.bodyMd.copyWith(
                  fontSize: 11,
                  height: 14 / 11,
                  color: AppColors.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: AppTypography.labelSm.copyWith(
                  fontSize: 13,
                  height: 17 / 13,
                  color: AppColors.onSurface,
                ),
              ),
            ],
          ),
        ),
      ],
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
      duration: AppMotion.standard.live,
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
    } else if (!_controller.isAnimating) {
      _controller.repeat();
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
        final t = reduce
            ? 1.0
            : 0.5 + 0.5 * math.cos(_controller.value * 2 * math.pi);
        return Opacity(
          opacity: 0.3 + 0.7 * t,
          child: child,
        );
      },
      child: Container(
        width: 6,
        height: 6,
        decoration: const BoxDecoration(
          color: AppColors.tertiary,
          shape: BoxShape.circle,
        ),
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// Motion & painters
// -----------------------------------------------------------------------------

class _FocusFadeInUp extends StatefulWidget {
  const _FocusFadeInUp({required this.index, required this.child});

  final int index;
  final Widget child;

  @override
  State<_FocusFadeInUp> createState() => _FocusFadeInUpState();
}

class _FocusFadeInUpState extends State<_FocusFadeInUp>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _opacity;
  late final Animation<Offset> _slide;
  bool? _reduceMotion;

  @override
  void initState() {
    super.initState();
    final motion = AppMotion.standard;
    final delay = motion.stagger * widget.index;
    final duration = delay + motion.page;
    _controller = AnimationController(vsync: this, duration: duration);
    final totalMs = duration.inMilliseconds;
    final begin = totalMs == 0 ? 0.0 : delay.inMilliseconds / totalMs;
    final curve = CurvedAnimation(
      parent: _controller,
      curve: Interval(begin.clamp(0.0, 1.0), 1.0, curve: motion.pageCurve),
    );
    _opacity = Tween<double>(begin: 0.55, end: 1.0).animate(curve);
    _slide = Tween<Offset>(
      begin: const Offset(0, 0.05),
      end: Offset.zero,
    ).animate(curve);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (_reduceMotion == reduce) {
      if (!reduce && !_controller.isAnimating && _controller.value == 0) {
        _controller.forward();
      }
      return;
    }
    _reduceMotion = reduce;
    if (reduce) {
      _controller.value = 1;
    } else {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _opacity,
      child: SlideTransition(position: _slide, child: widget.child),
    );
  }
}

class _FocusBackdropPainter extends CustomPainter {
  const _FocusBackdropPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final width = size.width;
    final height = size.height;

    void blob(Offset center, double radiusX, double radiusY, Color color) {
      final rect = Rect.fromCenter(
        center: center,
        width: radiusX * 2,
        height: radiusY * 2,
      );
      final paint = Paint()
        ..shader = RadialGradient(
          colors: <Color>[color, color.withValues(alpha: 0)],
        ).createShader(rect);
      canvas.drawOval(rect, paint);
    }

    blob(
      Offset(width * 0.06, height * 0.02),
      230,
      200,
      AppColors.primaryFixed.withValues(alpha: 0.95),
    );
    blob(
      Offset(width * 0.96, height * 0.06),
      240,
      210,
      AppColors.secondaryContainer.withValues(alpha: 0.90),
    );
    blob(
      Offset(width * 0.82, height * 0.88),
      300,
      260,
      AppColors.tertiaryFixed.withValues(alpha: 0.70),
    );
    blob(
      Offset(width * 0.12, height * 0.92),
      290,
      250,
      AppColors.primaryFixedDim.withValues(alpha: 0.62),
    );
  }

  @override
  bool shouldRepaint(covariant _FocusBackdropPainter oldDelegate) => false;
}

/// Faro mark: concentric arcs and a sweeping beam, echoing the artboard SVG.
class _FaroMarkPainter extends CustomPainter {
  const _FaroMarkPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / 160;
    final center = Offset(80 * scale, 80 * scale);

    // Beam wedge.
    final beamRadius = 74 * scale;
    final p1 = center +
        Offset(
              math.cos(-0.2094),
              math.sin(-0.2094),
            ) *
            beamRadius;
    final p2 = center +
        Offset(
              math.cos(-0.3837),
              math.sin(-0.3837),
            ) *
            beamRadius;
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
      Paint()..color = AppColors.tertiary.withValues(alpha: 0.10),
    );
    canvas.drawPath(
      wedge,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1 * scale
        ..color = AppColors.tertiary.withValues(alpha: 0.18),
    );

    // Dashed outer ring.
    final dashedPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2 * scale
      ..color = AppColors.outlineVariant.withValues(alpha: 0.55);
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
        ..color = AppColors.tertiary.withValues(alpha: 0.16),
    );
    canvas.drawCircle(
      center,
      26 * scale,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6 * scale
        ..color = AppColors.tertiaryFixedDim.withValues(alpha: 0.85),
    );

    // Beam rays.
    final rayPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1 * scale
      ..color = AppColors.tertiary.withValues(alpha: 0.20);
    canvas.drawLine(center, p1, rayPaint);
    canvas.drawLine(center, p2, rayPaint);

    // Lamp core.
    canvas.drawCircle(
      center,
      7 * scale,
      Paint()..color = AppColors.tertiaryFixed.withValues(alpha: 0.9),
    );
    canvas.drawCircle(
      center,
      7 * scale,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2 * scale
        ..color = AppColors.tertiary.withValues(alpha: 0.22),
    );
  }

  @override
  bool shouldRepaint(covariant _FaroMarkPainter oldDelegate) => false;
}
