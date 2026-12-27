import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:vessel_app/shared/avatar/avatar_catalog.dart';
import 'package:vessel_app/shared/avatar/avatar_composer.dart';
import 'package:vessel_app/shared/avatar/faro_avatar.dart';
import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:ming_cute_icons/ming_cute_icons.dart';
import 'package:vessel_app/shared/ui/faro_tokens.dart';

// -----------------------------------------------------------------------------
// Backdrop Faro Pastel (lavanda/menta/durazno/rosa) + olas suaves
// -----------------------------------------------------------------------------

class FaroSettingsBackdrop extends StatelessWidget {
  const FaroSettingsBackdrop({super.key});

  @override
  Widget build(BuildContext context) {
    return const IgnorePointer(
      child: SizedBox.expand(
        child: CustomPaint(painter: _FaroSettingsBackdropPainter()),
      ),
    );
  }
}

class _FaroSettingsBackdropPainter extends CustomPainter {
  const _FaroSettingsBackdropPainter();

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
          color.withValues(alpha: color.a * 0.55),
          color.withValues(alpha: 0),
        ],
        stops: const <double>[0, 0.4, 0.78],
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
    _wash(
      canvas,
      size,
      Offset(size.width, 0),
      250,
      FaroColors.lavender.withValues(alpha: 0.72),
    );
    _wash(
      canvas,
      size,
      Offset(0, size.height * 0.28),
      220,
      FaroColors.pinkSoft.withValues(alpha: 0.48),
    );
    _wash(
      canvas,
      size,
      Offset(size.width, size.height * 0.48),
      200,
      FaroColors.pinkSoft.withValues(alpha: 0.34),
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
      FaroColors.peach.withValues(alpha: 0.95),
    );
    _wave(
      canvas,
      size,
      0,
      size.height * 0.10,
      FaroColors.lavender.withValues(alpha: 0.28),
      18,
    );
    _wave(
      canvas,
      size,
      size.height * 0.94,
      size.height * 0.08,
      FaroColors.mint.withValues(alpha: 0.38),
      18,
    );
  }

  @override
  bool shouldRepaint(covariant _FaroSettingsBackdropPainter oldDelegate) =>
      false;
}

// -----------------------------------------------------------------------------
// Press feedback Faro (press 140 ms, .96 / .985)
// -----------------------------------------------------------------------------

class FaroSettingsPressable extends StatefulWidget {
  const FaroSettingsPressable({
    super.key,
    required this.child,
    this.onTap,
    this.scale = 0.985,
    this.semanticLabel,
    this.button = true,
    this.selected,
    this.toggled,
    this.excludeSemantics,
  });

  final Widget child;
  final VoidCallback? onTap;
  final double scale;
  final String? semanticLabel;
  final bool button;
  final bool? selected;
  final bool? toggled;
  final bool? excludeSemantics;

  @override
  State<FaroSettingsPressable> createState() => _FaroSettingsPressableState();
}

class _FaroSettingsPressableState extends State<FaroSettingsPressable> {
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
      selected: widget.selected,
      toggled: widget.toggled,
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
// Reveal escalonado (page 420 ms + stagger 60 ms, sin opacity 0 inicial)
// -----------------------------------------------------------------------------

class FaroSettingsReveal extends StatefulWidget {
  const FaroSettingsReveal({super.key, required this.index, required this.child});

  final int index;
  final Widget child;

  @override
  State<FaroSettingsReveal> createState() => _FaroSettingsRevealState();
}

class _FaroSettingsRevealState extends State<FaroSettingsReveal>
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
    return FadeTransition(
      key: ValueKey<String>('settings_section_fade_${widget.index}'),
      opacity: const AlwaysStoppedAnimation<double>(1),
      child: AnimatedBuilder(
        animation: _progress,
        child: widget.child,
        builder: (context, child) {
          final offset = 8 * (1 - _progress.value.clamp(0.0, 1.0));
          return Transform.translate(offset: Offset(0, offset), child: child);
        },
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// Sheen diagonal 1500 ms / dot latiendo 1000 ms / bounce / spring
// -----------------------------------------------------------------------------

class FaroSettingsSheen extends StatefulWidget {
  const FaroSettingsSheen({super.key, this.angle = 16});

  final double angle;

  @override
  State<FaroSettingsSheen> createState() => _FaroSettingsSheenState();
}

class _FaroSettingsSheenState extends State<FaroSettingsSheen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  bool _started = false;
  bool _reduceMotion = false;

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
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_reduceMotion) return const SizedBox.shrink();
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          final t = FaroMotion.ease.transform(_controller.value);
          final dx = -0.7 + 1.4 * t;
          final opacity = t <= 0.22
              ? (t / 0.22) * 0.9
              : (1 - ((t - 0.22) / 0.78).clamp(0.0, 1.0)) * 0.9;
          return Opacity(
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
                        FaroColors.paper.withValues(alpha: 0.24),
                        FaroColors.paper.withValues(alpha: 0.40),
                        FaroColors.paper.withValues(alpha: 0.24),
                        FaroColors.paper.withValues(alpha: 0),
                      ],
                      stops: const <double>[0, 0.44, 0.5, 0.56, 1],
                    ),
                  ),
                  child: const SizedBox.expand(),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class FaroSettingsLiveDot extends StatefulWidget {
  const FaroSettingsLiveDot({
    super.key,
    required this.color,
    this.size = 6,
  });

  final Color color;
  final double size;

  @override
  State<FaroSettingsLiveDot> createState() => _FaroSettingsLiveDotState();
}

class _FaroSettingsLiveDotState extends State<FaroSettingsLiveDot>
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
    _reduceMotion = reduce;
    if (reduce) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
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
    final dot = DecoratedBox(
      decoration: BoxDecoration(
        color: widget.color,
        shape: BoxShape.circle,
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: widget.color.withValues(alpha: 0.22),
            spreadRadius: 2,
          ),
        ],
      ),
      child: SizedBox(width: widget.size, height: widget.size),
    );
    if (_reduceMotion) return dot;
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final w = (math.sin(_controller.value * 2 * math.pi) + 1) / 2;
        return Opacity(
          opacity: 0.45 + 0.55 * w,
          child: Transform.scale(scale: 0.82 + 0.26 * w, child: child),
        );
      },
      child: dot,
    );
  }
}

class FaroSettingsBounce extends StatelessWidget {
  const FaroSettingsBounce({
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

class FaroSettingsSpringPop extends StatefulWidget {
  const FaroSettingsSpringPop({
    super.key,
    required this.child,
    this.trigger,
    this.animateOnMount = false,
  });

  final Widget child;
  final Object? trigger;
  final bool animateOnMount;

  @override
  State<FaroSettingsSpringPop> createState() => _FaroSettingsSpringPopState();
}

class _FaroSettingsSpringPopState extends State<FaroSettingsSpringPop>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _scale;
  bool? _reduceMotion;
  bool _started = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: FaroMotion.spring,
    );
    _scale = Tween<double>(begin: 0.88, end: 1).animate(
      CurvedAnimation(parent: _controller, curve: FaroMotion.springCurve),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final changed = _reduceMotion != reduce;
    _reduceMotion = reduce;
    if (reduce) {
      _controller.value = 1;
      return;
    }
    if (!_started && widget.animateOnMount) {
      _started = true;
      _controller.forward(from: 0);
    } else if (changed && _started) {
      _controller.forward(from: 0);
    }
  }

  @override
  void didUpdateWidget(covariant FaroSettingsSpringPop oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.trigger == oldWidget.trigger) return;
    _started = true;
    if (_reduceMotion ?? false) {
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
    if (_reduceMotion ?? false) return widget.child;
    return ScaleTransition(scale: _scale, child: widget.child);
  }
}

// -----------------------------------------------------------------------------
// ErrorShake 420 ms (8 px -> 0)
// -----------------------------------------------------------------------------

class FaroSettingsErrorShake extends StatefulWidget {
  const FaroSettingsErrorShake({
    super.key,
    required this.trigger,
    required this.child,
    this.shakeKey,
  });

  final int trigger;
  final Widget child;
  final Key? shakeKey;

  @override
  State<FaroSettingsErrorShake> createState() => _FaroSettingsErrorShakeState();
}

class _FaroSettingsErrorShakeState extends State<FaroSettingsErrorShake>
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
  bool _started = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: FaroMotion.bounce);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    _reduceMotion = reduce;
    if (reduce) {
      _controller.value = 1;
    } else if (!_started) {
      _started = true;
      _controller.forward(from: 0);
    }
  }

  @override
  void didUpdateWidget(covariant FaroSettingsErrorShake oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.trigger == oldWidget.trigger) return;
    if (_reduceMotion) {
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
          key: widget.shakeKey,
          offset: Offset(_dx(_controller.value), 0),
          child: child,
        );
      },
    );
  }
}

// -----------------------------------------------------------------------------
// Shimmer 1400 ms (respeta disableAnimations)
// -----------------------------------------------------------------------------

class FaroSettingsShimmer extends StatefulWidget {
  const FaroSettingsShimmer({
    super.key,
    this.width,
    this.height,
    this.radius = 6,
    this.semanticLabel = 'Cargando',
  });

  static const Key blockKey = ValueKey<String>('FaroSettingsShimmer.block');
  static const Key semanticsKey = ValueKey<String>(
    'FaroSettingsShimmer.semantics',
  );

  final double? width;
  final double? height;
  final double radius;
  final String semanticLabel;

  @override
  State<FaroSettingsShimmer> createState() => _FaroSettingsShimmerState();
}

class _FaroSettingsShimmerState extends State<FaroSettingsShimmer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (reduce != _reduceMotion) {
      _reduceMotion = reduce;
      if (_reduceMotion) {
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
    final radius = BorderRadius.circular(widget.radius);
    final base = DecoratedBox(
      key: FaroSettingsShimmer.blockKey,
      decoration: BoxDecoration(
        color: FaroColors.lavender.withValues(alpha: 0.65),
        borderRadius: radius,
      ),
    );

    final Widget block;
    if (_reduceMotion) {
      block = base;
    } else {
      final clear = FaroColors.paper.withValues(alpha: 0);
      final highlight = FaroColors.paper.withValues(alpha: 0.8);
      block = AnimatedBuilder(
        animation: _controller,
        child: base,
        builder: (context, child) {
          final slide = -1.5 + 3.0 * _controller.value;
          return ShaderMask(
            blendMode: BlendMode.srcATop,
            shaderCallback: (bounds) {
              return LinearGradient(
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
                colors: <Color>[clear, highlight, clear],
                stops: const <double>[0.35, 0.5, 0.65],
                transform: _FaroSettingsSlidingGradient(slide),
              ).createShader(bounds);
            },
            child: child,
          );
        },
      );
    }

    return Semantics(
      key: FaroSettingsShimmer.semanticsKey,
      container: true,
      liveRegion: false,
      label: widget.semanticLabel,
      explicitChildNodes: true,
      child: SizedBox(width: widget.width, height: widget.height, child: block),
    );
  }
}

class _FaroSettingsSlidingGradient extends GradientTransform {
  const _FaroSettingsSlidingGradient(this.slide);

  final double slide;

  @override
  Matrix4 transform(Rect bounds, {TextDirection? textDirection}) {
    return Matrix4.translationValues(bounds.width * slide, 0, 0);
  }
}

// -----------------------------------------------------------------------------
// Superficies Faro: card, danger card y vidrio flotante
// -----------------------------------------------------------------------------

class FaroSettingsCard extends StatelessWidget {
  const FaroSettingsCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(13),
    this.radius = FaroRadii.card,
    this.background = FaroColors.paper,
    this.gradientColors,
    this.borderColor,
    this.boxShadow,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final Color background;
  final List<Color>? gradientColors;
  final Color? borderColor;
  final List<BoxShadow>? boxShadow;

  @override
  Widget build(BuildContext context) {
    final colors = gradientColors;
    return Container(
      padding: padding,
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
              ...FaroShadows.card,
              BoxShadow(
                color: FaroColors.purpleDeep.withValues(alpha: 0.34),
                offset: const Offset(0, 18),
                blurRadius: 34,
                spreadRadius: -26,
              ),
            ],
      ),
      child: child,
    );
  }
}

class FaroSettingsDangerCard extends StatelessWidget {
  const FaroSettingsDangerCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.fromLTRB(13, 12, 13, 12),
    this.background = FaroColors.pinkSoft,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color background;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[
            background,
            background.withValues(alpha: 0.92),
          ],
        ),
        borderRadius: BorderRadius.circular(FaroRadii.card),
        border: Border.all(
          color: FaroColors.rose.withValues(alpha: 0.26),
        ),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: FaroColors.pinkInk.withValues(alpha: 0.42),
            offset: const Offset(0, 18),
            blurRadius: 30,
            spreadRadius: -24,
          ),
        ],
      ),
      child: child,
    );
  }
}

class FaroSettingsGlass extends StatelessWidget {
  const FaroSettingsGlass({
    super.key,
    required this.child,
    this.borderRadius,
    this.tint = FaroGlass.lightTint,
    this.borderColor = FaroGlass.borderLight,
    this.blur = FaroGlass.blurSmall,
    this.boxShadow,
    this.width,
    this.height,
    this.showSpecular = true,
  });

  final Widget child;
  final BorderRadiusGeometry? borderRadius;
  final Color tint;
  final Color borderColor;
  final double blur;
  final List<BoxShadow>? boxShadow;
  final double? width;
  final double? height;
  final bool showSpecular;

  @override
  Widget build(BuildContext context) {
    final radius = borderRadius ?? BorderRadius.circular(FaroRadii.card);
    final surface = DecoratedBox(
      decoration: BoxDecoration(
        color: tint,
        borderRadius: radius,
        border: Border.all(color: borderColor),
      ),
      child: child,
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
// Iconos en squircle tonal, avatar y botones
// -----------------------------------------------------------------------------

class FaroSettingsSquircleIcon extends StatelessWidget {
  const FaroSettingsSquircleIcon({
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
                color: FaroColors.ink.withValues(alpha: 0.35),
                offset: const Offset(0, 8),
                blurRadius: 14,
                spreadRadius: -12,
              ),
            ],
      ),
      child: Center(child: Icon(icon, size: size * 0.47, color: foreground)),
    );
  }
}

class FaroSettingsAvatar extends StatelessWidget {
  const FaroSettingsAvatar({
    super.key,
    this.size = 68,
    this.showSpark = true,
    this.outfit,
  });

  final double size;
  final bool showSpark;
  final AvatarOutfit? outfit;

  @override
  Widget build(BuildContext context) {
    final ring = size + 8;
    final effectiveOutfit = outfit ?? defaultOutfit('body_fem');
    return SizedBox(
      width: ring,
      height: ring,
      child: Stack(
        alignment: Alignment.center,
        children: <Widget>[
          Container(
            width: ring,
            height: ring,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const SweepGradient(
                startAngle: 0.52,
                endAngle: 0.52 + math.pi * 2,
                colors: <Color>[
                  FaroColors.apricot,
                  FaroColors.lavender,
                  FaroColors.apricotDeep,
                  FaroColors.lavenderDeep,
                  FaroColors.apricot,
                ],
                stops: <double>[0, 0.30, 0.56, 0.82, 1],
              ),
              boxShadow: <BoxShadow>[
                BoxShadow(
                  color: FaroColors.lavenderDeep.withValues(alpha: 0.28),
                  offset: const Offset(0, 8),
                  blurRadius: 16,
                  spreadRadius: -10,
                ),
              ],
            ),
          ),
          Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: <Color>[
                  FaroColors.paper,
                  FaroColors.lavender,
                  FaroColors.mint,
                ],
              ),
              border: Border.all(
                color: FaroColors.paper.withValues(alpha: 0.96),
                width: 2,
              ),
              boxShadow: <BoxShadow>[
                BoxShadow(
                  color: FaroColors.lavenderDeep.withValues(alpha: 0.9),
                  offset: const Offset(0, 12),
                  blurRadius: 20,
                  spreadRadius: -14,
                ),
              ],
            ),
            child: Center(
              child: FittedBox(
                fit: BoxFit.contain,
                child: FaroAvatar(outfit: effectiveOutfit, size: size),
              ),
            ),
          ),
          if (showSpark)
            Positioned(
              right: 1,
              top: 1,
              child: Container(
                width: 13,
                height: 13,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: FaroColors.spark,
                  border: Border.all(color: FaroColors.paper, width: 2),
                  boxShadow: <BoxShadow>[
                    BoxShadow(
                      color: FaroColors.orangeDeep.withValues(alpha: 0.55),
                      offset: const Offset(0, 3),
                      blurRadius: 6,
                      spreadRadius: -4,
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class FaroSettingsSheetAvatar extends StatelessWidget {
  const FaroSettingsSheetAvatar({super.key, this.size = 44, this.outfit});

  final double size;
  final AvatarOutfit? outfit;

  @override
  Widget build(BuildContext context) {
    final effectiveOutfit = outfit ?? defaultOutfit('body_fem');
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[FaroColors.butter, FaroColors.apricot],
        ),
        border: Border.all(color: FaroColors.paper, width: 2.5),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: FaroColors.apricot,
            spreadRadius: 1.5,
          ),
        ],
      ),
      child: Center(
        child: FittedBox(
          fit: BoxFit.contain,
          child: FaroAvatar(outfit: effectiveOutfit, size: size),
        ),
      ),
    );
  }
}

class FaroSettingsIconButton extends StatelessWidget {
  const FaroSettingsIconButton({
    super.key,
    required this.icon,
    required this.semanticLabel,
    required this.onTap,
    this.size = 44,
    this.radius = 14,
    this.background = FaroColors.paper,
    this.gradient,
    this.borderColor,
    this.iconColor = FaroColors.ink,
    this.boxShadow,
  });

  final IconData icon;
  final String semanticLabel;
  final VoidCallback? onTap;
  final double size;
  final double radius;
  final Color background;
  final List<Color>? gradient;
  final Color? borderColor;
  final Color iconColor;
  final List<BoxShadow>? boxShadow;

  @override
  Widget build(BuildContext context) {
    final colors = gradient;
    return FaroSettingsPressable(
      onTap: onTap,
      scale: 0.96,
      semanticLabel: semanticLabel,
      child: Opacity(
        opacity: onTap == null ? 0.45 : 1,
        child: Container(
          constraints: BoxConstraints(minWidth: size, minHeight: size),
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
              color: borderColor ?? FaroColors.ink.withValues(alpha: 0.08),
            ),
            boxShadow: boxShadow,
          ),
          child: Center(
            child: Icon(icon, size: size * 0.42, color: iconColor),
          ),
        ),
      ),
    );
  }
}

enum FaroSettingsButtonVariant {
  primary,
  solid,
  tonal,
  glass,
  outline,
  danger,
}

class FaroSettingsButton extends StatelessWidget {
  const FaroSettingsButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.variant = FaroSettingsButtonVariant.primary,
    this.expand = true,
    this.height = 48,
    this.semanticLabel,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final FaroSettingsButtonVariant variant;
  final bool expand;
  final double height;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    late final Color foreground;
    late final Color background;
    List<Color>? gradient;
    late final Color borderColor;
    Color iconBackground;
    List<BoxShadow>? shadow;
    switch (variant) {
      case FaroSettingsButtonVariant.primary:
        foreground = FaroColors.paper;
        background = FaroColors.purple;
        gradient = const <Color>[
          FaroColors.purple,
          FaroColors.purpleDeep,
          FaroColors.lavenderDeep,
        ];
        borderColor = FaroColors.paper.withValues(alpha: 0.18);
        iconBackground = FaroColors.paper.withValues(alpha: 0.18);
        shadow = <BoxShadow>[
          BoxShadow(
            color: FaroColors.purpleDeep.withValues(alpha: 0.9),
            offset: const Offset(0, 16),
            blurRadius: 26,
            spreadRadius: -16,
          ),
        ];
        break;
      case FaroSettingsButtonVariant.solid:
        foreground = FaroColors.paper;
        background = FaroColors.ink;
        gradient = <Color>[
          FaroColors.ink,
          FaroColors.ink.withValues(alpha: 0.92),
        ];
        borderColor = FaroColors.paper.withValues(alpha: 0.22);
        iconBackground = FaroColors.paper.withValues(alpha: 0.16);
        shadow = <BoxShadow>[
          BoxShadow(
            color: FaroColors.ink.withValues(alpha: 0.55),
            offset: const Offset(0, 12),
            blurRadius: 20,
            spreadRadius: -14,
          ),
        ];
        break;
      case FaroSettingsButtonVariant.tonal:
        foreground = FaroColors.ink;
        background = FaroColors.paper;
        borderColor = FaroColors.ink.withValues(alpha: 0.14);
        iconBackground = FaroColors.surfaceContainer;
        shadow = <BoxShadow>[
          BoxShadow(
            color: FaroColors.ink.withValues(alpha: 0.35),
            offset: const Offset(0, 10),
            blurRadius: 18,
            spreadRadius: -14,
          ),
        ];
        break;
      case FaroSettingsButtonVariant.glass:
        foreground = FaroColors.purpleInk;
        background = FaroColors.paper.withValues(alpha: 0.62);
        borderColor = FaroColors.paper.withValues(alpha: 0.92);
        iconBackground = FaroColors.lavender.withValues(alpha: 0.76);
        shadow = <BoxShadow>[
          BoxShadow(
            color: FaroColors.purpleDeep.withValues(alpha: 0.35),
            offset: const Offset(0, 12),
            blurRadius: 20,
            spreadRadius: -14,
          ),
        ];
        break;
      case FaroSettingsButtonVariant.outline:
        foreground = FaroColors.ink;
        background = FaroColors.paper;
        borderColor = FaroColors.ink.withValues(alpha: 0.14);
        iconBackground = FaroColors.surfaceContainer;
        shadow = const <BoxShadow>[];
        break;
      case FaroSettingsButtonVariant.danger:
        foreground = FaroColors.paper;
        background = FaroColors.rose;
        gradient = const <Color>[FaroColors.rose, FaroColors.pink];
        borderColor = FaroColors.paper.withValues(alpha: 0.34);
        iconBackground = FaroColors.paper.withValues(alpha: 0.20);
        shadow = <BoxShadow>[
          BoxShadow(
            color: FaroColors.rose.withValues(alpha: 0.72),
            offset: const Offset(0, 16),
            blurRadius: 26,
            spreadRadius: -14,
          ),
        ];
        break;
    }

    final content = Container(
      height: height,
      constraints: const BoxConstraints(minHeight: 44, minWidth: 44),
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: gradient == null ? background : null,
        gradient: gradient == null
            ? null
            : LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: gradient,
              ),
        borderRadius: BorderRadius.circular(FaroRadii.full),
        border: Border.all(color: borderColor),
        boxShadow: shadow,
      ),
      child: Row(
        mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: <Widget>[
          if (icon != null) ...<Widget>[
            Container(
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                color: iconBackground,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Center(child: Icon(icon, size: 15, color: foreground)),
            ),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: FaroText.bodyMd.copyWith(
                fontSize: 13,
                height: 17 / 13,
                fontWeight: FontWeight.w900,
                letterSpacing: -0.13,
                color: foreground,
              ),
            ),
          ),
        ],
      ),
    );

    return FaroSettingsPressable(
      onTap: onPressed,
      scale: 0.96,
      semanticLabel: semanticLabel ?? label,
      child: SizedBox(width: expand ? double.infinity : null, child: content),
    );
  }
}

// -----------------------------------------------------------------------------
// Campos: labels, card de campo, input y chips
// -----------------------------------------------------------------------------

class FaroSettingsFieldLabel extends StatelessWidget {
  const FaroSettingsFieldLabel({
    super.key,
    required this.label,
    required this.icon,
    this.iconBackground = FaroColors.butter,
    this.iconForeground = FaroColors.faceInk,
    this.iconGradient,
    this.trailing,
  });

  final String label;
  final IconData icon;
  final Color iconBackground;
  final Color iconForeground;
  final List<Color>? iconGradient;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        FaroSettingsSquircleIcon(
          icon: icon,
          size: 22,
          radius: 8,
          background: iconBackground,
          foreground: iconForeground,
          gradient: iconGradient,
        ),
        const SizedBox(width: 7),
        Expanded(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: FaroText.bodyMd.copyWith(
              fontSize: 11,
              height: 14 / 11,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.05,
              color: FaroColors.ink.withValues(alpha: 0.68),
            ),
          ),
        ),
        if (trailing != null) ...<Widget>[
          const SizedBox(width: 8),
          trailing!,
        ],
      ],
    );
  }
}

class FaroSettingsFieldCard extends StatelessWidget {
  const FaroSettingsFieldCard({
    super.key,
    required this.label,
    required this.icon,
    required this.child,
    this.iconBackground = FaroColors.lavender,
    this.iconForeground = FaroColors.purpleInk,
    this.iconGradient,
    this.invalid = false,
  });

  final String label;
  final IconData icon;
  final Widget child;
  final Color iconBackground;
  final Color iconForeground;
  final List<Color>? iconGradient;
  final bool invalid;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 9),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[
            invalid
                ? FaroColors.pinkSoft.withValues(alpha: 0.42)
                : FaroColors.lavender.withValues(alpha: 0.30),
            FaroColors.paper.withValues(alpha: 0.94),
            FaroColors.paper,
          ],
          stops: const <double>[0, 0.62, 1],
        ),
        borderRadius: BorderRadius.circular(FaroRadii.lg),
        border: Border.all(
          color: invalid
              ? FaroColors.pinkInk.withValues(alpha: 0.38)
              : FaroColors.ink.withValues(alpha: 0.08),
        ),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: invalid
                ? FaroColors.pinkInk.withValues(alpha: 0.14)
                : FaroColors.ink.withValues(alpha: 0.45),
            offset: const Offset(0, 14),
            blurRadius: 26,
            spreadRadius: -24,
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              FaroSettingsSquircleIcon(
                icon: icon,
                size: 28,
                radius: 10,
                background: invalid ? FaroColors.pinkSoft : iconBackground,
                foreground: invalid ? FaroColors.pinkInk : iconForeground,
                gradient: invalid ? null : iconGradient,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: FaroText.bodyMd.copyWith(
                    fontSize: 11,
                    height: 14 / 11,
                    fontWeight: FontWeight.w800,
                    color: invalid
                        ? FaroColors.pinkInk
                        : FaroColors.ink.withValues(alpha: 0.74),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          child,
        ],
      ),
    );
  }
}

class FaroSettingsTextField extends StatefulWidget {
  const FaroSettingsTextField({
    super.key,
    this.controller,
    this.focusNode,
    this.hint,
    this.prefixText,
    this.prefixIcon,
    this.semanticLabel,
    this.keyboardType,
    this.maxLines = 1,
    this.minLines,
    this.onChanged,
    this.invalid = false,
    this.height,
  });

  final TextEditingController? controller;
  final FocusNode? focusNode;
  final String? hint;
  final String? prefixText;
  final IconData? prefixIcon;
  final String? semanticLabel;
  final TextInputType? keyboardType;
  final int maxLines;
  final int? minLines;
  final ValueChanged<String>? onChanged;
  final bool invalid;
  final double? height;

  @override
  State<FaroSettingsTextField> createState() => _FaroSettingsTextFieldState();
}

class _FaroSettingsTextFieldState extends State<FaroSettingsTextField> {
  FocusNode? _internalFocusNode;
  bool _focused = false;

  FocusNode get _focusNode =>
      widget.focusNode ?? (_internalFocusNode ??= FocusNode());

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(_handleFocusChange);
    _focused = _focusNode.hasFocus;
  }

  @override
  void didUpdateWidget(covariant FaroSettingsTextField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.focusNode != widget.focusNode) {
      (oldWidget.focusNode ?? _internalFocusNode)
          ?.removeListener(_handleFocusChange);
      _focusNode.addListener(_handleFocusChange);
      _focused = _focusNode.hasFocus;
    }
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
    (widget.focusNode ?? _internalFocusNode)
        ?.removeListener(_handleFocusChange);
    _internalFocusNode?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final isMultiline = widget.maxLines > 1;
    final hasPrefix =
        (widget.prefixText != null && widget.prefixText!.isNotEmpty) ||
            widget.prefixIcon != null;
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
        color: widget.invalid
            ? FaroColors.pinkInk.withValues(alpha: 0.5)
            : FaroColors.ink.withValues(alpha: 0.42),
        offset: const Offset(0, 6),
        blurRadius: 12,
        spreadRadius: -12,
      ),
    ];

    Widget field = TextField(
      controller: widget.controller,
      focusNode: _focusNode,
      keyboardType: widget.keyboardType,
      onChanged: widget.onChanged,
      maxLines: widget.maxLines,
      minLines: widget.minLines,
      style: FaroText.bodyMd.copyWith(
        fontSize: isMultiline ? 11 : 13.5,
        height: isMultiline ? 1.5 : 18 / 13.5,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.135,
        color: FaroColors.ink,
        fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
      ),
      cursorColor: FaroColors.purpleDeep,
      decoration: InputDecoration(
        hintText: widget.hint,
        hintStyle: FaroText.bodyMd.copyWith(
          fontSize: isMultiline ? 11 : 13.5,
          height: isMultiline ? 1.5 : 18 / 13.5,
          fontWeight: FontWeight.w600,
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
    if (widget.semanticLabel != null) {
      field = Semantics(label: widget.semanticLabel, child: field);
    }

    final input = AnimatedContainer(
      duration: reduce ? Duration.zero : FaroMotion.state,
      curve: FaroMotion.ease,
      constraints: BoxConstraints(
        minHeight: widget.height ?? (isMultiline ? 146 : 48),
      ),
      padding: EdgeInsets.symmetric(
        horizontal: hasPrefix ? 8 : 14,
        vertical: isMultiline ? 11 : 0,
      ),
      alignment: isMultiline ? Alignment.topLeft : Alignment.center,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: <Color>[
            FaroColors.paper,
            FaroColors.surfaceContainer.withValues(alpha: 0.70),
          ],
        ),
        borderRadius: BorderRadius.circular(FaroRadii.md),
        border: Border.all(color: borderColor, width: 1.5),
        boxShadow: shadows,
      ),
      child: hasPrefix
          ? Row(
              crossAxisAlignment:
                  isMultiline ? CrossAxisAlignment.start : CrossAxisAlignment.center,
              children: <Widget>[
                Container(
                  height: 32,
                  padding: const EdgeInsets.only(left: 5, right: 8),
                  decoration: BoxDecoration(
                    color: FaroColors.lavender.withValues(alpha: 0.66),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: FaroColors.paper.withValues(alpha: 0.92),
                    ),
                    boxShadow: <BoxShadow>[
                      BoxShadow(
                        color: FaroColors.lavenderDeep.withValues(alpha: 0.4),
                        offset: const Offset(0, 5),
                        blurRadius: 9,
                        spreadRadius: -8,
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      if (widget.prefixIcon != null) ...<Widget>[
                        Container(
                          width: 20,
                          height: 20,
                          decoration: const BoxDecoration(
                            color: FaroColors.paper,
                            borderRadius: BorderRadius.all(Radius.circular(7)),
                          ),
                          child: Center(
                            child: Icon(
                              widget.prefixIcon,
                              size: 11,
                              color: FaroColors.purpleInk,
                            ),
                          ),
                        ),
                        if (widget.prefixText != null &&
                            widget.prefixText!.isNotEmpty) ...<Widget>[
                          const SizedBox(width: 4),
                        ],
                      ],
                      if (widget.prefixText != null &&
                          widget.prefixText!.isNotEmpty)
                        Text(
                          widget.prefixText!,
                          style: FaroText.bodyMd.copyWith(
                            fontSize: 11.5,
                            height: 14 / 11.5,
                            fontWeight: FontWeight.w800,
                            color: FaroColors.purpleInk,
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(child: field),
              ],
            )
          : field,
    );

    return input;
  }
}

class FaroSettingsCurrencyChip extends StatelessWidget {
  const FaroSettingsCurrencyChip({
    super.key,
    required this.symbol,
    required this.selected,
    required this.onTap,
  });

  final String symbol;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    return FaroSettingsPressable(
      onTap: onTap,
      scale: 0.96,
      semanticLabel: 'Símbolo $symbol',
      selected: selected,
      child: Container(
        height: 44,
        alignment: Alignment.center,
        child: AnimatedContainer(
          duration: reduce ? Duration.zero : FaroMotion.state,
          curve: FaroMotion.ease,
          height: 34,
          padding: const EdgeInsets.only(left: 5, right: 10),
          decoration: BoxDecoration(
            color: selected ? null : FaroColors.paper,
            gradient: selected
                ? const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: <Color>[
                      FaroColors.purple,
                      FaroColors.lavenderDeep,
                    ],
                  )
                : const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: <Color>[
                      FaroColors.paper,
                      FaroColors.surfaceContainerHigh,
                    ],
                  ),
            borderRadius: BorderRadius.circular(FaroRadii.sm),
            border: Border.all(
              color: selected
                  ? FaroColors.paper.withValues(alpha: 0.42)
                  : FaroColors.ink.withValues(alpha: 0.10),
            ),
            boxShadow: <BoxShadow>[
              if (selected)
                BoxShadow(
                  color: FaroColors.lavenderDeep.withValues(alpha: 0.24),
                  blurRadius: 0,
                  spreadRadius: 3,
                ),
              BoxShadow(
                color: selected
                    ? FaroColors.purpleDeep.withValues(alpha: 0.9)
                    : FaroColors.ink.withValues(alpha: 0.4),
                offset: const Offset(0, 7),
                blurRadius: selected ? 16 : 12,
                spreadRadius: selected ? -12 : -11,
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              TweenAnimationBuilder<double>(
                key: ValueKey<bool>(selected),
                tween: Tween<double>(begin: reduce ? 1 : 0.82, end: 1),
                duration: reduce ? Duration.zero : FaroMotion.spring,
                curve: FaroMotion.springCurve,
                builder: (context, scale, child) {
                  return Transform.scale(scale: scale, child: child);
                },
                child: Container(
                  width: 18,
                  height: 18,
                  decoration: BoxDecoration(
                    color: selected
                        ? FaroColors.paper.withValues(alpha: 0.2)
                        : FaroColors.lavender.withValues(alpha: 0.72),
                    borderRadius: BorderRadius.circular(6),
                    border: selected
                        ? Border.all(
                            color: FaroColors.paper.withValues(alpha: 0.3),
                          )
                        : null,
                  ),
                  child: Center(
                    child: Icon(
                      selected ? Icons.check_rounded : Icons.paid_outlined,
                      size: selected ? 11 : 10,
                      color: selected
                          ? FaroColors.paper
                          : FaroColors.purpleInk,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 4),
              Text(
                symbol,
                style: FaroText.bodySm.copyWith(
                  fontSize: 11.5,
                  height: 14 / 11.5,
                  fontWeight: FontWeight.w800,
                  color: selected ? FaroColors.paper : FaroColors.ink,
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
// Alertas, notices y tiles
// -----------------------------------------------------------------------------

enum FaroSettingsTone { success, error, warning }

class FaroSettingsAlert extends StatelessWidget {
  const FaroSettingsAlert({
    super.key,
    required this.message,
    required this.tone,
    this.onClose,
    this.closeSemanticLabel,
  });

  static const Key semanticsKey = ValueKey<String>(
    'FaroSettingsAlert.semantics',
  );
  static const Key surfaceKey = ValueKey<String>('FaroSettingsAlert.surface');

  final String message;
  final FaroSettingsTone tone;
  final VoidCallback? onClose;
  final String? closeSemanticLabel;

  @override
  Widget build(BuildContext context) {
    late final Color start;
    late final Color ink;
    late final Color border;
    late final IconData icon;
    switch (tone) {
      case FaroSettingsTone.success:
        start = FaroColors.mint;
        ink = FaroColors.mintInk;
        border = FaroColors.mintDeep.withValues(alpha: 0.24);
        icon = MingCuteIcons.mgc_check_circle_line;
        break;
      case FaroSettingsTone.error:
        start = FaroColors.pinkSoft;
        ink = FaroColors.pinkInk;
        border = FaroColors.rose.withValues(alpha: 0.24);
        icon = MingCuteIcons.mgc_alert_line;
        break;
      case FaroSettingsTone.warning:
        start = FaroColors.pinkSoft;
        ink = FaroColors.ink;
        border = FaroColors.rose.withValues(alpha: 0.26);
        icon = MingCuteIcons.mgc_alert_line;
        break;
    }

    final row = Row(
      children: <Widget>[
        FaroSettingsBounce(
          child: Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: FaroColors.paper.withValues(alpha: 0.72),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: FaroColors.paper.withValues(alpha: 0.92),
              ),
              boxShadow: <BoxShadow>[
                BoxShadow(
                  color: FaroColors.ink.withValues(alpha: 0.4),
                  offset: const Offset(0, 6),
                  blurRadius: 10,
                  spreadRadius: -9,
                ),
              ],
            ),
            child: Center(child: Icon(icon, size: 17, color: ink)),
          ),
        ),
        const SizedBox(width: 9),
        Expanded(
          child: Text(
            message,
            style: FaroText.bodyMd.copyWith(
              fontSize: 11,
              height: 15 / 11,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.05,
              color: ink,
            ),
          ),
        ),
        if (onClose != null) ...<Widget>[
          const SizedBox(width: 4),
          FaroSettingsPressable(
            onTap: onClose,
            scale: 0.96,
            semanticLabel: closeSemanticLabel ?? 'Cerrar',
            child: SizedBox(
              width: 44,
              height: 44,
              child: Center(
                child: Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: FaroColors.paper.withValues(alpha: 0.62),
                    borderRadius: BorderRadius.circular(9),
                    border: Border.all(
                      color: FaroColors.paper.withValues(alpha: 0.9),
                    ),
                    boxShadow: <BoxShadow>[
                      BoxShadow(
                        color: FaroColors.ink.withValues(alpha: 0.4),
                        offset: const Offset(0, 5),
                        blurRadius: 9,
                        spreadRadius: -8,
                      ),
                    ],
                  ),
                  child: Center(
                    child: Icon(
                      MingCuteIcons.mgc_close_line,
                      size: 14,
                      color: ink,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    );

    return Semantics(
      key: semanticsKey,
      container: true,
      liveRegion: true,
      child: DecoratedBox(
        key: surfaceKey,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: <Color>[
              start,
              start.withValues(alpha: 0.86),
              FaroColors.paper.withValues(alpha: 0.78),
            ],
            stops: const <double>[0, 0.62, 1],
          ),
          borderRadius: BorderRadius.circular(FaroRadii.lg),
          border: Border.all(color: border),
          boxShadow: <BoxShadow>[
            BoxShadow(
              color: FaroColors.ink.withValues(alpha: 0.45),
              offset: const Offset(0, 14),
              blurRadius: 24,
              spreadRadius: -22,
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(9, 8, 7, 8),
          child: row,
        ),
      ),
    );
  }
}

class FaroSettingsNotice extends StatelessWidget {
  const FaroSettingsNotice({
    super.key,
    required this.message,
    this.icon = MingCuteIcons.mgc_alert_line,
  });

  final String message;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[
            FaroColors.pinkSoft,
            FaroColors.pinkSoft.withValues(alpha: 0.72),
            FaroColors.paper.withValues(alpha: 0.58),
          ],
          stops: const <double>[0, 0.62, 1],
        ),
        borderRadius: BorderRadius.circular(FaroRadii.xl),
        border: Border.all(
          color: FaroColors.rose.withValues(alpha: 0.26),
        ),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: FaroColors.pinkInk.withValues(alpha: 0.35),
            offset: const Offset(0, 12),
            blurRadius: 22,
            spreadRadius: -20,
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          FaroSettingsSquircleIcon(
            icon: icon,
            size: 38,
            radius: 13,
            background: FaroColors.paper.withValues(alpha: 0.96),
            gradient: <Color>[
              FaroColors.paper,
              FaroColors.pinkSoft.withValues(alpha: 0.75),
            ],
            foreground: FaroColors.pinkInk,
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: FaroColors.pinkInk.withValues(alpha: 0.45),
                offset: const Offset(0, 8),
                blurRadius: 14,
                spreadRadius: -10,
              ),
            ],
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: FaroText.bodyMd.copyWith(
                fontSize: 11.5,
                height: 16.5 / 11.5,
                fontWeight: FontWeight.w700,
                color: FaroColors.ink,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class FaroSettingsActionTile extends StatelessWidget {
  const FaroSettingsActionTile({
    super.key,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.iconGradient,
    required this.iconForeground,
    required this.backgroundGradient,
    required this.shadowColor,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final List<Color> iconGradient;
  final Color iconForeground;
  final List<Color> backgroundGradient;
  final Color shadowColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return FaroSettingsPressable(
      onTap: onTap,
      scale: 0.985,
      semanticLabel: title,
      child: Container(
        constraints: const BoxConstraints(minHeight: 78),
        padding: const EdgeInsets.all(11),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: backgroundGradient,
          ),
          borderRadius: BorderRadius.circular(FaroRadii.lg),
          border: Border.all(
            color: FaroColors.paper.withValues(alpha: 0.96),
          ),
          boxShadow: <BoxShadow>[
            BoxShadow(
              color: shadowColor.withValues(alpha: 0.9),
              offset: const Offset(0, 16),
              blurRadius: 28,
              spreadRadius: -22,
            ),
          ],
        ),
        child: Row(
          children: <Widget>[
            FaroSettingsSquircleIcon(
              icon: icon,
              size: 48,
              radius: 16,
              gradient: iconGradient,
              foreground: iconForeground,
              boxShadow: <BoxShadow>[
                BoxShadow(
                  color: shadowColor.withValues(alpha: 0.8),
                  blurRadius: 0,
                  spreadRadius: 3,
                ),
                BoxShadow(
                  color: FaroColors.ink.withValues(alpha: 0.42),
                  offset: const Offset(0, 10),
                  blurRadius: 16,
                  spreadRadius: -12,
                ),
              ],
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Text(
                    title,
                    style: FaroText.titleSection.copyWith(
                      fontSize: 15,
                      height: 19 / 15,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.225,
                      color: FaroColors.ink,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: FaroText.bodySm.copyWith(
                      fontSize: 11,
                      height: 15 / 11,
                      fontWeight: FontWeight.w600,
                      color: FaroColors.ink.withValues(alpha: 0.62),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: FaroColors.paper.withValues(alpha: 0.58),
                shape: BoxShape.circle,
                border: Border.all(
                  color: FaroColors.ink.withValues(alpha: 0.08),
                ),
                boxShadow: <BoxShadow>[
                  BoxShadow(
                    color: FaroColors.ink.withValues(alpha: 0.4),
                    offset: const Offset(0, 6),
                    blurRadius: 12,
                    spreadRadius: -10,
                  ),
                ],
              ),
              child: const Center(
                child: Icon(
                  MingCuteIcons.mgc_arrow_right_line,
                  size: 15,
                  color: FaroColors.ink,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// Hoja modal Faro (sheet 420 ms / cierre 260 ms + swipe/Escape)
// -----------------------------------------------------------------------------

class FaroSettingsSheet {
  const FaroSettingsSheet._();

  static const Key sheetKey = ValueKey<String>('FaroSettingsSheet.sheet');
  static const Key handleKey = ValueKey<String>('FaroSettingsSheet.handle');
  static const Key contentKey = ValueKey<String>('FaroSettingsSheet.content');

  static Future<T?> show<T>(
    BuildContext context, {
    required String title,
    required WidgetBuilder builder,
    Widget? leading,
    IconData? leadingIcon,
    Color leadingBackground = FaroColors.lavender,
    Color leadingForeground = FaroColors.purpleInk,
    EdgeInsetsGeometry bodyPadding = const EdgeInsets.fromLTRB(16, 10, 16, 20),
  }) {
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    return showModalBottomSheet<T>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: FaroColors.paper.withValues(alpha: 0),
      elevation: 0,
      barrierColor: FaroColors.ink.withValues(alpha: 0.34),
      sheetAnimationStyle: AnimationStyle(
        duration: reduce ? Duration.zero : FaroMotion.sheet,
        reverseDuration:
            reduce ? Duration.zero : FaroMotion.sheetClose,
      ),
      builder: (sheetContext) {
        final media = MediaQuery.of(sheetContext);
        final radius = BorderRadius.circular(FaroRadii.hero);
        final header = leading ??
            (leadingIcon == null
                ? null
                : FaroSettingsSquircleIcon(
                    icon: leadingIcon,
                    size: 54,
                    radius: 18,
                    gradient: <Color>[
                      leadingBackground,
                      leadingBackground.withValues(alpha: 0.62),
                    ],
                    foreground: leadingForeground,
                    boxShadow: <BoxShadow>[
                      BoxShadow(
                        color: leadingBackground.withValues(alpha: 0.55),
                        offset: const Offset(0, 12),
                        blurRadius: 22,
                        spreadRadius: -14,
                      ),
                      BoxShadow(
                        color: leadingBackground.withValues(alpha: 0.30),
                        blurRadius: 0,
                        spreadRadius: 4,
                      ),
                    ],
                  ));

        return Padding(
          padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
          child: Align(
            alignment: Alignment.bottomCenter,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: media.size.height * 0.92,
                maxWidth: 480,
              ),
              child: Semantics(
                container: true,
                explicitChildNodes: true,
                scopesRoute: true,
                namesRoute: true,
                label: title,
                child: Container(
                  key: sheetKey,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: <Color>[
                        FaroColors.lavender,
                        FaroColors.paper,
                        FaroColors.paper,
                      ],
                      stops: <double>[0, 0.28, 1],
                    ),
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(FaroRadii.hero),
                    ),
                    border: Border.all(
                      color: FaroColors.paper.withValues(alpha: 0.92),
                    ),
                    boxShadow: <BoxShadow>[
                      ...FaroShadows.card,
                      BoxShadow(
                        color: FaroColors.purpleDeep.withValues(alpha: 0.30),
                        offset: const Offset(0, -18),
                        blurRadius: 40,
                        spreadRadius: -24,
                      ),
                    ],
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: ClipRRect(
                    borderRadius: radius,
                    child: SafeArea(
                      top: false,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          const SizedBox(height: 9),
                          Container(
                            key: handleKey,
                            width: 44,
                            height: 4,
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: <Color>[
                                  FaroColors.lavenderDeep,
                                  FaroColors.purple,
                                ],
                              ),
                              borderRadius:
                                  BorderRadius.circular(FaroRadii.full),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 10, 10, 10),
                            child: Row(
                              children: <Widget>[
                                if (header != null) ...<Widget>[
                                  header,
                                  const SizedBox(width: 11),
                                ],
                                Expanded(
                                  child: Text(
                                    title,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: FaroText.titleScreen.copyWith(
                                      fontSize: 23,
                                      height: 24 / 23,
                                      fontWeight: FontWeight.w900,
                                      letterSpacing: -0.92,
                                      color: FaroColors.ink,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                FaroSettingsIconButton(
                                  icon: MingCuteIcons.mgc_close_line,
                                  semanticLabel: 'Cerrar',
                                  onTap: () => Navigator.of(sheetContext).pop(),
                                  size: 44,
                                  radius: FaroRadii.full,
                                  background: FaroColors.paper.withValues(
                                    alpha: 0.78,
                                  ),
                                  borderColor:
                                      FaroColors.ink.withValues(alpha: 0.12),
                                  iconColor: FaroColors.ink,
                                ),
                              ],
                            ),
                          ),
                          Flexible(
                            child: SingleChildScrollView(
                              key: contentKey,
                              padding: bodyPadding,
                              child: builder(sheetContext),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

// -----------------------------------------------------------------------------
// Snack de vidrio (sheet 420 ms, aria-live, auto-dismiss)
// -----------------------------------------------------------------------------

class FaroSettingsSnackBar {
  const FaroSettingsSnackBar._();

  static const Key surfaceKey = ValueKey<String>(
    'FaroSettingsSnackBar.surface',
  );
  static const Key semanticsKey = ValueKey<String>(
    'FaroSettingsSnackBar.semantics',
  );

  static OverlayEntry? _currentEntry;

  static void show(
    BuildContext context, {
    required String message,
    FaroSettingsTone tone = FaroSettingsTone.success,
    IconData? icon,
    Duration duration = const Duration(seconds: 4),
  }) {
    final overlay = Overlay.maybeOf(context, rootOverlay: true);
    if (overlay == null) return;

    final previous = _currentEntry;
    _currentEntry = null;
    if (previous != null && previous.mounted) previous.remove();

    late final OverlayEntry entry;
    entry = OverlayEntry(
      builder: (overlayContext) {
        final media = MediaQuery.of(overlayContext);
        return Positioned(
          left: 16,
          right: 16,
          bottom: media.padding.bottom + 16,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: _FaroSettingsSnackHost(
                message: message,
                tone: tone,
                icon: icon,
                duration: duration,
                onDismiss: () {
                  if (identical(_currentEntry, entry)) _currentEntry = null;
                  if (entry.mounted) entry.remove();
                },
                onDisposed: () {
                  if (identical(_currentEntry, entry)) _currentEntry = null;
                },
              ),
            ),
          ),
        );
      },
    );
    _currentEntry = entry;
    overlay.insert(entry);
  }
}

class _FaroSettingsSnackHost extends StatefulWidget {
  const _FaroSettingsSnackHost({
    required this.message,
    required this.tone,
    required this.icon,
    required this.duration,
    required this.onDismiss,
    required this.onDisposed,
  });

  final String message;
  final FaroSettingsTone tone;
  final IconData? icon;
  final Duration duration;
  final VoidCallback onDismiss;
  final VoidCallback onDisposed;

  @override
  State<_FaroSettingsSnackHost> createState() => _FaroSettingsSnackHostState();
}

class _FaroSettingsSnackHostState extends State<_FaroSettingsSnackHost> {
  Timer? _timer;
  bool _dismissed = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer(widget.duration, _dismiss);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _timer = null;
    widget.onDisposed();
    super.dispose();
  }

  void _dismiss() {
    if (_dismissed) return;
    _dismissed = true;
    _timer?.cancel();
    _timer = null;
    widget.onDismiss();
  }

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    late final Color background;
    late final Color ink;
    late final IconData defaultIcon;
    switch (widget.tone) {
      case FaroSettingsTone.success:
        background = FaroColors.mint;
        ink = FaroColors.mintInk;
        defaultIcon = MingCuteIcons.mgc_check_circle_line;
        break;
      case FaroSettingsTone.error:
        background = FaroColors.pinkSoft;
        ink = FaroColors.pinkInk;
        defaultIcon = MingCuteIcons.mgc_alert_line;
        break;
      case FaroSettingsTone.warning:
        background = FaroColors.butter;
        ink = FaroColors.faceInk;
        defaultIcon = MingCuteIcons.mgc_alert_line;
        break;
    }

    final pill = Semantics(
      key: FaroSettingsSnackBar.semanticsKey,
      container: true,
      liveRegion: true,
      child: DecoratedBox(
        key: FaroSettingsSnackBar.surfaceKey,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(FaroRadii.full),
          boxShadow: FaroShadows.card,
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(FaroRadii.full),
          child: BackdropFilter(
            filter: ui.ImageFilter.blur(
              sigmaX: FaroGlass.blurSmall,
              sigmaY: FaroGlass.blurSmall,
            ),
            child: Container(
              constraints: const BoxConstraints(minHeight: 44),
              padding: const EdgeInsets.fromLTRB(7, 6, 14, 6),
              decoration: BoxDecoration(
                color: FaroColors.paper.withValues(alpha: 0.62),
                borderRadius: BorderRadius.circular(FaroRadii.full),
                border: Border.all(
                  color: FaroColors.ink.withValues(alpha: 0.10),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  FaroSettingsBounce(
                    child: Container(
                      width: 30,
                      height: 30,
                      decoration: BoxDecoration(
                        color: background,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Center(
                        child: Icon(
                          widget.icon ?? defaultIcon,
                          size: 16,
                          color: ink,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 9),
                  Flexible(
                    child: Text(
                      widget.message,
                      style: FaroText.bodyMd.copyWith(
                        fontSize: 11.5,
                        height: 15 / 11.5,
                        fontWeight: FontWeight.w800,
                        color: FaroColors.ink,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    return Material(
      type: MaterialType.transparency,
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(begin: 0, end: 1),
        duration: reduce ? Duration.zero : FaroMotion.sheet,
        curve: FaroMotion.sheetCurve,
        builder: (context, t, child) {
          return Transform.translate(
            offset: Offset(0, 8 * (1 - t)),
            child: child,
          );
        },
        child: pill,
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// Date picker Faro (hoja/diálogo con grilla de 44 px y pill degradada)
// -----------------------------------------------------------------------------

Future<DateTime?> showFaroSettingsDatePicker(
  BuildContext context, {
  required DateTime initialDate,
  required DateTime firstDate,
  required DateTime lastDate,
}) {
  final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
  return showDialog<DateTime>(
    context: context,
    barrierColor: FaroColors.ink.withValues(alpha: 0.32),
    animationStyle: AnimationStyle(
      duration: reduce ? Duration.zero : FaroMotion.sheet,
      reverseDuration: reduce ? Duration.zero : FaroMotion.sheetClose,
    ),
    builder: (dialogContext) => _FaroSettingsDatePickerDialog(
      initialDate: initialDate,
      firstDate: firstDate,
      lastDate: lastDate,
    ),
  );
}

class _FaroSettingsDatePickerDialog extends StatefulWidget {
  const _FaroSettingsDatePickerDialog({
    required this.initialDate,
    required this.firstDate,
    required this.lastDate,
  });

  final DateTime initialDate;
  final DateTime firstDate;
  final DateTime lastDate;

  @override
  State<_FaroSettingsDatePickerDialog> createState() =>
      _FaroSettingsDatePickerDialogState();
}

class _FaroSettingsDatePickerDialogState
    extends State<_FaroSettingsDatePickerDialog> {
  static const List<String> _monthTitles = <String>[
    'Enero',
    'Febrero',
    'Marzo',
    'Abril',
    'Mayo',
    'Junio',
    'Julio',
    'Agosto',
    'Septiembre',
    'Octubre',
    'Noviembre',
    'Diciembre',
  ];

  static const List<String> _monthSemantic = <String>[
    'enero',
    'febrero',
    'marzo',
    'abril',
    'mayo',
    'junio',
    'julio',
    'agosto',
    'septiembre',
    'octubre',
    'noviembre',
    'diciembre',
  ];

  static const List<String> _weekdays = <String>[
    'Lun',
    'Mar',
    'Mié',
    'Jue',
    'Vie',
    'Sáb',
    'Dom',
  ];

  late DateTime _selected;
  late DateTime _visibleMonth;

  @override
  void initState() {
    super.initState();
    _selected = DateTime(
      widget.initialDate.year,
      widget.initialDate.month,
      widget.initialDate.day,
    );
    _visibleMonth = DateTime(_selected.year, _selected.month, 1);
  }

  DateTime _dateOnly(DateTime value) =>
      DateTime(value.year, value.month, value.day);

  bool _isBefore(DateTime a, DateTime b) => _dateOnly(a).isBefore(_dateOnly(b));

  bool _isAfter(DateTime a, DateTime b) => _dateOnly(a).isAfter(_dateOnly(b));

  bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final firstMonth = DateTime(widget.firstDate.year, widget.firstDate.month, 1);
    final lastMonth = DateTime(widget.lastDate.year, widget.lastDate.month, 1);
    final prevMonth = DateTime(_visibleMonth.year, _visibleMonth.month - 1, 1);
    final nextMonth = DateTime(_visibleMonth.year, _visibleMonth.month + 1, 1);
    final canGoPrev = !prevMonth.isBefore(firstMonth);
    final canGoNext = !nextMonth.isAfter(lastMonth);
    final daysInMonth =
        DateTime(_visibleMonth.year, _visibleMonth.month + 1, 0).day;
    final leading = _visibleMonth.weekday - 1;
    final cellCount = ((leading + daysInMonth + 6) ~/ 7) * 7;

    final cells = List<Widget>.generate(cellCount, (index) {
      final day = index - leading + 1;
      if (day < 1 || day > daysInMonth) {
        return const SizedBox(height: 44);
      }
      final date = DateTime(_visibleMonth.year, _visibleMonth.month, day);
      final disabled =
          _isBefore(date, widget.firstDate) || _isAfter(date, widget.lastDate);
      final selected = _sameDay(date, _selected);

      final label =
          '$day de ${_monthSemantic[_visibleMonth.month - 1]} de ${_visibleMonth.year}';

      return FaroSettingsPressable(
        onTap: disabled
            ? null
            : () => setState(() => _selected = date),
        scale: 0.96,
        semanticLabel: label,
        selected: selected,
        child: AnimatedContainer(
          duration: reduce ? Duration.zero : FaroMotion.state,
          curve: FaroMotion.ease,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected
                ? null
                : FaroColors.paperPill.withValues(alpha: disabled ? 0.25 : 0.45),
            gradient: selected
                ? const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: <Color>[
                      FaroColors.lavenderDeep,
                      FaroColors.purple,
                      FaroColors.purpleDeep,
                    ],
                  )
                : null,
            borderRadius: selected
                ? BorderRadius.circular(FaroRadii.full)
                : BorderRadius.circular(14),
            border: Border.all(
              color: selected
                  ? FaroColors.paper.withValues(alpha: 0)
                  : FaroColors.ink.withValues(alpha: 0.06),
              width: 1.5,
            ),
            boxShadow: selected
                ? <BoxShadow>[
                    BoxShadow(
                      color: FaroColors.lavenderDeep.withValues(alpha: 0.65),
                      blurRadius: 0,
                      spreadRadius: 2,
                    ),
                    BoxShadow(
                      color: FaroColors.lavenderDeep.withValues(alpha: 0.7),
                      offset: const Offset(0, 12),
                      blurRadius: 20,
                      spreadRadius: -12,
                    ),
                  ]
                : null,
          ),
          child: Text(
            '$day',
            style: FaroText.bodyMd.copyWith(
              fontSize: 12.5,
              height: 1,
              fontWeight: selected ? FontWeight.w900 : FontWeight.w700,
              color: disabled
                  ? FaroColors.ink.withValues(alpha: 0.3)
                  : (selected ? FaroColors.paper : FaroColors.ink),
              fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
            ),
          ),
        ),
      );
    });

    return Dialog(
      backgroundColor: FaroColors.paper.withValues(alpha: 0),
      surfaceTintColor: FaroColors.paper.withValues(alpha: 0),
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      child: Semantics(
        container: true,
        explicitChildNodes: true,
        scopesRoute: true,
        namesRoute: true,
        label: 'Seleccionar fecha de nacimiento',
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 430),
          child: Container(
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: <Color>[
                  FaroColors.paper,
                  FaroColors.paper,
                  FaroColors.lavender,
                ],
                stops: <double>[0, 0.58, 1],
              ),
              borderRadius: BorderRadius.circular(FaroRadii.card),
              border: Border.all(
                color: FaroColors.paper.withValues(alpha: 0.92),
              ),
              boxShadow: <BoxShadow>[
                ...FaroShadows.card,
                BoxShadow(
                  color: FaroColors.ink.withValues(alpha: 0.45),
                  offset: const Offset(0, 30),
                  blurRadius: 60,
                  spreadRadius: -30,
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(FaroRadii.card),
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(12, 11, 12, 12),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: <Color>[
                            FaroColors.lavender.withValues(alpha: 0.58),
                            FaroColors.paper.withValues(alpha: 0.9),
                            FaroColors.paper,
                          ],
                          stops: const <double>[0, 0.62, 1],
                        ),
                        borderRadius: BorderRadius.circular(FaroRadii.lg),
                        border: Border.all(
                          color: FaroColors.lavenderDeep.withValues(alpha: 0.18),
                        ),
                        boxShadow: <BoxShadow>[
                          BoxShadow(
                            color: FaroColors.ink.withValues(alpha: 0.45),
                            offset: const Offset(0, 14),
                            blurRadius: 26,
                            spreadRadius: -22,
                          ),
                        ],
                      ),
                      child: Row(
                        children: <Widget>[
                          FaroSettingsIconButton(
                            icon: MingCuteIcons.mgc_arrow_left_line,
                            semanticLabel: 'Mes anterior',
                            onTap: canGoPrev
                                ? () => setState(
                                      () => _visibleMonth = prevMonth,
                                    )
                                : null,
                            size: 44,
                            radius: FaroRadii.full,
                            background: FaroColors.paper,
                            borderColor: FaroColors.lavenderDeep.withValues(
                              alpha: canGoPrev ? 0.22 : 0.08,
                            ),
                            iconColor: canGoPrev
                                ? FaroColors.purpleInk
                                : FaroColors.muted.withValues(alpha: 0.5),
                          ),
                          Expanded(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: <Widget>[
                                Text(
                                  '${_monthTitles[_visibleMonth.month - 1]} ${_visibleMonth.year}',
                                  textAlign: TextAlign.center,
                                  style: FaroText.titleScreen.copyWith(
                                    fontSize: 19,
                                    height: 1.1,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: -0.57,
                                    color: FaroColors.ink,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Container(
                                  height: 22,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 9,
                                  ),
                                  decoration: BoxDecoration(
                                    color: FaroColors.paper.withValues(
                                      alpha: 0.72,
                                    ),
                                    borderRadius:
                                        BorderRadius.circular(FaroRadii.full),
                                    border: Border.all(
                                      color: FaroColors.lavenderDeep.withValues(
                                        alpha: 0.16,
                                      ),
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: <Widget>[
                                      const Icon(
                                        MingCuteIcons.mgc_calendar_line,
                                        size: 12,
                                        color: FaroColors.purpleInk,
                                      ),
                                      const SizedBox(width: 5),
                                      Text(
                                        '${_selected.day.toString().padLeft(2, '0')}/'
                                        '${_selected.month.toString().padLeft(2, '0')}/'
                                        '${_selected.year}',
                                        style: FaroText.bodyMd.copyWith(
                                          fontSize: 10,
                                          height: 13 / 10,
                                          fontWeight: FontWeight.w800,
                                          color: FaroColors.purpleInk,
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
                          FaroSettingsIconButton(
                            icon: MingCuteIcons.mgc_arrow_right_line,
                            semanticLabel: 'Mes siguiente',
                            onTap: canGoNext
                                ? () => setState(
                                      () => _visibleMonth = nextMonth,
                                    )
                                : null,
                            size: 44,
                            radius: FaroRadii.full,
                            background: FaroColors.paper,
                            borderColor: FaroColors.lavenderDeep.withValues(
                              alpha: canGoNext ? 0.22 : 0.08,
                            ),
                            iconColor: canGoNext
                                ? FaroColors.purpleInk
                                : FaroColors.muted.withValues(alpha: 0.5),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: _weekdays
                          .map(
                            (label) => Expanded(
                              child: Text(
                                label,
                                textAlign: TextAlign.center,
                                style: FaroText.microLabel.copyWith(
                                  fontSize: 10,
                                  height: 14 / 10,
                                  letterSpacing: 0.6,
                                  color: FaroColors.muted,
                                ),
                              ),
                            ),
                          )
                          .toList(),
                    ),
                    const SizedBox(height: 6),
                    GridView.count(
                      crossAxisCount: 7,
                      mainAxisSpacing: 4,
                      crossAxisSpacing: 4,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      childAspectRatio: 1,
                      children: cells,
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: FaroSettingsButton(
                            label: 'Cancelar',
                            variant: FaroSettingsButtonVariant.tonal,
                            icon: MingCuteIcons.mgc_close_line,
                            height: 46,
                            onPressed: () =>
                                Navigator.of(context).pop(),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: FaroSettingsButton(
                            label: 'Aceptar',
                            variant: FaroSettingsButtonVariant.primary,
                            icon: MingCuteIcons.mgc_check_circle_line,
                            height: 46,
                            onPressed: () =>
                                Navigator.of(context).pop(_selected),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: FaroColors.paperPill.withValues(alpha: 0.62),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: FaroColors.ink.withValues(alpha: 0.10),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          const Icon(
                            Icons.info_outline_rounded,
                            size: 14,
                            color: FaroColors.purpleInk,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'Años permitidos: ${widget.firstDate.year} → hoy',
                            style: FaroText.bodySm.copyWith(
                              fontSize: 10,
                              height: 12 / 10,
                              fontWeight: FontWeight.w800,
                              color: FaroColors.ink.withValues(alpha: 0.62),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
