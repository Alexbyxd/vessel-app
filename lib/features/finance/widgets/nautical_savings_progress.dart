import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:ming_cute_icons/ming_cute_icons.dart';

/// Color tokens for each progress range (0-30% pink, 30-70% amber, 70-99% teal, 100% gold)
class _ProgressTheme {
  final Color accent;
  final Color accentLight;
  final Color wave1;
  final Color wave2;
  final Color bgStart;
  final Color bgEnd;
  final String label;

  const _ProgressTheme({
    required this.accent,
    required this.accentLight,
    required this.wave1,
    required this.wave2,
    required this.bgStart,
    required this.bgEnd,
    required this.label,
  });
}

class NauticalSavingsProgress extends StatefulWidget {
  final double progress;
  final String goalName;
  final double savedAmount;
  final double targetAmount;
  final DateTime targetDate;
  final VoidCallback onAllocatePressed;
  final VoidCallback? onDeletePressed;
  final bool isNewGoal;
  final VoidCallback? onLaunchAnimationComplete;

  const NauticalSavingsProgress({
    super.key,
    required this.progress,
    required this.goalName,
    required this.savedAmount,
    required this.targetAmount,
    required this.targetDate,
    required this.onAllocatePressed,
    this.onDeletePressed,
    this.isNewGoal = false,
    this.onLaunchAnimationComplete,
  });

  @override
  State<NauticalSavingsProgress> createState() => _NauticalSavingsProgressState();
}

class _NauticalSavingsProgressState extends State<NauticalSavingsProgress>
    with TickerProviderStateMixin {
  late AnimationController _waveController;
  AnimationController? _launchController;
  final List<ConfettiParticle> _confetti = [];
  bool _confettiTriggered = false;

  final List<SplashParticle> _splashParticles = [];
  final List<SplashRipple> _splashRipples = [];
  bool _splashTriggered = false;
  double _lastWidth = 350.0;

  @override
  void initState() {
    super.initState();
    _waveController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat();

    _waveController.addListener(() {
      if (_confetti.isNotEmpty || _splashParticles.isNotEmpty || _splashRipples.isNotEmpty) {
        setState(() {
          for (var p in _confetti) {
            p.update();
          }
          _confetti.removeWhere((p) => p.y > 1.2 || p.opacity <= 0.0);

          for (var p in _splashParticles) {
            p.update();
          }
          _splashParticles.removeWhere((p) => p.opacity <= 0.0);

          for (var r in _splashRipples) {
            r.update();
          }
          _splashRipples.removeWhere((r) => r.opacity <= 0.0);
        });
      }
    });

    if (widget.progress >= 1.0) {
      _triggerConfetti();
    }

    if (widget.isNewGoal) {
      _startLaunchAnimation();
    }
  }

  void _startLaunchAnimation() {
    _splashTriggered = false;
    _launchController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );

    _launchController!.addListener(() {
      final t = _launchController!.value;
      if (t >= 0.5 && !_splashTriggered) {
        _triggerSplash();
      }
      setState(() {});
    });

    _launchController!.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        widget.onLaunchAnimationComplete?.call();
      }
    });

    _launchController!.forward();
  }

  @override
  void didUpdateWidget(covariant NauticalSavingsProgress oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.progress >= 1.0 && !_confettiTriggered) {
      _triggerConfetti();
    } else if (widget.progress < 1.0) {
      _confettiTriggered = false;
    }

    if (widget.isNewGoal && !oldWidget.isNewGoal && _launchController == null) {
      _startLaunchAnimation();
    }
  }

  void _triggerSplash() {
    _splashTriggered = true;
    final random = math.Random();
    
    final w = _lastWidth;
    const boatWidth = 24.0;
    final xBoat = widget.progress * (w - boatWidth) + (boatWidth / 2);
    final yBase = 56.0 * 0.5;
    final wavePhase = _waveController.value * 2 * math.pi;
    const a2 = 4.5;
    final k2 = 3 * math.pi / w;
    final yBoat = yBase + a2 * math.cos(xBoat * k2 - wavePhase);

    // Create ripples
    _splashRipples.add(SplashRipple(centerX: xBoat, centerY: yBoat));
    _splashRipples.add(SplashRipple(centerX: xBoat, centerY: yBoat, radius: 8.0));

    // Create particles shooting up/left/right
    for (int i = 0; i < 22; i++) {
      final isLeft = random.nextBool();
      final speedX = (random.nextDouble() * 3.5 + 1.0) * (isLeft ? -1.0 : 1.0);
      final speedY = -random.nextDouble() * 4.0 - 1.5;
      _splashParticles.add(SplashParticle(
        x: xBoat,
        y: yBoat,
        vx: speedX,
        vy: speedY,
        size: random.nextDouble() * 3.0 + 1.5,
        color: const Color(0xFF2A6767).withValues(alpha: 0.7),
      ));
    }
  }

  void _triggerConfetti() {
    _confettiTriggered = true;
    final random = math.Random();
    _confetti.clear();
    for (int i = 0; i < 45; i++) {
      _confetti.add(ConfettiParticle(
        x: random.nextDouble(),
        y: random.nextDouble() * 0.4,
        color: HSVColor.fromAHSV(
          1.0,
          random.nextDouble() * 360,
          0.8,
          0.9,
        ).toColor(),
        size: random.nextDouble() * 5 + 3,
        speedX: (random.nextDouble() - 0.5) * 6,
        speedY: -random.nextDouble() * 6 - 2,
      ));
    }
    setState(() {});
  }

  @override
  void dispose() {
    _waveController.dispose();
    _launchController?.dispose();
    super.dispose();
  }

  // Returns the accent color set based on progress range
  static _ProgressTheme _themeFor(double progress) {
    if (progress >= 1.0) {
      return _ProgressTheme(
        accent: const Color(0xFFFFB300),       // gold
        accentLight: const Color(0xFFFFF3CD),
        wave1: const Color(0xFFFFB300),
        wave2: const Color(0xFFFFD54F),
        bgStart: const Color(0xFFFFFDE7),
        bgEnd: const Color(0xFFFFF9C4),
        label: '100%',
      );
    } else if (progress >= 0.70) {
      return _ProgressTheme(
        accent: const Color(0xFF2A6767),       // teal — almost there
        accentLight: const Color(0xFFE0F4F4),
        wave1: const Color(0xFF2A6767),
        wave2: const Color(0xFF95D1D1),
        bgStart: const Color(0xFFEEF9F9),
        bgEnd: Colors.white,
        label: '${(progress * 100).toStringAsFixed(0)}%',
      );
    } else if (progress >= 0.30) {
      return _ProgressTheme(
        accent: const Color(0xFFF59E0B),       // amber — in progress
        accentLight: const Color(0xFFFEF3C7),
        wave1: const Color(0xFFF59E0B),
        wave2: const Color(0xFFFCD34D),
        bgStart: const Color(0xFFFFFBEB),
        bgEnd: Colors.white,
        label: '${(progress * 100).toStringAsFixed(0)}%',
      );
    } else {
      return _ProgressTheme(
        accent: const Color(0xFF9C3F59),       // pink — just started
        accentLight: const Color(0xFFFFE8EF),
        wave1: const Color(0xFF9C3F59),
        wave2: const Color(0xFFFF8EAA),
        bgStart: const Color(0xFFFFF0F4),
        bgEnd: Colors.white,
        label: '${(progress * 100).toStringAsFixed(0)}%',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        final innerW = w - 32;
        _lastWidth = innerW;
        const canvasHeight = 60.0;
        final wavePhase = _waveController.value * 2 * math.pi;

        const boatWidth = 24.0;
        final xBoat = widget.progress * (innerW - boatWidth) + (boatWidth / 2);

        final yBase = canvasHeight * 0.5;
        const a2 = 4.5;
        final k2 = 3 * math.pi / innerW;

        final yBoat = yBase + a2 * math.cos(xBoat * k2 - wavePhase);
        final slope = -a2 * k2 * math.sin(xBoat * k2 - wavePhase);
        final angle = math.atan(slope);

        double displayYBoat = yBoat;
        double displayAngle = angle;

        if (widget.isNewGoal && _launchController != null) {
          final t = _launchController!.value;
          if (t < 0.5) {
            final val = t / 0.5;
            final easeVal = val * val;
            displayYBoat = -120.0 * (1.0 - easeVal) + yBoat;
            displayAngle = 0.0;
          } else {
            final val = (t - 0.5) / 0.5;
            final bounceOffset = -22.0 * math.sin(val * math.pi * 2) * (1.0 - val);
            displayYBoat = yBoat + bounceOffset;
            displayAngle = angle * val;
          }
        }

        final theme = _themeFor(widget.progress);

        // Days remaining
        final daysLeft = widget.targetDate.difference(DateTime.now()).inDays.clamp(0, 9999);
        final remaining = (widget.targetAmount - widget.savedAmount).clamp(0.0, double.infinity);
        final pctInt = (widget.progress * 100).clamp(0, 100).toStringAsFixed(0);

        return Container(
          margin: const EdgeInsets.only(bottom: 14),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [theme.bgStart, theme.bgEnd],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: const Color(0xFFF0E9D3), width: 1.2),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF536164).withValues(alpha: 0.06),
                blurRadius: 16,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Header: name + delete + % badge ─────────────────────────
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(7),
                    decoration: BoxDecoration(
                      color: theme.accent.withAlpha(20),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      MingCuteIcons.mgc_anchor_line,
                      size: 16,
                      color: theme.accent,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      widget.goalName,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                        color: theme.accent,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                  if (widget.progress < 1.0 && widget.onDeletePressed != null) ...[
                    GestureDetector(
                      onTap: widget.onDeletePressed,
                      child: Icon(
                        MingCuteIcons.mgc_delete_2_line,
                        size: 16,
                        color: theme.accent.withAlpha(140),
                      ),
                    ),
                    const SizedBox(width: 8),
                  ],
                  // Progress badge
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: theme.accent,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      widget.progress >= 1.0 ? '🏁 100%' : '$pctInt%',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.3,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // ── Wave canvas + boat ────────────────────────────────────
              Stack(
                clipBehavior: Clip.none,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      height: canvasHeight,
                      width: double.infinity,
                      color: theme.accent.withAlpha(15),
                      child: CustomPaint(
                        painter: WavePainter(
                          progress: widget.progress,
                          wavePhase: wavePhase,
                          waveColor1: theme.wave1.withAlpha(50),
                          waveColor2: theme.wave2.withAlpha(90),
                        ),
                      ),
                    ),
                  ),
                  if (_splashParticles.isNotEmpty || _splashRipples.isNotEmpty)
                    Positioned.fill(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: CustomPaint(
                          painter: SplashPainter(
                            particles: _splashParticles,
                            ripples: _splashRipples,
                          ),
                        ),
                      ),
                    ),
                  Positioned(
                    left: xBoat - (boatWidth / 2),
                    top: displayYBoat - 16,
                    child: Transform.rotate(
                      angle: displayAngle,
                      child: Icon(
                        MingCuteIcons.mgc_sailboat_fill,
                        size: boatWidth,
                        color: theme.accent,
                      ),
                    ),
                  ),
                  if (_confetti.isNotEmpty)
                    Positioned.fill(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: CustomPaint(
                          painter: ConfettiPainter(particles: _confetti),
                        ),
                      ),
                    ),
                ],
              ),

              const SizedBox(height: 14),

              // ── 3-stat row ─────────────────────────────────────────
              IntrinsicHeight(
                child: Row(
                  children: [
                    _buildStat(
                      icon: MingCuteIcons.mgc_coin_2_line,
                      label: 'Ahorrado',
                      value: 'Bs. ${widget.savedAmount.toStringAsFixed(0)}',
                      accent: theme.accent,
                    ),
                    VerticalDivider(color: theme.accent.withAlpha(30), width: 24, thickness: 1),
                    _buildStat(
                      icon: MingCuteIcons.mgc_target_line,
                      label: 'Restante',
                      value: 'Bs. ${remaining.toStringAsFixed(0)}',
                      accent: theme.accent,
                    ),
                    VerticalDivider(color: theme.accent.withAlpha(30), width: 24, thickness: 1),
                    _buildStat(
                      icon: MingCuteIcons.mgc_calendar_line,
                      label: 'Faltan',
                      value: widget.progress >= 1.0 ? '¡Listo!' : '$daysLeft d',
                      accent: theme.accent,
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 14),

              // ── Bottom action row ───────────────────────────────────
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Icon(MingCuteIcons.mgc_calendar_time_add_line, size: 13, color: theme.accent.withAlpha(160)),
                      const SizedBox(width: 5),
                      Text(
                        _formatTargetDate(widget.targetDate),
                        style: TextStyle(
                          fontSize: 11,
                          color: theme.accent.withAlpha(160),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  if (widget.progress >= 1.0)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      decoration: BoxDecoration(
                        color: theme.accent.withAlpha(20),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(MingCuteIcons.mgc_flag_3_fill, size: 14, color: theme.accent),
                          const SizedBox(width: 6),
                          Text(
                            'Completada',
                            style: TextStyle(
                              fontSize: 11,
                              color: theme.accent,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    GestureDetector(
                      onTap: widget.onAllocatePressed,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
                        decoration: BoxDecoration(
                          color: theme.accent,
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: [
                            BoxShadow(
                              color: theme.accent.withAlpha(80),
                              blurRadius: 8,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.add_rounded, size: 16, color: Colors.white),
                            const SizedBox(width: 5),
                            const Text(
                              'Asignar fondos',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  // Helper: stat column
  Widget _buildStat({required IconData icon, required String label, required String value, required Color accent}) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 11, color: accent.withAlpha(160)),
              const SizedBox(width: 4),
              Text(label, style: TextStyle(fontSize: 10, color: accent.withAlpha(160), fontWeight: FontWeight.w600)),
            ],
          ),
          const SizedBox(height: 3),
          Text(value, style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: accent)),
        ],
      ),
    );
  }

  // Helper: readable date format
  static String _formatTargetDate(DateTime date) {
    const months = ['Ene','Feb','Mar','Abr','May','Jun','Jul','Ago','Sep','Oct','Nov','Dic'];
    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }
}

class WavePainter extends CustomPainter {
  final double progress;
  final double wavePhase;
  final Color waveColor1;
  final Color waveColor2;

  WavePainter({
    required this.progress,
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
    const a1 = 5.5;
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
  bool shouldRepaint(covariant WavePainter oldDelegate) {
    return oldDelegate.progress != progress || oldDelegate.wavePhase != wavePhase;
  }
}

class ConfettiParticle {
  double x;
  double y;
  final Color color;
  final double size;
  double speedX;
  double speedY;
  double opacity = 1.0;

  ConfettiParticle({
    required this.x,
    required this.y,
    required this.color,
    required this.size,
    required this.speedX,
    required this.speedY,
  });

  void update() {
    x += speedX * 0.005;
    y += speedY * 0.005;
    speedY += 0.15;
    opacity -= 0.015;
  }
}

class ConfettiPainter extends CustomPainter {
  final List<ConfettiParticle> particles;

  ConfettiPainter({required this.particles});

  @override
  void paint(Canvas canvas, Size size) {
    for (var p in particles) {
      if (p.opacity <= 0) continue;
      final paint = Paint()
        ..color = p.color.withValues(alpha: p.opacity.clamp(0.0, 1.0))
        ..style = PaintingStyle.fill;
      canvas.drawCircle(Offset(p.x * size.width, p.y * size.height), p.size, paint);
    }
  }

  @override
  bool shouldRepaint(covariant ConfettiPainter oldDelegate) => true;
}

class SplashParticle {
  double x;
  double y;
  double vx;
  double vy;
  double size;
  double opacity = 1.0;
  final Color color;

  SplashParticle({
    required this.x,
    required this.y,
    required this.vx,
    required this.vy,
    required this.size,
    required this.color,
  });

  void update() {
    x += vx;
    y += vy;
    vy += 0.25; // gravity
    opacity = (opacity - 0.02).clamp(0.0, 1.0);
  }
}

class SplashRipple {
  final double centerX;
  final double centerY;
  double radius;
  final double maxRadius = 35.0;
  double opacity = 1.0;

  SplashRipple({
    required this.centerX,
    required this.centerY,
    this.radius = 2.0,
  });

  void update() {
    radius += 1.5;
    opacity = (1.0 - (radius / maxRadius)).clamp(0.0, 1.0);
  }
}

class SplashPainter extends CustomPainter {
  final List<SplashParticle> particles;
  final List<SplashRipple> ripples;

  SplashPainter({required this.particles, required this.ripples});

  @override
  void paint(Canvas canvas, Size size) {
    for (var r in ripples) {
      if (r.opacity <= 0) continue;
      final paint = Paint()
        ..color = const Color(0xFF2A6767).withValues(alpha: (r.opacity * 0.4).clamp(0.0, 1.0))
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0;
      
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(r.centerX, r.centerY),
          width: r.radius * 2.0,
          height: r.radius * 0.8,
        ),
        paint,
      );
    }

    for (var p in particles) {
      if (p.opacity <= 0) continue;
      final paint = Paint()
        ..color = p.color.withValues(alpha: p.opacity.clamp(0.0, 1.0))
        ..style = PaintingStyle.fill;
      canvas.drawCircle(Offset(p.x, p.y), p.size, paint);
    }
  }

  @override
  bool shouldRepaint(covariant SplashPainter oldDelegate) => true;
}
