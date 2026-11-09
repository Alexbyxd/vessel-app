import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:ming_cute_icons/ming_cute_icons.dart';
import 'package:vessel_app/database/database.dart';
import '../viewmodel/focus_vm.dart';
import '../widgets/vessel_travel_widget.dart';

// Luxury Editorial & Tactile Color Palette constants (DESIGN.md - Soft Tock)
const Color _scaffoldBg = Color(0xFFFCFBF7);
const Color _primaryBerry = Color(0xFF9C3F59);
const Color _deepTeal = Color(0xFF2A6767);
const Color _secondarySlate = Color(0xFF536164);
const Color _hairlineBorder = Color(0xFFF0E9D3);
const Color _titleColor = Color(0xFF111827);
const Color _subtitleColor = Color(0xFF544245);
const Color _cardBg = Color(0xFFFFFFFF);
const Color _surfaceContainerLow = Color(0xFFF6F3F2);

class FocusScreen extends ConsumerStatefulWidget {
  const FocusScreen({super.key});

  @override
  ConsumerState<FocusScreen> createState() => _FocusScreenState();
}

class _FocusScreenState extends ConsumerState<FocusScreen>
    with TickerProviderStateMixin {
  bool _isSinking = false;
  late AnimationController _sinkingController;
  late AnimationController _waveController;

  @override
  void initState() {
    super.initState();
    _sinkingController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2500),
    );
    _sinkingController.addListener(() {
      setState(() {});
    });
    _waveController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat();
    Future.microtask(() {
      ref.read(focusVmProvider.notifier).loadInitialData();
    });
  }

  @override
  void dispose() {
    _sinkingController.dispose();
    _waveController.dispose();
    super.dispose();
  }

  String _getGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Buen día,';
    if (hour < 18) return 'Buenas tardes,';
    return 'Buenas noches,';
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(focusVmProvider);
    final vm = ref.read(focusVmProvider.notifier);

    final userName = (state.userProfile?.fullName.trim().isNotEmpty == true)
        ? state.userProfile!.fullName.trim()
        : 'Sam';
    final greeting = _getGreeting();

    String heroMessage = 'El velero está amarrado en el muelle.';
    if (_isSinking) {
      heroMessage = '¡Tormenta destructiva! Abandonando el barco...';
    } else if (state.phase == FocusPhase.study) {
      heroMessage = state.isPaused
          ? 'Travesía pausada. El ancla está en el fondo.'
          : '¡Navegando a toda vela rumbo al faro!';
    } else if (state.phase == FocusPhase.rest) {
      heroMessage = '¡Tierra a la vista! Cofre del tesoro asegurado.';
    }

    return Scaffold(
      backgroundColor: _scaffoldBg,
      body: Column(
        children: [
          // 1. Luxury Header matching Soft Tock Editorial Specification
          _buildLuxuryHeader(greeting, userName),

          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(
                horizontal: 24.0,
                vertical: 20.0,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // 2. Phase Banner (Mode pill tag)
                  _buildPhaseBanner(state.phase, state.isPaused, _isSinking),
                  const SizedBox(height: 20),

                  // 3. Hero Section: Pure White Vessel Travel Canvas Card
                  _buildHeroCard(state.phase, state.isPaused, heroMessage),
                  const SizedBox(height: 28),

                  // 4. Luxury Circular Countdown Timer
                  _buildTimerDisplay(state),
                  const SizedBox(height: 28),

                  // 5. Tactile Timer Controls
                  _buildTimerControls(state, vm),
                  const SizedBox(height: 36),

                  // 6. Pomodoro Duration Sliders (visible only when idle)
                  if (state.phase == FocusPhase.idle)
                    _buildDurationSliders(
                      state,
                      vm,
                    ).animate().fade(duration: 300.ms),

                  if (state.phase == FocusPhase.idle)
                    const SizedBox(height: 36),

                  // 7. History Header
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: _deepTeal.withValues(alpha: 0.1),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          MingCuteIcons.mgc_history_line,
                          color: _deepTeal,
                          size: 18,
                        ),
                      ),
                      const SizedBox(width: 10),
                      const Text(
                        'Bitácora de Viaje',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: _titleColor,
                          fontFamily: 'Plus Jakarta Sans',
                        ),
                      ),
                      const Spacer(),
                      InkWell(
                        onTap: () => _showAllHistory(state.history),
                        borderRadius: BorderRadius.circular(12),
                        child: const Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'Ver Todo',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                  color: _deepTeal,
                                  fontFamily: 'Plus Jakarta Sans',
                                ),
                              ),
                              SizedBox(width: 4),
                              Icon(
                                Icons.chevron_right,
                                size: 16,
                                color: _deepTeal,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  // 8. History List
                  _buildHistoryList(state.history),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLuxuryHeader(String greeting, String userName) {
    return Container(
      decoration: const BoxDecoration(
        color: _scaffoldBg,
        border: Border(
          bottom: BorderSide(color: _hairlineBorder, width: 1),
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            height: 38,
            child: AnimatedBuilder(
              animation: _waveController,
              builder: (context, child) => CustomPaint(
                painter: _HeaderWavePainter(
                  wavePhase: _waveController.value * 2 * math.pi,
                  waveColor1: const Color(
                    0xFFD9C693,
                  ).withValues(alpha: 0.08),
                  waveColor2: _deepTeal.withValues(alpha: 0.05),
                ),
              ),
            ),
          ),
          SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 18, 24, 22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: _deepTeal.withValues(alpha: 0.10),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: _hairlineBorder,
                            width: 1.2,
                          ),
                        ),
                        child: const Icon(
                          MingCuteIcons.mgc_compass_line,
                          color: _deepTeal,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            greeting,
                            style: const TextStyle(
                              fontSize: 12,
                              color: _subtitleColor,
                              fontWeight: FontWeight.w500,
                              fontFamily: 'Plus Jakarta Sans',
                            ),
                          ),
                          Text(
                            userName,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: _titleColor,
                              fontFamily: 'Plus Jakarta Sans',
                            ),
                          ),
                        ],
                      ),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: _cardBg,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: _hairlineBorder,
                            width: 1,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: _deepTeal.withValues(alpha: 0.04),
                              blurRadius: 10,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              MingCuteIcons.mgc_time_line,
                              size: 13,
                              color: _deepTeal,
                            ),
                            SizedBox(width: 5),
                            Text(
                              'Enfoque',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: _deepTeal,
                                fontFamily: 'Plus Jakarta Sans',
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 22),
                  const Text(
                    'Navega en aguas de\nconcentración profunda.',
                    style: TextStyle(
                      fontSize: 28,
                      height: 1.2,
                      fontWeight: FontWeight.bold,
                      color: _titleColor,
                      fontFamily: 'serif',
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPhaseBanner(FocusPhase phase, bool isPaused, bool isSinking) {
    String text = 'Amarrado en el Muelle';
    Color color = _secondarySlate;
    IconData icon = MingCuteIcons.mgc_anchor_line;

    if (isSinking) {
      text = 'Tormenta Destructiva';
      color = const Color(0xFFBA1A1A);
      icon = MingCuteIcons.mgc_lightning_line;
    } else if (phase == FocusPhase.study) {
      if (isPaused) {
        text = 'Ancla Echada (Pausado)';
        color = _secondarySlate;
        icon = MingCuteIcons.mgc_anchor_line;
      } else {
        text = 'Navegando a Toda Vela';
        color = _deepTeal;
        icon = Icons.sailing;
      }
    } else if (phase == FocusPhase.rest) {
      text = 'Puerto de Descanso';
      color = _deepTeal;
      icon = Icons.local_cafe;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: color.withValues(alpha: 0.20),
          width: 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 15),
          const SizedBox(width: 8),
          Text(
            text,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.bold,
              fontSize: 12.5,
              letterSpacing: 0.2,
              fontFamily: 'Plus Jakarta Sans',
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeroCard(FocusPhase phase, bool isPaused, String message) {
    return Container(
      width: double.infinity,
      height: 185,
      decoration: BoxDecoration(
        color: _cardBg,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: _hairlineBorder,
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: _deepTeal.withValues(alpha: 0.06),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Stack(
          children: [
            // Custom Painter Sailboat Travel Animation
            Positioned.fill(
              child: VesselTravelWidget(
                phase: phase,
                isPaused: isPaused,
                isSinking: _isSinking,
                sinkingProgress: _sinkingController.value,
              ),
            ),
            // Bottom Editorial Gradient Overlay
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 14,
                ),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.bottomCenter,
                    end: Alignment.topCenter,
                    colors: [
                      _titleColor.withValues(alpha: 0.70),
                      Colors.transparent,
                    ],
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(3),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.2),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            MingCuteIcons.mgc_compass_line,
                            color: Colors.white,
                            size: 12,
                          ),
                        ),
                        const SizedBox(width: 6),
                        const Text(
                          'Tu santuario de enfoque.',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                            fontFamily: 'Plus Jakarta Sans',
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      message,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.92),
                        fontSize: 11.5,
                        fontFamily: 'Plus Jakarta Sans',
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTimerDisplay(FocusState state) {
    final minutes = state.remainingSeconds ~/ 60;
    final seconds = state.remainingSeconds % 60;
    final displayStr =
        '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';

    final totalDuration = state.phase == FocusPhase.rest
        ? state.restMinutes * 60
        : state.studyMinutes * 60;

    final progress = totalDuration > 0
        ? (state.remainingSeconds / totalDuration).clamp(0.0, 1.0)
        : 0.0;

    final isRest = state.phase == FocusPhase.rest;
    final activeColor = isRest ? _primaryBerry : _deepTeal;

    return Center(
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Outer subtle ambient glow
          Container(
            width: 236,
            height: 236,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: activeColor.withValues(alpha: 0.08),
                  blurRadius: 28,
                  spreadRadius: 2,
                ),
              ],
            ),
          ),
          SizedBox(
            width: 226,
            height: 226,
            child: CircularProgressIndicator(
              value: progress,
              strokeWidth: 10,
              backgroundColor: _hairlineBorder,
              valueColor: AlwaysStoppedAnimation(activeColor),
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                displayStr,
                style: const TextStyle(
                  fontSize: 50,
                  fontWeight: FontWeight.w800,
                  color: _titleColor,
                  fontFamily: 'Plus Jakarta Sans',
                  letterSpacing: -1.5,
                ),
              ),
              const SizedBox(height: 4),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    state.phase == FocusPhase.rest
                        ? MingCuteIcons.mgc_anchor_line
                        : (state.phase == FocusPhase.study
                              ? (state.isPaused
                                  ? MingCuteIcons.mgc_anchor_line
                                  : Icons.sailing)
                              : MingCuteIcons.mgc_compass_line),
                    size: 13,
                    color: _subtitleColor,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    state.phase == FocusPhase.rest
                        ? 'EN PUERTO'
                        : (state.phase == FocusPhase.study
                              ? (state.isPaused ? 'PAUSADO' : 'NAVEGANDO')
                              : 'EN REPOSO'),
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.8,
                      color: _subtitleColor,
                      fontFamily: 'Plus Jakarta Sans',
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTimerControls(FocusState state, FocusVm vm) {
    if (state.phase == FocusPhase.idle) {
      return Container(
        height: 54,
        margin: const EdgeInsets.symmetric(horizontal: 16),
        width: double.infinity,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: _deepTeal.withValues(alpha: 0.22),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: ElevatedButton.icon(
          style: ElevatedButton.styleFrom(
            backgroundColor: _deepTeal,
            foregroundColor: Colors.white,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            textStyle: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              fontFamily: 'Plus Jakarta Sans',
            ),
          ),
          onPressed: vm.start,
          icon: const Icon(MingCuteIcons.mgc_play_fill, size: 20),
          label: const Text('Iniciar Travesía'),
        ),
      );
    }

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (state.isPaused)
          Expanded(
            child: Container(
              height: 52,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: _deepTeal.withValues(alpha: 0.20),
                    blurRadius: 14,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: _deepTeal,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  textStyle: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontFamily: 'Plus Jakarta Sans',
                  ),
                ),
                onPressed: vm.resume,
                icon: const Icon(MingCuteIcons.mgc_play_fill, size: 18),
                label: const Text('Levar Anclas'),
              ),
            ),
          )
        else
          Expanded(
            child: SizedBox(
              height: 52,
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  backgroundColor: const Color(0xFFD6E5E9),
                  foregroundColor: _deepTeal,
                  side: BorderSide(
                    color: _deepTeal.withValues(alpha: 0.3),
                    width: 1.2,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  textStyle: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontFamily: 'Plus Jakarta Sans',
                  ),
                ),
                onPressed: vm.pause,
                icon: const Icon(MingCuteIcons.mgc_pause_fill, size: 18),
                label: const Text('Echar Anclas'),
              ),
            ),
          ),
        const SizedBox(width: 14),
        Expanded(
          child: SizedBox(
            height: 52,
            child: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                backgroundColor: _cardBg,
                foregroundColor: _primaryBerry,
                side: const BorderSide(
                  color: _hairlineBorder,
                  width: 1.2,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                textStyle: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontFamily: 'Plus Jakarta Sans',
                ),
              ),
              onPressed: () => _confirmCancelSession(context, vm),
              icon: const Icon(Icons.close_rounded, size: 18),
              label: const Text('Abandonar'),
            ),
          ),
        ),
      ],
    );
  }

  void _confirmCancelSession(BuildContext context, FocusVm vm) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: _scaffoldBg,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(28),
          side: const BorderSide(color: _hairlineBorder, width: 1.2),
        ),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: const Color(0xFFBA1A1A).withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                MingCuteIcons.mgc_warning_line,
                color: Color(0xFFBA1A1A),
                size: 20,
              ),
            ),
            const SizedBox(width: 10),
            const Text(
              '¿Abandonar Barco?',
              style: TextStyle(
                fontFamily: 'Plus Jakarta Sans',
                fontWeight: FontWeight.bold,
                color: _titleColor,
              ),
            ),
          ],
        ),
        content: const Text(
          '¿Estás seguro de que deseas abandonar la travesía actual? Perderás el progreso y se registrará como un viaje interrumpido en tu bitácora.',
          style: TextStyle(
            fontFamily: 'Plus Jakarta Sans',
            fontSize: 14,
            color: _subtitleColor,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text(
              'Seguir Navegando',
              style: TextStyle(
                color: _deepTeal,
                fontWeight: FontWeight.bold,
                fontFamily: 'Plus Jakarta Sans',
              ),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFBA1A1A),
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            onPressed: () {
              Navigator.pop(context);
              setState(() {
                _isSinking = true;
              });
              _sinkingController.forward(from: 0.0).then((_) {
                vm.cancel();
                setState(() {
                  _isSinking = false;
                });
              });
            },
            child: const Text(
              'Abandonar Barco',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontFamily: 'Plus Jakarta Sans',
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDurationSliders(FocusState state, FocusVm vm) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: _cardBg,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: _hairlineBorder, width: 1.2),
        boxShadow: [
          BoxShadow(
            color: _deepTeal.withValues(alpha: 0.04),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: _deepTeal.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  MingCuteIcons.mgc_settings_4_line,
                  color: _deepTeal,
                  size: 16,
                ),
              ),
              const SizedBox(width: 8),
              const Text(
                'Configuración de la Travesía',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: _titleColor,
                  fontFamily: 'Plus Jakarta Sans',
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          const Text(
            'Personaliza tus tiempos de navegación y reposo.',
            style: TextStyle(
              fontSize: 12,
              color: _subtitleColor,
              fontFamily: 'Plus Jakarta Sans',
            ),
          ),
          const SizedBox(height: 18),

          // 1. Navigation Duration Slider Card
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: _surfaceContainerLow,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: _hairlineBorder,
                width: 1,
              ),
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 18,
                          backgroundColor: _deepTeal.withValues(alpha: 0.12),
                          child: const Icon(
                            Icons.sailing,
                            color: _deepTeal,
                            size: 18,
                          ),
                        ),
                        const SizedBox(width: 12),
                        const Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Tiempo de Enfoque',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                                color: _titleColor,
                                fontFamily: 'Plus Jakarta Sans',
                              ),
                            ),
                            Text(
                              'Navegación activa',
                              style: TextStyle(
                                fontSize: 11,
                                color: _subtitleColor,
                                fontFamily: 'Plus Jakarta Sans',
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: _deepTeal.withValues(alpha: 0.10),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: _deepTeal.withValues(alpha: 0.20),
                        ),
                      ),
                      child: Text(
                        '${state.studyMinutes} min',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                          color: _deepTeal,
                          fontFamily: 'Plus Jakarta Sans',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                SliderTheme(
                  data: SliderTheme.of(context).copyWith(
                    activeTrackColor: _deepTeal,
                    inactiveTrackColor: _hairlineBorder,
                    thumbColor: _deepTeal,
                    overlayColor: _deepTeal.withValues(alpha: 0.12),
                    thumbShape: const RoundSliderThumbShape(
                      enabledThumbRadius: 9,
                    ),
                    trackHeight: 5,
                  ),
                  child: Slider(
                    value: state.studyMinutes.toDouble(),
                    min: 5,
                    max: 60,
                    divisions: 11,
                    onChanged: (val) {
                      vm.setDurations(val.toInt(), state.restMinutes);
                    },
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // 2. Break Duration Slider Card
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: _surfaceContainerLow,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: _hairlineBorder,
                width: 1,
              ),
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 18,
                          backgroundColor: _primaryBerry.withValues(alpha: 0.12),
                          child: const Icon(
                            Icons.local_cafe,
                            color: _primaryBerry,
                            size: 18,
                          ),
                        ),
                        const SizedBox(width: 12),
                        const Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Tiempo de Descanso',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                                color: _titleColor,
                                fontFamily: 'Plus Jakarta Sans',
                              ),
                            ),
                            Text(
                              'Recarga en puerto',
                              style: TextStyle(
                                fontSize: 11,
                                color: _subtitleColor,
                                fontFamily: 'Plus Jakarta Sans',
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: _primaryBerry.withValues(alpha: 0.10),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: _primaryBerry.withValues(alpha: 0.20),
                        ),
                      ),
                      child: Text(
                        '${state.restMinutes} min',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                          color: _primaryBerry,
                          fontFamily: 'Plus Jakarta Sans',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                SliderTheme(
                  data: SliderTheme.of(context).copyWith(
                    activeTrackColor: _primaryBerry,
                    inactiveTrackColor: _hairlineBorder,
                    thumbColor: _primaryBerry,
                    overlayColor: _primaryBerry.withValues(alpha: 0.12),
                    thumbShape: const RoundSliderThumbShape(
                      enabledThumbRadius: 9,
                    ),
                    trackHeight: 5,
                  ),
                  child: Slider(
                    value: state.restMinutes.toDouble(),
                    min: 1,
                    max: 20,
                    divisions: 19,
                    onChanged: (val) {
                      vm.setDurations(state.studyMinutes, val.toInt());
                    },
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHistoryList(List<FocusSession> history) {
    if (history.isEmpty) {
      return Container(
        padding: const EdgeInsets.symmetric(vertical: 36.0, horizontal: 20.0),
        decoration: BoxDecoration(
          color: _cardBg,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: _hairlineBorder, width: 1),
        ),
        child: Center(
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: _deepTeal.withValues(alpha: 0.08),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  MingCuteIcons.mgc_compass_line,
                  color: _secondarySlate,
                  size: 32,
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'No hay travesías registradas todavía.',
                style: TextStyle(
                  color: _titleColor,
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                  fontFamily: 'Plus Jakarta Sans',
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 4),
              const Text(
                'Inicia una sesión para registrar tu primera travesía en la bitácora.',
                style: TextStyle(
                  color: _subtitleColor,
                  fontSize: 12,
                  fontFamily: 'Plus Jakarta Sans',
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }

    final displayCount = history.length > 5 ? 5 : history.length;

    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: displayCount,
      itemBuilder: (context, idx) {
        final session = history[idx];
        return _buildHistoryCard(session);
      },
    );
  }

  Widget _buildHistoryCard(FocusSession session) {
    final plannedMin = session.plannedDurationSecs ~/ 60;
    final actualMin = session.actualDurationSecs ~/ 60;
    final date = session.timestamp;
    final dateStr =
        '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
    final wasCompleted = session.wasCompleted;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: () => _showSessionDetails(session),
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: _cardBg,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: _hairlineBorder,
              width: 1.2,
            ),
            boxShadow: [
              BoxShadow(
                color: _deepTeal.withValues(alpha: 0.03),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: wasCompleted
                    ? _deepTeal.withValues(alpha: 0.12)
                    : const Color(0xFFBA1A1A).withValues(alpha: 0.12),
                child: Icon(
                  wasCompleted ? Icons.check_circle_rounded : Icons.close_rounded,
                  color: wasCompleted
                      ? _deepTeal
                      : const Color(0xFFBA1A1A),
                  size: 20,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      wasCompleted
                          ? 'Travesía Completada'
                          : 'Travesía Interrumpida',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                        color: _titleColor,
                        fontFamily: 'Plus Jakarta Sans',
                      ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        _buildAttributeChip(Icons.calendar_today, dateStr),
                        _buildAttributeChip(
                          Icons.sailing,
                          '$actualMin/$plannedMin min',
                        ),
                        _buildAttributeChip(
                          Icons.local_cafe,
                          '${session.restDurationSecs ~/ 60} min descanso',
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right,
                color: _secondarySlate,
                size: 18,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAttributeChip(IconData icon, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: _surfaceContainerLow,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: _hairlineBorder, width: 0.8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 11, color: _subtitleColor),
          const SizedBox(width: 4),
          Text(
            text,
            style: const TextStyle(
              fontSize: 11,
              color: _subtitleColor,
              fontWeight: FontWeight.w500,
              fontFamily: 'Plus Jakarta Sans',
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(IconData icon, String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: _deepTeal.withValues(alpha: 0.08),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, size: 16, color: _deepTeal),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 11,
                  color: _subtitleColor,
                  fontFamily: 'Plus Jakarta Sans',
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: _titleColor,
                  fontFamily: 'Plus Jakarta Sans',
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  void _showSessionDetails(FocusSession session) {
    final plannedMin = session.plannedDurationSecs ~/ 60;
    final actualMin = session.actualDurationSecs ~/ 60;
    final date = session.timestamp;
    final dateStr =
        '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
    final wasCompleted = session.wasCompleted;

    showDialog(
      context: context,
      builder: (context) {
        return Center(
          child: SingleChildScrollView(
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 24),
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: _scaffoldBg,
                borderRadius: BorderRadius.circular(28),
                border: Border.all(color: _hairlineBorder, width: 1.2),
                boxShadow: [
                  BoxShadow(
                    color: _deepTeal.withValues(alpha: 0.10),
                    blurRadius: 28,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Top animation widget card representing outcome
                  Container(
                    width: double.infinity,
                    height: 140,
                    decoration: BoxDecoration(
                      color: wasCompleted
                          ? _deepTeal.withValues(alpha: 0.12)
                          : _primaryBerry.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: _hairlineBorder,
                        width: 1,
                      ),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(20),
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
                  const SizedBox(height: 18),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        wasCompleted
                            ? Icons.check_circle_rounded
                            : Icons.close_rounded,
                        color: wasCompleted
                            ? _deepTeal
                            : const Color(0xFFBA1A1A),
                        size: 22,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        wasCompleted
                            ? 'Travesía Exitosa'
                            : 'Travesía Interrumpida',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: wasCompleted
                              ? _deepTeal
                              : const Color(0xFFBA1A1A),
                          fontFamily: 'Plus Jakarta Sans',
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  const Divider(height: 1, color: _hairlineBorder),
                  const SizedBox(height: 16),

                  // Detailed Attributes
                  _buildDetailRow(
                    Icons.calendar_today,
                    'Fecha del zarpe',
                    dateStr,
                  ),
                  const SizedBox(height: 12),
                  _buildDetailRow(
                    Icons.sailing,
                    'Tiempo navegado',
                    '$actualMin min (Planeado: $plannedMin min)',
                  ),
                  const SizedBox(height: 12),
                  _buildDetailRow(
                    Icons.local_cafe,
                    'Tiempo de descanso en puerto',
                    '${session.restDurationSecs ~/ 60} min',
                  ),
                  const SizedBox(height: 12),
                  _buildDetailRow(
                    Icons.anchor,
                    'Estado final del velero',
                    wasCompleted
                        ? 'Nave amarrada a salvo en el muelle'
                        : 'Zozobró en medio de la tormenta',
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _deepTeal,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      onPressed: () => Navigator.pop(context),
                      child: const Text(
                        'Cerrar Bitácora',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontFamily: 'Plus Jakarta Sans',
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            )
                .animate()
                .scale(duration: 300.ms, curve: Curves.easeOutBack)
                .fade(),
          ),
        );
      },
    );
  }

  Future<void> _showAllHistory(List<FocusSession> history) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useRootNavigator: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Container(
          height: MediaQuery.of(context).size.height * 0.85,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          decoration: const BoxDecoration(
            color: _scaffoldBg,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
            border: Border(
              top: BorderSide(color: _hairlineBorder, width: 1.2),
            ),
          ),
          child: Column(
            children: [
              // Bottom Sheet Indicator Drag Handle
              Container(
                width: 44,
                height: 5,
                decoration: BoxDecoration(
                  color: _hairlineBorder,
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: _deepTeal.withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      MingCuteIcons.mgc_history_line,
                      color: _deepTeal,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 10),
                  const Text(
                    'Bitácora Completa',
                    style: TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.bold,
                      color: _titleColor,
                      fontFamily: 'Plus Jakarta Sans',
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded, color: _secondarySlate),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              const Divider(height: 1, color: _hairlineBorder),
              const SizedBox(height: 14),
              Expanded(
                child: history.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: _deepTeal.withValues(alpha: 0.08),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                MingCuteIcons.mgc_compass_line,
                                color: _secondarySlate,
                                size: 36,
                              ),
                            ),
                            const SizedBox(height: 12),
                            const Text(
                              'Aún no hay travesías registradas.',
                              style: TextStyle(
                                color: _titleColor,
                                fontWeight: FontWeight.bold,
                                fontFamily: 'Plus Jakarta Sans',
                              ),
                            ),
                          ],
                        ),
                      )
                    : ListView.builder(
                        itemCount: history.length,
                        itemBuilder: (context, idx) {
                          final session = history[idx];
                          return _buildHistoryCard(session);
                        },
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _HeaderWavePainter extends CustomPainter {
  final double wavePhase;
  final Color waveColor1;
  final Color waveColor2;

  _HeaderWavePainter({
    required this.wavePhase,
    required this.waveColor1,
    required this.waveColor2,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final path1 = Path();
    path1.moveTo(0, h);

    final path2 = Path();
    path2.moveTo(0, h);

    final yBase = h * 0.5;
    const a1 = 4.0;
    const a2 = 2.5;
    final k1 = 2 * math.pi / w;
    final k2 = 3 * math.pi / w;

    for (double x = 0; x <= w; x++) {
      final y1 = yBase + a1 * math.sin(x * k1 + wavePhase);
      path1.lineTo(x, y1);

      final y2 = yBase + a2 * math.cos(x * k2 - wavePhase);
      path2.lineTo(x, y2);
    }

    path1.lineTo(w, h);
    path1.close();

    path2.lineTo(w, h);
    path2.close();

    canvas.drawPath(
      path1,
      Paint()
        ..color = waveColor1
        ..style = PaintingStyle.fill,
    );
    canvas.drawPath(
      path2,
      Paint()
        ..color = waveColor2
        ..style = PaintingStyle.fill,
    );
  }

  @override
  bool shouldRepaint(covariant _HeaderWavePainter oldDelegate) {
    return oldDelegate.wavePhase != wavePhase;
  }
}
