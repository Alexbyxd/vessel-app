import 'dart:math';
import 'package:flutter/material.dart';
import 'package:vessel_app/features/focus/viewmodel/focus_vm.dart';

/// Luxury Vessel Travel Widget for the Focus (Concentración) module.
/// Renders an animated nautical landscape with dynamic waves, clouds, dock/island scenery,
/// and a luxury sailboat responding to pomodoro phases and sinking states.
class VesselTravelWidget extends StatefulWidget {
  final FocusPhase phase;
  final bool isPaused;
  final bool isSinking;
  final double sinkingProgress;

  const VesselTravelWidget({
    super.key,
    required this.phase,
    required this.isPaused,
    required this.isSinking,
    required this.sinkingProgress,
  });

  @override
  State<VesselTravelWidget> createState() => _VesselTravelWidgetState();
}

class _VesselTravelWidgetState extends State<VesselTravelWidget>
    with SingleTickerProviderStateMixin {
  late AnimationController _tickerController;

  @override
  void initState() {
    super.initState();
    _tickerController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 10),
    )..repeat();
  }

  @override
  void dispose() {
    _tickerController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _tickerController,
      builder: (context, child) {
        return ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: CustomPaint(
            painter: VesselTravelPainter(
              phase: widget.phase,
              isPaused: widget.isPaused,
              isSinking: widget.isSinking,
              sinkingProgress: widget.sinkingProgress,
              animationValue: _tickerController.value,
            ),
          ),
        );
      },
    );
  }
}

class VesselTravelPainter extends CustomPainter {
  final FocusPhase phase;
  final bool isPaused;
  final bool isSinking;
  final double sinkingProgress;
  final double animationValue;

  VesselTravelPainter({
    required this.phase,
    required this.isPaused,
    required this.isSinking,
    required this.sinkingProgress,
    required this.animationValue,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final double waveBaseHeight = size.height * 0.72;

    // 1. Draw Sky Gradient
    final List<Color> gradientColors;
    if (isSinking) {
      gradientColors = [
        const Color(0xFF381C24),
        const Color(0xFF1E1D1F),
      ];
    } else if (phase == FocusPhase.rest) {
      gradientColors = [
        const Color(0xFFF9EFEB),
        const Color(0xFFFCFBF7),
      ];
    } else {
      gradientColors = [
        const Color(0xFFE5F1F1),
        const Color(0xFFFCFBF7),
      ];
    }

    final skyGradient = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: gradientColors,
    );
    final skyPaint = Paint()
      ..shader = skyGradient.createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, skyPaint);

    // 2. Draw Parallax Ambient Clouds
    final cloudPaint = Paint()
      ..color = const Color(0xFFFFFFFF).withValues(alpha: isSinking ? 0.20 : 0.80);

    final cx1 =
        (animationValue * size.width * 0.8) % (size.width + 140) - 70;
    final cy1 = size.height * 0.18;
    _drawCloud(canvas, cx1, cy1, 0.75, cloudPaint);

    final cx2 =
        (animationValue * size.width * 1.2 + size.width * 0.5) %
            (size.width + 140) -
        70;
    final cy2 = size.height * 0.32;
    _drawCloud(canvas, cx2, cy2, 0.55, cloudPaint);

    // 3. Draw Static / Scenic Elements
    if (phase == FocusPhase.idle && !isSinking) {
      _drawDock(canvas, size, waveBaseHeight);
    }

    if (phase == FocusPhase.rest && !isSinking) {
      _drawIsland(canvas, size, waveBaseHeight);
    }

    // 4. Calculate Wave Offsets & Dynamic Flow
    double speedFactor = 0.6;
    if (isSinking) {
      speedFactor = 2.8;
    } else if (phase == FocusPhase.study && !isPaused) {
      speedFactor = 1.8;
    }

    final waveTime = animationValue * speedFactor * 2 * pi;
    final bgWaveOffset = waveTime;
    final fgWaveOffset = waveTime * 1.4 + pi / 4;

    // Draw Background Wave
    final bgWavePaint = Paint()
      ..color = const Color(0xFF2A6767).withValues(alpha: 0.35)
      ..style = PaintingStyle.fill;
    final bgPath = Path();
    bgPath.moveTo(0, size.height);
    final bgWaveBase = waveBaseHeight - 7;
    bgPath.lineTo(0, bgWaveBase + sin(bgWaveOffset) * 5);
    for (double x = 0; x <= size.width; x += 4) {
      bgPath.lineTo(x, bgWaveBase + sin(x * 0.022 + bgWaveOffset) * 5);
    }
    bgPath.lineTo(size.width, size.height);
    bgPath.close();
    canvas.drawPath(bgPath, bgWavePaint);

    // Draw Wave Foam Crest Accent
    final foamPaint = Paint()
      ..color = const Color(0xFFF0E9D3).withValues(alpha: isSinking ? 0.2 : 0.45)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    final foamPath = Path();
    foamPath.moveTo(0, bgWaveBase + sin(bgWaveOffset) * 5);
    for (double x = 0; x <= size.width; x += 4) {
      foamPath.lineTo(x, bgWaveBase + sin(x * 0.022 + bgWaveOffset) * 5);
    }
    canvas.drawPath(foamPath, foamPaint);

    // Draw Foreground Deep Wave
    final fgWavePaint = Paint()
      ..color = const Color(0xFF2A6767)
      ..style = PaintingStyle.fill;
    final fgPath = Path();
    fgPath.moveTo(0, size.height);
    fgPath.lineTo(0, waveBaseHeight + sin(fgWaveOffset) * 6);
    for (double x = 0; x <= size.width; x += 4) {
      fgPath.lineTo(x, waveBaseHeight + sin(x * 0.022 + fgWaveOffset) * 6);
    }
    fgPath.lineTo(size.width, size.height);
    fgPath.close();
    canvas.drawPath(fgPath, fgWavePaint);

    // 5. Draw Sailboat
    double bobSpeed = 1.0;
    double bobAmp = 3.0;
    if (isSinking) {
      bobSpeed = 2.2;
      bobAmp = 1.5;
    } else if (phase == FocusPhase.study && !isPaused) {
      bobSpeed = 1.6;
      bobAmp = 4.2;
    }

    final bobbingY = sin(animationValue * bobSpeed * 2 * pi) * bobAmp;
    final tiltAngle = sin(animationValue * bobSpeed * 2 * pi) *
        (phase == FocusPhase.study && !isPaused ? 0.08 : 0.03);

    final sinkingY = isSinking ? sinkingProgress * 55.0 : 0.0;
    final sinkingTilt = isSinking ? -sinkingProgress * 0.75 : 0.0;

    final centerX = size.width / 2;
    final waveAtCenter =
        waveBaseHeight + sin(centerX * 0.022 + fgWaveOffset) * 6;
    final boatY = waveAtCenter + bobbingY + sinkingY;

    final sailsRaised =
        (phase == FocusPhase.study && !isPaused) ||
        (phase == FocusPhase.rest && !isSinking);

    canvas.save();
    canvas.translate(centerX, boatY - 4);
    canvas.rotate(tiltAngle + sinkingTilt);

    // Mast
    final mastPaint = Paint()
      ..color = const Color(0xFF536164)
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(const Offset(0, 1), const Offset(0, -36), mastPaint);

    // Sails
    if (sailsRaised) {
      final sailPaint = Paint()
        ..color = const Color(0xFFFFFFFF)
        ..style = PaintingStyle.fill;
      final sailOutline = Paint()
        ..color = const Color(0xFF536164).withValues(alpha: 0.5)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0;

      // Main sail (left)
      final mainSail = Path()
        ..moveTo(0, -33)
        ..lineTo(-18, -8)
        ..lineTo(0, -8)
        ..close();
      canvas.drawPath(mainSail, sailPaint);
      canvas.drawPath(mainSail, sailOutline);

      // Jib sail (right)
      final jibSail = Path()
        ..moveTo(0, -30)
        ..lineTo(14, -10)
        ..lineTo(0, -10)
        ..close();
      canvas.drawPath(jibSail, sailPaint);
      canvas.drawPath(jibSail, sailOutline);
    } else {
      // Folded sails on boom
      final foldedSailPaint = Paint()
        ..color = const Color(0xFFFFFFFF).withValues(alpha: 0.85)
        ..style = PaintingStyle.fill;
      final foldedSailOutline = Paint()
        ..color = const Color(0xFF536164).withValues(alpha: 0.5)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0;
      final foldedSail = Path()
        ..moveTo(-15, -6)
        ..lineTo(2, -6)
        ..lineTo(0, -2)
        ..lineTo(-13, -2)
        ..close();
      canvas.drawPath(foldedSail, foldedSailPaint);
      canvas.drawPath(foldedSail, foldedSailOutline);
    }

    // Flag / Pennant
    final flagPaint = Paint()
      ..color = const Color(0xFF9C3F59)
      ..style = PaintingStyle.fill;
    final flagPath = Path()
      ..moveTo(0, -36)
      ..lineTo(7, -33)
      ..lineTo(0, -30)
      ..close();
    canvas.drawPath(flagPath, flagPaint);

    // Hull (Primary Berry Wine #9C3F59 with subtle hairline detail)
    final hullPaint = Paint()
      ..color = const Color(0xFF9C3F59)
      ..style = PaintingStyle.fill;
    final hullOutline = Paint()
      ..color = const Color(0xFFF0E9D3).withValues(alpha: 0.8)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    final hullPath = Path()
      ..moveTo(-22, -2)
      ..lineTo(22, -2)
      ..lineTo(16, 8)
      ..lineTo(-16, 8)
      ..close();
    canvas.drawPath(hullPath, hullPaint);
    canvas.drawPath(hullPath, hullOutline);

    // Keel / Waterline accent
    final waterlinePaint = Paint()
      ..color = const Color(0xFFF0E9D3).withValues(alpha: 0.6)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;
    canvas.drawLine(const Offset(-18, 1), const Offset(18, 1), waterlinePaint);

    canvas.restore();

    // 6. Draw Storm Rain and Lightning Overlay in Sinking State
    if (isSinking) {
      final rainPaint = Paint()
        ..color = Colors.white.withValues(alpha: 0.35)
        ..strokeWidth = 1.2;
      final rand = Random(42);
      for (int i = 0; i < 35; i++) {
        final rx =
            (rand.nextDouble() * size.width + animationValue * 260) % size.width;
        final ry = rand.nextDouble() * size.height;
        canvas.drawLine(Offset(rx, ry), Offset(rx - 8, ry + 18), rainPaint);
      }

      // Lightning strike based on animationValue
      final flash = sin(animationValue * 35 * pi);
      if (flash > 0.85) {
        final lightningPaint = Paint()
          ..color = const Color(0xFFFFF176)
          ..strokeWidth = 2.5
          ..strokeCap = StrokeCap.round
          ..style = PaintingStyle.stroke;

        final lPath = Path()
          ..moveTo(size.width * 0.65, 0)
          ..lineTo(size.width * 0.58, size.height * 0.25)
          ..lineTo(size.width * 0.64, size.height * 0.23)
          ..lineTo(size.width * 0.54, size.height * 0.55)
          ..lineTo(size.width * 0.60, size.height * 0.53)
          ..lineTo(size.width * 0.49, size.height * 0.78);
        canvas.drawPath(lPath, lightningPaint);

        // Flash screen overlay
        final flashPaint = Paint()
          ..color = Colors.white.withValues(alpha: 0.18);
        canvas.drawRect(Offset.zero & size, flashPaint);
      }
    }
  }

  void _drawDock(Canvas canvas, Size size, double waveBaseHeight) {
    // Dock wood
    final dockPaint = Paint()..color = const Color(0xFF8D6E63);
    // Platform
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(10, waveBaseHeight - 24, 45, 6),
        const Radius.circular(2),
      ),
      dockPaint,
    );
    // Post left
    canvas.drawRect(
      Rect.fromLTWH(20, waveBaseHeight - 19, 5, 28),
      dockPaint,
    );
    // Post right
    canvas.drawRect(
      Rect.fromLTWH(42, waveBaseHeight - 19, 5, 28),
      dockPaint,
    );

    // Cleat / bollard
    final cleatPaint = Paint()..color = const Color(0xFF536164);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(34, waveBaseHeight - 28, 8, 4),
        const Radius.circular(1.5),
      ),
      cleatPaint,
    );
  }

  void _drawIsland(Canvas canvas, Size size, double waveBaseHeight) {
    // Sand mound
    final sandPaint = Paint()..color = const Color(0xFFF0E9D3);
    final sandBorder = Paint()
      ..color = const Color(0xFFD9C693)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;
    final islandRect =
        Rect.fromLTWH(size.width - 85, waveBaseHeight - 14, 115, 45);
    canvas.drawOval(islandRect, sandPaint);
    canvas.drawOval(islandRect, sandBorder);

    // Palm trunk
    final trunkPaint = Paint()
      ..color = const Color(0xFF8D6E63)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.5
      ..strokeCap = StrokeCap.round;
    final trunkPath = Path()
      ..moveTo(size.width - 50, waveBaseHeight - 6)
      ..quadraticBezierTo(
        size.width - 44,
        waveBaseHeight - 22,
        size.width - 54,
        waveBaseHeight - 38,
      );
    canvas.drawPath(trunkPath, trunkPaint);

    // Palm leaves
    final leafPaint = Paint()..color = const Color(0xFF2A6767);
    canvas.drawCircle(
      Offset(size.width - 54, waveBaseHeight - 38),
      8,
      leafPaint,
    );
    canvas.drawCircle(
      Offset(size.width - 64, waveBaseHeight - 38),
      6,
      leafPaint,
    );
    canvas.drawCircle(
      Offset(size.width - 45, waveBaseHeight - 35),
      6,
      leafPaint,
    );
    canvas.drawCircle(
      Offset(size.width - 54, waveBaseHeight - 46),
      6,
      leafPaint,
    );

    // Treasure chest
    final chestPaint = Paint()..color = const Color(0xFF9C3F59);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(size.width - 32, waveBaseHeight - 10, 15, 11),
        const Radius.circular(2),
      ),
      chestPaint,
    );
    final lockPaint = Paint()..color = const Color(0xFFF0E9D3);
    canvas.drawRect(
      Rect.fromLTWH(size.width - 26, waveBaseHeight - 7, 3, 4),
      lockPaint,
    );
  }

  void _drawCloud(
    Canvas canvas,
    double x,
    double y,
    double scale,
    Paint paint,
  ) {
    final path = Path();
    path.moveTo(x, y);
    path.cubicTo(
      x + 10 * scale,
      y - 15 * scale,
      x + 30 * scale,
      y - 15 * scale,
      x + 40 * scale,
      y,
    );
    path.cubicTo(
      x + 50 * scale,
      y - 25 * scale,
      x + 75 * scale,
      y - 20 * scale,
      x + 85 * scale,
      y,
    );
    path.cubicTo(
      x + 95 * scale,
      y - 10 * scale,
      x + 105 * scale,
      y - 5 * scale,
      x + 110 * scale,
      y,
    );
    path.lineTo(x, y);
    path.close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant VesselTravelPainter oldDelegate) {
    return oldDelegate.phase != phase ||
        oldDelegate.isPaused != isPaused ||
        oldDelegate.isSinking != isSinking ||
        oldDelegate.sinkingProgress != sinkingProgress ||
        oldDelegate.animationValue != animationValue;
  }
}
