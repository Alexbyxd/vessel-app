import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:ming_cute_icons/ming_cute_icons.dart';
import 'package:vessel_app/shared/ui/faro_tokens.dart';

// -----------------------------------------------------------------------------
// Faro Pastel claro · Onboarding
//
// Primitivas propias del feature (no reusa widgets legacy con colores Soft Tock).
// Solo tokens de `lib/shared/ui/faro_tokens.dart`; alfas con `withValues(alpha:)`.
// Recetas de motion: tabla «Motion · Onboarding» de `design/system.md`.
// -----------------------------------------------------------------------------

const int _faroFadeOutMs = 90; // FadeThrough: salida 90 ms
const int _faroFadeInMs = 210; // FadeThrough: entrada 210 ms

// -----------------------------------------------------------------------------
// Backdrop crema Faro + washes radiales pastel + olas suaves
// -----------------------------------------------------------------------------

class FaroOnboardingBackdrop extends StatelessWidget {
  const FaroOnboardingBackdrop({super.key, this.accent});

  final Color? accent;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: SizedBox.expand(
        child: CustomPaint(
          painter: _FaroOnboardingBackdropPainter(accent: accent),
        ),
      ),
    );
  }
}

class _FaroOnboardingBackdropPainter extends CustomPainter {
  const _FaroOnboardingBackdropPainter({this.accent});

  final Color? accent;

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
          color.withValues(alpha: color.a * 0.5),
          color.withValues(alpha: 0),
        ],
        stops: const <double>[0, 0.44, 0.78],
      ).createShader(rect);
    canvas.drawRect(Offset.zero & size, paint);
  }

  void _wave(
    Canvas canvas,
    Size size,
    double top,
    double height,
    Color color,
    double amplitude,
  ) {
    final path = Path()
      ..moveTo(0, top)
      ..cubicTo(
        size.width * 0.22,
        top - amplitude,
        size.width * 0.34,
        top + amplitude,
        size.width * 0.52,
        top,
      )
      ..cubicTo(
        size.width * 0.70,
        top - amplitude,
        size.width * 0.84,
        top + amplitude,
        size.width,
        top,
      )
      ..lineTo(size.width, top + height)
      ..lineTo(0, top + height)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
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
      FaroColors.lavender.withValues(alpha: 0.92),
    );
    _wash(
      canvas,
      size,
      Offset(0, size.height * 0.08),
      220,
      FaroColors.pinkSoft.withValues(alpha: 0.58),
    );
    _wash(
      canvas,
      size,
      Offset(0, size.height),
      290,
      FaroColors.mint.withValues(alpha: 0.95),
    );
    _wash(
      canvas,
      size,
      Offset(size.width, size.height),
      290,
      FaroColors.peach.withValues(alpha: 0.92),
    );
    _wash(
      canvas,
      size,
      Offset(size.width * 0.88, size.height * 0.44),
      210,
      FaroColors.butter.withValues(alpha: 0.50),
    );
    final extra = accent;
    if (extra != null) {
      _wash(
        canvas,
        size,
        Offset(size.width * 0.18, size.height * 0.36),
        200,
        extra,
      );
    }
    _wave(
      canvas,
      size,
      0,
      size.height * 0.09,
      FaroColors.lavender.withValues(alpha: 0.30),
      16,
    );
    _wave(
      canvas,
      size,
      size.height * 0.95,
      size.height * 0.08,
      FaroColors.mint.withValues(alpha: 0.40),
      16,
    );
  }

  @override
  bool shouldRepaint(covariant _FaroOnboardingBackdropPainter oldDelegate) =>
      oldDelegate.accent != accent;
}

// -----------------------------------------------------------------------------
// Press feedback (press 140 ms, .96 / .985)
// -----------------------------------------------------------------------------

class FaroOnboardingPressable extends StatefulWidget {
  const FaroOnboardingPressable({
    super.key,
    required this.child,
    this.onTap,
    this.scale = 0.985,
    this.semanticLabel,
    this.button = true,
    this.excludeSemantics,
  });

  final Widget child;
  final VoidCallback? onTap;
  final double scale;
  final String? semanticLabel;
  final bool button;
  final bool? excludeSemantics;

  @override
  State<FaroOnboardingPressable> createState() =>
      _FaroOnboardingPressableState();
}

class _FaroOnboardingPressableState extends State<FaroOnboardingPressable> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (_pressed == value || !mounted) return;
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final enabled = widget.onTap != null;
    final scale = (!reduce && _pressed && enabled) ? widget.scale : 1.0;

    return Semantics(
      container: true,
      button: widget.button,
      enabled: enabled,
      label: widget.semanticLabel,
      excludeSemantics:
          widget.excludeSemantics ?? widget.semanticLabel != null,
      onTap: widget.onTap,
      child: FocusableActionDetector(
        enabled: enabled,
        shortcuts: <ShortcutActivator, Intent>{
          const SingleActivator(LogicalKeyboardKey.enter):
              const ActivateIntent(),
          const SingleActivator(LogicalKeyboardKey.space):
              const ActivateIntent(),
        },
        actions: <Type, Action<Intent>>{
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              widget.onTap?.call();
              return null;
            },
          ),
        },
        child: Listener(
          behavior: HitTestBehavior.opaque,
          onPointerDown: (_) => _setPressed(true),
          onPointerUp: (_) => _setPressed(false),
          onPointerCancel: (_) => _setPressed(false),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            excludeFromSemantics: true,
            onTap: widget.onTap == null
                ? null
                : () {
                    _setPressed(false);
                    widget.onTap!.call();
                  },
            onTapCancel: () => _setPressed(false),
            child: AnimatedScale(
              scale: scale,
              duration: reduce ? Duration.zero : FaroMotion.press,
              curve: FaroMotion.ease,
              child: widget.child,
            ),
          ),
        ),
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// Reveal escalonado (page 420 ms + stagger 60 ms, sin opacidad 0 inicial)
// -----------------------------------------------------------------------------

class FaroOnboardingReveal extends StatefulWidget {
  const FaroOnboardingReveal({
    super.key,
    required this.index,
    required this.child,
  });

  final int index;
  final Widget child;

  @override
  State<FaroOnboardingReveal> createState() => _FaroOnboardingRevealState();
}

class _FaroOnboardingRevealState extends State<FaroOnboardingReveal>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _progress;
  bool? _reduceMotion;

  @override
  void initState() {
    super.initState();
    final delay = FaroMotion.stagger * widget.index;
    final total = delay + FaroMotion.page;
    _controller = AnimationController(vsync: this, duration: total);
    final totalMs = total.inMilliseconds;
    final begin = totalMs == 0 ? 0.0 : delay.inMilliseconds / totalMs;
    _progress = CurvedAnimation(
      parent: _controller,
      curve: Interval(begin.clamp(0.0, 1.0), 1.0, curve: FaroMotion.ease),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (_reduceMotion == reduce) return;
    _reduceMotion = reduce;
    if (reduce) {
      _controller.value = 1;
    } else {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _progress,
      child: widget.child,
      builder: (context, child) {
        final offset = 8 * (1 - _progress.value.clamp(0.0, 1.0));
        return Transform.translate(offset: Offset(0, offset), child: child);
      },
    );
  }
}

// -----------------------------------------------------------------------------
// FadeThrough de paso (salida 90 ms + entrada 210 ms, state)
// -----------------------------------------------------------------------------

class FaroOnboardingStepSwitcher extends StatelessWidget {
  const FaroOnboardingStepSwitcher({
    super.key,
    required this.reduceMotion,
    required this.child,
  });

  final bool reduceMotion;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (reduceMotion) return child;
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: _faroFadeInMs),
      reverseDuration: const Duration(milliseconds: _faroFadeOutMs),
      switchInCurve: FaroMotion.ease,
      switchOutCurve: FaroMotion.ease,
      transitionBuilder: (child, animation) {
        return FadeTransition(
          opacity: animation,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0.04, 0),
              end: Offset.zero,
            ).animate(animation),
            child: child,
          ),
        );
      },
      child: child,
    );
  }
}

// -----------------------------------------------------------------------------
// Vidrio Faro (capas flotantes: footer, aviso, barra)
// -----------------------------------------------------------------------------

class FaroOnboardingGlass extends StatelessWidget {
  const FaroOnboardingGlass({
    super.key,
    required this.child,
    this.borderRadius,
    this.tint = FaroGlass.lightTint,
    this.borderColor = FaroGlass.borderLight,
    this.blur = FaroGlass.blurSmall,
    this.padding = EdgeInsets.zero,
    this.boxShadow,
    this.showSpecular = true,
    this.width,
    this.height,
  });

  final Widget child;
  final BorderRadiusGeometry? borderRadius;
  final Color tint;
  final Color borderColor;
  final double blur;
  final EdgeInsetsGeometry padding;
  final List<BoxShadow>? boxShadow;
  final bool showSpecular;
  final double? width;
  final double? height;

  @override
  Widget build(BuildContext context) {
    final radius = borderRadius ?? BorderRadius.circular(FaroRadii.card);
    final surface = DecoratedBox(
      decoration: BoxDecoration(
        color: tint,
        borderRadius: radius,
        border: Border.all(color: borderColor),
      ),
      child: Padding(padding: padding, child: child),
    );
    final blurred = ClipRRect(
      borderRadius: radius,
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: blur, sigmaY: blur),
        child: surface,
      ),
    );
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: boxShadow ?? FaroShadows.card,
      ),
      child: Stack(
        fit: StackFit.passthrough,
        children: <Widget>[
          blurred,
          if (showSpecular)
            Positioned(
              left: 0,
              right: 0,
              top: 0,
              child: Container(height: 1, color: FaroGlass.specularLight),
            ),
        ],
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// Bucles: sheen 1500 ms, latido 1000 ms (breath) y dots de guardado
// -----------------------------------------------------------------------------

class FaroOnboardingSheen extends StatefulWidget {
  const FaroOnboardingSheen({super.key, this.angle = 16});

  final double angle;

  @override
  State<FaroOnboardingSheen> createState() => _FaroOnboardingSheenState();
}

class _FaroOnboardingSheenState extends State<FaroOnboardingSheen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  bool _reduceMotion = false;
  bool _started = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    _reduceMotion = reduce;
    if (reduce) {
      _controller.stop();
      return;
    }
    if (!_started) {
      _started = true;
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Widget _band(double dx, double opacity) {
    return IgnorePointer(
      child: Opacity(
        opacity: opacity.clamp(0.0, 0.9),
        child: FractionalTranslation(
          translation: Offset(dx, 0),
          child: Transform.rotate(
            angle: widget.angle * math.pi / 180,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: <Color>[
                    FaroColors.paper.withValues(alpha: 0),
                    FaroColors.paper.withValues(alpha: 0.30),
                    FaroColors.paper.withValues(alpha: 0.62),
                    FaroColors.paper.withValues(alpha: 0.30),
                    FaroColors.paper.withValues(alpha: 0),
                  ],
                  stops: const <double>[0, 0.42, 0.5, 0.58, 1],
                ),
              ),
              child: const SizedBox.expand(),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_reduceMotion) {
      return _band(0, 0.30);
    }
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final t = FaroMotion.ease.transform(_controller.value);
        final dx = -0.7 + 1.4 * t;
        final opacity = t <= 0.22
            ? (t / 0.22) * 0.9
            : (1 - ((t - 0.22) / 0.78).clamp(0.0, 1.0)) * 0.9;
        return _band(dx, opacity);
      },
    );
  }
}

/// Latido 1000 ms: entrega `w` (0..1, onda senoidal) al [builder].
/// Con reduced motion devuelve [child] en su pose estática.
class FaroOnboardingBreath extends StatefulWidget {
  const FaroOnboardingBreath({
    super.key,
    required this.child,
    required this.builder,
    this.period = const Duration(milliseconds: 1000),
    this.phase = 0,
  });

  final Widget child;
  final Widget Function(BuildContext context, Widget child, double w) builder;
  final Duration period;
  final double phase;

  @override
  State<FaroOnboardingBreath> createState() => _FaroOnboardingBreathState();
}

class _FaroOnboardingBreathState extends State<FaroOnboardingBreath>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.period);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (reduce != _reduceMotion) {
      _reduceMotion = reduce;
      if (reduce) {
        _controller.stop();
      } else {
        _controller.repeat();
      }
    } else if (!_reduceMotion && !_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_reduceMotion) return widget.child;
    return AnimatedBuilder(
      animation: _controller,
      child: widget.child,
      builder: (context, child) {
        final w = (math.sin(
                  (_controller.value + widget.phase) * 2 * math.pi,
                ) +
                1) /
            2;
        return widget.builder(context, child!, w);
      },
    );
  }
}

/// `Guardando...` dots latiendo 1000 ms.
class FaroOnboardingSavingDots extends StatefulWidget {
  const FaroOnboardingSavingDots({super.key, required this.color});

  final Color color;

  @override
  State<FaroOnboardingSavingDots> createState() =>
      _FaroOnboardingSavingDotsState();
}

class _FaroOnboardingSavingDotsState extends State<FaroOnboardingSavingDots>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (reduce != _reduceMotion) {
      _reduceMotion = reduce;
      if (reduce) {
        _controller.stop();
      } else {
        _controller.repeat();
      }
    } else if (!_reduceMotion && !_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Widget _dot(double opacity, double scale) {
    return Opacity(
      opacity: opacity,
      child: Transform.scale(
        scale: scale,
        child: Container(
          width: 4,
          height: 4,
          decoration: BoxDecoration(
            color: widget.color,
            shape: BoxShape.circle,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_reduceMotion) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          for (var i = 0; i < 3; i++) ...<Widget>[
            if (i > 0) const SizedBox(width: 2.5),
            _dot(1, 1),
          ],
        ],
      );
    }
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            for (var i = 0; i < 3; i++) ...<Widget>[
              if (i > 0) const SizedBox(width: 2.5),
              Builder(
                builder: (context) {
                  final phase =
                      (_controller.value - i * FaroMotion.state.inMilliseconds / 1000) %
                          1.0;
                  final w = (math.sin(phase * 2 * math.pi) + 1) / 2;
                  return _dot(0.4 + 0.6 * w, 0.82 + 0.26 * w);
                },
              ),
            ],
          ],
        );
      },
    );
  }
}

// -----------------------------------------------------------------------------
// Bounce 420 ms y spring pop 520 ms + stagger 60 ms
// -----------------------------------------------------------------------------

class FaroOnboardingBounce extends StatelessWidget {
  const FaroOnboardingBounce({
    super.key,
    required this.child,
    this.enabled = true,
  });

  final Widget child;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    if (!enabled) return child;
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (reduce) return child;
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: FaroMotion.bounce,
      curve: FaroMotion.ease,
      builder: (context, t, child) {
        final scale = 1 + 0.16 * math.sin(math.pi * t);
        return Transform.scale(scale: scale, child: child);
      },
      child: child,
    );
  }
}

class FaroOnboardingSpringPop extends StatefulWidget {
  const FaroOnboardingSpringPop({
    super.key,
    required this.child,
    this.index = 0,
    this.delay = Duration.zero,
    this.animateOnMount = true,
  });

  final Widget child;
  final int index;
  final Duration delay;
  final bool animateOnMount;

  @override
  State<FaroOnboardingSpringPop> createState() =>
      _FaroOnboardingSpringPopState();
}

class _FaroOnboardingSpringPopState extends State<FaroOnboardingSpringPop>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _scale;
  bool? _reduceMotion;

  @override
  void initState() {
    super.initState();
    final delay = widget.delay + FaroMotion.stagger * widget.index;
    final total = delay + FaroMotion.spring;
    _controller = AnimationController(vsync: this, duration: total);
    final totalMs = total.inMilliseconds;
    final begin = totalMs == 0 ? 0.0 : delay.inMilliseconds / totalMs;
    _scale = Tween<double>(begin: 0.6, end: 1).animate(
      CurvedAnimation(
        parent: _controller,
        curve: Interval(
          begin.clamp(0.0, 0.99),
          1.0,
          curve: FaroMotion.springCurve,
        ),
      ),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (_reduceMotion == reduce) return;
    _reduceMotion = reduce;
    if (reduce) {
      _controller.value = 1;
    } else if (widget.animateOnMount) {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_reduceMotion ?? false) return widget.child;
    return ScaleTransition(scale: _scale, child: widget.child);
  }
}

// -----------------------------------------------------------------------------
// ErrorShake 420 ms (8 px -> 0)
// -----------------------------------------------------------------------------

class FaroOnboardingErrorShake extends StatefulWidget {
  const FaroOnboardingErrorShake({
    super.key,
    required this.trigger,
    required this.child,
  });

  final int trigger;
  final Widget child;

  @override
  State<FaroOnboardingErrorShake> createState() =>
      _FaroOnboardingErrorShakeState();
}

class _FaroOnboardingErrorShakeState extends State<FaroOnboardingErrorShake>
    with SingleTickerProviderStateMixin {
  static const List<double> _keyframes = <double>[
    0,
    -8,
    8,
    -6.5,
    6.5,
    -4,
    4,
    -1.5,
    0,
  ];

  late final AnimationController _controller;
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: FaroMotion.bounce);
    if (widget.trigger > 0) {
      _controller.value = 0;
    } else {
      _controller.value = 1;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    _reduceMotion = reduce;
    if (reduce) {
      _controller.value = 1;
    } else if (widget.trigger > 0 && _controller.value == 0) {
      _controller.forward(from: 0);
    }
  }

  @override
  void didUpdateWidget(covariant FaroOnboardingErrorShake oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.trigger == oldWidget.trigger) return;
    if (_reduceMotion || widget.trigger <= 0) {
      _controller.value = 1;
    } else {
      _controller.forward(from: 0);
    }
  }

  double _dx(double value) {
    final t = FaroMotion.ease.transform(value.clamp(0.0, 1.0));
    if (t >= 1) return 0;
    if (t <= 0) return _keyframes.first;
    final scaled = t * (_keyframes.length - 1);
    final index = scaled.floor();
    final local = scaled - index;
    return _keyframes[index] +
        (_keyframes[index + 1] - _keyframes[index]) * local;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      child: widget.child,
      builder: (context, child) {
        return Transform.translate(
          offset: Offset(_dx(_controller.value), 0),
          child: child,
        );
      },
    );
  }
}

// -----------------------------------------------------------------------------
// Iconos en squircle tonal, cards y header de card
// -----------------------------------------------------------------------------

class FaroOnboardingSquircleIcon extends StatelessWidget {
  const FaroOnboardingSquircleIcon({
    super.key,
    required this.icon,
    this.size = 34,
    this.radius = 12,
    this.background = FaroColors.lavender,
    this.foreground = FaroColors.purpleInk,
    this.gradient,
    this.borderColor,
    this.boxShadow,
  });

  final IconData icon;
  final double size;
  final double radius;
  final Color background;
  final Color foreground;
  final List<Color>? gradient;
  final Color? borderColor;
  final List<BoxShadow>? boxShadow;

  @override
  Widget build(BuildContext context) {
    final colors = gradient;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: colors == null ? background : null,
        gradient: colors == null
            ? null
            : LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: colors,
              ),
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(
          color: borderColor ?? FaroColors.paper.withValues(alpha: 0.94),
        ),
        boxShadow: boxShadow ??
            <BoxShadow>[
              BoxShadow(
                color: FaroColors.ink.withValues(alpha: 0.30),
                offset: const Offset(0, 6),
                blurRadius: 10,
                spreadRadius: -9,
              ),
            ],
      ),
      child: Center(child: Icon(icon, size: size * 0.5, color: foreground)),
    );
  }
}

class FaroOnboardingCard extends StatelessWidget {
  const FaroOnboardingCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.fromLTRB(12, 10, 12, 12),
    this.radius = FaroRadii.card,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(
          color: FaroColors.paper.withValues(alpha: 0.95),
        ),
        boxShadow: <BoxShadow>[
          ...FaroShadows.card,
          BoxShadow(
            color: FaroColors.purpleDeep.withValues(alpha: 0.32),
            offset: const Offset(0, 18),
            blurRadius: 32,
            spreadRadius: -24,
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: Stack(
          children: <Widget>[
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: <Color>[
                      FaroColors.paper,
                      FaroColors.paper.withValues(alpha: 0.96),
                      FaroColors.lavender.withValues(alpha: 0.40),
                    ],
                    stops: const <double>[0, 0.52, 1],
                  ),
                ),
              ),
            ),
            Positioned(
              left: -30,
              top: -42,
              child: IgnorePointer(
                child: Container(
                  width: 150,
                  height: 124,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: <Color>[
                        FaroColors.paper.withValues(alpha: 0.90),
                        FaroColors.paper.withValues(alpha: 0),
                      ],
                      stops: const <double>[0, 0.72],
                    ),
                  ),
                ),
              ),
            ),
            Padding(padding: padding, child: child),
          ],
        ),
      ),
    );
  }
}

class FaroOnboardingCardHeader extends StatelessWidget {
  const FaroOnboardingCardHeader({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.iconGradient,
    this.iconForeground = FaroColors.purpleInk,
    this.iconBackground = FaroColors.lavender,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final List<Color>? iconGradient;
  final Color iconForeground;
  final Color iconBackground;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: <Widget>[
        FaroOnboardingSquircleIcon(
          icon: icon,
          size: 34,
          radius: 12,
          background: iconBackground,
          foreground: iconForeground,
          gradient: iconGradient,
        ),
        const SizedBox(width: 9),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                title,
                style: FaroText.titleSection.copyWith(
                  fontSize: 15,
                  height: 18 / 15,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.30,
                  color: FaroColors.ink,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: FaroText.bodyMd.copyWith(
                  fontSize: 10.3,
                  height: 13.5 / 10.3,
                  fontWeight: FontWeight.w700,
                  color: FaroColors.onInkSoft,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// -----------------------------------------------------------------------------
// Campos: label con icono, input y campo de saldo
// -----------------------------------------------------------------------------

class _FaroFieldLabel extends StatelessWidget {
  const _FaroFieldLabel({
    required this.icon,
    required this.label,
    required this.background,
    required this.foreground,
  });

  final IconData icon;
  final String label;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Container(
          width: 18,
          height: 18,
          decoration: BoxDecoration(
            color: background,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(
              color: FaroColors.paper.withValues(alpha: 0.92),
            ),
          ),
          child: Center(child: Icon(icon, size: 10, color: foreground)),
        ),
        const SizedBox(width: 4),
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: FaroText.labelXs.copyWith(
              fontSize: 9.5,
              height: 13 / 9.5,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.85,
              color: FaroColors.onInkSoft,
            ),
          ),
        ),
      ],
    );
  }
}

class FaroOnboardingTextField extends StatefulWidget {
  const FaroOnboardingTextField({
    super.key,
    required this.controller,
    required this.label,
    required this.hint,
    this.icon = MingCuteIcons.mgc_user_3_line,
    this.iconBackground = FaroColors.lavender,
    this.iconForeground = FaroColors.purpleInk,
    this.semanticLabel,
    this.keyboardType,
    this.invalid = false,
  });

  final TextEditingController controller;
  final String label;
  final String hint;
  final IconData icon;
  final Color iconBackground;
  final Color iconForeground;
  final String? semanticLabel;
  final TextInputType? keyboardType;
  final bool invalid;

  @override
  State<FaroOnboardingTextField> createState() =>
      _FaroOnboardingTextFieldState();
}

class _FaroOnboardingTextFieldState extends State<FaroOnboardingTextField> {
  FocusNode? _internalFocusNode;
  bool _focused = false;

  FocusNode get _focusNode => _internalFocusNode ??= FocusNode();

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(_handleFocusChange);
    _focused = _focusNode.hasFocus;
  }

  void _handleFocusChange() {
    if (!mounted) return;
    final hasFocus = _focusNode.hasFocus;
    if (hasFocus != _focused) {
      setState(() => _focused = hasFocus);
    }
  }

  @override
  void dispose() {
    _internalFocusNode?.removeListener(_handleFocusChange);
    _internalFocusNode?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final borderColor = widget.invalid
        ? FaroColors.rose
        : (_focused
              ? FaroColors.lavenderDeep
              : FaroColors.ink.withValues(alpha: 0.12));
    final shadows = <BoxShadow>[
      if (widget.invalid)
        BoxShadow(
          color: FaroColors.rose.withValues(alpha: 0.22),
          blurRadius: 0,
          spreadRadius: 3,
        )
      else if (_focused)
        BoxShadow(
          color: FaroColors.lavenderDeep.withValues(alpha: 0.22),
          blurRadius: 0,
          spreadRadius: 3,
        ),
      BoxShadow(
        color: FaroColors.ink.withValues(alpha: 0.42),
        offset: const Offset(0, 6),
        blurRadius: 12,
        spreadRadius: -12,
      ),
    ];

    Widget field = TextField(
      controller: widget.controller,
      focusNode: _focusNode,
      keyboardType: widget.keyboardType,
      style: FaroText.bodyMd.copyWith(
        fontSize: 13,
        height: 18 / 13,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.13,
        color: FaroColors.ink,
        fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
      ),
      cursorColor: FaroColors.purpleDeep,
      decoration: InputDecoration(
        hintText: widget.hint,
        hintStyle: FaroText.bodyMd.copyWith(
          fontSize: 13,
          height: 18 / 13,
          fontWeight: FontWeight.w700,
          color: FaroColors.ink.withValues(alpha: 0.42),
        ),
        border: InputBorder.none,
        enabledBorder: InputBorder.none,
        focusedBorder: InputBorder.none,
        disabledBorder: InputBorder.none,
        errorBorder: InputBorder.none,
        focusedErrorBorder: InputBorder.none,
        isDense: true,
        contentPadding: EdgeInsets.zero,
        counterText: '',
      ),
    );
    final label = widget.semanticLabel;
    if (label != null) {
      field = Semantics(label: label, child: field);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.only(left: 1, right: 1, bottom: 3),
          child: _FaroFieldLabel(
            icon: widget.icon,
            label: widget.label,
            background: widget.invalid
                ? FaroColors.pinkSoft
                : widget.iconBackground,
            foreground: widget.invalid
                ? FaroColors.pinkInk
                : widget.iconForeground,
          ),
        ),
        AnimatedContainer(
          duration: reduce ? Duration.zero : FaroMotion.state,
          curve: FaroMotion.ease,
          height: 44,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: <Color>[
                FaroColors.paper,
                FaroColors.surfaceContainer.withValues(alpha: 0.72),
              ],
            ),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: borderColor, width: 1.5),
            boxShadow: shadows,
          ),
          child: Row(
            children: <Widget>[
              Expanded(child: field),
              if (widget.invalid) ...<Widget>[
                const SizedBox(width: 6),
                const Icon(
                  MingCuteIcons.mgc_alert_line,
                  size: 16,
                  color: FaroColors.pinkInk,
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class FaroOnboardingBirthdayField extends StatelessWidget {
  const FaroOnboardingBirthdayField({
    super.key,
    required this.selectedDate,
    required this.onTap,
    this.invalid = false,
  });

  final DateTime? selectedDate;
  final VoidCallback onTap;
  final bool invalid;

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final hasDate = selectedDate != null;
    final text = hasDate
        ? '${selectedDate!.day.toString().padLeft(2, '0')}/'
            '${selectedDate!.month.toString().padLeft(2, '0')}/'
            '${selectedDate!.year}'
        : 'Seleccionar fecha';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.only(left: 1, right: 1, bottom: 3),
          child: _FaroFieldLabel(
            icon: MingCuteIcons.mgc_calendar_line,
            label: 'FECHA DE NACIMIENTO',
            background: invalid ? FaroColors.pinkSoft : FaroColors.mint,
            foreground: invalid ? FaroColors.pinkInk : FaroColors.mintInk,
          ),
        ),
        FaroOnboardingPressable(
          onTap: onTap,
          scale: 0.985,
          semanticLabel: 'Seleccionar fecha de nacimiento',
          child: AnimatedContainer(
            duration: reduce ? Duration.zero : FaroMotion.state,
            curve: FaroMotion.ease,
            height: 44,
            padding: const EdgeInsets.only(left: 10, right: 6),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: <Color>[
                  FaroColors.paper,
                  FaroColors.surfaceContainer.withValues(alpha: 0.72),
                ],
              ),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: invalid
                    ? FaroColors.rose
                    : FaroColors.ink.withValues(alpha: 0.12),
                width: 1.5,
              ),
              boxShadow: <BoxShadow>[
                if (invalid)
                  BoxShadow(
                    color: FaroColors.rose.withValues(alpha: 0.22),
                    blurRadius: 0,
                    spreadRadius: 3,
                  ),
                BoxShadow(
                  color: FaroColors.ink.withValues(alpha: 0.42),
                  offset: const Offset(0, 6),
                  blurRadius: 12,
                  spreadRadius: -12,
                ),
              ],
            ),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    text,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: FaroText.bodyMd.copyWith(
                      fontSize: hasDate ? 12.5 : 12,
                      height: 16 / 12,
                      fontWeight: hasDate ? FontWeight.w800 : FontWeight.w700,
                      color: hasDate
                          ? FaroColors.ink
                          : FaroColors.ink.withValues(alpha: 0.52),
                    ),
                  ),
                ),
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: <Color>[FaroColors.lavender, FaroColors.paper],
                    ),
                    borderRadius: BorderRadius.circular(9),
                    border: Border.all(
                      color: FaroColors.paper.withValues(alpha: 0.95),
                    ),
                    boxShadow: <BoxShadow>[
                      BoxShadow(
                        color: FaroColors.lavenderDeep.withValues(alpha: 0.55),
                        offset: const Offset(0, 5),
                        blurRadius: 8,
                        spreadRadius: -7,
                      ),
                    ],
                  ),
                  child: const Center(
                    child: Icon(
                      MingCuteIcons.mgc_calendar_line,
                      size: 14,
                      color: FaroColors.purpleInk,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class FaroOnboardingBalanceField extends StatefulWidget {
  const FaroOnboardingBalanceField({
    super.key,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.iconBackground,
    required this.iconForeground,
    required this.controller,
    required this.semanticLabel,
    required this.prefixIcon,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Color iconBackground;
  final Color iconForeground;
  final TextEditingController controller;
  final String semanticLabel;
  final IconData prefixIcon;

  @override
  State<FaroOnboardingBalanceField> createState() =>
      _FaroOnboardingBalanceFieldState();
}

class _FaroOnboardingBalanceFieldState
    extends State<FaroOnboardingBalanceField> {
  FocusNode? _internalFocusNode;
  bool _focused = false;

  FocusNode get _focusNode => _internalFocusNode ??= FocusNode();

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(_handleFocusChange);
    _focused = _focusNode.hasFocus;
  }

  void _handleFocusChange() {
    if (!mounted) return;
    final hasFocus = _focusNode.hasFocus;
    if (hasFocus != _focused) {
      setState(() => _focused = hasFocus);
    }
  }

  @override
  void dispose() {
    _internalFocusNode?.removeListener(_handleFocusChange);
    _internalFocusNode?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Row(
          children: <Widget>[
            FaroOnboardingSquircleIcon(
              icon: widget.icon,
              size: 30,
              radius: 10,
              background: widget.iconBackground,
              foreground: widget.iconForeground,
              gradient: <Color>[
                widget.iconBackground,
                FaroColors.paper,
              ],
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Text(
                    widget.title,
                    style: FaroText.bodyMd.copyWith(
                      fontSize: 11.5,
                      height: 14 / 11.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.06,
                      color: FaroColors.ink,
                    ),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    widget.subtitle,
                    style: FaroText.bodySm.copyWith(
                      fontSize: 9.8,
                      height: 12.5 / 9.8,
                      fontWeight: FontWeight.w700,
                      color: FaroColors.ink.withValues(alpha: 0.64),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        AnimatedContainer(
          duration: reduce ? Duration.zero : FaroMotion.state,
          curve: FaroMotion.ease,
          height: 46,
          padding: const EdgeInsets.only(left: 5, right: 9),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: <Color>[
                FaroColors.paper,
                FaroColors.surfaceContainer.withValues(alpha: 0.68),
              ],
            ),
            borderRadius: BorderRadius.circular(15),
            border: Border.all(
              color: _focused
                  ? FaroColors.mintDeep
                  : FaroColors.ink.withValues(alpha: 0.12),
              width: 1.5,
            ),
            boxShadow: <BoxShadow>[
              if (_focused)
                BoxShadow(
                  color: FaroColors.mintDeep.withValues(alpha: 0.18),
                  blurRadius: 0,
                  spreadRadius: 3,
                ),
              BoxShadow(
                color: FaroColors.ink.withValues(alpha: 0.42),
                offset: const Offset(0, 6),
                blurRadius: 12,
                spreadRadius: -12,
              ),
            ],
          ),
          child: Row(
            children: <Widget>[
              Container(
                height: 34,
                padding: const EdgeInsets.only(left: 5, right: 8),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: <Color>[
                      FaroColors.mint.withValues(alpha: 0.72),
                      FaroColors.paper.withValues(alpha: 0.90),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: FaroColors.mintDeep.withValues(alpha: 0.22),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Container(
                      width: 19,
                      height: 19,
                      decoration: BoxDecoration(
                        color: FaroColors.paper,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Center(
                        child: Icon(
                          widget.prefixIcon,
                          size: 11,
                          color: FaroColors.mintInk,
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'Bs.',
                      style: FaroText.bodySm.copyWith(
                        fontSize: 10.5,
                        height: 13 / 10.5,
                        fontWeight: FontWeight.w800,
                        color: FaroColors.mintInk,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 7),
              Expanded(
                child: Semantics(
                  label: widget.semanticLabel,
                  child: TextField(
                    controller: widget.controller,
                    focusNode: _focusNode,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    style: FaroText.bodyMd.copyWith(
                      fontSize: 13,
                      height: 16 / 13,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.13,
                      color: FaroColors.ink,
                      fontFeatures: const <FontFeature>[
                        FontFeature.tabularFigures(),
                      ],
                    ),
                    cursorColor: FaroColors.mintDeep,
                    decoration: InputDecoration(
                      hintText: '0.00',
                      hintStyle: FaroText.bodyMd.copyWith(
                        fontSize: 13,
                        height: 16 / 13,
                        fontWeight: FontWeight.w700,
                        color: FaroColors.ink.withValues(alpha: 0.42),
                      ),
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      disabledBorder: InputBorder.none,
                      errorBorder: InputBorder.none,
                      focusedErrorBorder: InputBorder.none,
                      isDense: true,
                      contentPadding: EdgeInsets.zero,
                      counterText: '',
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// -----------------------------------------------------------------------------
// Aviso de vidrio (paso 1)
// -----------------------------------------------------------------------------

class FaroOnboardingNotice extends StatelessWidget {
  const FaroOnboardingNotice({super.key, required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      child: FaroOnboardingGlass(
        borderRadius: BorderRadius.circular(FaroRadii.squircle),
        blur: FaroGlass.blurSmall,
        tint: FaroColors.paper.withValues(alpha: 0.64),
        padding: const EdgeInsets.fromLTRB(8, 8, 11, 8),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: FaroColors.ink.withValues(alpha: 0.30),
            offset: const Offset(0, 10),
            blurRadius: 18,
            spreadRadius: -16,
          ),
        ],
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 32),
          child: Row(
            children: <Widget>[
              FaroOnboardingSquircleIcon(
                icon: MingCuteIcons.mgc_shield_line,
                size: 32,
                radius: 11,
                background: FaroColors.mint,
                foreground: FaroColors.mintInk,
                gradient: const <Color>[FaroColors.mint, FaroColors.paper],
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  message,
                  style: FaroText.bodySm.copyWith(
                    fontSize: 10.2,
                    height: 13.5 / 10.2,
                    fontWeight: FontWeight.w700,
                    color: FaroColors.ink.withValues(alpha: 0.78),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// Chips: auto-etiquetas de vidrio con pop y chips de categorías base
// -----------------------------------------------------------------------------

class FaroOnboardingAutoTag extends StatelessWidget {
  const FaroOnboardingAutoTag({
    super.key,
    required this.label,
    required this.icon,
    required this.index,
    required this.iconBackground,
    required this.iconForeground,
    required this.ringColor,
  });

  final String label;
  final IconData icon;
  final int index;
  final Color iconBackground;
  final Color iconForeground;
  final Color ringColor;

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final tag = ClipRRect(
      borderRadius: BorderRadius.circular(FaroRadii.full),
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(
          sigmaX: FaroGlass.blurSmall,
          sigmaY: FaroGlass.blurSmall,
        ),
        child: Container(
          height: 30,
          padding: const EdgeInsets.only(left: 3, right: 9),
          decoration: BoxDecoration(
            color: FaroColors.paper.withValues(alpha: 0.55),
            borderRadius: BorderRadius.circular(FaroRadii.full),
            border: Border.all(
              color: FaroColors.ink.withValues(alpha: 0.08),
            ),
            boxShadow: <BoxShadow>[
              BoxShadow(color: ringColor, blurRadius: 0, spreadRadius: 3),
              BoxShadow(
                color: FaroColors.ink.withValues(alpha: 0.45),
                offset: const Offset(0, 8),
                blurRadius: 14,
                spreadRadius: -10,
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  color: iconBackground,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: FaroColors.paper.withValues(alpha: 0.90),
                  ),
                ),
                child: Center(
                  child: FaroOnboardingBounce(
                    enabled: !reduce,
                    child: Icon(icon, size: 13, color: iconForeground),
                  ),
                ),
              ),
              const SizedBox(width: 4),
              Text(
                label,
                style: FaroText.bodySm.copyWith(
                  fontSize: 9.4,
                  height: 12 / 9.4,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.05,
                  color: FaroColors.ink,
                ),
              ),
            ],
          ),
        ),
      ),
    );

    return FaroOnboardingSpringPop(index: index, child: tag);
  }
}

class FaroOnboardingCategoryChip extends StatelessWidget {
  const FaroOnboardingCategoryChip({
    super.key,
    required this.label,
    required this.icon,
    required this.background,
    required this.foreground,
    required this.labelColor,
  });

  final String label;
  final IconData icon;
  final Color background;
  final Color foreground;
  final Color labelColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 30,
      padding: const EdgeInsets.only(left: 4, right: 9),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: <Color>[
            FaroColors.paper.withValues(alpha: 0.54),
            background,
          ],
        ),
        borderRadius: BorderRadius.circular(FaroRadii.full),
        border: Border.all(
          color: FaroColors.paper.withValues(alpha: 0.90),
        ),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: FaroColors.ink.withValues(alpha: 0.40),
            offset: const Offset(0, 5),
            blurRadius: 9,
            spreadRadius: -8,
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Container(
            width: 21,
            height: 21,
            decoration: BoxDecoration(
              color: FaroColors.paper.withValues(alpha: 0.60),
              borderRadius: BorderRadius.circular(7),
              border: Border.all(
                color: FaroColors.paper.withValues(alpha: 0.90),
              ),
            ),
            child: Center(child: Icon(icon, size: 12, color: foreground)),
          ),
          const SizedBox(width: 5),
          Text(
            label,
            style: FaroText.bodySm.copyWith(
              fontSize: 9.4,
              height: 12 / 9.4,
              fontWeight: FontWeight.w800,
              color: labelColor,
            ),
          ),
        ],
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// Botones Faro (primary, warm, ink, ghost) + footer de vidrio
// -----------------------------------------------------------------------------

enum FaroOnboardingButtonVariant { primary, warm, ink, ghost }

class FaroOnboardingButton extends StatelessWidget {
  const FaroOnboardingButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.variant = FaroOnboardingButtonVariant.primary,
    this.expand = true,
    this.semanticLabel,
    this.showDots = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final FaroOnboardingButtonVariant variant;
  final bool expand;
  final String? semanticLabel;
  final bool showDots;

  @override
  Widget build(BuildContext context) {
    late final Color foreground;
    late final Color background;
    List<Color>? gradient;
    late final Color borderColor;
    late final Color iconBackground;
    late final Color iconForeground;
    late final double radius;
    List<BoxShadow>? shadow;

    switch (variant) {
      case FaroOnboardingButtonVariant.primary:
        foreground = FaroColors.paper;
        background = FaroColors.purple;
        gradient = const <Color>[
          FaroColors.purple,
          FaroColors.purpleDeep,
          FaroColors.lavenderDeep,
        ];
        borderColor = FaroColors.paper.withValues(alpha: 0.40);
        iconBackground = FaroColors.paper.withValues(alpha: 0.18);
        iconForeground = FaroColors.paper;
        radius = FaroRadii.full;
        shadow = <BoxShadow>[
          BoxShadow(
            color: FaroColors.purpleDeepest.withValues(alpha: 0.85),
            offset: const Offset(0, 12),
            blurRadius: 22,
            spreadRadius: -14,
          ),
        ];
        break;
      case FaroOnboardingButtonVariant.warm:
        foreground = FaroColors.ink;
        background = FaroColors.mint;
        gradient = const <Color>[
          FaroColors.mint,
          FaroColors.butter,
          FaroColors.orange,
        ];
        borderColor = FaroColors.paper.withValues(alpha: 0.62);
        iconBackground = FaroColors.paper.withValues(alpha: 0.72);
        iconForeground = FaroColors.ink;
        radius = 18;
        shadow = <BoxShadow>[
          BoxShadow(
            color: FaroColors.orangeDeep.withValues(alpha: 0.75),
            offset: const Offset(0, 10),
            blurRadius: 18,
            spreadRadius: -12,
          ),
        ];
        break;
      case FaroOnboardingButtonVariant.ink:
        foreground = FaroColors.paper;
        background = FaroColors.ink;
        gradient = <Color>[
          FaroColors.ink,
          FaroColors.ink.withValues(alpha: 0.94),
        ];
        borderColor = FaroColors.paper.withValues(alpha: 0.14);
        iconBackground = FaroColors.paper.withValues(alpha: 0.16);
        iconForeground = FaroColors.butter;
        radius = FaroRadii.full;
        shadow = <BoxShadow>[
          BoxShadow(
            color: FaroColors.ink.withValues(alpha: 0.60),
            offset: const Offset(0, 14),
            blurRadius: 24,
            spreadRadius: -14,
          ),
        ];
        break;
      case FaroOnboardingButtonVariant.ghost:
        foreground = FaroColors.ink;
        background = FaroColors.paper.withValues(alpha: 0.84);
        borderColor = FaroColors.ink.withValues(alpha: 0.12);
        iconBackground = FaroColors.surfaceContainer.withValues(alpha: 0.90);
        iconForeground = FaroColors.ink;
        radius = 16;
        shadow = <BoxShadow>[
          BoxShadow(
            color: FaroColors.ink.withValues(alpha: 0.45),
            offset: const Offset(0, 8),
            blurRadius: 14,
            spreadRadius: -12,
          ),
        ];
        break;
    }

    final content = Container(
      height: 48,
      constraints: const BoxConstraints(minHeight: 44, minWidth: 44),
      padding: EdgeInsets.symmetric(horizontal: variant == FaroOnboardingButtonVariant.ghost ? 12 : 14),
      decoration: BoxDecoration(
        color: gradient == null ? background : null,
        gradient: gradient == null
            ? null
            : LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: gradient,
              ),
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: borderColor),
        boxShadow: shadow,
      ),
      child: Row(
        mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: <Widget>[
          if (icon != null) ...<Widget>[
            Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                color: iconBackground,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: variant == FaroOnboardingButtonVariant.primary
                      ? FaroColors.paper.withValues(alpha: 0.30)
                      : FaroColors.paper.withValues(alpha: 0.90),
                ),
              ),
              child: Center(
                child: Icon(icon, size: 16, color: iconForeground),
              ),
            ),
            const SizedBox(width: 9),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: FaroText.bodyMd.copyWith(
                fontSize: variant == FaroOnboardingButtonVariant.ghost
                    ? 11.5
                    : 13,
                height: 17 / 13,
                fontWeight: FontWeight.w900,
                letterSpacing: -0.13,
                color: foreground,
              ),
            ),
          ),
          if (showDots) ...<Widget>[
            const SizedBox(width: 6),
            FaroOnboardingSavingDots(color: foreground),
          ],
        ],
      ),
    );

    return FaroOnboardingPressable(
      onTap: onPressed,
      scale: 0.96,
      semanticLabel: semanticLabel ?? label,
      child: Opacity(
        opacity: onPressed == null ? 0.55 : 1,
        child: SizedBox(width: expand ? double.infinity : null, child: content),
      ),
    );
  }
}

class FaroOnboardingFooter extends StatelessWidget {
  const FaroOnboardingFooter({
    super.key,
    required this.reduceMotion,
    required this.padding,
    required this.actions,
  });

  final bool reduceMotion;
  final EdgeInsets padding;
  final Widget actions;

  @override
  Widget build(BuildContext context) {
    final bottomInset = padding.bottom + 14;
    if (reduceMotion) {
      return Padding(
        padding: EdgeInsets.fromLTRB(16, 12, 16, bottomInset),
        child: actions,
      );
    }
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 0, 16, bottomInset),
      child: FaroOnboardingGlass(
        borderRadius: BorderRadius.circular(FaroRadii.xl),
        tint: FaroColors.paper.withValues(alpha: 0.62),
        borderColor: FaroColors.ink.withValues(alpha: 0.08),
        blur: FaroGlass.blurSmall,
        padding: const EdgeInsets.all(10),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: FaroColors.purpleDeep.withValues(alpha: 0.55),
            offset: const Offset(0, 18),
            blurRadius: 30,
            spreadRadius: -18,
          ),
          BoxShadow(
            color: FaroColors.ink.withValues(alpha: 0.40),
            offset: const Offset(0, 10),
            blurRadius: 20,
            spreadRadius: -14,
          ),
        ],
        child: actions,
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// Alerta inline con live region (sheet 420 ms de entrada)
// -----------------------------------------------------------------------------

class FaroOnboardingAlert extends StatelessWidget {
  const FaroOnboardingAlert({
    super.key,
    required this.message,
    required this.reduceMotion,
  });

  static const Key surfaceKey = ValueKey<String>(
    'FaroOnboardingAlert.surface',
  );
  static const Key semanticsKey = ValueKey<String>(
    'FaroOnboardingAlert.semantics',
  );

  final String message;
  final bool reduceMotion;

  @override
  Widget build(BuildContext context) {
    final body = Semantics(
      key: semanticsKey,
      container: true,
      liveRegion: true,
      child: DecoratedBox(
        key: surfaceKey,
        decoration: BoxDecoration(
          color: FaroColors.pinkSoft.withValues(alpha: 0.72),
          borderRadius: BorderRadius.circular(FaroRadii.squircle),
          border: Border.all(
            color: FaroColors.rose.withValues(alpha: 0.34),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 8, 12, 8),
          child: Row(
            children: <Widget>[
              FaroOnboardingSquircleIcon(
                icon: MingCuteIcons.mgc_alert_line,
                size: 30,
                radius: 10,
                background: FaroColors.paper.withValues(alpha: 0.78),
                foreground: FaroColors.pinkInk,
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  message,
                  style: FaroText.bodyMd.copyWith(
                    fontSize: 11.5,
                    height: 15 / 11.5,
                    fontWeight: FontWeight.w800,
                    color: FaroColors.pinkInk,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    if (reduceMotion) return body;
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: FaroMotion.sheet,
      curve: FaroMotion.sheetCurve,
      builder: (context, t, child) {
        return Opacity(
          opacity: t.clamp(0.0, 1.0),
          child: Transform.translate(
            offset: Offset(0, -8 * (1 - t)),
            child: child,
          ),
        );
      },
      child: body,
    );
  }
}

// -----------------------------------------------------------------------------
// Snack de vidrio con aria-live (sheet 420 ms + check bounce 420 ms)
// -----------------------------------------------------------------------------

enum FaroOnboardingSnackTone { success, error }

class FaroOnboardingSnackBar {
  const FaroOnboardingSnackBar._();

  static const Key surfaceKey = ValueKey<String>(
    'FaroOnboardingSnackBar.surface',
  );
  static const Key semanticsKey = ValueKey<String>(
    'FaroOnboardingSnackBar.semantics',
  );

  static OverlayEntry? _currentEntry;

  static void show(
    BuildContext context, {
    required String message,
    FaroOnboardingSnackTone tone = FaroOnboardingSnackTone.success,
    Duration duration = const Duration(seconds: 4),
  }) {
    final overlay = Overlay.maybeOf(context, rootOverlay: true);
    if (overlay == null) return;

    final previous = _currentEntry;
    _currentEntry = null;
    if (previous != null && previous.mounted) {
      previous.remove();
    }

    late final OverlayEntry entry;
    entry = OverlayEntry(
      builder: (overlayContext) {
        final media = MediaQuery.of(overlayContext);
        return Positioned(
          left: 16,
          right: 16,
          bottom: media.padding.bottom + 96,
          child: _FaroSnackHost(
            message: message,
            tone: tone,
            duration: duration,
            onDismiss: () {
              if (identical(_currentEntry, entry)) {
                _currentEntry = null;
              }
              if (entry.mounted) {
                entry.remove();
              }
            },
            onDisposed: () {
              if (identical(_currentEntry, entry)) {
                _currentEntry = null;
              }
            },
          ),
        );
      },
    );
    _currentEntry = entry;
    overlay.insert(entry);
  }
}

class _FaroSnackHost extends StatefulWidget {
  const _FaroSnackHost({
    required this.message,
    required this.tone,
    required this.duration,
    required this.onDismiss,
    required this.onDisposed,
  });

  final String message;
  final FaroOnboardingSnackTone tone;
  final Duration duration;
  final VoidCallback onDismiss;
  final VoidCallback onDisposed;

  @override
  State<_FaroSnackHost> createState() => _FaroSnackHostState();
}

class _FaroSnackHostState extends State<_FaroSnackHost>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  Timer? _timer;
  bool _dismissed = false;
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: FaroMotion.sheet);
    _timer = Timer(widget.duration, _dismiss);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (_reduceMotion) {
      _controller.value = 1;
    } else if (!_controller.isAnimating && _controller.value == 0) {
      _controller.forward();
    }
  }

  void _dismiss() {
    if (_dismissed) return;
    _dismissed = true;
    _timer?.cancel();
    _timer = null;
    widget.onDismiss();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _timer = null;
    _controller.dispose();
    widget.onDisposed();
    super.dispose();
  }

  double _iconScale(double t) {
    final elapsed = t * FaroMotion.sheet.inMilliseconds;
    const start = 180.0;
    final bounceMs = FaroMotion.bounce.inMilliseconds;
    final local = ((elapsed - start) / bounceMs).clamp(0.0, 1.0);
    if (local <= 0 || local >= 1) return 1;
    return 1 + 0.16 * math.sin(math.pi * local);
  }

  @override
  Widget build(BuildContext context) {
    final isError = widget.tone == FaroOnboardingSnackTone.error;
    final pill = Semantics(
      key: FaroOnboardingSnackBar.semanticsKey,
      container: true,
      liveRegion: true,
      child: DecoratedBox(
        key: FaroOnboardingSnackBar.surfaceKey,
        decoration: BoxDecoration(
          color: FaroColors.paper.withValues(alpha: 0.72),
          borderRadius: BorderRadius.circular(FaroRadii.full),
          border: Border.all(
            color: FaroColors.ink.withValues(alpha: 0.08),
          ),
          boxShadow: <BoxShadow>[
            BoxShadow(
              color: FaroColors.ink.withValues(alpha: 0.45),
              offset: const Offset(0, 12),
              blurRadius: 22,
              spreadRadius: -14,
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(5, 5, 14, 5),
          child: Row(
            children: <Widget>[
              AnimatedBuilder(
                animation: _controller,
                builder: (context, child) {
                  return Transform.scale(
                    scale: _reduceMotion
                        ? 1
                        : _iconScale(_controller.value),
                    child: child,
                  );
                },
                child: Container(
                  width: 26,
                  height: 26,
                  decoration: BoxDecoration(
                    color: isError
                        ? FaroColors.pinkSoft
                        : FaroColors.mint,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: isError
                          ? FaroColors.pinkInk
                          : FaroColors.mintDeep,
                    ),
                  ),
                  child: Center(
                    child: Icon(
                      isError
                          ? MingCuteIcons.mgc_alert_line
                          : MingCuteIcons.mgc_check_line,
                      size: 13,
                      color: isError
                          ? FaroColors.pinkInk
                          : FaroColors.mintInk,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  widget.message,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: FaroText.bodyMd.copyWith(
                    fontSize: 12,
                    height: 16 / 12,
                    fontWeight: FontWeight.w900,
                    color: FaroColors.ink,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    if (_reduceMotion) return pill;
    return AnimatedBuilder(
      animation: _controller,
      child: pill,
      builder: (context, child) {
        final t = FaroMotion.sheetCurve.transform(_controller.value);
        return Opacity(
          opacity: t.clamp(0.0, 1.0),
          child: Transform.translate(
            offset: Offset(0, 10 * (1 - t)),
            child: child,
          ),
        );
      },
    );
  }
}

// -----------------------------------------------------------------------------
// Escena 1 · constelación de tarjetas náuticas alrededor de la pill Perfil
// -----------------------------------------------------------------------------

class _OrbCard {
  const _OrbCard({
    required this.angle,
    required this.radius,
    required this.durationSeconds,
    required this.reverse,
    required this.width,
    required this.height,
    required this.cardRadius,
    required this.rotation,
    required this.icon,
    required this.gradient,
    required this.foreground,
    required this.bobSeconds,
    required this.bobAmplitude,
    required this.flyX,
    required this.flyY,
    this.ring,
    this.dotColor,
    this.star = false,
  });

  final double angle;
  final double radius;
  final double durationSeconds;
  final bool reverse;
  final double width;
  final double height;
  final double cardRadius;
  final double rotation;
  final IconData icon;
  final List<Color> gradient;
  final Color foreground;
  final double bobSeconds;
  final double bobAmplitude;
  final double flyX;
  final double flyY;
  final Color? ring;
  final Color? dotColor;
  final bool star;
}

List<Color> _orbGradient(Color tint) {
  return <Color>[
    FaroColors.paper,
    tint.withValues(alpha: 0.90),
    tint.withValues(alpha: 0.96),
  ];
}

final List<_OrbCard> _orbCards = <_OrbCard>[
  _OrbCard(
    angle: -152,
    radius: 148,
    durationSeconds: 38,
    reverse: false,
    width: 50,
    height: 46,
    cardRadius: 18,
    rotation: -9,
    icon: MingCuteIcons.mgc_compass_line,
    gradient: _orbGradient(FaroColors.lavender),
    foreground: FaroColors.purpleInk,
    bobSeconds: 14,
    bobAmplitude: 4,
    flyX: -46,
    flyY: -30,
    dotColor: FaroColors.spark,
  ),
  _OrbCard(
    angle: -124,
    radius: 160,
    durationSeconds: 44,
    reverse: true,
    width: 52,
    height: 44,
    cardRadius: 19,
    rotation: 7,
    icon: MingCuteIcons.mgc_lighthouse_line,
    gradient: _orbGradient(FaroColors.butter),
    foreground: FaroColors.faceInk,
    bobSeconds: 9,
    bobAmplitude: 5,
    flyX: -28,
    flyY: -42,
    ring: FaroColors.apricot,
    star: true,
  ),
  _OrbCard(
    angle: -104,
    radius: 152,
    durationSeconds: 34,
    reverse: false,
    width: 46,
    height: 52,
    cardRadius: 18,
    rotation: -6,
    icon: MingCuteIcons.mgc_book_2_line,
    gradient: _orbGradient(FaroColors.mint),
    foreground: FaroColors.mintInk,
    bobSeconds: 14,
    bobAmplitude: 3,
    flyX: -18,
    flyY: -44,
  ),
  _OrbCard(
    angle: -80,
    radius: 158,
    durationSeconds: 40,
    reverse: true,
    width: 52,
    height: 44,
    cardRadius: 17,
    rotation: 8,
    icon: MingCuteIcons.mgc_coin_line,
    gradient: _orbGradient(FaroColors.pinkSoft),
    foreground: FaroColors.pinkInk,
    bobSeconds: 9,
    bobAmplitude: 4,
    flyX: 8,
    flyY: -46,
    dotColor: FaroColors.pink,
  ),
  _OrbCard(
    angle: -56,
    radius: 150,
    durationSeconds: 42,
    reverse: false,
    width: 56,
    height: 46,
    cardRadius: 20,
    rotation: -7,
    icon: MingCuteIcons.mgc_bank_card_line,
    gradient: _orbGradient(FaroColors.lavender),
    foreground: FaroColors.purpleInk,
    bobSeconds: 14,
    bobAmplitude: 5,
    flyX: 30,
    flyY: -38,
    ring: FaroColors.lavenderDeep,
  ),
  _OrbCard(
    angle: -30,
    radius: 162,
    durationSeconds: 36,
    reverse: true,
    width: 50,
    height: 46,
    cardRadius: 18,
    rotation: 6,
    icon: MingCuteIcons.mgc_sailboat_line,
    gradient: _orbGradient(FaroColors.peach),
    foreground: FaroColors.faceInk,
    bobSeconds: 9,
    bobAmplitude: 3,
    flyX: 44,
    flyY: -24,
  ),
  _OrbCard(
    angle: -6,
    radius: 150,
    durationSeconds: 46,
    reverse: false,
    width: 48,
    height: 50,
    cardRadius: 18,
    rotation: -8,
    icon: MingCuteIcons.mgc_calendar_line,
    gradient: _orbGradient(FaroColors.butter),
    foreground: FaroColors.faceInk,
    bobSeconds: 14,
    bobAmplitude: 4,
    flyX: 48,
    flyY: -8,
    star: true,
  ),
  _OrbCard(
    angle: 18,
    radius: 158,
    durationSeconds: 32,
    reverse: true,
    width: 54,
    height: 44,
    cardRadius: 17,
    rotation: 5,
    icon: MingCuteIcons.mgc_face_line,
    gradient: _orbGradient(FaroColors.mint),
    foreground: FaroColors.mintInk,
    bobSeconds: 9,
    bobAmplitude: 5,
    flyX: 48,
    flyY: 10,
  ),
  _OrbCard(
    angle: 42,
    radius: 150,
    durationSeconds: 40,
    reverse: false,
    width: 48,
    height: 52,
    cardRadius: 19,
    rotation: 9,
    icon: MingCuteIcons.mgc_map_line,
    gradient: _orbGradient(FaroColors.lavender),
    foreground: FaroColors.purpleInk,
    bobSeconds: 14,
    bobAmplitude: 3,
    flyX: 36,
    flyY: 30,
  ),
  _OrbCard(
    angle: 66,
    radius: 160,
    durationSeconds: 44,
    reverse: true,
    width: 52,
    height: 44,
    cardRadius: 18,
    rotation: -6,
    icon: MingCuteIcons.mgc_target_line,
    gradient: _orbGradient(FaroColors.pinkSoft),
    foreground: FaroColors.pinkInk,
    bobSeconds: 9,
    bobAmplitude: 4,
    flyX: 24,
    flyY: 40,
    ring: FaroColors.apricot,
  ),
  _OrbCard(
    angle: 90,
    radius: 148,
    durationSeconds: 34,
    reverse: false,
    width: 46,
    height: 48,
    cardRadius: 17,
    rotation: 7,
    icon: MingCuteIcons.mgc_time_line,
    gradient: _orbGradient(FaroColors.butter),
    foreground: FaroColors.faceInk,
    bobSeconds: 14,
    bobAmplitude: 4,
    flyX: 2,
    flyY: 48,
  ),
  _OrbCard(
    angle: 114,
    radius: 158,
    durationSeconds: 38,
    reverse: true,
    width: 54,
    height: 44,
    cardRadius: 19,
    rotation: -8,
    icon: MingCuteIcons.mgc_grid_line,
    gradient: _orbGradient(FaroColors.lavender),
    foreground: FaroColors.purpleInk,
    bobSeconds: 9,
    bobAmplitude: 5,
    flyX: -20,
    flyY: 42,
    ring: FaroColors.lavenderDeep,
  ),
  _OrbCard(
    angle: 138,
    radius: 152,
    durationSeconds: 42,
    reverse: false,
    width: 48,
    height: 48,
    cardRadius: 18,
    rotation: 5,
    icon: MingCuteIcons.mgc_coin_line,
    gradient: _orbGradient(FaroColors.mint),
    foreground: FaroColors.mintInk,
    bobSeconds: 9,
    bobAmplitude: 4,
    flyX: -38,
    flyY: 32,
    dotColor: FaroColors.mintDeep,
  ),
  _OrbCard(
    angle: 160,
    radius: 160,
    durationSeconds: 36,
    reverse: true,
    width: 54,
    height: 44,
    cardRadius: 18,
    rotation: -6,
    icon: MingCuteIcons.mgc_lighthouse_line,
    gradient: _orbGradient(FaroColors.peach),
    foreground: FaroColors.faceInk,
    bobSeconds: 14,
    bobAmplitude: 3,
    flyX: -46,
    flyY: 18,
    star: true,
  ),
  _OrbCard(
    angle: 182,
    radius: 146,
    durationSeconds: 40,
    reverse: false,
    width: 48,
    height: 46,
    cardRadius: 17,
    rotation: 8,
    icon: MingCuteIcons.mgc_sailboat_line,
    gradient: _orbGradient(FaroColors.pinkSoft),
    foreground: FaroColors.pinkInk,
    bobSeconds: 9,
    bobAmplitude: 4,
    flyX: -50,
    flyY: -4,
    dotColor: FaroColors.pink,
  ),
  _OrbCard(
    angle: -172,
    radius: 112,
    durationSeconds: 44,
    reverse: true,
    width: 44,
    height: 44,
    cardRadius: 16,
    rotation: -7,
    icon: MingCuteIcons.mgc_compass_line,
    gradient: _orbGradient(FaroColors.butter),
    foreground: FaroColors.faceInk,
    bobSeconds: 14,
    bobAmplitude: 3,
    flyX: -30,
    flyY: -12,
  ),
  _OrbCard(
    angle: 30,
    radius: 110,
    durationSeconds: 38,
    reverse: false,
    width: 44,
    height: 44,
    cardRadius: 16,
    rotation: 6,
    icon: MingCuteIcons.mgc_book_2_line,
    gradient: _orbGradient(FaroColors.mint),
    foreground: FaroColors.mintInk,
    bobSeconds: 9,
    bobAmplitude: 3,
    flyX: 28,
    flyY: 14,
  ),
  _OrbCard(
    angle: -112,
    radius: 110,
    durationSeconds: 42,
    reverse: true,
    width: 44,
    height: 44,
    cardRadius: 16,
    rotation: -4,
    icon: MingCuteIcons.mgc_calendar_line,
    gradient: _orbGradient(FaroColors.lavender),
    foreground: FaroColors.purpleInk,
    bobSeconds: 14,
    bobAmplitude: 4,
    flyX: -20,
    flyY: -22,
  ),
];

class FaroOnboardingConstellation extends StatefulWidget {
  const FaroOnboardingConstellation({
    super.key,
    required this.reduceMotion,
    this.label = 'Perfil',
    this.semanticLabel = 'Paso 1 de 3: Perfil',
  });

  final bool reduceMotion;
  final String label;
  final String semanticLabel;

  @override
  State<FaroOnboardingConstellation> createState() =>
      _FaroOnboardingConstellationState();
}

class _FaroOnboardingConstellationState
    extends State<FaroOnboardingConstellation>
    with TickerProviderStateMixin {
  static const double _sceneHeight = 392;
  static const double _flyBaseMs = 180;
  static const double _flyMs = 420;
  static const double _ambientSeconds = 60;
  static const double _coreDelayMs = 420;

  late final AnimationController _fly;
  late final AnimationController _ambient;
  late final AnimationController _corePop;
  late final AnimationController _spring;
  bool _started = false;
  Offset _drag = Offset.zero;
  Offset _releaseFrom = Offset.zero;

  double get _flyTotalMs =>
      _flyBaseMs + FaroMotion.stagger.inMilliseconds * (_orbCards.length - 1) + _flyMs;

  @override
  void initState() {
    super.initState();
    _fly = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: _flyTotalMs.round()),
    );
    _ambient = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 60),
    );
    _corePop = AnimationController(
      vsync: this,
      duration: Duration(
        milliseconds: (_coreDelayMs + FaroMotion.spring.inMilliseconds).round(),
      ),
    );
    _spring = AnimationController(vsync: this, duration: FaroMotion.spring);
    _spring.value = 1;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduce = widget.reduceMotion;
    if (reduce) {
      _fly.value = 1;
      _corePop.value = 1;
      _ambient.stop();
      _spring.stop();
      return;
    }
    if (!_started) {
      _started = true;
      _fly.forward();
      _corePop.forward();
      _ambient.repeat();
    }
  }

  @override
  void dispose() {
    _fly.dispose();
    _ambient.dispose();
    _corePop.dispose();
    _spring.dispose();
    super.dispose();
  }

  double _flyT(int index) {
    if (widget.reduceMotion) return 1;
    final elapsed = _fly.value * _flyTotalMs;
    final start =
        _flyBaseMs + FaroMotion.stagger.inMilliseconds * index.toDouble();
    final local = ((elapsed - start) / _flyMs).clamp(0.0, 1.0);
    return FaroMotion.ease.transform(local);
  }

  double _coreT() {
    if (widget.reduceMotion) return 1;
    final total = _coreDelayMs + FaroMotion.spring.inMilliseconds;
    final elapsed = _corePop.value * total;
    final local = ((elapsed - _coreDelayMs) / FaroMotion.spring.inMilliseconds)
        .clamp(0.0, 1.0);
    return FaroMotion.springCurve.transform(local);
  }

  Widget _ring(double size, {required bool dashed}) {
    if (!dashed) {
      return Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(
            color: FaroColors.lavender.withValues(alpha: 0.62),
          ),
        ),
      );
    }
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _DashedRingPainter(
          color: FaroColors.lavenderDeep.withValues(alpha: 0.26),
        ),
      ),
    );
  }

  Widget _card(_OrbCard c, double flyT) {
    final ring = c.ring;
    final dot = c.dotColor;
    return Opacity(
      opacity: 0.35 + 0.65 * flyT,
      child: Transform.scale(
        scale: 0.82 + 0.18 * flyT,
        child: Transform.translate(
          offset: Offset(c.flyX * (1 - flyT), c.flyY * (1 - flyT)),
          child: Transform.rotate(
            angle: c.rotation * math.pi / 180,
            child: Container(
              width: c.width,
              height: c.height,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: c.gradient,
                ),
                borderRadius: BorderRadius.circular(c.cardRadius),
                border: Border.all(
                  color: FaroColors.paper.withValues(alpha: 0.95),
                  width: 1.5,
                ),
                boxShadow: <BoxShadow>[
                  if (ring != null)
                    BoxShadow(color: ring, blurRadius: 0, spreadRadius: 2.5),
                  BoxShadow(
                    color: FaroColors.ink.withValues(alpha: 0.42),
                    offset: const Offset(0, 10),
                    blurRadius: 18,
                    spreadRadius: -12,
                  ),
                  BoxShadow(
                    color: FaroColors.purpleDeepest.withValues(alpha: 0.55),
                    offset: const Offset(0, 8),
                    blurRadius: 16,
                    spreadRadius: -12,
                  ),
                ],
              ),
              child: Stack(
                alignment: Alignment.center,
                children: <Widget>[
                  Icon(c.icon, size: 22, color: c.foreground),
                  if (dot != null)
                    Positioned(
                      top: 5,
                      right: 5,
                      child: Container(
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: dot,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: FaroColors.paper.withValues(alpha: 0.90),
                            width: 1.5,
                          ),
                        ),
                      ),
                    ),
                  if (c.star)
                    Positioned(
                      top: 3,
                      right: 3,
                      child: Icon(
                        MingCuteIcons.mgc_sparkles_fill,
                        size: 11,
                        color: FaroColors.spark,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _halo() {
    final halo = ImageFiltered(
      imageFilter: ui.ImageFilter.blur(sigmaX: 8, sigmaY: 8),
      child: Container(
        width: 256,
        height: 156,
        decoration: BoxDecoration(
          borderRadius: const BorderRadius.all(Radius.elliptical(128, 78)),
          gradient: RadialGradient(
            colors: <Color>[
              FaroColors.lavender.withValues(alpha: 0.98),
              FaroColors.purpleSoft.withValues(alpha: 0.50),
              FaroColors.lavenderDeep.withValues(alpha: 0),
            ],
            stops: const <double>[0, 0.52, 0.78],
          ),
        ),
      ),
    );
    return FaroOnboardingBreath(
      builder: (context, child, w) {
        return Opacity(
          opacity: 0.55 + 0.37 * w,
          child: Transform.scale(scale: 0.94 + 0.11 * w, child: child),
        );
      },
      child: Opacity(opacity: 0.72, child: halo),
    );
  }

  Widget _corePill() {
    final popT = _coreT();
    final label = Text(
      widget.label,
      style: FaroText.bodyMd.copyWith(
        fontSize: 17,
        height: 20 / 17,
        fontWeight: FontWeight.w900,
        letterSpacing: -0.34,
        color: FaroColors.purpleInk,
      ),
    );
    final dot = FaroOnboardingBreath(
      builder: (context, child, w) {
        return Opacity(
          opacity: 0.5 + 0.5 * w,
          child: Transform.scale(scale: 0.84 + 0.26 * w, child: child),
        );
      },
      child: Container(
        width: 9,
        height: 9,
        decoration: BoxDecoration(
          color: FaroColors.lavenderDeep,
          shape: BoxShape.circle,
          boxShadow: <BoxShadow>[
            BoxShadow(
              color: FaroColors.lavenderDeep.withValues(alpha: 0.20),
              blurRadius: 0,
              spreadRadius: 3,
            ),
          ],
        ),
      ),
    );

    final pill = ClipRRect(
      borderRadius: BorderRadius.circular(FaroRadii.full),
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(
          sigmaX: FaroGlass.blurSmall,
          sigmaY: FaroGlass.blurSmall,
        ),
        child: Container(
          height: 54,
          padding: const EdgeInsets.only(left: 10, right: 17),
          decoration: BoxDecoration(
            color: FaroColors.paper.withValues(alpha: 0.58),
            borderRadius: BorderRadius.circular(FaroRadii.full),
            border: Border.all(
              color: FaroColors.paper.withValues(alpha: 0.95),
            ),
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: FaroColors.lavenderDeep.withValues(alpha: 0.20),
                blurRadius: 0,
                spreadRadius: 1,
              ),
              BoxShadow(
                color: FaroColors.purpleDeepest.withValues(alpha: 0.85),
                offset: const Offset(0, 18),
                blurRadius: 30,
                spreadRadius: -16,
              ),
              BoxShadow(
                color: FaroColors.lavenderDeep.withValues(alpha: 0.45),
                blurRadius: 26,
              ),
            ],
          ),
          child: Stack(
            alignment: Alignment.center,
            children: <Widget>[
              Positioned.fill(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(FaroRadii.full),
                  child: const FaroOnboardingSheen(),
                ),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  FaroOnboardingSquircleIcon(
                    icon: MingCuteIcons.mgc_compass_line,
                    size: 32,
                    radius: 11,
                    gradient: const <Color>[
                      FaroColors.lavender,
                      FaroColors.paper,
                      FaroColors.lavenderDeep,
                    ],
                    foreground: FaroColors.purpleInk,
                  ),
                  const SizedBox(width: 9),
                  label,
                  const SizedBox(width: 9),
                  dot,
                ],
              ),
            ],
          ),
        ),
      ),
    );

    return Transform.scale(scale: 0.86 + 0.14 * popT, child: pill);
  }

  @override
  Widget build(BuildContext context) {
    final reduce = widget.reduceMotion;
    return Semantics(
      container: true,
      label: 'Constelación de tarjetas náuticas alrededor del paso Perfil',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onHorizontalDragStart: reduce
            ? null
            : (_) {
                _spring.stop();
              },
        onHorizontalDragUpdate: reduce
            ? null
            : (details) {
                setState(() {
                  _drag += Offset(details.delta.dx, 0);
                });
              },
        onHorizontalDragEnd: reduce
            ? null
            : (_) {
                setState(() {
                  _releaseFrom = _drag;
                  _drag = Offset.zero;
                });
                _spring.forward(from: 0);
              },
        child: SizedBox(
          height: _sceneHeight,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth;
              final center = Offset(width / 2, _sceneHeight / 2);
              return AnimatedBuilder(
                animation: Listenable.merge(<Listenable>[
                  _fly,
                  _ambient,
                  _corePop,
                  _spring,
                ]),
                builder: (context, _) {
                  final ambientT = reduce ? 0.0 : _ambient.value;
                  final springT = reduce
                      ? 1.0
                      : FaroMotion.springCurve.transform(_spring.value);
                  final dragOffset =
                      _drag + _releaseFrom * (1 - springT);
                  final cards = <Widget>[];
                  for (var i = 0; i < _orbCards.length; i++) {
                    final c = _orbCards[i];
                    final angleDeg = c.angle +
                        (c.reverse ? -1 : 1) *
                            360 *
                            (ambientT *
                                _ambientSeconds /
                                c.durationSeconds);
                    final rad = angleDeg * math.pi / 180;
                    final bob = math.sin(
                          2 *
                              math.pi *
                              (ambientT * _ambientSeconds / c.bobSeconds),
                        ) *
                        c.bobAmplitude;
                    final pos = center +
                        Offset(
                          math.cos(rad) * c.radius,
                          math.sin(rad) * c.radius + bob,
                        );
                    cards.add(
                      Positioned(
                        left: pos.dx - c.width / 2,
                        top: pos.dy - c.height / 2,
                        child: _card(c, _flyT(i)),
                      ),
                    );
                  }

                  return Transform.translate(
                    offset: dragOffset,
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: <Widget>[
                        Positioned(
                          left: center.dx - 125,
                          top: center.dy - 125,
                          child: IgnorePointer(
                            child: Container(
                              width: 250,
                              height: 250,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: RadialGradient(
                                  colors: <Color>[
                                    FaroColors.lavender
                                        .withValues(alpha: 0.58),
                                    FaroColors.lavender.withValues(alpha: 0),
                                  ],
                                  stops: const <double>[0, 0.74],
                                ),
                              ),
                            ),
                          ),
                        ),
                        Positioned(
                          left: center.dx - 186,
                          top: center.dy - 186,
                          child: IgnorePointer(child: _ring(372, dashed: false)),
                        ),
                        Positioned(
                          left: center.dx - 154,
                          top: center.dy - 154,
                          child: IgnorePointer(
                            child: Transform.rotate(
                              angle: ambientT * 2 * math.pi,
                              child: _ring(308, dashed: true),
                            ),
                          ),
                        ),
                        ...cards,
                        Positioned.fill(
                          child: Center(
                            child: Stack(
                              alignment: Alignment.center,
                              clipBehavior: Clip.none,
                              children: <Widget>[
                                _halo(),
                                Semantics(
                                  container: true,
                                  excludeSemantics: true,
                                  label: widget.semanticLabel,
                                  child: _corePill(),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              );
            },
          ),
        ),
      ),
    );
  }
}

class _DashedRingPainter extends CustomPainter {
  const _DashedRingPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    final radius = size.width / 2;
    final center = Offset(radius, radius);
    const segments = 48;
    const sweep = (2 * math.pi) / segments;
    final rect = Rect.fromCircle(center: center, radius: radius);
    for (var i = 0; i < segments; i++) {
      canvas.drawArc(rect, i * sweep, sweep * 0.55, false, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _DashedRingPainter oldDelegate) =>
      oldDelegate.color != color;
}

// -----------------------------------------------------------------------------
// Escena 2 · card héroe con las 7 auto-etiquetas haciendo pop
// -----------------------------------------------------------------------------

class FaroOnboardingHeroScene extends StatelessWidget {
  const FaroOnboardingHeroScene({
    super.key,
    required this.reduceMotion,
    required this.cashBalance,
    required this.cardBalance,
  });

  final bool reduceMotion;
  final double cashBalance;
  final double cardBalance;

  static const List<(String, IconData, int, Color, Color, Color)> _tags =
      <(String, IconData, int, Color, Color, Color)>[
    (
      'Comida',
      MingCuteIcons.mgc_shopping_bag_1_line,
      0,
      FaroColors.butter,
      FaroColors.faceInk,
      FaroColors.peach,
    ),
    (
      'Salario',
      MingCuteIcons.mgc_coin_line,
      1,
      FaroColors.mint,
      FaroColors.mintInk,
      FaroColors.mint,
    ),
    (
      'Transporte',
      MingCuteIcons.mgc_car_line,
      2,
      FaroColors.peach,
      FaroColors.faceInk,
      FaroColors.apricot,
    ),
    (
      'Freelance',
      MingCuteIcons.mgc_computer_line,
      3,
      FaroColors.mint,
      FaroColors.mintInk,
      FaroColors.mint,
    ),
    (
      'Servicios',
      MingCuteIcons.mgc_tag_line,
      4,
      FaroColors.apricot,
      FaroColors.faceInk,
      FaroColors.apricot,
    ),
    (
      'Salud',
      MingCuteIcons.mgc_heart_line,
      5,
      FaroColors.pinkSoft,
      FaroColors.pinkInk,
      FaroColors.pinkSoft,
    ),
    (
      'Entretenimiento',
      MingCuteIcons.mgc_game_2_line,
      6,
      FaroColors.lavender,
      FaroColors.purpleInk,
      FaroColors.lavender,
    ),
  ];

  Widget _amount({
    required IconData icon,
    required String text,
    required List<Color> gradient,
    required Color foreground,
  }) {
    return Container(
      height: 25,
      padding: const EdgeInsets.only(left: 4, right: 7),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: gradient,
        ),
        borderRadius: BorderRadius.circular(FaroRadii.full),
        border: Border.all(
          color: FaroColors.paper.withValues(alpha: 0.94),
        ),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: FaroColors.ink.withValues(alpha: 0.45),
            offset: const Offset(0, 6),
            blurRadius: 10,
            spreadRadius: -8,
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Container(
            width: 17,
            height: 17,
            decoration: BoxDecoration(
              color: FaroColors.paper.withValues(alpha: 0.78),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Center(child: Icon(icon, size: 10, color: foreground)),
          ),
          const SizedBox(width: 4),
          Text(
            text,
            style: FaroText.bodySm.copyWith(
              fontSize: 8.8,
              height: 11 / 8.8,
              fontWeight: FontWeight.w800,
              color: foreground,
              fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }

  Widget _microTag(String text) {
    return Container(
      height: 19,
      padding: const EdgeInsets.symmetric(horizontal: 6),
      decoration: BoxDecoration(
        color: FaroColors.paper.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(FaroRadii.full),
        border: Border.all(
          color: FaroColors.paper.withValues(alpha: 0.94),
        ),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: FaroColors.ink.withValues(alpha: 0.45),
            offset: const Offset(0, 5),
            blurRadius: 8,
            spreadRadius: -7,
          ),
        ],
      ),
      child: Center(
        child: Text(
          text,
          style: FaroText.bodySm.copyWith(
            fontSize: 8.3,
            height: 10 / 8.3,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.33,
            color: FaroColors.ink.withValues(alpha: 0.76),
            fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
          ),
        ),
      ),
    );
  }

  Widget _heroCard() {
    return Container(
      width: 226,
      height: 160,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(FaroRadii.card),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[
            FaroColors.paper,
            FaroColors.lavender,
            FaroColors.mint,
          ],
          stops: <double>[0, 0.42, 1],
        ),
        border: Border.all(color: FaroColors.paper, width: 2.5),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: FaroColors.ink.withValues(alpha: 0.45),
            offset: const Offset(0, 16),
            blurRadius: 30,
            spreadRadius: -24,
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(FaroRadii.xl),
        child: Stack(
          children: <Widget>[
            const Positioned.fill(
              child: CustomPaint(painter: _HeroArtPainter()),
            ),
            Positioned(
              left: 8,
              top: 8,
              child: _microTag('Bs.'),
            ),
            Positioned(
              right: 8,
              top: 8,
              child: _microTag('0.00'),
            ),
            Positioned(
              left: 8,
              right: 8,
              bottom: 8,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    _amount(
                      icon: MingCuteIcons.mgc_coin_line,
                      text: '${cashBalance.toStringAsFixed(2)} Bs.',
                      gradient: const <Color>[
                        FaroColors.paper,
                        FaroColors.mint,
                      ],
                      foreground: FaroColors.mintInk,
                    ),
                    const SizedBox(width: 5),
                    _amount(
                      icon: MingCuteIcons.mgc_bank_card_line,
                      text: '${cardBalance.toStringAsFixed(2)} Bs.',
                      gradient: const <Color>[
                        FaroColors.paper,
                        FaroColors.butter,
                      ],
                      foreground: FaroColors.ink,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _tag(
    (String, IconData, int, Color, Color, Color) data,
    Alignment alignment,
  ) {
    final (label, icon, index, background, foreground, ring) = data;
    return Align(
      alignment: alignment,
      child: FaroOnboardingAutoTag(
        label: label,
        icon: icon,
        index: index,
        iconBackground: background,
        iconForeground: foreground,
        ringColor: ring.withValues(alpha: 0.70),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 204,
      child: Stack(
        clipBehavior: Clip.none,
        children: <Widget>[
          Positioned(
            left: 0,
            right: 0,
            top: 12,
            child: Center(child: _heroCard()),
          ),
          _tag(_tags[0], const Alignment(-1, -1)),
          _tag(_tags[1], const Alignment(1, -1)),
          _tag(_tags[2], const Alignment(-0.94, -0.44)),
          _tag(_tags[3], const Alignment(0.94, -0.40)),
          _tag(_tags[4], const Alignment(-1, 0.16)),
          _tag(_tags[5], const Alignment(1, 0.20)),
          _tag(_tags[6], const Alignment(0, 1)),
        ],
      ),
    );
  }
}

class _HeroArtPainter extends CustomPainter {
  const _HeroArtPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / 226;
    final sy = size.height / 160;
    canvas.save();
    canvas.scale(sx, sy);

    Paint fill(Color color, double opacity) => Paint()
      ..color = color.withValues(alpha: opacity)
      ..style = PaintingStyle.fill;

    // Sol y halo
    canvas.drawCircle(const Offset(176, 36), 30, fill(FaroColors.butter, 0.55));
    canvas.drawCircle(const Offset(176, 36), 18, fill(FaroColors.spark, 0.55));

    // Faro
    final tower = Path()
      ..moveTo(158, 80)
      ..lineTo(186, 80)
      ..lineTo(183, 46)
      ..lineTo(161, 46)
      ..close();
    canvas.drawPath(tower, fill(FaroColors.paper, 0.92));
    final stripe = Paint()
      ..color = FaroColors.orangeDeep.withValues(alpha: 0.72)
      ..strokeWidth = 5;
    canvas.drawLine(const Offset(160, 64), const Offset(184, 64), stripe);
    canvas.drawLine(const Offset(159, 74), const Offset(185, 74), stripe);
    final roof = Path()
      ..moveTo(157, 48)
      ..lineTo(172, 34)
      ..lineTo(187, 48)
      ..close();
    canvas.drawPath(roof, fill(FaroColors.pink, 0.90));
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(164, 46, 16, 11),
        const Radius.circular(3.5),
      ),
      fill(FaroColors.butter, 1),
    );
    final door = Path()
      ..moveTo(166, 118)
      ..lineTo(166, 109)
      ..arcToPoint(
        const Offset(178, 109),
        radius: const Radius.circular(6),
      )
      ..lineTo(178, 118)
      ..close();
    canvas.drawPath(door, fill(FaroColors.purpleInk, 0.55));

    // Velero
    final mast = Paint()
      ..color = FaroColors.purpleInk.withValues(alpha: 0.72)
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(const Offset(76, 54), const Offset(76, 120), mast);
    final sailLeft = Path()
      ..moveTo(72, 58)
      ..lineTo(42, 108)
      ..lineTo(72, 108)
      ..close();
    canvas.drawPath(sailLeft, fill(FaroColors.paper, 0.95));
    final sailRight = Path()
      ..moveTo(80, 66)
      ..lineTo(106, 108)
      ..lineTo(80, 108)
      ..close();
    canvas.drawPath(sailRight, fill(FaroColors.orange, 0.82));
    final hull = Path()
      ..moveTo(40, 110)
      ..lineTo(112, 110)
      ..lineTo(102, 126)
      ..lineTo(50, 126)
      ..close();
    canvas.drawPath(hull, fill(FaroColors.purpleDeep, 0.72));

    // Olas
    final wave = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 4
      ..color = FaroColors.mintDeep.withValues(alpha: 0.55);
    final path = Path()
      ..moveTo(36, 128)
      ..cubicTo(52, 121, 68, 121, 84, 128)
      ..cubicTo(100, 135, 116, 135, 132, 128)
      ..cubicTo(148, 121, 164, 121, 180, 128);
    canvas.drawPath(path, wave);
    final wave2 = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 3
      ..color = FaroColors.lavenderDeep.withValues(alpha: 0.46);
    final path2 = Path()
      ..moveTo(30, 140)
      ..cubicTo(48, 133, 66, 133, 84, 140)
      ..cubicTo(102, 147, 120, 147, 138, 140)
      ..cubicTo(156, 133, 174, 133, 192, 140);
    canvas.drawPath(path2, wave2);

    // Chispa y puntos
    final spark = Path()
      ..moveTo(198, 86)
      ..cubicTo(199, 91, 200.8, 92.8, 205.8, 93.8)
      ..cubicTo(200.8, 94.8, 199, 96.6, 198, 101.6)
      ..cubicTo(197, 96.6, 195.2, 94.8, 190.2, 93.8)
      ..cubicTo(195.2, 92.8, 197, 91, 198, 86)
      ..close();
    canvas.drawPath(spark, fill(FaroColors.spark, 0.90));
    canvas.drawCircle(const Offset(30, 34), 4, fill(FaroColors.mint, 0.85));
    canvas.drawCircle(const Offset(128, 22), 3.2, fill(FaroColors.pink, 0.50));

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _HeroArtPainter oldDelegate) => false;
}

// -----------------------------------------------------------------------------
// Escena 3 · nube de tarjetas + barra que escribe/filtra
// -----------------------------------------------------------------------------

class _MiniCard {
  const _MiniCard({
    required this.left,
    required this.top,
    required this.width,
    required this.height,
    required this.rotation,
    required this.icon,
    required this.background,
    required this.foreground,
    required this.index,
    this.hit = false,
    this.pinkRing = false,
  });

  final double left;
  final double top;
  final double width;
  final double height;
  final double rotation;
  final IconData icon;
  final Color background;
  final Color foreground;
  final int index;
  final bool hit;
  final bool pinkRing;
}

const List<_MiniCard> _miniCards = <_MiniCard>[
  _MiniCard(
    left: 116,
    top: 2,
    width: 46,
    height: 52,
    rotation: -4,
    icon: MingCuteIcons.mgc_lighthouse_line,
    background: FaroColors.butter,
    foreground: FaroColors.faceInk,
    index: 0,
    hit: true,
  ),
  _MiniCard(
    left: 170,
    top: 10,
    width: 38,
    height: 40,
    rotation: 3,
    icon: MingCuteIcons.mgc_sailboat_line,
    background: FaroColors.lavender,
    foreground: FaroColors.purpleInk,
    index: 1,
  ),
  _MiniCard(
    left: 218,
    top: 4,
    width: 38,
    height: 44,
    rotation: -2,
    icon: MingCuteIcons.mgc_book_2_line,
    background: FaroColors.lavender,
    foreground: FaroColors.purpleInk,
    index: 2,
    hit: true,
    pinkRing: true,
  ),
  _MiniCard(
    left: 124,
    top: 58,
    width: 34,
    height: 34,
    rotation: 4,
    icon: MingCuteIcons.mgc_compass_line,
    background: FaroColors.pinkSoft,
    foreground: FaroColors.pinkInk,
    index: 3,
  ),
  _MiniCard(
    left: 170,
    top: 60,
    width: 42,
    height: 34,
    rotation: -3,
    icon: MingCuteIcons.mgc_coin_line,
    background: FaroColors.butter,
    foreground: FaroColors.faceInk,
    index: 4,
  ),
  _MiniCard(
    left: 220,
    top: 58,
    width: 40,
    height: 38,
    rotation: 2,
    icon: MingCuteIcons.mgc_map_line,
    background: FaroColors.mint,
    foreground: FaroColors.mintInk,
    index: 5,
  ),
  _MiniCard(
    left: 138,
    top: 198,
    width: 40,
    height: 32,
    rotation: -3,
    icon: MingCuteIcons.mgc_bank_card_line,
    background: FaroColors.mint,
    foreground: FaroColors.mintInk,
    index: 6,
  ),
  _MiniCard(
    left: 184,
    top: 192,
    width: 32,
    height: 38,
    rotation: 2,
    icon: MingCuteIcons.mgc_calendar_line,
    background: FaroColors.butter,
    foreground: FaroColors.faceInk,
    index: 7,
  ),
  _MiniCard(
    left: 222,
    top: 198,
    width: 32,
    height: 32,
    rotation: -2,
    icon: MingCuteIcons.mgc_face_line,
    background: FaroColors.mint,
    foreground: FaroColors.mintInk,
    index: 8,
  ),
];

class _DataTag {
  const _DataTag({
    required this.label,
    required this.icon,
    required this.index,
    required this.alignment,
    this.total = false,
  });

  final String label;
  final IconData icon;
  final int index;
  final Alignment alignment;
  final bool total;
}

const List<_DataTag> _dataTags = <_DataTag>[
  _DataTag(
    label: 'NOMBRE',
    icon: MingCuteIcons.mgc_user_3_line,
    index: 2,
    alignment: Alignment(-1, -1),
  ),
  _DataTag(
    label: 'EDAD',
    icon: MingCuteIcons.mgc_cake_line,
    index: 3,
    alignment: Alignment(1, -1),
  ),
  _DataTag(
    label: 'CUMPLEAÑOS',
    icon: MingCuteIcons.mgc_calendar_line,
    index: 4,
    alignment: Alignment(-1, -0.62),
  ),
  _DataTag(
    label: 'SALDO EFECTIVO',
    icon: MingCuteIcons.mgc_coin_line,
    index: 5,
    alignment: Alignment(1, -0.62),
  ),
  _DataTag(
    label: 'SALDO TARJETA',
    icon: MingCuteIcons.mgc_bank_card_line,
    index: 6,
    alignment: Alignment(-1, 1),
  ),
  _DataTag(
    label: 'TOTAL INICIAL',
    icon: MingCuteIcons.mgc_wallet_line,
    index: 7,
    alignment: Alignment(1, 0.94),
    total: true,
  ),
];

class FaroOnboardingReviewScene extends StatefulWidget {
  const FaroOnboardingReviewScene({super.key, required this.reduceMotion});

  final bool reduceMotion;

  @override
  State<FaroOnboardingReviewScene> createState() =>
      _FaroOnboardingReviewSceneState();
}

class _FaroOnboardingReviewSceneState extends State<FaroOnboardingReviewScene>
    with SingleTickerProviderStateMixin {
  static const double _totalMs = 1000;
  static const List<String> _words = <String>[
    'CREDENCIALES',
    'DE',
    'A',
    'BORDO',
  ];

  late final AnimationController _controller;
  bool _started = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (widget.reduceMotion) {
      _controller.value = 1;
    } else if (!_started) {
      _started = true;
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  double _phase(double t, double startMs, double endMs) {
    final s = startMs / _totalMs;
    final e = endMs / _totalMs;
    if (t <= s) return 0;
    if (t >= e) return 1;
    return FaroMotion.ease.transform((t - s) / (e - s));
  }

  Widget _miniCard(_MiniCard c, double t) {
    final start = FaroMotion.stagger.inMilliseconds * c.index.toDouble();
    final p = _phase(t, start, start + FaroMotion.state.inMilliseconds);
    final opacity = c.hit ? 0.96 : 0.58 + 0.38 * p;
    final ringColor = c.pinkRing
        ? FaroColors.pink.withValues(alpha: 0.34)
        : FaroColors.butter.withValues(alpha: 0.78);
    return Opacity(
      opacity: widget.reduceMotion ? (c.hit ? 0.96 : 0.58) : opacity,
      child: Transform.translate(
        offset: Offset(0, 10 * (1 - p)),
        child: Transform.scale(
          scale: 0.9 + 0.1 * p,
          child: Transform.rotate(
            angle: c.rotation * math.pi / 180,
            child: Container(
              width: c.width,
              height: c.height,
              decoration: BoxDecoration(
                color: FaroColors.paper,
                borderRadius: BorderRadius.circular(13),
                border: Border.all(
                  color: FaroColors.paper.withValues(alpha: 0.95),
                ),
                boxShadow: <BoxShadow>[
                  if (c.hit)
                    BoxShadow(
                      color: ringColor,
                      blurRadius: 0,
                      spreadRadius: 3,
                    ),
                  BoxShadow(
                    color: FaroColors.ink.withValues(alpha: 0.50),
                    offset: const Offset(0, 10),
                    blurRadius: 16,
                    spreadRadius: -14,
                  ),
                ],
              ),
              child: Center(
                child: Container(
                  width: c.width * 0.62,
                  height: c.width * 0.62,
                  decoration: BoxDecoration(
                    color: c.background,
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Center(
                    child: Icon(
                      c.icon,
                      size: c.width * 0.36,
                      color: c.foreground,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _dataTagChip(_DataTag tag, double t) {
    final start = FaroMotion.stagger.inMilliseconds * tag.index.toDouble();
    final p = _phase(t, start, start + FaroMotion.state.inMilliseconds);
    final iconBackground = tag.total
        ? FaroColors.paper.withValues(alpha: 0.72)
        : FaroColors.pinkSoft;
    final iconForeground = tag.total
        ? FaroColors.faceInk
        : FaroColors.pinkInk;
    final chip = Container(
      height: 26,
      padding: const EdgeInsets.only(left: 4, right: 8),
      decoration: BoxDecoration(
        color: tag.total ? null : FaroColors.paper.withValues(alpha: 0.88),
        gradient: tag.total
            ? const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: <Color>[FaroColors.butter, FaroColors.butterSoft],
              )
            : null,
        borderRadius: BorderRadius.circular(FaroRadii.full),
        border: Border.all(
          color: tag.total
              ? FaroColors.butter
              : FaroColors.pink.withValues(alpha: 0.80),
          width: tag.total ? 1 : 1.5,
        ),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: tag.total
                ? FaroColors.butter.withValues(alpha: 0.72)
                : FaroColors.pink.withValues(alpha: 0.18),
            blurRadius: 0,
            spreadRadius: 3,
          ),
          BoxShadow(
            color: FaroColors.ink.withValues(alpha: 0.50),
            offset: const Offset(0, 8),
            blurRadius: 14,
            spreadRadius: -12,
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Container(
            width: 16,
            height: 16,
            decoration: BoxDecoration(
              color: iconBackground,
              borderRadius: BorderRadius.circular(6),
            ),
            child: Center(
              child: Icon(tag.icon, size: 10, color: iconForeground),
            ),
          ),
          const SizedBox(width: 4),
          Text(
            tag.label,
            style: FaroText.labelXs.copyWith(
              fontSize: 8.5,
              height: 11 / 8.5,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.51,
              color: tag.total
                  ? FaroColors.ink
                  : FaroColors.ink.withValues(alpha: 0.82),
            ),
          ),
        ],
      ),
    );

    return Align(
      alignment: tag.alignment,
      child: Transform.translate(
        offset: Offset(0, 10 * (1 - p)),
        child: Transform.scale(scale: 0.9 + 0.1 * p, child: chip),
      ),
    );
  }

  Widget _bar(double t) {
    final wordWidgets = <Widget>[];
    for (var i = 0; i < _words.length; i++) {
      final start = FaroMotion.stagger.inMilliseconds * i.toDouble();
      final p = _phase(t, start, start + FaroMotion.state.inMilliseconds);
      if (i > 0) wordWidgets.add(const SizedBox(width: 4));
      wordWidgets.add(
        Transform.translate(
          offset: Offset(0, 4 * (1 - p)),
          child: Text(
            _words[i],
            style: FaroText.labelXs.copyWith(
              fontSize: 10,
              height: 13 / 10,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.2,
              color: FaroColors.ink.withValues(alpha: 0.86),
            ),
          ),
        ),
      );
    }

    final caret = FaroOnboardingBreath(
      builder: (context, child, w) {
        return Opacity(opacity: 0.3 + 0.7 * w, child: child);
      },
      child: Container(
        width: 1.5,
        height: 14,
        decoration: BoxDecoration(
          color: FaroColors.pink,
          borderRadius: BorderRadius.circular(2),
        ),
      ),
    );

    return FaroOnboardingGlass(
      borderRadius: BorderRadius.circular(FaroRadii.full),
      tint: FaroColors.paper.withValues(alpha: 0.56),
      borderColor: FaroColors.ink.withValues(alpha: 0.10),
      blur: FaroGlass.blurSmall,
      padding: const EdgeInsets.only(left: 7, right: 8),
      height: 46,
      boxShadow: <BoxShadow>[
        BoxShadow(
          color: FaroColors.ink.withValues(alpha: 0.55),
          offset: const Offset(0, 16),
          blurRadius: 26,
          spreadRadius: -18,
        ),
      ],
      child: Row(
        children: <Widget>[
          FaroOnboardingSquircleIcon(
            icon: MingCuteIcons.mgc_certificate_line,
            size: 32,
            radius: 11,
            gradient: const <Color>[FaroColors.butter, FaroColors.pinkSoft],
            foreground: FaroColors.pinkInk,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Semantics(
              container: true,
              label: 'Barra de revisión: CREDENCIALES DE A BORDO',
              excludeSemantics: true,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    ...wordWidgets,
                    const SizedBox(width: 3),
                    caret,
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 6),
          Container(
            width: 26,
            height: 26,
            decoration: BoxDecoration(
              color: FaroColors.mint,
              borderRadius: BorderRadius.circular(9),
            ),
            child: const Center(
              child: Icon(
                MingCuteIcons.mgc_shield_line,
                size: 14,
                color: FaroColors.mintInk,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final reduce = widget.reduceMotion;
    return SizedBox(
      height: 242,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          final t = reduce ? 1.0 : _controller.value;
          return Stack(
            clipBehavior: Clip.none,
            children: <Widget>[
              Positioned(
                left: 0,
                right: 0,
                top: 42,
                child: Center(
                  child: Container(
                    width: 310,
                    height: 120,
                    decoration: BoxDecoration(
                      borderRadius:
                          const BorderRadius.all(Radius.elliptical(155, 60)),
                      gradient: RadialGradient(
                        colors: <Color>[
                          FaroColors.butter.withValues(alpha: 0.60),
                          FaroColors.pinkSoft.withValues(alpha: 0.28),
                          FaroColors.pinkSoft.withValues(alpha: 0),
                        ],
                        stops: const <double>[0, 0.52, 0.78],
                      ),
                    ),
                  ),
                ),
              ),
              for (final c in _miniCards)
                Positioned(
                  left: c.left,
                  top: c.top,
                  child: IgnorePointer(child: _miniCard(c, t)),
                ),
              for (final tag in _dataTags)
                Positioned.fill(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 12,
                    ),
                    child: IgnorePointer(child: _dataTagChip(tag, t)),
                  ),
                ),
              Positioned(
                left: 0,
                right: 0,
                top: 104,
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 294),
                    child: _bar(t),
                  ),
                ),
              ),
              Positioned(
                left: 38,
                right: 38,
                top: 156,
                child: Text(
                  'Revisá la información antes de guardar tu perfil definitivo.',
                  textAlign: TextAlign.center,
                  style: FaroText.bodySm.copyWith(
                    fontSize: 10,
                    height: 13 / 10,
                    fontWeight: FontWeight.w700,
                    color: FaroColors.ink.withValues(alpha: 0.66),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// Filas de revisión del paso 3
// -----------------------------------------------------------------------------

class FaroOnboardingReviewRow extends StatelessWidget {
  const FaroOnboardingReviewRow({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    required this.iconBackground,
    required this.iconForeground,
    this.total = false,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color iconBackground;
  final Color iconForeground;
  final bool total;

  @override
  Widget build(BuildContext context) {
    final iconBox = FaroOnboardingSquircleIcon(
      icon: icon,
      size: total ? 34 : 30,
      radius: total ? 12 : 10,
      background: iconBackground,
      foreground: iconForeground,
      boxShadow: const <BoxShadow>[],
    );
    final copy = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Text(
          label,
          style: FaroText.labelXs.copyWith(
            fontSize: 9,
            height: 11 / 9,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.90,
            color: total
                ? FaroColors.purpleInk
                : FaroColors.ink.withValues(alpha: 0.62),
          ),
        ),
        const SizedBox(height: 1),
        Text(
          value,
          style: total
              ? FaroText.titleTile.copyWith(
                  fontSize: 23,
                  height: 24 / 23,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.92,
                  color: FaroColors.ink,
                  fontFeatures: const <FontFeature>[
                    FontFeature.tabularFigures(),
                  ],
                )
              : FaroText.bodyMd.copyWith(
                  fontSize: 13,
                  height: 16 / 13,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.13,
                  color: FaroColors.ink,
                ),
        ),
      ],
    );

    if (!total) {
      return ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 44),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
          child: Row(
            children: <Widget>[
              iconBox,
              const SizedBox(width: 10),
              Expanded(child: copy),
            ],
          ),
        ),
      );
    }

    return Container(
      constraints: const BoxConstraints(minHeight: 56),
      margin: const EdgeInsets.only(top: 3),
      padding: const EdgeInsets.fromLTRB(8, 6, 10, 6),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[
            FaroColors.butter,
            FaroColors.butter.withValues(alpha: 0.78),
            FaroColors.pinkSoft.withValues(alpha: 0.66),
          ],
          stops: const <double>[0, 0.46, 1],
        ),
        borderRadius: BorderRadius.circular(19),
        border: Border.all(
          color: FaroColors.pink.withValues(alpha: 0.28),
        ),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: FaroColors.pinkInk.withValues(alpha: 0.45),
            offset: const Offset(0, 12),
            blurRadius: 20,
            spreadRadius: -16,
          ),
        ],
      ),
      child: Row(
        children: <Widget>[
          iconBox,
          const SizedBox(width: 10),
          Expanded(child: copy),
          const SizedBox(width: 6),
          Container(
            width: 26,
            height: 26,
            decoration: BoxDecoration(
              color: FaroColors.paper.withValues(alpha: 0.78),
              shape: BoxShape.circle,
              border: Border.all(
                color: FaroColors.mintDeep.withValues(alpha: 0.24),
              ),
            ),
            child: const Center(
              child: Icon(
                MingCuteIcons.mgc_check_line,
                size: 15,
                color: FaroColors.mintInk,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// Date picker Faro (mantiene showDatePicker y el literal ACEPTAR del locale es)
// -----------------------------------------------------------------------------

Future<DateTime?> showFaroOnboardingDatePicker({
  required BuildContext context,
  required DateTime initialDate,
  required DateTime firstDate,
  required DateTime lastDate,
}) {
  final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
  return showDatePicker(
    context: context,
    initialDate: initialDate,
    firstDate: firstDate,
    lastDate: lastDate,
    builder: (pickerContext, child) {
      final theme = Theme.of(pickerContext);
      final media = MediaQuery.of(pickerContext);
      return MediaQuery(
        data: media.copyWith(disableAnimations: reduce),
        child: Theme(
          data: theme.copyWith(
            colorScheme: theme.colorScheme.copyWith(
              primary: FaroColors.purple,
              onPrimary: FaroColors.paper,
              surface: FaroColors.paper,
              onSurface: FaroColors.ink,
            ),
            datePickerTheme: DatePickerThemeData(
              backgroundColor: FaroColors.paper,
              surfaceTintColor: FaroColors.paper,
              headerBackgroundColor: FaroColors.lavender,
              headerForegroundColor: FaroColors.purpleInk,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(FaroRadii.card),
                side: const BorderSide(color: FaroColors.hairline),
              ),
            ),
          ),
          child: child!,
        ),
      );
    },
  );
}
