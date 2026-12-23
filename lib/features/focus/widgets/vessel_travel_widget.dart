import 'dart:math';
import 'package:flutter/material.dart';
import 'package:vessel_app/features/focus/viewmodel/focus_vm.dart';
import 'package:vessel_app/shared/ui/faro_tokens.dart';

/// Nautical vignette for the Focus (Concentración) module, painted with the
/// Faro Pastel tokens from `design/system.md`.
///
/// Renders an animated landscape with dynamic waves, clouds, dock/island
/// scenery and a sailboat responding to pomodoro phases and sinking states.
/// When `MediaQuery.disableAnimations` is true the ticker stops and the scene
/// renders a static frame instead.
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
  bool? _reduceMotion;

  @override
  void initState() {
    super.initState();
    _tickerController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 10),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (_reduceMotion == reduceMotion) return;
    _reduceMotion = reduceMotion;
    if (reduceMotion) {
      _tickerController.stop();
    } else if (!_tickerController.isAnimating) {
      _tickerController.repeat();
    }
  }

  @override
  void dispose() {
    _tickerController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = _reduceMotion ?? false;

    return Semantics(
      image: true,
      label: 'Ilustración de la travesía del velero',
      child: ExcludeSemantics(
        child: ClipRRect(
          borderRadius: BorderRadius.circular(FaroRadii.squircle),
          child: AnimatedBuilder(
            animation: _tickerController,
            builder: (context, child) {
              return CustomPaint(
                painter: VesselTravelPainter(
                  phase: widget.phase,
                  isPaused: widget.isPaused,
                  isSinking: widget.isSinking,
                  sinkingProgress: widget.sinkingProgress,
                  animationValue: reduceMotion ? 0.0 : _tickerController.value,
                ),
              );
            },
          ),
        ),
      ),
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

    // 1. Sky gradient built from the Faro Pastel palette.
    final List<Color> gradientColors;
    if (isSinking) {
      gradientColors = <Color>[
        FaroColors.purpleDeepest,
        FaroColors.ink,
      ];
    } else if (phase == FocusPhase.rest) {
      gradientColors = <Color>[
        FaroColors.mint.withValues(alpha: 0.55),
        FaroColors.surface,
      ];
    } else {
      gradientColors = <Color>[
        FaroColors.lavender.withValues(alpha: 0.60),
        FaroColors.surface,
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

    // 2. Parallax ambient clouds.
    final cloudPaint = Paint()
      ..color = FaroColors.paper.withValues(alpha: isSinking ? 0.20 : 0.80);

    final cx1 =
        (animationValue * size.width * 0.8) % (size.width + 140) - 70;
    final cy1 = size.height * 0.18;
    _drawCloud(canvas, cx1, cy1, 0.75, cloudPaint);

    final cx2 = (animationValue * size.width * 1.2 + size.width * 0.5) %
            (size.width + 140) -
        70;
    final cy2 = size.height * 0.32;
    _drawCloud(canvas, cx2, cy2, 0.55, cloudPaint);

    // 3. Static / scenic elements.
    if (phase == FocusPhase.idle && !isSinking) {
      _drawDock(canvas, size, waveBaseHeight);
    }

    if (phase == FocusPhase.rest && !isSinking) {
      _drawIsland(canvas, size, waveBaseHeight);
    }

    // 4. Wave offsets & dynamic flow.
    double speedFactor = 0.6;
    if (isSinking) {
      speedFactor = 2.8;
    } else if (phase == FocusPhase.study && !isPaused) {
      speedFactor = 1.8;
    }

    final waveTime = animationValue * speedFactor * 2 * pi;
    final bgWaveOffset = waveTime;
    final fgWaveOffset = waveTime * 1.4 + pi / 4;

    // Background wave.
    final bgWavePaint = Paint()
      ..color = (isSinking
              ? FaroColors.purpleDeepest
              : FaroColors.lavenderStream)
          .withValues(alpha: isSinking ? 0.55 : 0.70)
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

    // Foam crest accent.
    final foamPaint = Paint()
      ..color = FaroColors.paper.withValues(alpha: isSinking ? 0.20 : 0.55)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    final foamPath = Path();
    foamPath.moveTo(0, bgWaveBase + sin(bgWaveOffset) * 5);
    for (double x = 0; x <= size.width; x += 4) {
      foamPath.lineTo(x, bgWaveBase + sin(x * 0.022 + bgWaveOffset) * 5);
    }
    canvas.drawPath(foamPath, foamPaint);

    // Foreground deep wave.
    final fgWavePaint = Paint()
      ..color = isSinking
          ? FaroColors.ink
          : (phase == FocusPhase.rest
              ? FaroColors.purpleDeep
              : FaroColors.purple)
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

    // 5. Sailboat.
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

    final sailsRaised = (phase == FocusPhase.study && !isPaused) ||
        (phase == FocusPhase.rest && !isSinking);

    canvas.save();
    canvas.translate(centerX, boatY - 4);
    canvas.rotate(tiltAngle + sinkingTilt);

    // Mast.
    final mastPaint = Paint()
      ..color = FaroColors.ink
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(const Offset(0, 1), const Offset(0, -36), mastPaint);

    // Sails.
    if (sailsRaised) {
      final mainSailPaint = Paint()
        ..color = FaroColors.butter
        ..style = PaintingStyle.fill;
      final jibSailPaint = Paint()
        ..color = FaroColors.paper
        ..style = PaintingStyle.fill;
      final sailOutline = Paint()
        ..color = FaroColors.purpleDeep.withValues(alpha: 0.45)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0;

      final mainSail = Path()
        ..moveTo(0, -33)
        ..lineTo(-18, -8)
        ..lineTo(0, -8)
        ..close();
      canvas.drawPath(mainSail, mainSailPaint);
      canvas.drawPath(mainSail, sailOutline);

      final jibSail = Path()
        ..moveTo(0, -30)
        ..lineTo(14, -10)
        ..lineTo(0, -10)
        ..close();
      canvas.drawPath(jibSail, jibSailPaint);
      canvas.drawPath(jibSail, sailOutline);
    } else {
      final foldedSailPaint = Paint()
        ..color = FaroColors.paper.withValues(alpha: 0.85)
        ..style = PaintingStyle.fill;
      final foldedSailOutline = Paint()
        ..color = FaroColors.purpleDeep.withValues(alpha: 0.45)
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

    // Flag / pennant.
    final flagPaint = Paint()
      ..color = FaroColors.pink
      ..style = PaintingStyle.fill;
    final flagPath = Path()
      ..moveTo(0, -36)
      ..lineTo(7, -33)
      ..lineTo(0, -30)
      ..close();
    canvas.drawPath(flagPath, flagPaint);

    // Hull.
    final hullPaint = Paint()
      ..color = FaroColors.orange
      ..style = PaintingStyle.fill;
    final hullOutline = Paint()
      ..color = FaroColors.peach.withValues(alpha: 0.85)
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

    // Waterline accent.
    final waterlinePaint = Paint()
      ..color = FaroColors.orangeDeep.withValues(alpha: 0.90)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;
    canvas.drawLine(const Offset(-18, 1), const Offset(18, 1), waterlinePaint);

    canvas.restore();

    // 6. Storm rain and lightning in the sinking state.
    if (isSinking) {
      final rainPaint = Paint()
        ..color = FaroColors.purpleTint.withValues(alpha: 0.42)
        ..strokeWidth = 1.2;
      final rand = Random(42);
      for (int i = 0; i < 35; i++) {
        final rx =
            (rand.nextDouble() * size.width + animationValue * 260) % size.width;
        final ry = rand.nextDouble() * size.height;
        canvas.drawLine(Offset(rx, ry), Offset(rx - 8, ry + 18), rainPaint);
      }

      final flash = sin(animationValue * 35 * pi);
      if (flash > 0.85) {
        final lightningPaint = Paint()
          ..color = FaroColors.pink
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

        final flashPaint = Paint()
          ..color = FaroColors.paper.withValues(alpha: 0.18);
        canvas.drawRect(Offset.zero & size, flashPaint);
      }
    }
  }

  void _drawDock(Canvas canvas, Size size, double waveBaseHeight) {
    final dockPaint = Paint()..color = FaroColors.butter;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(10, waveBaseHeight - 24, 45, 6),
        const Radius.circular(2),
      ),
      dockPaint,
    );
    final postPaint = Paint()..color = FaroColors.apricot;
    canvas.drawRect(
      Rect.fromLTWH(20, waveBaseHeight - 19, 5, 28),
      postPaint,
    );
    canvas.drawRect(
      Rect.fromLTWH(42, waveBaseHeight - 19, 5, 28),
      postPaint,
    );

    final cleatPaint = Paint()..color = FaroColors.orangeDeep;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(34, waveBaseHeight - 28, 8, 4),
        const Radius.circular(1.5),
      ),
      cleatPaint,
    );
  }

  void _drawIsland(Canvas canvas, Size size, double waveBaseHeight) {
    final sandPaint = Paint()..color = FaroColors.apricot;
    final sandBorder = Paint()
      ..color = FaroColors.butter
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;
    final islandRect =
        Rect.fromLTWH(size.width - 85, waveBaseHeight - 14, 115, 45);
    canvas.drawOval(islandRect, sandPaint);
    canvas.drawOval(islandRect, sandBorder);

    final trunkPaint = Paint()
      ..color = FaroColors.faceInk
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

    final leafPaint = Paint()..color = FaroColors.mintDeep;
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

    final chestPaint = Paint()..color = FaroColors.butter;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(size.width - 32, waveBaseHeight - 10, 15, 11),
        const Radius.circular(2),
      ),
      chestPaint,
    );
    final lockPaint = Paint()..color = FaroColors.paper;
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
