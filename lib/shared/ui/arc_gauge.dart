import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:vessel_app/shared/ui/tokens.dart';

/// 270-degree arc gauge (135° → 405°) used for the harmony score.
///
/// On first build it animates 0 → [progress] over `AppMotion.standard.gauge`
/// with `AppMotion.standard.gaugeCurve`. With `MediaQuery.disableAnimations`
/// it paints the final value immediately.
class ArcGauge extends StatefulWidget {
  const ArcGauge({
    super.key,
    required this.progress,
    this.size = 152,
    this.strokeWidth = 15,
    this.color,
    this.trackColor,
    this.gradient,
    this.semanticsLabel,
    this.roundCaps = true,
    this.duration,
    this.curve,
  });

  static const Key painterKey = ValueKey<String>('ArcGauge.painter');
  static const Key semanticsKey = ValueKey<String>('ArcGauge.semantics');

  final double progress;
  final double size;
  final double strokeWidth;

  /// Defaults to `AppColors.primary`.
  final Color? color;

  /// Defaults to `onSurface` at 12 % alpha.
  final Color? trackColor;
  final Gradient? gradient;
  final String? semanticsLabel;
  final bool roundCaps;

  /// Defaults to `AppMotion.standard.gauge`; Faro callers pass `FaroMotion.ring`.
  final Duration? duration;

  /// Defaults to `AppMotion.standard.gaugeCurve`; Faro callers pass `FaroMotion.barsCurve`.
  final Curve? curve;

  @override
  State<ArcGauge> createState() => _ArcGaugeState();
}

class _ArcGaugeState extends State<ArcGauge>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late double _target;
  bool _reduceMotion = false;
  bool _hasCompleted = false;

  @override
  void initState() {
    super.initState();
    _target = widget.progress.clamp(0.0, 1.0);
    _controller = AnimationController(
      vsync: this,
      duration: widget.duration ?? AppMotion.standard.gauge,
    )..addStatusListener((status) {
        if (status == AnimationStatus.completed) {
          _hasCompleted = true;
        }
      });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (reduceMotion != _reduceMotion) {
      _reduceMotion = reduceMotion;
      if (_reduceMotion) {
        _controller
          ..stop()
          ..value = 1;
        _hasCompleted = true;
      } else if (!_hasCompleted) {
        _controller.forward();
      }
    } else if (!_reduceMotion && !_hasCompleted && !_controller.isAnimating) {
      _controller.forward();
    }
  }

  @override
  void didUpdateWidget(covariant ArcGauge oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.progress != oldWidget.progress) {
      _target = widget.progress.clamp(0.0, 1.0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final effectiveColor = widget.color ?? AppColors.primary;
    final effectiveTrack =
        widget.trackColor ?? scheme.onSurface.withValues(alpha: 0.12);
    final label = widget.semanticsLabel ??
        'Nivel de armonía: ${(widget.progress * 100).round()} por ciento';

    return Semantics(
      key: ArcGauge.semanticsKey,
      container: true,
      label: label,
      explicitChildNodes: true,
      child: SizedBox(
        width: widget.size,
        height: widget.size,
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            final double curved = _reduceMotion
                ? 1.0
                : (widget.curve ?? AppMotion.standard.gaugeCurve)
                    .transform(_controller.value);
            return CustomPaint(
              key: ArcGauge.painterKey,
              painter: ArcGaugePainter(
                progress: _target * curved,
                strokeWidth: widget.strokeWidth,
                color: effectiveColor,
                trackColor: effectiveTrack,
                gradient: widget.gradient,
                roundCaps: widget.roundCaps,
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Painter for the 270° harmony arc gauge.
class ArcGaugePainter extends CustomPainter {
  const ArcGaugePainter({
    required this.progress,
    required this.strokeWidth,
    required this.color,
    required this.trackColor,
    this.gradient,
    this.roundCaps = true,
  });

  final double progress;
  final double strokeWidth;
  final Color color;
  final Color trackColor;
  final Gradient? gradient;
  final bool roundCaps;

  static const double _startAngle = 3 * math.pi / 4; // 135°
  static const double _sweepAngle = 3 * math.pi / 2; // 270°

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) - strokeWidth) / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);
    final cap = roundCaps ? StrokeCap.round : StrokeCap.butt;

    final trackPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = cap
      ..color = trackColor;
    canvas.drawArc(rect, _startAngle, _sweepAngle, false, trackPaint);

    final clamped = progress.clamp(0.0, 1.0);
    if (clamped <= 0) return;

    final progressPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = cap
      ..color = color;
    if (gradient != null) {
      progressPaint.shader = gradient!.createShader(rect);
    }
    canvas.drawArc(rect, _startAngle, _sweepAngle * clamped, false, progressPaint);
  }

  @override
  bool shouldRepaint(covariant ArcGaugePainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.strokeWidth != strokeWidth ||
        oldDelegate.color != color ||
        oldDelegate.trackColor != trackColor ||
        oldDelegate.gradient != gradient ||
        oldDelegate.roundCaps != roundCaps;
  }
}
