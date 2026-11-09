import 'dart:math' as math;
import 'package:flutter/material.dart';

class WaveCurtainPageRouteBuilder<T> extends PageRouteBuilder<T> {
  final Widget child;

  WaveCurtainPageRouteBuilder({required this.child})
      : super(
          pageBuilder: (context, animation, secondaryAnimation) => child,
          transitionDuration: const Duration(milliseconds: 800),
          reverseTransitionDuration: const Duration(milliseconds: 800),
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            return ClipPath(
              clipper: WaveCurtainClipper(
                progress: animation.value,
              ),
              child: child,
            );
          },
        );
}

class WaveCurtainClipper extends CustomClipper<Path> {
  final double progress;
  final double amplitude;
  final double waveLength;

  WaveCurtainClipper({
    required this.progress,
    this.amplitude = 25.0,
    this.waveLength = 120.0,
  });

  @override
  Path getClip(Size size) {
    final path = Path();
    final w = size.width;
    final h = size.height;

    // xBase interpolates from -amplitude to w + amplitude
    final xBase = -amplitude + (w + 2 * amplitude) * progress;

    path.moveTo(0, 0);

    for (double y = 0; y <= h; y++) {
      final x = xBase +
          amplitude *
              math.sin((2 * math.pi * y / waveLength) + (4 * math.pi * progress));
      path.lineTo(x, y);
    }

    path.lineTo(0, h);
    path.lineTo(0, 0);
    path.close();

    return path;
  }

  @override
  bool shouldReclip(covariant WaveCurtainClipper oldClipper) {
    return oldClipper.progress != progress ||
        oldClipper.amplitude != amplitude ||
        oldClipper.waveLength != waveLength;
  }
}
