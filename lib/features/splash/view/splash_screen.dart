import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show SystemUiOverlayStyle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:vessel_app/core/providers.dart';
import 'package:vessel_app/shared/ui/app_system_ui.dart';
import 'package:vessel_app/shared/ui/faro_tokens.dart';
import 'widgets/faro_splash_primitives.dart';

/// Splash Faro Pastel: espera de 2.8 s con el porthole 248 animado (haz de 360°
/// en 16 s, marea de 7 s, velero, linterna y arco de progreso de 270°), la barra
/// de marea 188×16, `Vessel`, hairline, olas inferiores y el footer de vidrio.
class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  /// Espera total antes de navegar a `/onboarding` o `/home` (S5/S15).
  static const Duration navigationDelay = Duration(milliseconds: 2800);

  /// Escala del porthole en la salida (S17: 1 → 1.18 con `page` 420 ms).
  static const double exitScale = 1.18;

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen>
    with TickerProviderStateMixin, WidgetsBindingObserver, FaroSplashLoopState {
  late final AnimationController _entranceController;
  late final AnimationController _exitController;
  late final List<Animation<double>> _entrances;
  bool? _reducedMotion;

  @override
  void initState() {
    super.initState();
    startFaroLifecycle();
    _entranceController = AnimationController(
      vsync: this,
      duration: faroSplashEntranceTotal,
    );
    // 4 bloques + grupo de progreso: intervalos de 180 ms, 600 ms por bloque.
    _entrances = List<Animation<double>>.generate(5, (index) {
      final startMs = index * faroSplashEntranceStagger.inMilliseconds;
      final endMs = startMs + faroSplashEntranceBlock.inMilliseconds;
      final total = faroSplashEntranceTotal.inMilliseconds;
      return _entranceController.drive(
        CurveTween(
          curve: Interval(
            startMs / total,
            endMs / total,
            curve: FaroMotion.ease,
          ),
        ),
      );
    });
    _exitController = AnimationController(
      vsync: this,
      duration: FaroMotion.page,
    );
    registerFaroLoops(
      <AnimationController>[_entranceController, _exitController],
      _resumeLoops,
    );
    _startNavigationTimer();
    _startExitAnimation();
  }

  void _resumeLoops() {
    if (_reducedMotion ?? false) return;
    if (!_entranceController.isAnimating && _entranceController.value < 1) {
      _entranceController.forward();
    }
    if (!_exitController.isAnimating &&
        _exitController.value > 0 &&
        _exitController.value < 1) {
      _exitController.forward();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduce = MediaQuery.disableAnimationsOf(context);
    if (_reducedMotion == reduce) return;
    _reducedMotion = reduce;
    if (reduce) {
      _entranceController.stop();
      _exitController.stop();
      _entranceController.value = 1;
      _exitController.value = 0;
    } else if (!_entranceController.isAnimating) {
      _entranceController.forward();
    }
  }

  @override
  void dispose() {
    stopFaroLifecycle();
    _entranceController.dispose();
    _exitController.dispose();
    super.dispose();
  }

  void _startNavigationTimer() {
    Future.delayed(SplashScreen.navigationDelay, () async {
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

  /// Salida del porthole (1 → 1.18 + fade `page`): arranca 420 ms antes de
  /// navegar para respetar el total de 2800 ms. En reduced motion no corre.
  void _startExitAnimation() {
    Future.delayed(SplashScreen.navigationDelay - FaroMotion.page, () {
      if (!mounted) return;
      if (_reducedMotion ?? false) return;
      _exitController.forward();
    });
  }

  @override
  Widget build(BuildContext context) {
    final brightness = Theme.of(context).brightness;
    final padding = MediaQuery.paddingOf(context);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppSystemUi.of(brightness),
      child: Scaffold(
        extendBody: true,
        backgroundColor: FaroColors.surface,
        body: Stack(
          children: <Widget>[
            const Positioned.fill(child: FaroSplashBackdrop()),
            const Positioned.fill(child: FaroSplashOrnaments()),
            const Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: faroSplashSeaHeight,
              child: FaroSplashSea(),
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
                      children: <Widget>[
                        _FadeInUp(
                          animation: _entrances[0],
                          child: _buildPorthole(),
                        ),
                        const SizedBox(height: 24),
                        _FadeInUp(
                          animation: _entrances[1],
                          child: Semantics(
                            header: true,
                            child: const FaroSplashWordmark(text: 'Vessel'),
                          ),
                        ),
                        const SizedBox(height: 14),
                        _FadeInUp(
                          animation: _entrances[2],
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              const FaroSplashHairline(),
                              const SizedBox(height: 12),
                              Text(
                                'BITÁCORA & CONTROL DE NAVEGACIÓN',
                                textAlign: TextAlign.center,
                                style: FaroText.microLabel.copyWith(
                                  color: FaroColors.ink.withValues(alpha: 0.74),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 10),
                        _FadeInUp(
                          animation: _entrances[3],
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 286),
                            child: Text(
                              'Tu tesorería, tu diario y tu agenda, '
                              'en puerto seguro.',
                              textAlign: TextAlign.center,
                              style: FaroText.bodyMd.copyWith(
                                letterSpacing: -0.02,
                                color: FaroColors.ink.withValues(alpha: 0.72),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 28),
                        _FadeInUp(
                          animation: _entrances[4],
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              const FaroSplashTideBar(),
                              const SizedBox(height: FaroSpacing.stack),
                              const FaroSplashPreparingLabel(),
                            ],
                          ),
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
                children: <Widget>[
                  const FaroSplashLocalFirstPill(),
                  const SizedBox(height: FaroSpacing.stack),
                  Text(
                    'Rumbo sereno · 34° 36′ S, 58° 22′ W',
                    textAlign: TextAlign.center,
                    style: FaroText.bodySm.copyWith(
                      fontSize: 10.5,
                      letterSpacing: 0.21,
                      color: FaroColors.ink.withValues(alpha: 0.72),
                      fontFeatures: const <FontFeature>[
                        FontFeature.tabularFigures(),
                      ],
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

  /// Porthole 248 con la salida 1 → 1.18 + fade (`page` 420 ms).
  Widget _buildPorthole() {
    return AnimatedBuilder(
      animation: _exitController,
      child: const FaroSplashPorthole(),
      builder: (context, child) {
        final t = FaroMotion.ease.transform(_exitController.value);
        return Transform.scale(
          scale: 1 + (SplashScreen.exitScale - 1) * t,
          child: Opacity(opacity: (1 - t).clamp(0.0, 1.0), child: child),
        );
      },
    );
  }
}

/// Entrada escalonada de un bloque: fade + 8 px de desplazamiento vertical.
class _FadeInUp extends StatelessWidget {
  const _FadeInUp({required this.animation, required this.child});

  final Animation<double> animation;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: animation,
      child: AnimatedBuilder(
        animation: animation,
        child: child,
        builder: (context, child) {
          final value = animation.value.clamp(0.0, 1.0);
          return Transform.translate(
            offset: Offset(0, 8 * (1 - value)),
            child: child,
          );
        },
      ),
    );
  }
}
