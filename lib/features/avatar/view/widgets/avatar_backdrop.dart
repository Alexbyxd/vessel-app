import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:vessel_app/shared/ui/faro_tokens.dart';

class AvatarBackdrop extends StatelessWidget {
  const AvatarBackdrop({super.key});

  @override
  Widget build(BuildContext context) {
    return const IgnorePointer(
      child: SizedBox.expand(
        child: CustomPaint(painter: _AvatarBackdropPainter()),
      ),
    );
  }
}

class _AvatarBackdropPainter extends CustomPainter {
  const _AvatarBackdropPainter();

  void _wash(
    Canvas canvas,
    Size size,
    Offset center,
    double radius,
    Color color,
  ) {
    final rect = Rect.fromCircle(center: center, radius: radius);
    final paint = Paint()
      ..shader = RadialGradient(
        colors: <Color>[
          color,
          color.withValues(alpha: color.a * 0.52),
          color.withValues(alpha: 0),
        ],
        stops: const <double>[0, 0.42, 0.78],
      ).createShader(rect);
    canvas.drawRect(Offset.zero & size, paint);
  }

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = FaroColors.surface,
    );
    _wash(
      canvas,
      size,
      Offset(size.width, 0),
      260,
      FaroColors.lavender.withValues(alpha: 0.88),
    );
    _wash(
      canvas,
      size,
      Offset(0, size.height * 0.12),
      230,
      FaroColors.pinkSoft.withValues(alpha: 0.55),
    );
    _wash(
      canvas,
      size,
      Offset(size.width, size.height * 0.42),
      230,
      FaroColors.peach.withValues(alpha: 0.45),
    );
    _wash(
      canvas,
      size,
      Offset(0, size.height),
      290,
      FaroColors.mint.withValues(alpha: 0.9),
    );
    _wash(
      canvas,
      size,
      Offset(size.width, size.height),
      290,
      FaroColors.butter.withValues(alpha: 0.85),
    );
  }

  @override
  bool shouldRepaint(covariant _AvatarBackdropPainter oldDelegate) => false;
}

class AvatarGlassPanel extends StatelessWidget {
  const AvatarGlassPanel({
    super.key,
    required this.child,
    this.borderRadius,
    this.blur = 18,
    this.tint,
    this.borderColor,
    this.boxShadow,
  });

  final Widget child;
  final BorderRadiusGeometry? borderRadius;
  final double blur;
  final Color? tint;
  final Color? borderColor;
  final List<BoxShadow>? boxShadow;

  @override
  Widget build(BuildContext context) {
    final radius = borderRadius ?? BorderRadius.circular(FaroRadii.xl);
    final surface = DecoratedBox(
      decoration: BoxDecoration(
        color: tint ?? FaroColors.paper.withValues(alpha: 0.58),
        borderRadius: radius,
        border: Border.all(
          color: borderColor ?? FaroColors.ink.withValues(alpha: 0.08),
        ),
      ),
      child: child,
    );
    return Container(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: boxShadow ??
            <BoxShadow>[
              BoxShadow(
                color: FaroColors.ink.withValues(alpha: 0.5),
                offset: const Offset(0, 16),
                blurRadius: 30,
                spreadRadius: -24,
              ),
            ],
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: BackdropFilter(
          filter: ui.ImageFilter.blur(sigmaX: blur, sigmaY: blur),
          child: surface,
        ),
      ),
    );
  }
}

class AvatarSoftCard extends StatelessWidget {
  const AvatarSoftCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(FaroSpacing.cardGap),
    this.radius = FaroRadii.xl,
    this.gradient,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final Gradient? gradient;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: gradient == null ? FaroColors.paper : null,
        gradient: gradient,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: FaroColors.paper),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: FaroColors.ink.withValues(alpha: 0.42),
            offset: const Offset(0, 16),
            blurRadius: 30,
            spreadRadius: -24,
          ),
        ],
      ),
      child: child,
    );
  }
}
