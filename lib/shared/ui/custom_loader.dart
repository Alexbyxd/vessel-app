import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:vessel_app/shared/ui/tokens.dart';

/// Sam's "faro" loader: a rotating arc around a sweeping lighthouse beam.
class CustomLoader extends StatefulWidget {
  const CustomLoader({
    super.key,
    this.size = 120,
    this.semanticsLabel,
  });

  final double size;
  final String? semanticsLabel;

  @override
  State<CustomLoader> createState() => _CustomLoaderState();
}

class _CustomLoaderState extends State<CustomLoader>
    with TickerProviderStateMixin {
  late final AnimationController _arcController;
  late final AnimationController _beamController;
  bool? _reducedMotion;

  @override
  void initState() {
    super.initState();
    _arcController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );
    _beamController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2800),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduce = MediaQuery.disableAnimationsOf(context);
    if (_reducedMotion == reduce) return;
    _reducedMotion = reduce;
    if (reduce) {
      _arcController.stop();
      _beamController.stop();
    } else {
      if (!_arcController.isAnimating) _arcController.repeat();
      if (!_beamController.isAnimating) {
        _beamController.repeat(reverse: true);
      }
    }
  }

  @override
  void dispose() {
    _arcController.dispose();
    _beamController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.disableAnimationsOf(context);
    final label = widget.semanticsLabel ?? 'Cargando';

    return Semantics(
      label: label,
      child: SizedBox(
        width: widget.size,
        height: widget.size,
        child: AnimatedBuilder(
          animation: Listenable.merge(<Listenable>[
            _arcController,
            _beamController,
          ]),
          builder: (context, child) {
            final arcProgress = reduce ? 0.62 : _arcController.value;
            final beamProgress = reduce
                ? 0.5
                : Curves.easeInOut.transform(_beamController.value);
            final beamAngle =
                (beamProgress - 0.5) * 2 * (17 * math.pi / 180);
            return CustomPaint(
              painter: CustomLoaderPainter(
                arcProgress: arcProgress,
                beamAngle: beamAngle,
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Paints the rotating 270° arc, the subtle ring and the lighthouse beam wedge.
class CustomLoaderPainter extends CustomPainter {
  const CustomLoaderPainter({
    required this.arcProgress,
    required this.beamAngle,
    this.arcStartColor = AppColors.primary,
    this.arcEndColor = AppColors.primaryContainer,
    this.ringColor = AppColors.outlineVariant,
    this.beamColor = AppColors.primaryFixed,
    this.coreColor = AppColors.primaryFixedDim,
  });

  /// Rotation progress of the arc in the range `[0, 1]`.
  final double arcProgress;

  /// Sweep angle of the beam in radians (`0` points to the right).
  final double beamAngle;

  final Color arcStartColor;
  final Color arcEndColor;
  final Color ringColor;
  final Color beamColor;
  final Color coreColor;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final shortest = math.min(size.width, size.height);
    final stroke = shortest * 0.045;
    final ringRadius = (shortest - stroke) / 2 - shortest * 0.02;
    final rect = Rect.fromCircle(center: center, radius: ringRadius);

    // Subtle decorative ring in outlineVariant.
    canvas.drawCircle(
      center,
      ringRadius - stroke * 0.9,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1, shortest * 0.012)
        ..color = ringColor.withValues(alpha: 0.55),
    );

    // 270° rotating arc sweeping from primary to primaryContainer.
    const sweep = math.pi * 1.5;
    final startAngle = -math.pi / 2 + arcProgress * 2 * math.pi;
    canvas.drawArc(
      rect,
      startAngle,
      sweep,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round
        ..shader = SweepGradient(
          startAngle: startAngle,
          endAngle: startAngle + sweep,
          colors: <Color>[arcStartColor, arcEndColor],
        ).createShader(rect),
    );

    // Lighthouse beam wedge sweeping around the center.
    final beamLength = ringRadius * 0.64;
    const halfAngle = 0.30;
    final p1 = center +
        Offset(
              math.cos(beamAngle - halfAngle),
              math.sin(beamAngle - halfAngle),
            ) *
            beamLength;
    final p2 = center +
        Offset(
              math.cos(beamAngle + halfAngle),
              math.sin(beamAngle + halfAngle),
            ) *
            beamLength;
    final beamPath = Path()
      ..moveTo(center.dx, center.dy)
      ..lineTo(p1.dx, p1.dy)
      ..lineTo(p2.dx, p2.dy)
      ..close();
    canvas.drawPath(
      beamPath,
      Paint()
        ..shader = RadialGradient(
          colors: <Color>[
            beamColor.withValues(alpha: 0.95),
            beamColor.withValues(alpha: 0),
          ],
        ).createShader(Rect.fromCircle(center: center, radius: beamLength)),
    );

    // Small lamp core at the pivot.
    final coreRadius = shortest * 0.11;
    canvas.drawCircle(
      center,
      coreRadius,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[beamColor, coreColor],
        ).createShader(
          Rect.fromCircle(center: center, radius: coreRadius),
        ),
    );
  }

  @override
  bool shouldRepaint(covariant CustomLoaderPainter oldDelegate) {
    return oldDelegate.arcProgress != arcProgress ||
        oldDelegate.beamAngle != beamAngle ||
        oldDelegate.arcStartColor != arcStartColor ||
        oldDelegate.arcEndColor != arcEndColor ||
        oldDelegate.ringColor != ringColor ||
        oldDelegate.beamColor != beamColor ||
        oldDelegate.coreColor != coreColor;
  }
}
