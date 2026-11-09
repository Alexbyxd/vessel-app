import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ming_cute_icons/ming_cute_icons.dart';
import 'package:go_router/go_router.dart';
import 'package:vessel_app/core/providers.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen>
    with TickerProviderStateMixin {
  late final AnimationController _waveController;
  late final AnimationController _compassController;

  static const Color _kBurgundy = Color(0xFF7E2742);
  static const Color _kTeal = Color(0xFF095050);
  static const Color _kTealMedium = Color(0xFF1A5C5F);
  static const Color _kGold = Color(0xFFD9C693);
  static const Color _kParchment = Color(0xFFFCFBF7);
  static const Color _kBorder = Color(0xFFF0E9D3);
  static const Color _kTextMuted = Color(0xFF877275);

  @override
  void initState() {
    super.initState();
    _waveController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat();

    _compassController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 8),
    )..repeat();

    _startNavigationTimer();
  }

  @override
  void dispose() {
    _waveController.dispose();
    _compassController.dispose();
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
    return Scaffold(
      backgroundColor: _kParchment,
      body: Stack(
        children: [
          // Background decorative ambient glow
          Positioned(
            top: -100,
            right: -100,
            child: Container(
              width: 300,
              height: 300,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    _kGold.withValues(alpha: 0.15),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),

          // Main Center Content
          Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 32),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Animated Nautical Compass Emblem
                  Stack(
                    alignment: Alignment.center,
                    children: [
                      // Outer pulsing aura
                      Container(
                        width: 104,
                        height: 104,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: _kTeal.withValues(alpha: 0.05),
                          border: Border.all(
                            color: _kGold.withValues(alpha: 0.4),
                            width: 1.5,
                          ),
                        ),
                      )
                          .animate(
                            onPlay: (controller) =>
                                controller.repeat(reverse: true),
                          )
                          .scale(
                            begin: const Offset(0.95, 0.95),
                            end: const Offset(1.08, 1.08),
                            duration: 2000.ms,
                            curve: Curves.easeInOutSine,
                          ),

                      // Rotating compass ring
                      AnimatedBuilder(
                        animation: _compassController,
                        builder: (context, child) {
                          return Transform.rotate(
                            angle: _compassController.value * 2 * math.pi,
                            child: Container(
                              width: 88,
                              height: 88,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: _kBorder,
                                  width: 1.0,
                                ),
                              ),
                            ),
                          );
                        },
                      ),

                      // Inner Badge with Sailboat Icon
                      Container(
                        width: 76,
                        height: 76,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [_kTeal, _kTealMedium],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: _kTeal.withValues(alpha: 0.25),
                              blurRadius: 18,
                              offset: const Offset(0, 8),
                            ),
                          ],
                        ),
                        child: const Center(
                          child: Icon(
                            MingCuteIcons.mgc_sailboat_fill,
                            size: 38,
                            color: Colors.white,
                          ),
                        ),
                      )
                          .animate()
                          .scale(
                            begin: const Offset(0.5, 0.5),
                            end: const Offset(1.0, 1.0),
                            duration: 700.ms,
                            curve: Curves.elasticOut,
                          )
                          .fade(duration: 500.ms),
                    ],
                  ),
                  const SizedBox(height: 28),

                  // Top thin golden line
                  Container(
                    width: 180,
                    height: 1.5,
                    color: _kGold,
                  )
                      .animate()
                      .scaleX(
                        begin: 0.0,
                        end: 1.0,
                        duration: 600.ms,
                        delay: 200.ms,
                        curve: Curves.easeInOut,
                      ),
                  const SizedBox(height: 14),

                  // App Name: VESSEL
                  const Text(
                    'VESSEL',
                    style: TextStyle(
                      fontFamily: 'Plus Jakarta Sans',
                      fontWeight: FontWeight.w900,
                      color: _kBurgundy,
                      letterSpacing: 10.0,
                      fontSize: 34,
                    ),
                  )
                      .animate()
                      .fade(
                        begin: 0.0,
                        end: 1.0,
                        delay: 400.ms,
                        duration: 700.ms,
                      )
                      .slideY(
                        begin: 0.15,
                        end: 0.0,
                        delay: 400.ms,
                        duration: 700.ms,
                        curve: Curves.easeOutCubic,
                      ),
                  const SizedBox(height: 14),

                  // Bottom thin golden line
                  Container(
                    width: 180,
                    height: 1.5,
                    color: _kGold,
                  )
                      .animate()
                      .scaleX(
                        begin: 0.0,
                        end: 1.0,
                        duration: 600.ms,
                        delay: 200.ms,
                        curve: Curves.easeInOut,
                      ),
                  const SizedBox(height: 16),

                  // Editorial Subtitle
                  Text(
                    'BITÁCORA & CONTROL DE NAVEGACIÓN',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: 'Plus Jakarta Sans',
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 2.0,
                      color: _kTextMuted.withValues(alpha: 0.9),
                    ),
                  )
                      .animate()
                      .fade(
                        begin: 0.0,
                        end: 1.0,
                        delay: 700.ms,
                        duration: 600.ms,
                      ),
                  const SizedBox(height: 36),

                  // Horizon Loading Progress Indicator
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: Container(
                      width: 140,
                      height: 3,
                      color: _kBorder,
                      child: Container(
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            colors: [_kGold, _kBurgundy],
                          ),
                        ),
                      )
                          .animate()
                          .scaleX(
                            begin: 0.0,
                            end: 1.0,
                            duration: 2000.ms,
                            delay: 400.ms,
                            curve: Curves.easeInOutCubic,
                          ),
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Nautical Coordinates / Quote
                  Text(
                    'Rumbo sereno • 34° 36\' S, 58° 22\' W',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontFamily: 'monospace',
                      letterSpacing: 0.5,
                      color: _kTextMuted.withValues(alpha: 0.6),
                    ),
                  )
                      .animate()
                      .fade(
                        begin: 0.0,
                        end: 1.0,
                        delay: 900.ms,
                        duration: 600.ms,
                      ),
                ],
              ),
            ),
          ),

          // Bottom Nautical Animated Waves
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            height: 60,
            child: AnimatedBuilder(
              animation: _waveController,
              builder: (context, child) => CustomPaint(
                painter: _SplashWavePainter(
                  wavePhase: _waveController.value * 2 * math.pi,
                  waveColor1: _kGold.withValues(alpha: 0.12),
                  waveColor2: _kTeal.withValues(alpha: 0.06),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SplashWavePainter extends CustomPainter {
  final double wavePhase;
  final Color waveColor1;
  final Color waveColor2;

  _SplashWavePainter({
    required this.wavePhase,
    required this.waveColor1,
    required this.waveColor2,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final path1 = Path()..moveTo(0, h);
    final path2 = Path()..moveTo(0, h);

    final yBase = h * 0.45;
    const a1 = 6.0;
    const a2 = 4.0;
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

    canvas.drawPath(path1, Paint()..color = waveColor1..style = PaintingStyle.fill);
    canvas.drawPath(path2, Paint()..color = waveColor2..style = PaintingStyle.fill);
  }

  @override
  bool shouldRepaint(covariant _SplashWavePainter oldDelegate) {
    return oldDelegate.wavePhase != wavePhase;
  }
}
