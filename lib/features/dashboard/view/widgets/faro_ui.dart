import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:vessel_app/shared/ui/faro_tokens.dart';

// -----------------------------------------------------------------------------
// Formatting & domain helpers
// -----------------------------------------------------------------------------

/// `Bs. 2.140,50` — agrupación es-ES con coma decimal.
String faroFormatBs(double amount) {
  final negative = amount < 0;
  final parts = amount.abs().toStringAsFixed(2).split('.');
  final intPart = parts[0];
  final grouped = StringBuffer();
  for (var i = 0; i < intPart.length; i++) {
    if (i > 0 && (intPart.length - i) % 3 == 0) grouped.write('.');
    grouped.write(intPart[i]);
  }
  final decimals = parts.length > 1 ? ',${parts[1]}' : ',00';
  return '${negative ? '−' : ''}Bs. $grouped$decimals';
}

/// `Bs. 82` — importes compactos del gráfico (sin decimales).
String faroFormatWholeBs(double amount) {
  final digits = amount.abs().round().toString();
  final grouped = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) grouped.write('.');
    grouped.write(digits[i]);
  }
  return 'Bs. $grouped';
}

String faroScoreStatus(double score) {
  if (score < 40) return 'Con estrés';
  if (score < 70) return 'En equilibrio';
  return 'Tranquilo y calmo';
}

String faroScoreDescription(double score) {
  if (score < 40) {
    return '¡Tómate un descanso! Probá una sesión de enfoque o escribir cómo te sentís.';
  }
  if (score < 70) {
    return '¡Todo está bajo control! Seguí manteniendo tus rutinas.';
  }
  return '¡Excelente! Tu presupuesto, sesiones y agenda están en armonía.';
}

String faroMoodLabel(String mood) {
  switch (mood) {
    case 'happy':
      return 'Feliz';
    case 'sad':
      return 'Triste';
    case 'neutral':
      return 'Neutral';
    case 'stressed':
      return 'Estresado';
    case 'anxious':
      return 'Ansioso';
    case 'calm':
      return 'Calmado';
    default:
      return 'Sin registros';
  }
}

String faroMoodTag(String mood) {
  switch (mood) {
    case 'calm':
    case 'happy':
      return 'Estable';
    case 'neutral':
      return 'Neutral';
    case 'stressed':
    case 'anxious':
    case 'sad':
      return 'Atención';
    default:
      return 'Sin datos';
  }
}

Color faroMoodTagBackground(String mood) {
  switch (mood) {
    case 'calm':
    case 'happy':
      return FaroColors.mint;
    case 'neutral':
      return FaroColors.lavender;
    case 'stressed':
    case 'anxious':
    case 'sad':
      return FaroColors.pinkSoft;
    default:
      return FaroColors.paperPill;
  }
}

Color faroMoodTagInk(String mood) {
  switch (mood) {
    case 'calm':
    case 'happy':
      return FaroColors.mintInk;
    case 'neutral':
      return FaroColors.purpleInk;
    case 'stressed':
    case 'anxious':
    case 'sad':
      return FaroColors.pinkInk;
    default:
      return FaroColors.muted;
  }
}

String faroMoodCaption(String mood) {
  if (mood.isEmpty || faroMoodLabel(mood) == 'Sin registros') {
    return 'Registrá cómo te sentís hoy.';
  }
  return 'Tu ánimo se mantiene estable.';
}

/// Color pastel de la píldora de ánimo diaria; `null` = día sin registro.
Color? faroMoodDayColor(String? mood) {
  switch (mood) {
    case 'calm':
    case 'happy':
      return FaroColors.mint;
    case 'neutral':
      return FaroColors.lavender;
    case 'stressed':
    case 'anxious':
    case 'sad':
      return FaroColors.pinkSoft;
    default:
      return null;
  }
}

String faroSpanishDate(DateTime now) {
  const weekdays = <String>[
    'lunes',
    'martes',
    'miércoles',
    'jueves',
    'viernes',
    'sábado',
    'domingo',
  ];
  const months = <String>[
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
  return '${weekdays[now.weekday - 1]}, ${now.day} de ${months[now.month - 1]}';
}

// -----------------------------------------------------------------------------
// Press feedback & semantics
// -----------------------------------------------------------------------------

class FaroPressable extends StatefulWidget {
  const FaroPressable({
    super.key,
    required this.child,
    required this.onTap,
    this.scale = 0.985,
    this.semanticLabel,
    this.button = true,
    this.toggled,
    this.selected,
    this.hint,
  });

  final Widget child;
  final VoidCallback onTap;
  final double scale;
  final String? semanticLabel;
  final bool button;
  final bool? toggled;
  final bool? selected;
  final String? hint;

  @override
  State<FaroPressable> createState() => _FaroPressableState();
}

class _FaroPressableState extends State<FaroPressable> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (_pressed == value || !mounted) return;
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final scale = (!reduce && _pressed) ? widget.scale : 1.0;

    return Semantics(
      container: true,
      button: widget.button,
      enabled: true,
      label: widget.semanticLabel,
      toggled: widget.toggled,
      selected: widget.selected,
      hint: widget.hint,
      onTap: widget.onTap,
      child: FocusableActionDetector(
        enabled: true,
        shortcuts: <ShortcutActivator, Intent>{
          const SingleActivator(LogicalKeyboardKey.enter): const ActivateIntent(),
          const SingleActivator(LogicalKeyboardKey.space): const ActivateIntent(),
        },
        actions: <Type, Action<Intent>>{
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              widget.onTap();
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
            onTap: widget.onTap,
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
// Staggered entrance (FadeInUp)
// -----------------------------------------------------------------------------

class FaroReveal extends StatefulWidget {
  const FaroReveal({
    super.key,
    required this.index,
    required this.child,
  });

  final int index;
  final Widget child;

  @override
  State<FaroReveal> createState() => _FaroRevealState();
}

class _FaroRevealState extends State<FaroReveal>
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
    final curve = CurvedAnimation(
      parent: _controller,
      curve: Interval(begin.clamp(0.0, 1.0), 1.0, curve: FaroMotion.ease),
    );
    _opacity = Tween<double>(begin: 0, end: 1).animate(curve);
    _slide = Tween<Offset>(
      begin: const Offset(0, 0.04),
      end: Offset.zero,
    ).animate(curve);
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
      key: ValueKey('faro_reveal_${widget.index}'),
      opacity: _opacity,
      child: SlideTransition(position: _slide, child: widget.child),
    );
  }
}

// -----------------------------------------------------------------------------
// Backdrop washes (paste-ref5)
// -----------------------------------------------------------------------------

class FaroBackdrop extends StatelessWidget {
  const FaroBackdrop({super.key});

  @override
  Widget build(BuildContext context) {
    return const IgnorePointer(
      child: SizedBox.expand(
        child: CustomPaint(painter: _FaroBackdropPainter()),
      ),
    );
  }
}

class _FaroBackdropPainter extends CustomPainter {
  const _FaroBackdropPainter();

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

  @override
  void paint(Canvas canvas, Size size) {
    // Mint abajo-izquierda (detrás del dock) y durazno abajo-derecha.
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
    // Rosa suave arriba-derecha y lavanda a la izquierda (22 %).
    _wash(
      canvas,
      size,
      Offset(size.width, 0),
      250,
      FaroColors.pink.withValues(alpha: 0.16),
    );
    _wash(
      canvas,
      size,
      Offset(0, size.height * 0.22),
      230,
      FaroColors.lavender.withValues(alpha: 0.55),
    );
  }

  @override
  bool shouldRepaint(covariant _FaroBackdropPainter oldDelegate) => false;
}

/// Blur helper used by glass pills (degrades gracefully to no blur only if
/// the platform doesn't support it; tokens keep the tint).
Widget faroBackdropBlur({
  required double sigma,
  required Widget child,
  BorderRadiusGeometry? borderRadius,
}) {
  final blurred = BackdropFilter(
    filter: ui.ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
    child: child,
  );
  if (borderRadius == null) return blurred;
  return ClipRRect(borderRadius: borderRadius, child: blurred);
}
