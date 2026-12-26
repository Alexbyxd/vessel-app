import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:ming_cute_icons/ming_cute_icons.dart';
import 'package:vessel_app/shared/ui/faro_tokens.dart';

// -----------------------------------------------------------------------------
// Faro Pastel claro · Splash
//
// Primitivas propias del feature: el Splash ya no usa `CustomLoader` como
// emblema (`lib/shared/ui/custom_loader.dart` queda intacto para otros usos),
// sino la ventana de puerto (porthole) de 248 px con escena marina ilustrada y
// la barra de marea de 188×16 como progreso.
//
// Solo tokens de `lib/shared/ui/faro_tokens.dart`; alfas con `withValues(alpha:)`;
// cero hex literales. Contrato visual: `design/sam-splash-faro/01-splash-principal.html`
// (pantalla) y `02`–`08` (anatomía, estados y motion).
// -----------------------------------------------------------------------------

/// Lado del porthole héroe (S16).
const double faroSplashPortholeSize = 248;

/// Medidas de la barra de marea (S16).
const double faroSplashTideBarWidth = 188;
const double faroSplashTideBarHeight = 16;

/// Alto de la franja de olas inferiores.
const double faroSplashSeaHeight = 132;

/// Pose estática de reduced motion: arco de progreso y barra de marea al 62 %.
const double faroSplashReducedArc = 0.62;
const double faroSplashReducedTide = 0.62;

/// Duraciones del Splash (tabla «Motion · Splash» de `design/system.md`).
const Duration faroSplashEntranceTotal = Duration(milliseconds: 1600);
const Duration faroSplashEntranceStagger = Duration(milliseconds: 180);
const Duration faroSplashEntranceBlock = Duration(milliseconds: 600);
const Duration faroSplashBeamLoop = Duration(seconds: 16);
const Duration faroSplashTideLoop = Duration(seconds: 7);
const Duration faroSplashBoatLoop = Duration(milliseconds: 2500);
const Duration faroSplashLanternLoop = Duration(milliseconds: 1000);
const Duration faroSplashArcLoop = Duration(milliseconds: 1400);
const Duration faroSplashSparkBounceLoop = Duration(milliseconds: 420);
const Duration faroSplashSheenLoop = Duration(milliseconds: 1500);
const Duration faroSplashSheenDelay = Duration(milliseconds: 180);
const Duration faroSplashTideBarLoop = Duration(milliseconds: 1800);
const Duration faroSplashSeaLoop = Duration(seconds: 18);

// -----------------------------------------------------------------------------
// Pausa / reanudación con el ciclo de vida (`AppLifecycleState`) sin salto
// -----------------------------------------------------------------------------

/// Pausa los bucles del Splash al salir de primer plano y los reanuda desde la
/// misma fase al volver (`AppLifecycleState`). Cada `resume` debe comprobar
/// `isAnimating` y reduced motion antes de relanzar sus controllers.
mixin FaroSplashLoopState<T extends StatefulWidget>
    on State<T>, WidgetsBindingObserver {
  final List<AnimationController> _faroLoops = <AnimationController>[];
  List<bool> _faroWasRunning = <bool>[];
  VoidCallback? _faroResume;

  void startFaroLifecycle() {
    WidgetsBinding.instance.addObserver(this);
  }

  void stopFaroLifecycle() {
    WidgetsBinding.instance.removeObserver(this);
  }

  void registerFaroLoops(
    List<AnimationController> controllers,
    VoidCallback resume,
  ) {
    _faroLoops
      ..clear()
      ..addAll(controllers);
    _faroWasRunning = List<bool>.filled(controllers.length, false);
    _faroResume = resume;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.resumed:
        var any = false;
        for (var i = 0; i < _faroLoops.length; i++) {
          if (_faroWasRunning[i] && !_faroLoops[i].isAnimating) {
            any = true;
          }
          _faroWasRunning[i] = false;
        }
        if (any) _faroResume?.call();
      case AppLifecycleState.inactive:
      case AppLifecycleState.hidden:
      case AppLifecycleState.paused:
      case AppLifecycleState.detached:
        for (var i = 0; i < _faroLoops.length; i++) {
          final running = _faroLoops[i].isAnimating;
          _faroWasRunning[i] = running;
          if (running) _faroLoops[i].stop();
        }
    }
  }
}

// -----------------------------------------------------------------------------
// Helpers privados de dibujo
// -----------------------------------------------------------------------------

/// Pulso senoidal 0 → 1 → 0 (latido de 1000 ms, destellos).
double _faroPulse(double value) => (1 - math.cos(value * 2 * math.pi)) / 2;

Paint _faroStroke(
  Color color,
  double width, {
  StrokeCap cap = StrokeCap.round,
  StrokeJoin join = StrokeJoin.round,
}) {
  return Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = width
    ..strokeCap = cap
    ..strokeJoin = join
    ..color = color;
}

/// Estrella `spark` de 4 puntas (curvas cóncavas como el path del artboard).
Path _faroStar4(Offset center, double radius) {
  final c1 = radius * 0.106;
  final c2 = radius * 0.34;
  return Path()
    ..moveTo(center.dx, center.dy - radius)
    ..cubicTo(
      center.dx + c1,
      center.dy - c2,
      center.dx + c2,
      center.dy - c1,
      center.dx + radius,
      center.dy,
    )
    ..cubicTo(
      center.dx + c2,
      center.dy + c1,
      center.dx + c1,
      center.dy + c2,
      center.dx,
      center.dy + radius,
    )
    ..cubicTo(
      center.dx - c1,
      center.dy + c2,
      center.dx - c2,
      center.dy + c1,
      center.dx - radius,
      center.dy,
    )
    ..cubicTo(
      center.dx - c2,
      center.dy - c1,
      center.dx - c1,
      center.dy - c2,
      center.dx,
      center.dy - radius,
    )
    ..close();
}

Path _faroPoly(List<Offset> points) {
  final path = Path()..moveTo(points.first.dx, points.first.dy);
  for (final point in points.skip(1)) {
    path.lineTo(point.dx, point.dy);
  }
  return path..close();
}

void _faroDashed(
  Canvas canvas,
  Path path,
  Color color,
  double dash,
  double gap,
  double strokeWidth,
) {
  final paint = _faroStroke(color, strokeWidth);
  for (final metric in path.computeMetrics()) {
    var distance = 0.0;
    while (distance < metric.length) {
      final end = math.min(distance + dash, metric.length);
      canvas.drawPath(metric.extractPath(distance, end), paint);
      distance += dash + gap;
    }
  }
}

class _FaroSlidingGradient extends GradientTransform {
  const _FaroSlidingGradient(this.slide);

  final double slide;

  @override
  Matrix4 transform(Rect bounds, {TextDirection? textDirection}) {
    return Matrix4.translationValues(bounds.width * slide, 0, 0);
  }
}

// -----------------------------------------------------------------------------
// Fondo: crema + washes radiales pastel
// -----------------------------------------------------------------------------

class FaroSplashBackdrop extends StatelessWidget {
  const FaroSplashBackdrop({super.key});

  @override
  Widget build(BuildContext context) {
    return const IgnorePointer(
      child: SizedBox.expand(
        child: CustomPaint(painter: _FaroSplashBackdropPainter()),
      ),
    );
  }
}

class _FaroSplashBackdropPainter extends CustomPainter {
  const _FaroSplashBackdropPainter();

  void _wash(
    Canvas canvas,
    Offset center,
    Size radius,
    List<Color> colors,
    List<double> stops,
  ) {
    final paint = Paint()
      ..shader = RadialGradient(colors: colors, stops: stops)
          .createShader(Rect.fromCircle(center: Offset.zero, radius: 1));
    canvas
      ..save()
      ..translate(center.dx, center.dy)
      ..scale(radius.width, radius.height)
      ..drawRect(const Rect.fromLTRB(-1, -1, 1, 1), paint)
      ..restore();
  }

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = FaroColors.surface);
    final sx = size.width / 430;
    final sy = size.height / 932;

    _wash(
      canvas,
      Offset(size.width, 0),
      Size(280 * sx, 250 * sy),
      <Color>[
        FaroColors.lavender.withValues(alpha: 0.96),
        FaroColors.lavender.withValues(alpha: 0.34),
        FaroColors.lavender.withValues(alpha: 0),
      ],
      const <double>[0, 0.46, 0.78],
    );
    _wash(
      canvas,
      Offset(0, size.height * 0.04),
      Size(250 * sx, 225 * sy),
      <Color>[
        FaroColors.pinkSoft.withValues(alpha: 0.68),
        FaroColors.pinkSoft.withValues(alpha: 0),
      ],
      const <double>[0, 0.76],
    );
    _wash(
      canvas,
      Offset(size.width * 0.88, size.height * 0.34),
      Size(235 * sx, 220 * sy),
      <Color>[
        FaroColors.peach.withValues(alpha: 0.56),
        FaroColors.peach.withValues(alpha: 0),
      ],
      const <double>[0, 0.76],
    );
    _wash(
      canvas,
      Offset(0, size.height),
      Size(280 * sx, 250 * sy),
      <Color>[
        FaroColors.mint.withValues(alpha: 0.96),
        FaroColors.mint.withValues(alpha: 0.48),
        FaroColors.mint.withValues(alpha: 0),
      ],
      const <double>[0, 0.44, 0.78],
    );
    _wash(
      canvas,
      Offset(size.width, size.height),
      Size(300 * sx, 270 * sy),
      <Color>[
        FaroColors.butter.withValues(alpha: 0.95),
        FaroColors.butter.withValues(alpha: 0.46),
        FaroColors.butter.withValues(alpha: 0),
      ],
      const <double>[0, 0.46, 0.78],
    );
  }

  @override
  bool shouldRepaint(covariant _FaroSplashBackdropPainter oldDelegate) => false;
}

// -----------------------------------------------------------------------------
// Ornamentos náuticos: gaviotas y rosa de los vientos
// -----------------------------------------------------------------------------

class FaroSplashOrnaments extends StatelessWidget {
  const FaroSplashOrnaments({super.key});

  @override
  Widget build(BuildContext context) {
    return const IgnorePointer(
      child: ExcludeSemantics(
        child: SizedBox.expand(
          child: CustomPaint(painter: _FaroSplashOrnamentsPainter()),
        ),
      ),
    );
  }
}

class _FaroSplashOrnamentsPainter extends CustomPainter {
  const _FaroSplashOrnamentsPainter();

  void _gull(Canvas canvas, Rect box, double opacity) {
    double x(double f) => box.left + box.width * f;
    double y(double f) => box.top + box.height * f;
    final path = Path()
      ..moveTo(x(2 / 30), y(8 / 12))
      ..quadraticBezierTo(x(7 / 30), y(2 / 12), x(12 / 30), y(8 / 12))
      ..quadraticBezierTo(x(17 / 30), y(2 / 12), x(22 / 30), y(8 / 12));
    canvas.drawPath(
      path,
      _faroStroke(FaroColors.purpleSoft.withValues(alpha: opacity), 1.8),
    );
  }

  void _compass(Canvas canvas, Rect box) {
    canvas
      ..save()
      ..translate(box.left, box.top)
      ..scale(box.width / 48);
    const center = Offset(24, 24);
    canvas.drawCircle(
      center,
      19,
      _faroStroke(FaroColors.lavenderDeep, 1.2),
    );
    _faroDashed(
      canvas,
      Path()..addOval(Rect.fromCircle(center: center, radius: 13.5)),
      FaroColors.purple,
      1.5,
      4,
      1,
    );
    final star = Path();
    for (var i = 0; i < 8; i++) {
      final angle = -math.pi / 2 + i * math.pi / 4;
      final radius = i.isEven ? 17.0 : 8.6;
      final tip = center +
          Offset(math.cos(angle), math.sin(angle)) * radius;
      if (i == 0) {
        star.moveTo(tip.dx, tip.dy);
      } else {
        star.lineTo(tip.dx, tip.dy);
      }
      final valleyAngle = angle + math.pi / 8;
      final valley = center +
          Offset(math.cos(valleyAngle), math.sin(valleyAngle)) * 3.4;
      star.lineTo(valley.dx, valley.dy);
    }
    star.close();
    canvas.drawPath(
      star,
      Paint()..color = FaroColors.lavender.withValues(alpha: 0.55),
    );
    canvas.drawPath(star, _faroStroke(FaroColors.lavenderDeep, 1.4));
    canvas.drawPath(
      _faroPoly(const <Offset>[Offset(24, 6), Offset(27.4, 20.6), Offset(20.6, 20.6)]),
      Paint()..color = FaroColors.purple,
    );
    canvas.drawCircle(
      center,
      2.2,
      Paint()..color = FaroColors.surface,
    );
    canvas.drawCircle(center, 2.2, _faroStroke(FaroColors.purple, 1.2));
    canvas.restore();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / 430;
    final sy = size.height / 932;
    _gull(
      canvas,
      Rect.fromLTWH(54 * sx, 152 * sy, 30 * sx, 12 * sy),
      0.58,
    );
    _gull(
      canvas,
      Rect.fromLTWH((430 - 54 - 22) * sx, 176 * sy, 22 * sx, 10 * sy),
      0.48,
    );
    _compass(
      canvas,
      Rect.fromLTWH((430 - 48 - 42) * sx, 704 * sy, 42 * sx, 42 * sy),
    );
  }

  @override
  bool shouldRepaint(covariant _FaroSplashOrnamentsPainter oldDelegate) =>
      false;
}

// -----------------------------------------------------------------------------
// Olas inferiores: 3 capas (purple-tint / lavender / mint) con deriva de 18 s
// -----------------------------------------------------------------------------

class FaroSplashSea extends StatefulWidget {
  const FaroSplashSea({super.key});

  @override
  State<FaroSplashSea> createState() => _FaroSplashSeaState();
}

class _FaroSplashSeaState extends State<FaroSplashSea>
    with TickerProviderStateMixin, WidgetsBindingObserver, FaroSplashLoopState {
  late final AnimationController _driftController;
  late final AnimationController _twinkleController;
  bool? _reduceMotion;

  @override
  void initState() {
    super.initState();
    startFaroLifecycle();
    _driftController = AnimationController(
      vsync: this,
      duration: faroSplashSeaLoop,
    );
    _twinkleController = AnimationController(
      vsync: this,
      duration: faroSplashLanternLoop,
    );
    registerFaroLoops(
      <AnimationController>[_driftController, _twinkleController],
      _startLoops,
    );
  }

  void _startLoops() {
    if (_reduceMotion ?? false) return;
    if (!_driftController.isAnimating) _driftController.repeat();
    if (!_twinkleController.isAnimating) _twinkleController.repeat();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (_reduceMotion == reduce) return;
    _reduceMotion = reduce;
    if (reduce) {
      _driftController.stop();
      _twinkleController.stop();
    } else {
      _startLoops();
    }
  }

  @override
  void dispose() {
    stopFaroLifecycle();
    _driftController.dispose();
    _twinkleController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduce = _reduceMotion ?? false;
    return IgnorePointer(
      child: ExcludeSemantics(
        child: AnimatedBuilder(
          animation: Listenable.merge(<Listenable>[
            _driftController,
            _twinkleController,
          ]),
          builder: (context, _) => CustomPaint(
            painter: FaroSplashSeaPainter(
              progress: reduce ? 0 : _driftController.value,
              twinkle: reduce ? 0.5 : _twinkleController.value,
              reduceMotion: reduce,
            ),
          ),
        ),
      ),
    );
  }
}

/// Pinta las tres capas de olas inferiores en `purple-tint` / `lavender-stream`
/// / `mint`, con espuma, brillo, burbujas y una estrella `spark`.
class FaroSplashSeaPainter extends CustomPainter {
  const FaroSplashSeaPainter({
    required this.progress,
    required this.twinkle,
    this.reduceMotion = false,
  });

  /// Fase de la deriva horizontal (bucle de 18 s).
  final double progress;

  /// Fase del titileo de las estrellas (bucle de 1000 ms).
  final double twinkle;

  final bool reduceMotion;

  Path _wave({
    required double width,
    required double baseY,
    required double controlDelta,
    required double period,
    required double shift,
    double? closeAt,
  }) {
    final start = -period * 2 + (shift % period);
    final path = Path()..moveTo(start, baseY);
    var x = start;
    var up = true;
    while (x < width + period * 2) {
      final next = x + period;
      path.quadraticBezierTo(
        x + period / 2,
        baseY + (up ? -controlDelta : controlDelta),
        next,
        baseY,
      );
      x = next;
      up = !up;
    }
    if (closeAt != null) {
      path
        ..lineTo(x, closeAt)
        ..lineTo(start, closeAt)
        ..close();
    }
    return path;
  }

  void _layer(
    Canvas canvas,
    double width, {
    required double baseY,
    required double controlDelta,
    required double period,
    required double shift,
    required double bottom,
    required Color color,
    required Color foam,
    required double foamWidth,
    required Color glint,
    required double glintDash,
    required double glintGap,
    required List<(Offset, double, double)> bubbles,
  }) {
    final fill = _wave(
      width: width,
      baseY: baseY,
      controlDelta: controlDelta,
      period: period,
      shift: shift,
      closeAt: bottom,
    );
    canvas.drawPath(fill, Paint()..color = color);

    final line = _wave(
      width: width,
      baseY: baseY,
      controlDelta: controlDelta,
      period: period,
      shift: shift,
    );
    canvas.drawPath(line, _faroStroke(foam, foamWidth));
    _faroDashed(canvas, line, glint, glintDash, glintGap, foamWidth);

    for (final bubble in bubbles) {
      canvas.drawCircle(
        bubble.$1,
        bubble.$2,
        Paint()..color = FaroColors.paper.withValues(alpha: bubble.$3),
      );
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final ys = size.height / faroSplashSeaHeight;
    final bottom = size.height + 2;

    // Capa trasera: purple-tint.
    _layer(
      canvas,
      w,
      baseY: 55 * ys,
      controlDelta: 18 * ys,
      period: w / 8,
      shift: -progress * w,
      bottom: bottom,
      color: FaroColors.purpleTint.withValues(alpha: 0.64),
      foam: FaroColors.paper.withValues(alpha: 0.48),
      foamWidth: 2.2 * ys,
      glint: FaroColors.paper.withValues(alpha: 0.82),
      glintDash: 24,
      glintGap: 80,
      bubbles: const <(Offset, double, double)>[
        (Offset(38, 66), 2.4, 0.58),
        (Offset(44, 62), 1.5, 0.48),
        (Offset(258, 68), 2.2, 0.52),
      ],
    );

    // Capa media: lavender.
    _layer(
      canvas,
      w,
      baseY: 78 * ys,
      controlDelta: 22 * ys,
      period: w / 12,
      shift: progress * w,
      bottom: bottom,
      color: FaroColors.lavender.withValues(alpha: 0.76),
      foam: FaroColors.paper.withValues(alpha: 0.55),
      foamWidth: 2.4 * ys,
      glint: FaroColors.paper.withValues(alpha: 0.86),
      glintDash: 18,
      glintGap: 58,
      bubbles: const <(Offset, double, double)>[
        (Offset(63, 90), 2.2, 0.54),
        (Offset(226, 88), 2.6, 0.52),
        (Offset(233, 84), 1.5, 0.46),
      ],
    );

    // Capa frontal: mint.
    _layer(
      canvas,
      w,
      baseY: 99 * ys,
      controlDelta: 16 * ys,
      period: w / 16,
      shift: -progress * w - w / 3,
      bottom: bottom,
      color: FaroColors.mint.withValues(alpha: 0.9),
      foam: FaroColors.paper.withValues(alpha: 0.8),
      foamWidth: 2.8 * ys,
      glint: FaroColors.paper.withValues(alpha: 0.9),
      glintDash: 14,
      glintGap: 42,
      bubbles: const <(Offset, double, double)>[
        (Offset(98, 112), 2.3, 0.68),
        (Offset(106, 108), 1.4, 0.58),
        (Offset(316, 114), 2.1, 0.62),
      ],
    );

    final starOpacity = reduceMotion
        ? 0.72
        : 0.72 * (0.56 + 0.44 * _faroPulse(twinkle));
    canvas.drawPath(
      _faroStar4(Offset(151, 112 * ys), 4.8),
      Paint()..color = FaroColors.spark.withValues(alpha: starOpacity),
    );
  }

  @override
  bool shouldRepaint(covariant FaroSplashSeaPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.twinkle != twinkle ||
        oldDelegate.reduceMotion != reduceMotion;
  }
}

// -----------------------------------------------------------------------------
// Porthole 248: marco de bronce + arco 270° + remaches + placa MingCute
// y escena marina ilustrada (cielo, luna, estrellas, faro, velero, olas)
// -----------------------------------------------------------------------------

class FaroSplashPorthole extends StatefulWidget {
  const FaroSplashPorthole({super.key, this.size = faroSplashPortholeSize});

  final double size;

  @override
  State<FaroSplashPorthole> createState() => _FaroSplashPortholeState();
}

class _FaroSplashPortholeState extends State<FaroSplashPorthole>
    with TickerProviderStateMixin, WidgetsBindingObserver, FaroSplashLoopState {
  late final AnimationController _beamController;
  late final AnimationController _tideController;
  late final AnimationController _boatController;
  late final AnimationController _lanternController;
  late final AnimationController _arcController;
  late final AnimationController _sparkController;
  bool? _reduceMotion;

  @override
  void initState() {
    super.initState();
    startFaroLifecycle();
    _beamController = AnimationController(
      vsync: this,
      duration: faroSplashBeamLoop,
    );
    _tideController = AnimationController(
      vsync: this,
      duration: faroSplashTideLoop,
    );
    _boatController = AnimationController(
      vsync: this,
      duration: faroSplashBoatLoop,
    );
    _lanternController = AnimationController(
      vsync: this,
      duration: faroSplashLanternLoop,
    );
    _arcController = AnimationController(
      vsync: this,
      duration: faroSplashArcLoop,
    );
    _sparkController = AnimationController(
      vsync: this,
      duration: faroSplashSparkBounceLoop,
    );
    registerFaroLoops(
      <AnimationController>[
        _beamController,
        _tideController,
        _boatController,
        _lanternController,
        _arcController,
        _sparkController,
      ],
      _startLoops,
    );
  }

  void _startLoops() {
    if (_reduceMotion ?? false) return;
    if (!_beamController.isAnimating) _beamController.repeat();
    if (!_tideController.isAnimating) _tideController.repeat(reverse: true);
    if (!_boatController.isAnimating) _boatController.repeat(reverse: true);
    if (!_lanternController.isAnimating) _lanternController.repeat();
    if (!_arcController.isAnimating) _arcController.repeat(reverse: true);
    if (!_sparkController.isAnimating) _sparkController.repeat();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (_reduceMotion == reduce) return;
    _reduceMotion = reduce;
    if (reduce) {
      _beamController.stop();
      _tideController.stop();
      _boatController.stop();
      _lanternController.stop();
      _arcController.stop();
      _sparkController.stop();
    } else {
      _startLoops();
    }
  }

  @override
  void dispose() {
    stopFaroLifecycle();
    _beamController.dispose();
    _tideController.dispose();
    _boatController.dispose();
    _lanternController.dispose();
    _arcController.dispose();
    _sparkController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduce = _reduceMotion ?? false;
    final lanternPulse =
        reduce ? 1.0 : _faroPulse(_lanternController.value);
    return Semantics(
      container: true,
      image: true,
      label: 'Cargando',
      child: SizedBox(
        width: widget.size,
        height: widget.size,
        child: AnimatedBuilder(
          animation: Listenable.merge(<Listenable>[
            _beamController,
            _tideController,
            _boatController,
            _lanternController,
            _arcController,
            _sparkController,
          ]),
          builder: (context, _) {
            return CustomPaint(
              painter: FaroPortholePainter(
                arcProgress: reduce
                    ? faroSplashReducedArc
                    : faroSplashReducedArc *
                        FaroMotion.ease.transform(_arcController.value),
                beamAngle: reduce ? 0.0 : 2 * math.pi * _beamController.value,
                tideShift: reduce
                    ? 0
                    : -3 + 6 * Curves.easeInOut.transform(_tideController.value),
                boatBob: reduce
                    ? 0
                    : -1 + 2 * Curves.easeInOut.transform(_boatController.value),
                lanternScale: reduce ? 1 : 0.94 + 0.12 * lanternPulse,
                lanternOpacity: reduce ? 1 : 0.7 + 0.3 * lanternPulse,
                sparkPhase: reduce ? null : _lanternController.value,
                sparkBouncePhase: reduce ? null : _sparkController.value,
                reduceMotion: reduce,
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Pinta la ventana de puerto (porthole) de 248 px: escena marina ilustrada,
/// marco de bronce con 12 remaches, arco de progreso de 270°, placa MingCute y
/// los destellos `spark` del emblema.
class FaroPortholePainter extends CustomPainter {
  const FaroPortholePainter({
    required this.arcProgress,
    required this.beamAngle,
    this.tideShift = 0,
    this.boatBob = 0,
    this.lanternScale = 1,
    this.lanternOpacity = 1,
    this.sparkPhase,
    this.sparkBouncePhase,
    this.reduceMotion = false,
  });

  /// Avance del arco de 270° en el marco (`0..1`; 0.62 en reduced motion).
  final double arcProgress;

  /// Ángulo del haz del faro en radianes (`0` en reduced motion).
  final double beamAngle;

  /// Vaivén vertical de la marea en px (`-3..3`).
  final double tideShift;

  /// Cabeceo del velero (`-1..1` → ±1.6 px y ±1.6°).
  final double boatBob;

  final double lanternScale;
  final double lanternOpacity;

  /// Fase del latido de 1000 ms (`null` en reduced motion: pose quieta).
  final double? sparkPhase;

  /// Fase del rebote de 420 ms (`null` en reduced motion: pose quieta).
  final double? sparkBouncePhase;

  final bool reduceMotion;

  static const Offset _center = Offset(124, 124);

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..save()
      ..scale(
        size.width / faroSplashPortholeSize,
        size.height / faroSplashPortholeSize,
      );
    _paintHalo(canvas);
    _paintScene(canvas);
    _paintFrame(canvas);
    _paintSparks(canvas);
    canvas.restore();
  }

  void _arc(
    Canvas canvas, {
    required double radius,
    required double startDeg,
    required double sweepDeg,
    required Color color,
    required double width,
  }) {
    canvas.drawArc(
      Rect.fromCircle(center: _center, radius: radius),
      startDeg * math.pi / 180,
      sweepDeg * math.pi / 180,
      false,
      _faroStroke(color, width),
    );
  }

  void _oval(Canvas canvas, Offset center, double rx, double ry, Color color) {
    canvas.drawOval(
      Rect.fromCenter(center: center, width: rx * 2, height: ry * 2),
      Paint()..color = color,
    );
  }

  void _paintHalo(Canvas canvas) {
    final paint = Paint()
      ..shader = RadialGradient(
        colors: <Color>[
          FaroColors.spark.withValues(alpha: 0.44 * lanternOpacity),
          FaroColors.lavender.withValues(alpha: 0.34 * lanternOpacity),
          FaroColors.lavender.withValues(alpha: 0),
        ],
        stops: const <double>[0, 0.46, 0.76],
      ).createShader(Rect.fromCircle(center: _center, radius: 120))
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2);
    canvas.drawCircle(_center, 120 * lanternScale, paint);
  }

  void _paintScene(Canvas canvas) {
    canvas
      ..save()
      ..clipPath(Path()..addOval(Rect.fromCircle(center: _center, radius: 88)));

    // Cielo Faro en bandas: purple-tint → lavender → pink → peach.
    canvas.drawCircle(_center, 88, Paint()..color = FaroColors.purpleTint);
    _oval(canvas, const Offset(124, 92), 96, 54, FaroColors.lavender);
    _oval(canvas, const Offset(124, 140), 100, 34, FaroColors.pinkSoft);
    _oval(canvas, const Offset(124, 168), 100, 28, FaroColors.peach);

    // Luna con halo.
    canvas.drawCircle(
      const Offset(172, 76),
      20,
      Paint()..color = FaroColors.butter.withValues(alpha: 0.32),
    );
    canvas.drawCircle(
      const Offset(172, 76),
      11,
      Paint()..color = FaroColors.butter,
    );
    canvas.drawCircle(
      const Offset(168, 72),
      3.6,
      Paint()..color = FaroColors.butterSoft,
    );

    // Estrellas spark.
    final stars = <(Offset, double, double)>[
      (const Offset(104, 52), 5.83, 0.92),
      (const Offset(150, 56), 4.7, 0.8),
      (const Offset(74, 60), 3.95, 0.72),
      (const Offset(190, 112), 3.76, 0.66),
      (const Offset(58, 106), 3.38, 0.58),
    ];
    for (final star in stars) {
      canvas.drawPath(
        _faroStar4(star.$1, star.$2),
        Paint()..color = FaroColors.spark.withValues(alpha: star.$3),
      );
    }

    // Nubes finas.
    _oval(
      canvas,
      const Offset(104, 108),
      24,
      6,
      FaroColors.paper.withValues(alpha: 0.42),
    );
    _oval(
      canvas,
      const Offset(158, 118),
      18,
      4.6,
      FaroColors.paper.withValues(alpha: 0.38),
    );
    _oval(
      canvas,
      const Offset(130, 96),
      26,
      5,
      FaroColors.paper.withValues(alpha: 0.26),
    );

    _paintCompass(canvas);
    _paintGulls(canvas);
    _paintTide(canvas);
    _paintBeam(canvas);
    _paintIsland(canvas);
    _paintLighthouse(canvas);
    _paintGlass(canvas);

    canvas.restore();
  }

  void _paintCompass(Canvas canvas) {
    const center = Offset(68, 88);
    canvas
      ..saveLayer(
        Rect.fromCircle(center: center, radius: 14),
        Paint()..color = FaroColors.paper.withValues(alpha: 0.6),
      )
      ..drawCircle(center, 12.5, _faroStroke(FaroColors.purpleSoft, 1))
      ..drawCircle(center, 7.5, _faroStroke(FaroColors.purple, 0.8));
    final star = Path();
    for (var i = 0; i < 8; i++) {
      final angle = -math.pi / 2 + i * math.pi / 4;
      final radius = i.isEven ? 11.5 : 6.19;
      final tip = center + Offset(math.cos(angle), math.sin(angle)) * radius;
      if (i == 0) {
        star.moveTo(tip.dx, tip.dy);
      } else {
        star.lineTo(tip.dx, tip.dy);
      }
      final valleyAngle = angle + math.pi / 8;
      final valley =
          center + Offset(math.cos(valleyAngle), math.sin(valleyAngle)) * 2.1;
      star.lineTo(valley.dx, valley.dy);
    }
    star.close();
    canvas
      ..drawPath(star, Paint()..color = FaroColors.paper.withValues(alpha: 0.6))
      ..drawPath(star, _faroStroke(FaroColors.purpleSoft, 0.8))
      ..drawPath(
        _faroPoly(const <Offset>[
          Offset(68, 76.8),
          Offset(69.6, 88),
          Offset(68, 86.4),
          Offset(66.4, 88),
        ]),
        Paint()..color = FaroColors.purple,
      )
      ..drawCircle(center, 1.6, Paint()..color = FaroColors.surface)
      ..drawCircle(center, 1.6, _faroStroke(FaroColors.purple, 0.8))
      ..restore();
  }

  void _gull(
    Canvas canvas,
    Offset origin,
    double halfWidth,
    double rise,
    double opacity,
    double width,
  ) {
    final path = Path()
      ..moveTo(origin.dx, origin.dy)
      ..quadraticBezierTo(
        origin.dx + halfWidth / 2,
        origin.dy - rise,
        origin.dx + halfWidth,
        origin.dy,
      )
      ..quadraticBezierTo(
        origin.dx + halfWidth * 1.5,
        origin.dy - rise,
        origin.dx + halfWidth * 2,
        origin.dy,
      );
    canvas.drawPath(
      path,
      _faroStroke(FaroColors.purpleDeep.withValues(alpha: opacity), width),
    );
  }

  void _paintGulls(Canvas canvas) {
    _gull(canvas, const Offset(134, 98), 3, 3.6, 0.62, 1.2);
    _gull(canvas, const Offset(152, 112), 2, 2.4, 0.5, 1);
    _gull(canvas, const Offset(116.6, 70), 1.7, 1.9, 0.42, 0.9);
  }

  Path _tideWave({
    required double baseY,
    required double controlDelta,
    required double period,
    double? closeAt,
  }) {
    final path = Path()..moveTo(16, baseY);
    var x = 16.0;
    var up = true;
    while (x < 236) {
      final next = x + period;
      path.quadraticBezierTo(
        x + period / 2,
        baseY + (up ? -controlDelta : controlDelta),
        next,
        baseY,
      );
      x = next;
      up = !up;
    }
    if (closeAt != null) {
      path
        ..lineTo(x, closeAt)
        ..lineTo(16, closeAt)
        ..close();
    }
    return path;
  }

  void _paintTide(Canvas canvas) {
    canvas
      ..save()
      ..translate(0, tideShift);

    // Capa 1: purple-tint.
    canvas.drawPath(
      _tideWave(baseY: 150, controlDelta: 3.4, period: 18, closeAt: 224),
      Paint()..color = FaroColors.purpleTint,
    );
    _faroDashed(
      canvas,
      _tideWave(baseY: 150, controlDelta: 3.4, period: 18),
      FaroColors.paper.withValues(alpha: 0.78),
      14,
      18,
      1.6,
    );

    // Capa 2: lavender-stream.
    canvas.drawPath(
      _tideWave(baseY: 161, controlDelta: 4.2, period: 21.6, closeAt: 224),
      Paint()..color = FaroColors.lavenderStream,
    );
    _faroDashed(
      canvas,
      _tideWave(baseY: 161, controlDelta: 4.2, period: 21.6),
      FaroColors.paper.withValues(alpha: 0.8),
      16,
      22,
      1.8,
    );

    _paintSailboat(canvas);

    // Capa 3: mint, brillos y profundidad.
    canvas.drawPath(
      _tideWave(baseY: 175, controlDelta: 4.8, period: 27, closeAt: 224),
      Paint()..color = FaroColors.mint,
    );
    final mintWave = _tideWave(baseY: 175, controlDelta: 4.8, period: 27);
    _faroDashed(
      canvas,
      mintWave,
      FaroColors.paper.withValues(alpha: 0.85),
      20,
      22,
      2.1,
    );
    _faroDashed(
      canvas,
      mintWave,
      FaroColors.paper.withValues(alpha: 0.9),
      4,
      96,
      2.4,
    );
    canvas.drawPath(
      _tideWave(baseY: 196, controlDelta: 4.6, period: 32, closeAt: 224),
      Paint()..color = FaroColors.mintDeep.withValues(alpha: 0.1),
    );

    // Burbujas y estrella.
    canvas
      ..drawCircle(
        const Offset(86, 192),
        1.9,
        Paint()..color = FaroColors.paper.withValues(alpha: 0.72),
      )
      ..drawCircle(
        const Offset(97, 187),
        1.2,
        Paint()..color = FaroColors.paper.withValues(alpha: 0.6),
      )
      ..drawCircle(
        const Offset(176, 196),
        1.7,
        Paint()..color = FaroColors.paper.withValues(alpha: 0.66),
      )
      ..drawPath(
        _faroStar4(const Offset(132, 204), 4),
        Paint()..color = FaroColors.spark.withValues(alpha: 0.8),
      );

    canvas.restore();
  }

  void _paintSailboat(Canvas canvas) {
    canvas
      ..save()
      ..translate(0, boatBob * 1.6)
      ..translate(164, 166)
      ..rotate(boatBob * 1.6 * math.pi / 180)
      ..translate(-164, -166);

    // Mástil y banderín.
    canvas
      ..drawLine(
        const Offset(164, 164),
        const Offset(164, 138),
        _faroStroke(FaroColors.purpleDeepest, 1.4),
      )
      ..drawPath(
        _faroPoly(const <Offset>[
          Offset(164, 137.6),
          Offset(170.4, 139.8),
          Offset(164, 142),
        ]),
        Paint()..color = FaroColors.pink,
      );

    // Vela izquierda (lavender) y derecha (lavender-stream).
    final leftSail = _faroPoly(const <Offset>[
      Offset(162.6, 141),
      Offset(162.6, 162.6),
      Offset(150.8, 162.6),
    ]);
    canvas
      ..drawPath(leftSail, Paint()..color = FaroColors.lavender)
      ..drawPath(leftSail, _faroStroke(FaroColors.lavenderStreamDeep, 0.7));
    final rightSail = _faroPoly(const <Offset>[
      Offset(166, 146.4),
      Offset(166, 162.6),
      Offset(177.4, 162.6),
    ]);
    canvas
      ..drawPath(rightSail, Paint()..color = FaroColors.lavenderStream)
      ..drawPath(rightSail, _faroStroke(FaroColors.lavenderStreamDeep, 0.7));

    // Casco.
    final hull = Path()
      ..moveTo(152, 164.6)
      ..quadraticBezierTo(164, 171.6, 176, 164.6)
      ..lineTo(173.6, 172)
      ..quadraticBezierTo(164, 176.4, 154.4, 172)
      ..close();
    canvas.drawPath(hull, Paint()..color = FaroColors.orangeDeep);
    canvas.drawPath(
      Path()
        ..moveTo(152.4, 166)
        ..quadraticBezierTo(164, 172, 175.6, 166),
      _faroStroke(FaroColors.apricot.withValues(alpha: 0.8), 1.1),
    );

    canvas.restore();
  }

  void _wedge(Canvas canvas, double centerAngle, double halfDeg, Color color) {
    final half = halfDeg * math.pi / 180;
    const radius = 140.0;
    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(
        math.cos(centerAngle - half) * radius,
        math.sin(centerAngle - half) * radius,
      )
      ..arcTo(
        Rect.fromCircle(center: Offset.zero, radius: radius),
        centerAngle - half,
        half * 2,
        false,
      )
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  void _paintBeam(Canvas canvas) {
    canvas
      ..save()
      ..translate(96, 88)
      ..rotate(beamAngle);
    _wedge(canvas, math.pi, 9, FaroColors.butter.withValues(alpha: 0.16));
    _wedge(canvas, 0, 9, FaroColors.butter.withValues(alpha: 0.24));
    _wedge(canvas, 0, 5.2, FaroColors.butterSoft.withValues(alpha: 0.32));
    _wedge(canvas, 0, 2.4, FaroColors.spark.withValues(alpha: 0.44));
    canvas.restore();
  }

  void _paintIsland(Canvas canvas) {
    final rock = Path()
      ..moveTo(50, 152)
      ..cubicTo(52, 147, 57, 143.5, 63, 143)
      ..cubicTo(66, 137, 73, 135, 78.5, 138)
      ..lineTo(84, 142)
      ..lineTo(106, 142)
      ..cubicTo(110, 136.5, 118, 135, 123.5, 139.5)
      ..cubicTo(130, 138.6, 136, 144, 140, 152)
      ..close();
    canvas
      ..drawPath(rock, Paint()..color = FaroColors.purpleSoft)
      ..drawPath(
        rock,
        _faroStroke(FaroColors.purpleTint.withValues(alpha: 0.55), 1.4),
      )
      ..drawPath(
        Path()
          ..moveTo(63, 143)
          ..cubicTo(66, 137.4, 73, 135.6, 78.2, 138.4)
          ..lineTo(74.6, 141)
          ..cubicTo(71, 139, 66.8, 140.4, 65, 144.6)
          ..close(),
        Paint()..color = FaroColors.purpleTint.withValues(alpha: 0.8),
      )
      ..drawPath(
        _faroPoly(const <Offset>[
          Offset(86, 142),
          Offset(104, 142),
          Offset(103.4, 144.6),
          Offset(86.8, 144.6),
        ]),
        Paint()..color = FaroColors.purpleDeepest.withValues(alpha: 0.3),
      )
      ..drawPath(
        Path()
          ..moveTo(107, 141.2)
          ..cubicTo(111, 136.6, 117.4, 135.6, 121.6, 139.2),
        _faroStroke(FaroColors.purpleTint.withValues(alpha: 0.72), 1.6),
      )
      ..drawPath(
        Path()
          ..moveTo(124, 139.6)
          ..cubicTo(130, 138.8, 136, 144, 140, 152)
          ..lineTo(124, 152)
          ..close(),
        Paint()..color = FaroColors.purpleDeepest.withValues(alpha: 0.18),
      )
      ..drawPath(
        Path()
          ..moveTo(70, 142.4)
          ..lineTo(72, 139.8)
          ..lineTo(73.6, 142.4),
        _faroStroke(FaroColors.mintDeep.withValues(alpha: 0.7), 1.2),
      )
      ..drawPath(
        Path()
          ..moveTo(127, 141)
          ..lineTo(128.8, 138.6)
          ..lineTo(130.4, 141),
        _faroStroke(FaroColors.mintDeep.withValues(alpha: 0.7), 1.2),
      )
      ..drawPath(
        Path()
          ..moveTo(52, 152.4)
          ..quadraticBezierTo(64, 156.6, 76, 153),
        _faroStroke(FaroColors.paper.withValues(alpha: 0.78), 1.8),
      )
      ..drawPath(
        Path()
          ..moveTo(114, 153)
          ..quadraticBezierTo(127, 155.8, 138, 152.2),
        _faroStroke(FaroColors.paper.withValues(alpha: 0.78), 1.8),
      );
  }

  void _paintLighthouse(Canvas canvas) {
    // Torre a franjas butter / paper.
    canvas
      ..drawPath(
        _faroPoly(const <Offset>[
          Offset(90.6, 96),
          Offset(101.4, 96),
          Offset(102.6, 108),
          Offset(89.4, 108),
        ]),
        Paint()..color = FaroColors.paper,
      )
      ..drawPath(
        _faroPoly(const <Offset>[
          Offset(89.4, 108),
          Offset(102.6, 108),
          Offset(103.7, 119),
          Offset(88.3, 119),
        ]),
        Paint()..color = FaroColors.butter,
      )
      ..drawPath(
        _faroPoly(const <Offset>[
          Offset(88.3, 119),
          Offset(103.7, 119),
          Offset(104.9, 131),
          Offset(87.1, 131),
        ]),
        Paint()..color = FaroColors.paper,
      )
      ..drawPath(
        _faroPoly(const <Offset>[
          Offset(87.1, 131),
          Offset(104.9, 131),
          Offset(106, 142),
          Offset(86, 142),
        ]),
        Paint()..color = FaroColors.butter,
      )
      ..drawPath(
        _faroPoly(const <Offset>[
          Offset(99, 96),
          Offset(101.4, 96),
          Offset(106, 142),
          Offset(102.6, 142),
        ]),
        Paint()..color = FaroColors.purpleDeepest.withValues(alpha: 0.16),
      )
      ..drawLine(
        const Offset(91.2, 96),
        const Offset(87, 142),
        _faroStroke(FaroColors.paper.withValues(alpha: 0.5), 1),
      );

    // Puerta y ventanas.
    canvas
      ..drawPath(
        Path()
          ..moveTo(92.9, 142)
          ..lineTo(92.9, 136.4)
          ..arcToPoint(
            const Offset(99.1, 136.4),
            radius: const Radius.circular(3.1),
          )
          ..lineTo(99.1, 142)
          ..close(),
        Paint()..color = FaroColors.purpleDeepest,
      )
      ..drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(94.2, 112, 3.6, 5.4),
          const Radius.circular(1.8),
        ),
        Paint()..color = FaroColors.purpleDeepest.withValues(alpha: 0.85),
      )
      ..drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(94.2, 127.6, 3.6, 4.8),
          const Radius.circular(1.8),
        ),
        Paint()..color = FaroColors.purpleDeepest.withValues(alpha: 0.85),
      );

    // Galería y baranda.
    canvas
      ..drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(88, 92.6, 16, 3.6),
          const Radius.circular(1.7),
        ),
        Paint()..color = FaroColors.purpleDeepest,
      )
      ..drawLine(
        const Offset(89.8, 92.6),
        const Offset(89.8, 89.8),
        _faroStroke(FaroColors.purpleDeepest, 1.2),
      )
      ..drawLine(
        const Offset(96, 92.6),
        const Offset(96, 89.8),
        _faroStroke(FaroColors.purpleDeepest, 1.2),
      )
      ..drawLine(
        const Offset(102.2, 92.6),
        const Offset(102.2, 89.8),
        _faroStroke(FaroColors.purpleDeepest, 1.2),
      )
      ..drawLine(
        const Offset(89.8, 89.8),
        const Offset(102.2, 89.8),
        _faroStroke(FaroColors.purpleDeepest, 1.2),
      );

    // Linterna spark y techo pink / rose.
    canvas
      ..drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(91, 83.4, 10, 9.2),
          const Radius.circular(1.4),
        ),
        Paint()..color = FaroColors.spark,
      )
      ..drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(93.2, 85.4, 5.6, 5.4),
          const Radius.circular(1.8),
        ),
        Paint()..color = FaroColors.surface,
      )
      ..drawLine(
        const Offset(96, 83.4),
        const Offset(96, 92.6),
        _faroStroke(FaroColors.purpleDeepest.withValues(alpha: 0.5), 0.8),
      )
      ..drawPath(
        _faroPoly(const <Offset>[
          Offset(88.4, 83.4),
          Offset(96, 73.2),
          Offset(103.6, 83.4),
        ]),
        Paint()..color = FaroColors.pink,
      )
      ..drawPath(
        _faroPoly(const <Offset>[
          Offset(96, 73.2),
          Offset(103.6, 83.4),
          Offset(99.8, 83.4),
        ]),
        Paint()..color = FaroColors.rose.withValues(alpha: 0.65),
      )
      ..drawLine(
        const Offset(96, 73.2),
        const Offset(96, 70.4),
        _faroStroke(FaroColors.purpleDeepest, 1),
      )
      ..drawCircle(
        const Offset(96, 69.4),
        2,
        Paint()..color = FaroColors.spark,
      );

    // Glow de la linterna (late 1000 ms).
    canvas
      ..drawCircle(
        const Offset(96, 88),
        13 * lanternScale,
        Paint()
          ..color = FaroColors.spark.withValues(alpha: 0.2 * lanternOpacity),
      )
      ..drawCircle(
        const Offset(96, 88),
        7 * lanternScale,
        Paint()
          ..color = FaroColors.butter.withValues(alpha: 0.32 * lanternOpacity),
      );
  }

  void _paintGlass(Canvas canvas) {
    canvas.drawCircle(
      _center,
      84,
      _faroStroke(FaroColors.purpleDeepest.withValues(alpha: 0.1), 5),
    );
    _arc(
      canvas,
      radius: 85,
      startDeg: -162,
      sweepDeg: 58,
      color: FaroColors.paper.withValues(alpha: 0.28),
      width: 5,
    );
    canvas
      ..save()
      ..translate(76, 56)
      ..rotate(-34 * math.pi / 180)
      ..drawOval(
        Rect.fromCenter(center: Offset.zero, width: 48, height: 18),
        Paint()..color = FaroColors.paper.withValues(alpha: 0.16),
      )
      ..restore();
  }

  void _paintFrame(Canvas canvas) {
    // Arco de progreso de 270° (riel + avance).
    _arc(
      canvas,
      radius: 118,
      startDeg: -90,
      sweepDeg: 270,
      color: FaroColors.surfaceContainerHighest.withValues(alpha: 0.85),
      width: 4,
    );
    if (arcProgress > 0) {
      _arc(
        canvas,
        radius: 118,
        startDeg: -90,
        sweepDeg: 270 * arcProgress.clamp(0.0, 1.0),
        color: FaroColors.lavenderDeep,
        width: 4,
      );
    }

    // Aro de bronce apricot / orange-deep.
    canvas
      ..drawCircle(_center, 99, _faroStroke(FaroColors.orangeDeep, 18))
      ..drawCircle(
        _center,
        108.6,
        _faroStroke(FaroColors.orangeHot.withValues(alpha: 0.9), 2.2),
      )
      ..drawCircle(_center, 91.4, _faroStroke(FaroColors.orange, 4.4))
      ..drawCircle(_center, 88.6, _faroStroke(FaroColors.apricot, 1.6));
    _arc(
      canvas,
      radius: 104,
      startDeg: -164,
      sweepDeg: 54,
      color: FaroColors.butter.withValues(alpha: 0.8),
      width: 2.6,
    );
    _arc(
      canvas,
      radius: 104,
      startDeg: 20,
      sweepDeg: 50,
      color: FaroColors.faceInk.withValues(alpha: 0.22),
      width: 2.4,
    );

    // 12 remaches.
    for (var i = 0; i < 12; i++) {
      final angle = (15 + i * 30) * math.pi / 180;
      final point = _center + Offset(math.cos(angle), math.sin(angle)) * 99;
      canvas
        ..drawCircle(point, 2.7, Paint()..color = FaroColors.orangeHot)
        ..drawCircle(point, 1.9, Paint()..color = FaroColors.butter)
        ..drawCircle(point, 0.6, Paint()..color = FaroColors.orangeDeep);
    }

    // Placa inferior de bronce con el faro MingCute (18 px).
    canvas
      ..drawCircle(
        const Offset(124, 220),
        14,
        Paint()..color = FaroColors.butter,
      )
      ..drawCircle(
        const Offset(124, 220),
        14,
        _faroStroke(FaroColors.orangeDeep, 1.8),
      )
      ..drawCircle(
        const Offset(124, 220),
        11.6,
        _faroStroke(FaroColors.apricot, 1),
      );
    _paintLighthouseGlyph(canvas);
  }

  void _paintLighthouseGlyph(Canvas canvas) {
    const icon = MingCuteIcons.mgc_lighthouse_line;
    final painter = TextPainter(
      textDirection: TextDirection.ltr,
      text: TextSpan(
        text: String.fromCharCode(icon.codePoint),
        style: TextStyle(
          fontFamily: icon.fontFamily,
          package: icon.fontPackage,
          fontSize: 18,
          height: 1,
          color: FaroColors.purpleInk,
        ),
      ),
    )..layout();
    painter.paint(
      canvas,
      Offset(124 - painter.width / 2, 220 - painter.height / 2),
    );
  }

  void _paintSparks(Canvas canvas) {
    final specs = <(Offset, double)>[
      (const Offset(208, 28), 8),
      (const Offset(23.5, 61.5), 5.5),
      (const Offset(214, 194), 6),
      (const Offset(32.5, 200.5), 4.5),
    ];
    for (var i = 0; i < specs.length; i++) {
      final spec = specs[i];
      var opacity = 1.0;
      var scale = 1.0;
      final twinklePhase = sparkPhase;
      final bouncePhase = sparkBouncePhase;
      if (!reduceMotion && twinklePhase != null) {
        final stagger =
            i * FaroMotion.stagger.inMilliseconds / faroSplashLanternLoop.inMilliseconds;
        opacity =
            0.56 + 0.44 * _faroPulse((twinklePhase + stagger) % 1.0);
        if (bouncePhase != null) {
          final bounceStagger = i *
              FaroMotion.stagger.inMilliseconds /
              faroSplashSparkBounceLoop.inMilliseconds;
          final t = (bouncePhase + bounceStagger) % 1.0;
          final bounce = t <= 0.45
              ? Curves.easeOut.transform(t / 0.45)
              : 1 - Curves.easeIn.transform((t - 0.45) / 0.55);
          scale = 1 + 0.16 * bounce;
        }
      }
      final color = FaroColors.spark.withValues(alpha: opacity.clamp(0.0, 1.0));
      canvas
        ..drawPath(
          _faroStar4(spec.$1 + const Offset(0, 1.6), spec.$2 * scale),
          Paint()
            ..color =
                FaroColors.orangeDeep.withValues(alpha: 0.5 * opacity.clamp(0.0, 1.0))
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.4),
        )
        ..drawPath(_faroStar4(spec.$1, spec.$2 * scale), Paint()..color = color);
    }
  }

  @override
  bool shouldRepaint(covariant FaroPortholePainter oldDelegate) {
    return oldDelegate.arcProgress != arcProgress ||
        oldDelegate.beamAngle != beamAngle ||
        oldDelegate.tideShift != tideShift ||
        oldDelegate.boatBob != boatBob ||
        oldDelegate.lanternScale != lanternScale ||
        oldDelegate.lanternOpacity != lanternOpacity ||
        oldDelegate.sparkPhase != sparkPhase ||
        oldDelegate.sparkBouncePhase != sparkBouncePhase ||
        oldDelegate.reduceMotion != reduceMotion;
  }
}

// -----------------------------------------------------------------------------
// Vessel con sheen (barrido de 1500 ms una vez al entrar)
// -----------------------------------------------------------------------------

class FaroSplashWordmark extends StatefulWidget {
  const FaroSplashWordmark({super.key, required this.text});

  final String text;

  static final TextStyle textStyle = FaroText.displayScore.copyWith(
    fontSize: 40,
    height: 1,
    fontWeight: FontWeight.w900,
    letterSpacing: -1.6,
    color: FaroColors.ink,
    fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
  );

  @override
  State<FaroSplashWordmark> createState() => _FaroSplashWordmarkState();
}

class _FaroSplashWordmarkState extends State<FaroSplashWordmark>
    with
        SingleTickerProviderStateMixin,
        WidgetsBindingObserver,
        FaroSplashLoopState {
  late final AnimationController _controller;
  bool? _reduceMotion;

  @override
  void initState() {
    super.initState();
    startFaroLifecycle();
    _controller = AnimationController(
      vsync: this,
      duration: faroSplashSheenDelay + faroSplashSheenLoop,
    );
    registerFaroLoops(<AnimationController>[_controller], _resume);
  }

  void _resume() {
    if (_reduceMotion ?? false) return;
    if (!_controller.isAnimating && _controller.value < 1) {
      _controller.forward();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (_reduceMotion == reduce) return;
    _reduceMotion = reduce;
    if (reduce) {
      _controller.stop();
    } else if (_controller.value < 1) {
      _controller.forward();
    }
  }

  @override
  void dispose() {
    stopFaroLifecycle();
    _controller.dispose();
    super.dispose();
  }

  double _sweep() {
    final delayMs = faroSplashSheenDelay.inMilliseconds.toDouble();
    final sweepMs = faroSplashSheenLoop.inMilliseconds.toDouble();
    final elapsedMs = _controller.value * (delayMs + sweepMs);
    if (elapsedMs <= delayMs) return 0;
    return FaroMotion.ease.transform(
      ((elapsedMs - delayMs) / sweepMs).clamp(0.0, 1.0),
    );
  }

  @override
  Widget build(BuildContext context) {
    final reduce = _reduceMotion ?? false;
    final text = Text(
      widget.text,
      textAlign: TextAlign.center,
      style: FaroSplashWordmark.textStyle,
    );
    if (reduce) return text;
    return AnimatedBuilder(
      animation: _controller,
      child: text,
      builder: (context, child) {
        if (_controller.isCompleted) return child!;
        final slide = -0.8 + 1.6 * _sweep();
        return ShaderMask(
          blendMode: BlendMode.srcIn,
          shaderCallback: (bounds) => LinearGradient(
            colors: <Color>[
              FaroColors.ink,
              FaroColors.ink,
              FaroColors.purpleDeep,
              FaroColors.ink,
              FaroColors.ink,
            ],
            stops: const <double>[0, 0.41, 0.5, 0.59, 1],
            transform: _FaroSlidingGradient(slide),
          ).createShader(bounds),
          child: child,
        );
      },
    );
  }
}

// -----------------------------------------------------------------------------
// Hairline degradado 184×2 con barrido de brillo de 1500 ms
// -----------------------------------------------------------------------------

class FaroSplashHairline extends StatefulWidget {
  const FaroSplashHairline({super.key});

  static const double width = 184;
  static const double height = 2;

  @override
  State<FaroSplashHairline> createState() => _FaroSplashHairlineState();
}

class _FaroSplashHairlineState extends State<FaroSplashHairline>
    with
        SingleTickerProviderStateMixin,
        WidgetsBindingObserver,
        FaroSplashLoopState {
  late final AnimationController _controller;
  bool? _reduceMotion;

  @override
  void initState() {
    super.initState();
    startFaroLifecycle();
    _controller = AnimationController(
      vsync: this,
      duration: faroSplashSheenDelay + faroSplashSheenLoop,
    );
    registerFaroLoops(<AnimationController>[_controller], _resume);
  }

  void _resume() {
    if (_reduceMotion ?? false) return;
    if (!_controller.isAnimating && _controller.value < 1) {
      _controller.forward();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (_reduceMotion == reduce) return;
    _reduceMotion = reduce;
    if (reduce) {
      _controller.stop();
    } else if (_controller.value < 1) {
      _controller.forward();
    }
  }

  @override
  void dispose() {
    stopFaroLifecycle();
    _controller.dispose();
    super.dispose();
  }

  double _sweep() {
    final delayMs = faroSplashSheenDelay.inMilliseconds.toDouble();
    final sweepMs = faroSplashSheenLoop.inMilliseconds.toDouble();
    final elapsedMs = _controller.value * (delayMs + sweepMs);
    if (elapsedMs <= delayMs) return 0;
    return FaroMotion.ease.transform(
      ((elapsedMs - delayMs) / sweepMs).clamp(0.0, 1.0),
    );
  }

  @override
  Widget build(BuildContext context) {
    final reduce = _reduceMotion ?? false;
    return ExcludeSemantics(
      child: SizedBox(
        width: FaroSplashHairline.width,
        height: FaroSplashHairline.height,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(2),
          child: Stack(
            fit: StackFit.expand,
            children: <Widget>[
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: <Color>[
                      FaroColors.lavender,
                      FaroColors.purple,
                      FaroColors.purple.withValues(alpha: 0),
                    ],
                    stops: const <double>[0, 0.55, 1],
                  ),
                ),
              ),
              if (!reduce)
                AnimatedBuilder(
                  animation: _controller,
                  builder: (context, _) {
                    final t = _sweep();
                    return FractionalTranslation(
                      translation: Offset(-1.3 + 2.6 * t, 0),
                      child: FractionallySizedBox(
                        alignment: Alignment.centerLeft,
                        widthFactor: 0.42,
                        heightFactor: 1,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: <Color>[
                                FaroColors.paper.withValues(alpha: 0),
                                FaroColors.paper.withValues(alpha: 0.92),
                                FaroColors.paper.withValues(alpha: 0),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// Barra de marea 188×16: pista de vidrio, ticks, relleno degradado con cresta
// ondulada y velerito, destello `spark` y reflujo de 1800 ms
// -----------------------------------------------------------------------------

class FaroSplashTideBar extends StatefulWidget {
  const FaroSplashTideBar({super.key});

  @override
  State<FaroSplashTideBar> createState() => _FaroSplashTideBarState();
}

class _FaroSplashTideBarState extends State<FaroSplashTideBar>
    with TickerProviderStateMixin, WidgetsBindingObserver, FaroSplashLoopState {
  late final AnimationController _flowController;
  late final AnimationController _sheenController;
  late final AnimationController _boatController;
  late final AnimationController _sparkController;
  bool? _reduceMotion;

  @override
  void initState() {
    super.initState();
    startFaroLifecycle();
    _flowController = AnimationController(
      vsync: this,
      duration: faroSplashTideBarLoop,
    );
    _sheenController = AnimationController(
      vsync: this,
      duration: faroSplashSheenLoop,
    );
    _boatController = AnimationController(
      vsync: this,
      duration: faroSplashBoatLoop,
    );
    _sparkController = AnimationController(
      vsync: this,
      duration: faroSplashLanternLoop,
    );
    registerFaroLoops(
      <AnimationController>[
        _flowController,
        _sheenController,
        _boatController,
        _sparkController,
      ],
      _startLoops,
    );
  }

  void _startLoops() {
    if (_reduceMotion ?? false) return;
    if (!_flowController.isAnimating) _flowController.repeat(reverse: true);
    if (!_sheenController.isAnimating) _sheenController.repeat();
    if (!_boatController.isAnimating) _boatController.repeat(reverse: true);
    if (!_sparkController.isAnimating) _sparkController.repeat();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (_reduceMotion == reduce) return;
    _reduceMotion = reduce;
    if (reduce) {
      _flowController.stop();
      _sheenController.stop();
      _boatController.stop();
      _sparkController.stop();
    } else {
      _startLoops();
    }
  }

  @override
  void dispose() {
    stopFaroLifecycle();
    _flowController.dispose();
    _sheenController.dispose();
    _boatController.dispose();
    _sparkController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduce = _reduceMotion ?? false;
    return Semantics(
      container: true,
      label: 'Cargando tu bitácora',
      child: SizedBox(
        width: faroSplashTideBarWidth,
        height: faroSplashTideBarHeight,
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(FaroRadii.full),
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: <Color>[
                FaroColors.surfaceContainerHighest,
                FaroColors.paperPill,
                FaroColors.paperPill,
              ],
              stops: const <double>[0, 0.48, 1],
            ),
            border: Border.all(
              color: FaroColors.paper.withValues(alpha: 0.92),
            ),
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: FaroColors.ink.withValues(alpha: 0.14),
                blurRadius: 4,
                offset: const Offset(0, 2),
              ),
              BoxShadow(
                color: FaroColors.ink.withValues(alpha: 0.08),
                blurRadius: 2,
                offset: const Offset(0, 1),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(FaroRadii.full),
            child: AnimatedBuilder(
              animation: Listenable.merge(<Listenable>[
                _flowController,
                _sheenController,
                _boatController,
                _sparkController,
              ]),
              builder: (context, _) {
                return CustomPaint(
                  painter: FaroTideBarPainter(
                    fillFraction: reduce
                        ? faroSplashReducedTide
                        : 0.44 +
                            0.34 *
                                Curves.easeInOut.transform(_flowController.value),
                    sheenOffset: reduce
                        ? null
                        : FaroMotion.ease.transform(_sheenController.value),
                    boatBob: reduce
                        ? 0
                        : -1 + 2 * Curves.easeInOut.transform(_boatController.value),
                    sparkPulse: reduce ? 1 : _sparkController.value,
                    reduceMotion: reduce,
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

/// Pinta la barra de marea 188×16: ticks de marea, relleno degradado
/// `purple` → `lavender-deep` → `spark` con cresta ondulada, velerito,
/// destello y brillo diagonal.
class FaroTideBarPainter extends CustomPainter {
  const FaroTideBarPainter({
    required this.fillFraction,
    required this.sheenOffset,
    required this.boatBob,
    required this.sparkPulse,
    this.reduceMotion = false,
  });

  /// Ancho del relleno (`0.44..0.78` en bucle; 0.62 en reduced motion).
  final double fillFraction;

  /// Fase del brillo diagonal (`null` en reduced motion: sin brillo).
  final double? sheenOffset;

  /// Cabeceo del velerito (`-1..1`).
  final double boatBob;

  /// Fase del destello `spark` (0..1).
  final double sparkPulse;

  final bool reduceMotion;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final pill = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(h / 2),
    );
    canvas
      ..save()
      ..clipRRect(pill);

    // Ticks de marea.
    final tickPaint = Paint()
      ..color = FaroColors.ink.withValues(alpha: 0.18)
      ..strokeWidth = 1;
    for (var x = 13.0; x <= w - 13; x += 20) {
      canvas.drawLine(Offset(x, 5), Offset(x, h - 5), tickPaint);
    }

    // Brillo diagonal de la pista.
    final sheen = sheenOffset;
    if (sheen != null && !reduceMotion) {
      final x = -44 + 248 * sheen;
      canvas.drawRect(
        Rect.fromLTWH(x, -2, 34, h + 4),
        Paint()
          ..shader = LinearGradient(
            colors: <Color>[
              FaroColors.paper.withValues(alpha: 0),
              FaroColors.paper.withValues(alpha: 0.75),
              FaroColors.paper.withValues(alpha: 0),
            ],
          ).createShader(Rect.fromLTWH(x, -2, 34, h + 4)),
      );
    }

    // Relleno (marea).
    final fraction = fillFraction.clamp(0.0, 1.0).toDouble();
    final head = 2.0 + math.max<double>(h, (w - 4) * fraction);
    final fillRect = Rect.fromLTRB(2, 2, head, h - 2);
    final fillRRect = RRect.fromRectAndRadius(
      fillRect,
      Radius.circular((h - 4) / 2),
    );
    canvas
      ..drawRRect(
        fillRRect.shift(const Offset(0, 2)),
        Paint()
          ..color = FaroColors.purpleDeepest.withValues(alpha: 0.6)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2),
      )
      ..drawRRect(
        fillRRect,
        Paint()
          ..shader = LinearGradient(
            colors: <Color>[
              FaroColors.purple,
              FaroColors.lavenderDeep,
              FaroColors.spark,
            ],
            stops: const <double>[0, 0.56, 1],
          ).createShader(fillRect),
      )
      ..drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTRB(4.0, 3.0, math.max(4.5, head - 3), 5.0),
          const Radius.circular(1),
        ),
        Paint()..color = FaroColors.paper.withValues(alpha: 0.62),
      );

    _paintCrest(canvas, head, h);
    _paintBoat(canvas, head);
    _paintSpark(canvas, head);

    // Borde especular.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTRB(0.5, 0.5, w - 0.5, h - 0.5),
        Radius.circular(h / 2),
      ),
      _faroStroke(FaroColors.paper.withValues(alpha: 0.7), 1),
    );
    canvas.restore();
  }

  void _paintCrest(Canvas canvas, double head, double h) {
    final crest = Path()
      ..moveTo(0, 0)
      ..lineTo(6.4, 0)
      ..cubicTo(8.2, 0, 9.2, 1.4, 9.2, 2.8)
      ..cubicTo(9.2, 4.2, 10.6, 5, 12.2, 4.6)
      ..lineTo(13.4, 4.2)
      ..cubicTo(12, 6.6, 12, 9.4, 13.8, 12)
      ..cubicTo(12.4, 13.2, 11.8, 14.6, 12.6, 16)
      ..lineTo(0, 16)
      ..close();
    canvas
      ..save()
      ..translate(head - 7, 0)
      ..scale(1, h / 16)
      ..drawPath(crest, Paint()..color = FaroColors.spark)
      ..drawPath(
        Path()
          ..moveTo(6.6, 1.2)
          ..cubicTo(8.2, 1.6, 8.6, 2.6, 8.6, 3.4),
        _faroStroke(FaroColors.paper.withValues(alpha: 0.85), 1),
      )
      ..restore();
  }

  void _paintBoat(Canvas canvas, double head) {
    canvas
      ..save()
      ..translate(head - 8, 4)
      ..scale(11 / 18, 11 / 15)
      ..translate(9, 14)
      ..translate(0, boatBob * 0.8)
      ..rotate(boatBob * 2 * math.pi / 180)
      ..translate(-9, -14);

    canvas.drawLine(
      const Offset(9, 1.8),
      const Offset(9, 11),
      _faroStroke(FaroColors.purpleDeepest, 1),
    );

    final rightSail = _faroPoly(const <Offset>[
      Offset(9.6, 2.2),
      Offset(15, 9.8),
      Offset(9.6, 9.8),
    ]);
    canvas
      ..drawPath(rightSail, Paint()..color = FaroColors.paper)
      ..drawPath(rightSail, _faroStroke(FaroColors.lavender, 0.6));

    final leftSail = _faroPoly(const <Offset>[
      Offset(8.4, 4.6),
      Offset(8.4, 9.8),
      Offset(4.9, 9.8),
    ]);
    canvas
      ..drawPath(leftSail, Paint()..color = FaroColors.lavender)
      ..drawPath(leftSail, _faroStroke(FaroColors.lavenderStreamDeep, 0.6));

    canvas
      ..drawPath(
        _faroPoly(const <Offset>[
          Offset(3, 10.4),
          Offset(15.2, 10.4),
          Offset(13.6, 13.2),
          Offset(4.6, 13.2),
        ]),
        Paint()..color = FaroColors.orangeDeep,
      )
      ..drawPath(
        Path()
          ..moveTo(3.4, 11.1)
          ..quadraticBezierTo(9, 12.4, 14.8, 11),
        _faroStroke(FaroColors.apricot.withValues(alpha: 0.8), 0.8),
      )
      ..restore();
  }

  void _paintSpark(Canvas canvas, double head) {
    final pulse = reduceMotion ? 1.0 : _faroPulse(sparkPulse);
    final scale = reduceMotion ? 1.0 : 0.86 + 0.26 * pulse;
    final opacity = reduceMotion ? 1.0 : 0.72 + 0.28 * pulse;
    final center = Offset(head + 5, 5);
    canvas
      ..drawPath(
        _faroStar4(center, 4.4 * scale),
        Paint()
          ..color = FaroColors.spark.withValues(alpha: opacity)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.5),
      )
      ..drawPath(
        _faroStar4(center, 3.4 * scale),
        Paint()..color = FaroColors.spark.withValues(alpha: opacity),
      );
  }

  @override
  bool shouldRepaint(covariant FaroTideBarPainter oldDelegate) {
    return oldDelegate.fillFraction != fillFraction ||
        oldDelegate.sheenOffset != sheenOffset ||
        oldDelegate.boatBob != boatBob ||
        oldDelegate.sparkPulse != sparkPulse ||
        oldDelegate.reduceMotion != reduceMotion;
  }
}

// -----------------------------------------------------------------------------
// `Preparando tu puerto…` (aria-live) con los puntos latiendo 1000 ms
// -----------------------------------------------------------------------------

class FaroSplashPreparingLabel extends StatefulWidget {
  const FaroSplashPreparingLabel({super.key});

  static const String prefix = 'Preparando tu puerto';
  static const String ellipsis = '…';

  @override
  State<FaroSplashPreparingLabel> createState() =>
      _FaroSplashPreparingLabelState();
}

class _FaroSplashPreparingLabelState extends State<FaroSplashPreparingLabel>
    with
        SingleTickerProviderStateMixin,
        WidgetsBindingObserver,
        FaroSplashLoopState {
  late final AnimationController _controller;
  bool? _reduceMotion;

  static final TextStyle _style = FaroText.bodyMd.copyWith(
    fontSize: 12,
    height: 16 / 12,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.12,
    color: FaroColors.ink.withValues(alpha: 0.74),
  );

  @override
  void initState() {
    super.initState();
    startFaroLifecycle();
    _controller = AnimationController(
      vsync: this,
      duration: faroSplashLanternLoop,
    );
    registerFaroLoops(<AnimationController>[_controller], _startLoop);
  }

  void _startLoop() {
    if (_reduceMotion ?? false) return;
    if (!_controller.isAnimating) _controller.repeat();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (_reduceMotion == reduce) return;
    _reduceMotion = reduce;
    if (reduce) {
      _controller.stop();
    } else {
      _startLoop();
    }
  }

  @override
  void dispose() {
    stopFaroLifecycle();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduce = _reduceMotion ?? false;
    if (reduce) return _label(1);
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) => _label(_faroPulse(_controller.value)),
    );
  }

  Widget _label(double pulse) {
    // Los puntos laten entre el 45 % y el 100 % del color base.
    final dotsAlpha = 0.74 * (0.45 + 0.55 * pulse);
    return Semantics(
      liveRegion: true,
      child: Text.rich(
        TextSpan(
          children: <TextSpan>[
            TextSpan(
              text: FaroSplashPreparingLabel.prefix,
              style: _style,
            ),
            TextSpan(
              text: FaroSplashPreparingLabel.ellipsis,
              style: _style.copyWith(
                color: FaroColors.ink.withValues(alpha: dotsAlpha),
              ),
            ),
          ],
        ),
        textAlign: TextAlign.center,
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// Pill de vidrio `100% Local-First` con candado y sheen de 1500 ms
// -----------------------------------------------------------------------------

class FaroSplashLocalFirstPill extends StatelessWidget {
  const FaroSplashLocalFirstPill({super.key});

  @override
  Widget build(BuildContext context) {
    return FaroSplashGlassPill(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Container(
            width: 22,
            height: 22,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: <Color>[FaroColors.mint, FaroColors.paper],
              ),
              border: Border.all(
                color: FaroColors.paper.withValues(alpha: 0.95),
              ),
              boxShadow: <BoxShadow>[
                BoxShadow(
                  color: FaroColors.mintDeep.withValues(alpha: 0.72),
                  blurRadius: 8,
                  spreadRadius: -6,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: const Icon(
              MingCuteIcons.mgc_lock_line,
              size: 12,
              color: FaroColors.mintInk,
            ),
          ),
          const SizedBox(width: 7),
          Text(
            '100% Local-First',
            style: FaroText.microLabel.copyWith(
              fontSize: 10,
              letterSpacing: 1.1,
              color: FaroColors.ink,
            ),
          ),
        ],
      ),
    );
  }
}

/// Pill de vidrio Faro con sheen de 1500 ms en bucle (pose quieta en reduced).
class FaroSplashGlassPill extends StatefulWidget {
  const FaroSplashGlassPill({super.key, required this.child});

  final Widget child;

  @override
  State<FaroSplashGlassPill> createState() => _FaroSplashGlassPillState();
}

class _FaroSplashGlassPillState extends State<FaroSplashGlassPill>
    with
        SingleTickerProviderStateMixin,
        WidgetsBindingObserver,
        FaroSplashLoopState {
  late final AnimationController _sheenController;
  bool? _reduceMotion;

  @override
  void initState() {
    super.initState();
    startFaroLifecycle();
    _sheenController = AnimationController(
      vsync: this,
      duration: faroSplashSheenLoop,
    );
    registerFaroLoops(<AnimationController>[_sheenController], _startLoop);
  }

  void _startLoop() {
    if (_reduceMotion ?? false) return;
    if (!_sheenController.isAnimating) _sheenController.repeat();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (_reduceMotion == reduce) return;
    _reduceMotion = reduce;
    if (reduce) {
      _sheenController.stop();
    } else {
      _startLoop();
    }
  }

  @override
  void dispose() {
    stopFaroLifecycle();
    _sheenController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduce = _reduceMotion ?? false;
    return ClipRRect(
      borderRadius: BorderRadius.circular(FaroRadii.full),
      child: BackdropFilter(
        filter: ImageFilter.blur(
          sigmaX: FaroGlass.blurSmall,
          sigmaY: FaroGlass.blurSmall,
        ),
        child: Container(
          height: 34,
          padding: const EdgeInsets.fromLTRB(7, 0, 14, 0),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(FaroRadii.full),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: <Color>[
                FaroColors.paper.withValues(alpha: 0.7),
                FaroColors.paper.withValues(alpha: 0.46),
              ],
            ),
            border: Border.all(color: FaroGlass.borderLight),
            boxShadow: const <BoxShadow>[
              BoxShadow(
                color: FaroGlass.specularLight,
                blurRadius: 1,
                offset: Offset(0, 1),
              ),
              ...FaroShadows.dock,
            ],
          ),
          child: Stack(
            alignment: Alignment.center,
            children: <Widget>[
              widget.child,
              if (!reduce)
                Positioned.fill(
                  child: IgnorePointer(
                    child: AnimatedBuilder(
                      animation: _sheenController,
                      builder: (context, _) {
                        final t =
                            FaroMotion.ease.transform(_sheenController.value);
                        return FractionalTranslation(
                          translation: Offset(-1.8 + 4.3 * t, 0),
                          child: FractionallySizedBox(
                            alignment: Alignment.centerLeft,
                            widthFactor: 0.38,
                            heightFactor: 1,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: <Color>[
                                    FaroColors.paper.withValues(alpha: 0),
                                    FaroColors.paper.withValues(alpha: 0.62),
                                    FaroColors.paper.withValues(alpha: 0),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        );
                      },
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
