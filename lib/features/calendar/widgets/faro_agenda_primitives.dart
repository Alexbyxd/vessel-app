import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:vessel_app/shared/ui/faro_tokens.dart';

// -----------------------------------------------------------------------------
// Etiqueta de color por actividad (paleta Faro, sin tocar el valor guardado)
// -----------------------------------------------------------------------------

class FaroAgendaTag {
  const FaroAgendaTag({
    required this.accent,
    required this.ink,
    required this.soft,
    required this.wash,
  });

  final Color accent;
  final Color ink;
  final Color soft;
  final Color wash;
}

FaroAgendaTag _tag(Color accent, Color ink) {
  return FaroAgendaTag(
    accent: accent,
    ink: ink,
    soft: accent.withValues(alpha: 0.20),
    wash: accent.withValues(alpha: 0.16),
  );
}

const List<Color> _kFallbackAccents = <Color>[
  FaroColors.purple,
  FaroColors.lavender,
  FaroColors.pink,
  FaroColors.orange,
  FaroColors.mint,
  FaroColors.butter,
  FaroColors.peach,
  FaroColors.apricot,
  FaroColors.rose,
  FaroColors.green,
];

const List<Color> _kFallbackInks = <Color>[
  FaroColors.purpleInk,
  FaroColors.purpleInk,
  FaroColors.pinkInk,
  FaroColors.faceInk,
  FaroColors.mintInk,
  FaroColors.faceInk,
  FaroColors.faceInk,
  FaroColors.faceInk,
  FaroColors.pinkInk,
  FaroColors.mintInk,
];

final Map<int, FaroAgendaTag> _kKnownFaroTags = <int, FaroAgendaTag>{
  FaroColors.purple.toARGB32(): _tag(FaroColors.purple, FaroColors.purpleInk),
  FaroColors.purpleDeep.toARGB32(): _tag(
    FaroColors.purpleDeep,
    FaroColors.purpleInk,
  ),
  FaroColors.purpleDeepest.toARGB32(): _tag(
    FaroColors.purpleDeepest,
    FaroColors.purpleInk,
  ),
  FaroColors.purpleSoft.toARGB32(): _tag(
    FaroColors.purpleSoft,
    FaroColors.purpleInk,
  ),
  FaroColors.purpleTint.toARGB32(): _tag(
    FaroColors.purpleTint,
    FaroColors.purpleInk,
  ),
  FaroColors.purpleInk.toARGB32(): _tag(
    FaroColors.purpleInk,
    FaroColors.purpleInk,
  ),
  FaroColors.lavender.toARGB32(): _tag(
    FaroColors.lavender,
    FaroColors.purpleInk,
  ),
  FaroColors.lavenderDeep.toARGB32(): _tag(
    FaroColors.lavenderDeep,
    FaroColors.purpleInk,
  ),
  FaroColors.lavenderStream.toARGB32(): _tag(
    FaroColors.lavenderStream,
    FaroColors.purpleInk,
  ),
  FaroColors.lavenderStreamDeep.toARGB32(): _tag(
    FaroColors.lavenderStreamDeep,
    FaroColors.purpleInk,
  ),
  FaroColors.pink.toARGB32(): _tag(FaroColors.pink, FaroColors.pinkInk),
  FaroColors.pinkSoft.toARGB32(): _tag(FaroColors.pinkSoft, FaroColors.pinkInk),
  FaroColors.pinkInk.toARGB32(): _tag(FaroColors.pinkInk, FaroColors.pinkInk),
  FaroColors.rose.toARGB32(): _tag(FaroColors.rose, FaroColors.pinkInk),
  FaroColors.orange.toARGB32(): _tag(FaroColors.orange, FaroColors.faceInk),
  FaroColors.orangeDeep.toARGB32(): _tag(
    FaroColors.orangeDeep,
    FaroColors.faceInk,
  ),
  FaroColors.orangeHot.toARGB32(): _tag(
    FaroColors.orangeHot,
    FaroColors.faceInk,
  ),
  FaroColors.peach.toARGB32(): _tag(FaroColors.peach, FaroColors.faceInk),
  FaroColors.butter.toARGB32(): _tag(FaroColors.butter, FaroColors.faceInk),
  FaroColors.butterSoft.toARGB32(): _tag(
    FaroColors.butterSoft,
    FaroColors.faceInk,
  ),
  FaroColors.apricot.toARGB32(): _tag(FaroColors.apricot, FaroColors.faceInk),
  FaroColors.apricotDeep.toARGB32(): _tag(
    FaroColors.apricotDeep,
    FaroColors.faceInk,
  ),
  FaroColors.spark.toARGB32(): _tag(FaroColors.spark, FaroColors.faceInk),
  FaroColors.mint.toARGB32(): _tag(FaroColors.mint, FaroColors.mintInk),
  FaroColors.mintDeep.toARGB32(): _tag(FaroColors.mintDeep, FaroColors.mintInk),
  FaroColors.mintInk.toARGB32(): _tag(FaroColors.mintInk, FaroColors.mintInk),
  FaroColors.green.toARGB32(): _tag(FaroColors.green, FaroColors.mintInk),
};

/// Resuelve el color guardado en `Activities.color` (ARGB) a una etiqueta Faro.
///
/// Si el entero coincide con un token Faro se usa ese token; si no, se elige de
/// forma determinística por [seed] (normalmente el id de la actividad) sin
/// modificar el valor persistido.
FaroAgendaTag faroAgendaTagFor(int? argb, {int seed = 0}) {
  if (argb != null) {
    final known = _kKnownFaroTags[argb];
    if (known != null) return known;
  }
  final index = seed.abs() % _kFallbackAccents.length;
  return _tag(_kFallbackAccents[index], _kFallbackInks[index]);
}

// -----------------------------------------------------------------------------
// Press feedback Faro (140 ms, .96 / .985)
// -----------------------------------------------------------------------------

class FaroAgendaPressable extends StatefulWidget {
  const FaroAgendaPressable({
    super.key,
    required this.child,
    this.onTap,
    this.onLongPress,
    this.scale = 0.96,
    this.semanticLabel,
    this.button = true,
  });

  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final double scale;
  final String? semanticLabel;
  final bool button;

  @override
  State<FaroAgendaPressable> createState() => _FaroAgendaPressableState();
}

class _FaroAgendaPressableState extends State<FaroAgendaPressable> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (_pressed == value || !mounted) return;
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final scale = (!reduceMotion && _pressed) ? widget.scale : 1.0;
    final enabled = widget.onTap != null || widget.onLongPress != null;

    return Semantics(
      container: true,
      button: widget.button,
      enabled: enabled,
      label: widget.semanticLabel,
      excludeSemantics: widget.semanticLabel != null,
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
            onLongPress: widget.onLongPress == null
                ? null
                : () {
                    _setPressed(false);
                    widget.onLongPress!.call();
                  },
            onTapCancel: () => _setPressed(false),
            child: AnimatedScale(
              scale: scale,
              duration: reduceMotion ? Duration.zero : FaroMotion.press,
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
// Staggered reveal (page 420 ms + stagger 60 ms, reduced motion al estado final)
// -----------------------------------------------------------------------------

class FaroAgendaReveal extends StatefulWidget {
  const FaroAgendaReveal({super.key, required this.index, required this.child});

  final int index;
  final Widget child;

  @override
  State<FaroAgendaReveal> createState() => _FaroAgendaRevealState();
}

class _FaroAgendaRevealState extends State<FaroAgendaReveal>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _opacity;
  late final Animation<Offset> _slide;
  bool? _reduceMotion;

  @override
  void initState() {
    super.initState();
    final delay = FaroMotion.stagger * widget.index;
    final duration = delay + FaroMotion.page;
    _controller = AnimationController(vsync: this, duration: duration);
    final totalMs = duration.inMilliseconds;
    final begin = totalMs == 0 ? 0.0 : delay.inMilliseconds / totalMs;
    final curved = CurvedAnimation(
      parent: _controller,
      curve: Interval(begin.clamp(0.0, 1.0), 1.0, curve: FaroMotion.ease),
    );
    _opacity = Tween<double>(begin: 1, end: 1).animate(curved);
    _slide = Tween<Offset>(
      begin: const Offset(0, 0.045),
      end: Offset.zero,
    ).animate(curved);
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
      opacity: _opacity,
      child: SlideTransition(position: _slide, child: widget.child),
    );
  }
}

// -----------------------------------------------------------------------------
// Error shake (420 ms, 8 px -> 0)
// -----------------------------------------------------------------------------

class FaroAgendaErrorShake extends StatelessWidget {
  const FaroAgendaErrorShake({
    super.key,
    required this.reduceMotion,
    required this.child,
  });

  final bool reduceMotion;
  final Widget child;

  double _dx(double t) {
    const keyframes = <double>[0, -8, 8, -6.5, 6.5, -4, 4, -1.5, 0];
    if (t >= 1) return 0;
    if (t <= 0) return keyframes.first;
    final scaled = t * (keyframes.length - 1);
    final index = scaled.floor();
    final local = scaled - index;
    return keyframes[index] + (keyframes[index + 1] - keyframes[index]) * local;
  }

  @override
  Widget build(BuildContext context) {
    if (reduceMotion) return child;
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: FaroMotion.bounce,
      curve: FaroMotion.ease,
      builder: (context, t, child) {
        return Transform.translate(offset: Offset(_dx(t), 0), child: child);
      },
      child: child,
    );
  }
}

// -----------------------------------------------------------------------------
// Sheen diagonal 1500 ms (pill del hero / masthead)
// -----------------------------------------------------------------------------

class FaroAgendaSheen extends StatefulWidget {
  const FaroAgendaSheen({super.key, this.angle = 16});

  final double angle;

  @override
  State<FaroAgendaSheen> createState() => _FaroAgendaSheenState();
}

class _FaroAgendaSheenState extends State<FaroAgendaSheen>
    with SingleTickerProviderStateMixin {
  static const Duration _duration = Duration(milliseconds: 1500);
  late final AnimationController _controller;
  bool _started = false;
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: _duration);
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
                        FaroColors.paper.withValues(alpha: 0.22),
                        FaroColors.paper.withValues(alpha: 0.36),
                        FaroColors.paper.withValues(alpha: 0.22),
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

// -----------------------------------------------------------------------------
// Dot en vivo (latido 1000 ms)
// -----------------------------------------------------------------------------

class FaroAgendaLiveDot extends StatefulWidget {
  const FaroAgendaLiveDot({super.key, required this.color, this.size = 6});

  final Color color;
  final double size;

  @override
  State<FaroAgendaLiveDot> createState() => _FaroAgendaLiveDotState();
}

class _FaroAgendaLiveDotState extends State<FaroAgendaLiveDot>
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
            color: widget.color.withValues(alpha: 0.28),
            blurRadius: 0,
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
          opacity: 0.55 + 0.45 * w,
          child: Transform.scale(scale: 0.84 + 0.24 * w, child: child),
        );
      },
      child: dot,
    );
  }
}

// -----------------------------------------------------------------------------
// Backdrop Faro Pastel (lavanda arriba, menta/durazno abajo + olas)
// -----------------------------------------------------------------------------

class FaroAgendaBackdrop extends StatelessWidget {
  const FaroAgendaBackdrop({super.key});

  @override
  Widget build(BuildContext context) {
    return const IgnorePointer(
      child: SizedBox.expand(
        child: CustomPaint(painter: _FaroAgendaBackdropPainter()),
      ),
    );
  }
}

class _FaroAgendaBackdropPainter extends CustomPainter {
  const _FaroAgendaBackdropPainter();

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
      Offset(0, size.height * 0.05),
      250,
      FaroColors.lavender.withValues(alpha: 0.55),
    );
    _wash(
      canvas,
      size,
      Offset(size.width, size.height * 0.04),
      240,
      FaroColors.pink.withValues(alpha: 0.16),
    );
    _wash(
      canvas,
      size,
      Offset(0, size.height),
      300,
      FaroColors.mint.withValues(alpha: 0.95),
    );
    _wash(
      canvas,
      size,
      Offset(size.width, size.height),
      300,
      FaroColors.peach.withValues(alpha: 0.95),
    );
    _wave(
      canvas,
      size,
      size.height * 0.90,
      size.height * 0.14,
      FaroColors.mint.withValues(alpha: 0.38),
      24,
    );
    _wave(
      canvas,
      size,
      size.height * 0.94,
      size.height * 0.10,
      FaroColors.lavender.withValues(alpha: 0.30),
      18,
    );
    _wave(canvas, size, 10, 90, FaroColors.mint.withValues(alpha: 0.22), 16);
  }

  @override
  bool shouldRepaint(covariant _FaroAgendaBackdropPainter oldDelegate) => false;
}

// -----------------------------------------------------------------------------
// Vidrio Faro para pills / capas flotantes
// -----------------------------------------------------------------------------

class FaroAgendaGlass extends StatelessWidget {
  const FaroAgendaGlass({
    super.key,
    required this.child,
    required this.borderRadius,
    this.tint = FaroGlass.lightTint,
    this.borderColor = FaroGlass.borderLight,
    this.blur = FaroGlass.blurSmall,
    this.padding,
    this.width,
    this.height,
    this.showSpecular = true,
  });

  final Widget child;
  final BorderRadius borderRadius;
  final Color tint;
  final Color borderColor;
  final double blur;
  final EdgeInsetsGeometry? padding;
  final double? width;
  final double? height;
  final bool showSpecular;

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final decorated = DecoratedBox(
      decoration: BoxDecoration(
        color: reduce ? FaroColors.paper : tint,
        borderRadius: borderRadius,
        border: Border.all(color: borderColor),
      ),
      child: padding == null ? child : Padding(padding: padding!, child: child),
    );

    Widget surface = decorated;
    if (!reduce) {
      surface = ClipRRect(
        borderRadius: borderRadius,
        child: BackdropFilter(
          filter: ui.ImageFilter.blur(sigmaX: blur, sigmaY: blur),
          child: decorated,
        ),
      );
    } else {
      surface = ClipRRect(borderRadius: borderRadius, child: surface);
    }

    surface = Stack(
      fit: StackFit.passthrough,
      children: <Widget>[
        surface,
        if (showSpecular)
          Positioned(
            left: 0,
            right: 0,
            top: 0,
            child: Container(
              height: 1,
              color: reduce
                  ? FaroColors.hairline.withValues(alpha: 0.6)
                  : FaroGlass.specularLight,
            ),
          ),
      ],
    );

    return SizedBox(width: width, height: height, child: surface);
  }
}

// -----------------------------------------------------------------------------
// Botón Faro (pills de 44–46 px, press .96)
// -----------------------------------------------------------------------------

class FaroAgendaButton extends StatelessWidget {
  const FaroAgendaButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.background,
    this.foreground,
    this.borderColor,
    this.expand = true,
    this.height = 46,
    this.semanticLabel,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final Color? background;
  final Color? foreground;
  final Color? borderColor;
  final bool expand;
  final double height;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final bg = background ?? FaroColors.lavender;
    final fg = foreground ?? FaroColors.purpleInk;
    final content = Container(
      height: height,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(FaroRadii.full),
        border: borderColor == null ? null : Border.all(color: borderColor!),
      ),
      child: Row(
        mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: <Widget>[
          if (icon != null) ...<Widget>[
            Icon(icon, size: 18, color: fg),
            const SizedBox(width: 6),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: FaroText.bodyMd.copyWith(
                fontSize: 13,
                height: 17 / 13,
                fontWeight: FontWeight.w800,
                color: fg,
              ),
            ),
          ),
        ],
      ),
    );

    return FaroAgendaPressable(
      onTap: onPressed,
      scale: 0.96,
      semanticLabel: semanticLabel ?? label,
      child: SizedBox(width: expand ? double.infinity : null, child: content),
    );
  }
}

// -----------------------------------------------------------------------------
// Sello "Próxima" / "Más tarde"
// -----------------------------------------------------------------------------

class FaroAgendaStampChip extends StatelessWidget {
  const FaroAgendaStampChip({
    super.key,
    required this.label,
    required this.icon,
    required this.tag,
  });

  final String label;
  final IconData icon;
  final FaroAgendaTag tag;

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final chip = Container(
      height: 20,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        color: tag.soft,
        borderRadius: BorderRadius.circular(FaroRadii.full),
        border: Border.all(color: tag.accent.withValues(alpha: 0.28)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: 10, color: tag.ink),
          const SizedBox(width: 4),
          Text(
            label,
            style: FaroText.labelXs.copyWith(
              fontSize: 9,
              height: 12 / 9,
              fontWeight: FontWeight.w800,
              color: tag.ink,
            ),
          ),
        ],
      ),
    );

    if (reduce) return chip;
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0.9, end: 1),
      duration: FaroMotion.bounce,
      curve: FaroMotion.springCurve,
      builder: (context, scale, child) =>
          Transform.scale(scale: scale, child: child),
      child: chip,
    );
  }
}

// -----------------------------------------------------------------------------
// Anillo del faro (ring 700 ms)
// -----------------------------------------------------------------------------

class FaroAgendaProgressRing extends StatefulWidget {
  const FaroAgendaProgressRing({
    super.key,
    required this.percent,
    required this.center,
    this.size = 88,
  });

  final int percent;
  final Widget center;
  final double size;

  @override
  State<FaroAgendaProgressRing> createState() => _FaroAgendaProgressRingState();
}

class _FaroAgendaProgressRingState extends State<FaroAgendaProgressRing>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: FaroMotion.ring);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final changed = _reduceMotion != reduce;
    _reduceMotion = reduce;
    if (reduce) {
      _controller.value = 1;
    } else if (changed || !_controller.isAnimating) {
      _controller.forward(from: 0);
    }
  }

  @override
  void didUpdateWidget(covariant FaroAgendaProgressRing oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.percent == widget.percent) return;
    if (_reduceMotion) {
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
    final progress = (widget.percent / 100).clamp(0.0, 1.0);
    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: Stack(
        alignment: Alignment.center,
        children: <Widget>[
          Positioned.fill(
            child: AnimatedBuilder(
              animation: _controller,
              builder: (context, _) {
                final t = _reduceMotion
                    ? 1.0
                    : FaroMotion.barsCurve.transform(_controller.value);
                return CustomPaint(
                  painter: _FaroAgendaRingPainter(progress: progress * t),
                );
              },
            ),
          ),
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: FaroColors.paper.withValues(alpha: 0.16),
              shape: BoxShape.circle,
              border: Border.all(
                color: FaroColors.paper.withValues(alpha: 0.30),
              ),
            ),
            child: Center(child: widget.center),
          ),
        ],
      ),
    );
  }
}

class _FaroAgendaRingPainter extends CustomPainter {
  const _FaroAgendaRingPainter({required this.progress});

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = (size.shortestSide - 8) / 2;
    final track = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 8
      ..color = FaroColors.lavender.withValues(alpha: 0.24);
    canvas.drawCircle(center, radius, track);

    final arc = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 8
      ..strokeCap = StrokeCap.round
      ..color = FaroColors.orangeDeep
      ..shader = SweepGradient(
        startAngle: -math.pi / 2,
        endAngle: -math.pi / 2 + math.pi * 2,
        colors: <Color>[
          FaroColors.orangeDeep,
          FaroColors.orangeHot,
          FaroColors.orange,
        ],
      ).createShader(Rect.fromCircle(center: center, radius: radius));
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      math.pi * 2 * progress.clamp(0.0, 1.0),
      false,
      arc,
    );
  }

  @override
  bool shouldRepaint(covariant _FaroAgendaRingPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
