import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show SystemUiOverlayStyle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:ming_cute_icons/ming_cute_icons.dart';
import 'package:vessel_app/core/providers.dart';
import 'package:vessel_app/shared/ui/app_system_ui.dart';
import 'package:vessel_app/shared/ui/custom_loader.dart';
import 'package:vessel_app/shared/ui/tokens.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen>
    with TickerProviderStateMixin {
  late final AnimationController _waveController;
  late final AnimationController _progressController;
  late final AnimationController _entranceController;
  late final List<Animation<double>> _entrances;
  bool? _reducedMotion;

  @override
  void initState() {
    super.initState();
    _waveController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 18),
    );
    _progressController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    );
    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1300),
    );
    _entrances = List<Animation<double>>.generate(4, (index) {
      final start = (index * 180) / 1300;
      final end = (index * 180 + 600) / 1300;
      return _entranceController.drive(
        CurveTween(
          curve: Interval(start, end, curve: const Cubic(0.2, 0, 0, 1)),
        ),
      );
    });
    _startNavigationTimer();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduce = MediaQuery.disableAnimationsOf(context);
    if (_reducedMotion == reduce) return;
    _reducedMotion = reduce;
    if (reduce) {
      _waveController.stop();
      _progressController.stop();
      _entranceController.stop();
      _entranceController.value = 1;
    } else {
      if (!_waveController.isAnimating) _waveController.repeat();
      if (!_progressController.isAnimating) {
        _progressController.repeat(reverse: true);
      }
      if (!_entranceController.isAnimating && _entranceController.value < 1) {
        _entranceController.forward();
      }
    }
  }

  @override
  void dispose() {
    _waveController.dispose();
    _progressController.dispose();
    _entranceController.dispose();
    super.dispose();
  }

  void _startNavigationTimer() {
    Future.delayed(const Duration(milliseconds: 2800), () async {
      if (!mounted) return;

      final db = ref.read(dbProvider);
      final profile = await db.userProfileDao.getUserProfile();

      if (!mounted) return;
      if (profile == null) {
        context.go('/onboarding');
      } else {
        context.go('/home');
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final brightness = Theme.of(context).brightness;
    final padding = MediaQuery.paddingOf(context);
    final reduce = MediaQuery.disableAnimationsOf(context);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppSystemUi.of(brightness),
      child: Scaffold(
        extendBody: true,
        backgroundColor: AppColors.surface,
        body: Stack(
          children: [
            const Positioned.fill(child: _CanvasWashes()),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: 132,
              child: IgnorePointer(
                child: AnimatedBuilder(
                  animation: _waveController,
                  builder: (context, child) => CustomPaint(
                    painter: SplashSeaPainter(
                      progress: reduce ? 0 : _waveController.value,
                    ),
                  ),
                ),
              ),
            ),
            Positioned.fill(
              child: Padding(
                padding: EdgeInsets.only(
                  top: padding.top + 16,
                  bottom: padding.bottom + 74,
                  left: 24,
                  right: 24,
                ),
                child: Center(
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SizedBox(
                          width: 232,
                          height: 232,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              const CustomLoader(size: 232),
                              Container(
                                width: 152,
                                height: 152,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(48),
                                  gradient: const LinearGradient(
                                    begin: Alignment(-0.53, -0.85),
                                    end: Alignment(0.53, 0.85),
                                    colors: [
                                      AppColors.primaryFixed,
                                      AppColors.primaryFixedDim,
                                      AppColors.secondaryContainer,
                                    ],
                                    stops: [0, 0.54, 1],
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: AppColors.primary
                                          .withValues(alpha: 0.65),
                                      offset: const Offset(0, 26),
                                      blurRadius: 44,
                                      spreadRadius: -26,
                                    ),
                                  ],
                                ),
                                child: const Center(
                                  child: Icon(
                                    MingCuteIcons.mgc_lighthouse_line,
                                    size: 86,
                                    color: AppColors.onPrimaryContainer,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 24),
                        _FadeInUp(
                          animation: _entrances[0],
                          child: Semantics(
                            header: true,
                            child: Text(
                              'Vessel',
                              style: AppTypography.displayScore.copyWith(
                                fontSize: 40,
                                height: 1,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.04 * 40,
                                color: AppColors.onSurface,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        _FadeInUp(
                          animation: _entrances[1],
                          child: Container(
                            width: 184,
                            height: 2,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(2),
                              gradient: LinearGradient(
                                colors: [
                                  AppColors.primary.withValues(alpha: 0),
                                  AppColors.primaryFixedDim,
                                  AppColors.primaryContainer,
                                  AppColors.primaryFixedDim,
                                  AppColors.primary.withValues(alpha: 0),
                                ],
                                stops: const [0, 0.22, 0.5, 0.78, 1],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        _FadeInUp(
                          animation: _entrances[2],
                          child: Text(
                            'BITÁCORA & CONTROL DE NAVEGACIÓN',
                            textAlign: TextAlign.center,
                            style: AppTypography.microLabel.copyWith(
                              color: AppColors.onSurfaceVariant,
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        _FadeInUp(
                          animation: _entrances[3],
                          child: Text(
                            'Tu tesorería, tu diario y tu agenda, en puerto seguro.',
                            textAlign: TextAlign.center,
                            style: AppTypography.bodyMd.copyWith(
                              fontSize: 13.5,
                              height: 19 / 13.5,
                              fontWeight: FontWeight.w500,
                              color: AppColors.onSurfaceVariant,
                            ),
                          ),
                        ),
                        const SizedBox(height: 28),
                        Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Semantics(
                              label: 'Cargando tu bitácora',
                              child: SizedBox(
                                width: 156,
                                height: 4,
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(
                                    AppRadii.standard.full,
                                  ),
                                  child: ColoredBox(
                                    color: AppColors.surfaceVariant,
                                    child: AnimatedBuilder(
                                      animation: _progressController,
                                      builder: (context, child) {
                                        final fraction = reduce
                                            ? 0.62
                                            : Curves.easeInOut.transform(
                                                _progressController.value,
                                              );
                                        const fillWidth = 156 * 0.44;
                                        final offset =
                                            (156 - fillWidth) * fraction;
                                        return Stack(
                                          children: [
                                            Positioned(
                                              left: offset,
                                              top: 0,
                                              bottom: 0,
                                              width: fillWidth,
                                              child: DecoratedBox(
                                                decoration: BoxDecoration(
                                                  borderRadius:
                                                      BorderRadius.circular(
                                                    AppRadii.standard.full,
                                                  ),
                                                  gradient: const LinearGradient(
                                                    colors: [
                                                      AppColors.primaryFixedDim,
                                                      AppColors.primary,
                                                    ],
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ],
                                        );
                                      },
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              'Preparando tu puerto…',
                              style: TextStyle(
                                fontFamily: AppTypography.fontFamily,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 0.12,
                                color: AppColors.onSurfaceVariant,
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
            Positioned(
              left: 0,
              right: 0,
              bottom: padding.bottom + 28,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _GlassPill(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.lock_outline,
                          size: 14,
                          color: AppColors.onTertiaryContainer,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          '100% Local-First',
                          style: AppTypography.microLabel.copyWith(
                            fontSize: 10.5,
                            letterSpacing: 1.05,
                            color: AppColors.onSurface,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Rumbo sereno · 34° 36′ S, 58° 22′ W',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: AppTypography.fontFamily,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.21,
                      color: AppColors.outline,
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
}

class _CanvasWashes extends StatelessWidget {
  const _CanvasWashes();

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        const ColoredBox(color: AppColors.surface),
        _wash(
          center: const Alignment(1, -1),
          radius: 1.1,
          color: AppColors.primaryFixed.withValues(alpha: 0.98),
        ),
        _wash(
          center: const Alignment(-1, -0.88),
          radius: 1.0,
          color: AppColors.secondaryContainer.withValues(alpha: 0.92),
        ),
        _wash(
          center: Alignment.center,
          radius: 1.25,
          color: AppColors.surfaceContainerLowest.withValues(alpha: 0.75),
        ),
        _wash(
          center: const Alignment(0.84, 0.76),
          radius: 1.2,
          color: AppColors.tertiaryFixed.withValues(alpha: 0.62),
        ),
        _wash(
          center: const Alignment(-0.92, 0.8),
          radius: 1.15,
          color: AppColors.primaryFixedDim.withValues(alpha: 0.55),
        ),
      ],
    );
  }

  Widget _wash({
    required Alignment center,
    required double radius,
    required Color color,
  }) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: RadialGradient(
          center: center,
          radius: radius,
          colors: [color, color.withValues(alpha: 0)],
          stops: const [0, 0.72],
        ),
      ),
    );
  }
}

class _GlassPill extends StatelessWidget {
  const _GlassPill({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    const glass = AppGlass.standard;
    const radii = AppRadii.standard;
    return ClipRRect(
      borderRadius: BorderRadius.circular(radii.full),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: glass.blur, sigmaY: glass.blur),
        child: Container(
          height: 34,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(radii.full),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [glass.tintTop, glass.tintBottom],
            ),
            border: Border.all(color: glass.border),
            boxShadow: [
              AppShadows.standard.specular,
              ...AppShadows.standard.dock,
            ],
          ),
          child: child,
        ),
      ),
    );
  }
}

class _FadeInUp extends StatelessWidget {
  const _FadeInUp({required this.animation, required this.child});

  final Animation<double> animation;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: animation,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.14),
          end: Offset.zero,
        ).animate(animation),
        child: child,
      ),
    );
  }
}

class SplashSeaPainter extends CustomPainter {
  const SplashSeaPainter({required this.progress});

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    // Back layer.
    _drawWave(
      canvas,
      size,
      baseFraction: 0.67,
      amplitudeFraction: 0.10,
      frequency: 2,
      phase: -progress * 2 * math.pi * 2,
      color: AppColors.tertiaryFixed.withValues(alpha: 0.52),
    );
    // Mid layer.
    _drawWave(
      canvas,
      size,
      baseFraction: 0.48,
      amplitudeFraction: 0.12,
      frequency: 4,
      phase: progress * 2 * math.pi * 2,
      color: AppColors.primaryFixed.withValues(alpha: 0.62),
    );
    // Front foam.
    _drawWave(
      canvas,
      size,
      baseFraction: 0.77,
      amplitudeFraction: 0.07,
      frequency: 4,
      phase: progress * 2 * math.pi * 3,
      color: AppColors.surfaceContainerLowest.withValues(alpha: 0.72),
    );
  }

  void _drawWave(
    Canvas canvas,
    Size size, {
    required double baseFraction,
    required double amplitudeFraction,
    required int frequency,
    required double phase,
    required Color color,
  }) {
    final w = size.width;
    final h = size.height;
    final k = 2 * math.pi * frequency / w;
    final path = Path()..moveTo(0, h);
    for (double x = 0; x <= w; x += 2) {
      final y =
          h * baseFraction + h * amplitudeFraction * math.sin(x * k + phase);
      path.lineTo(x, y);
    }
    path
      ..lineTo(w, h)
      ..close();
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.fill,
    );
  }

  @override
  bool shouldRepaint(covariant SplashSeaPainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}
