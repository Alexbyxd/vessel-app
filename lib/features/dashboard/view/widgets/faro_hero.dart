import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:ming_cute_icons/ming_cute_icons.dart';
import 'package:vessel_app/features/dashboard/view/widgets/faro_ui.dart';
import 'package:vessel_app/shared/ui/faro_tokens.dart';

class FaroHeroCard extends StatelessWidget {
  const FaroHeroCard({
    super.key,
    required this.score,
    required this.monthlySpending,
    required this.onOpen,
  });

  final double score;
  final double monthlySpending;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final status = faroScoreStatus(score);
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(FaroRadii.hero),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[
            FaroColors.purple,
            FaroColors.purpleDeep,
            FaroColors.purpleDeepest,
          ],
          stops: <double>[0, 0.62, 1],
        ),
        boxShadow: FaroShadows.hero,
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: <Widget>[
          const Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(painter: _HeroSheenPainter()),
            ),
          ),
          const Positioned(
            left: 172,
            top: 10,
            child: IgnorePointer(child: _MiniSpark(size: 14)),
          ),
          const Positioned(
            left: 136,
            top: 64,
            child: IgnorePointer(child: _MiniSpark(size: 9)),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            'NIVEL DE ARMONÍA',
                            style: FaroText.microLabel.copyWith(
                              color: FaroColors.onPurple.withValues(alpha: 0.78),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Semantics(
                            container: true,
                            label:
                                'Nivel de armonía: ${score.round()} por ciento',
                            child: ExcludeSemantics(
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: <Widget>[
                                  Text(
                                    '${score.round()}',
                                    style: FaroText.displayScore.copyWith(
                                      color: FaroColors.onPurple,
                                    ),
                                  ),
                                  Padding(
                                    padding: const EdgeInsets.only(top: 8),
                                    child: Text(
                                      '%',
                                      style: FaroText.headlineXl.copyWith(
                                        color: FaroColors.purpleTint,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 9),
                          _HeroStatusChip(status: status),
                        ],
                      ),
                    ),
                    const SizedBox(width: 4),
                    Transform.translate(
                      offset: const Offset(6, -8),
                      child: const SizedBox(
                        width: 132,
                        height: 132,
                        child: CustomPaint(painter: _FaroDoodlePainter()),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Row(
                  children: <Widget>[
                    FaroPressable(
                      key: const ValueKey('dashboard_hero_open'),
                      semanticLabel: 'Abrir Faro de Paz Mental',
                      scale: 0.96,
                      onTap: onOpen,
                      child: Container(
                        width: 46,
                        height: 46,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: FaroColors.ink,
                          boxShadow: <BoxShadow>[
                            BoxShadow(
                              color: FaroColors.ink.withValues(alpha: 0.55),
                              blurRadius: 18,
                              spreadRadius: -10,
                              offset: const Offset(0, 10),
                            ),
                          ],
                        ),
                        child: const Icon(
                          MingCuteIcons.mgc_arrow_right_line,
                          size: 19,
                          color: FaroColors.onPurple,
                        ),
                      ),
                    ),
                    const SizedBox(width: 11),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Text(
                            'Faro de Paz Mental',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: FaroText.titleHero.copyWith(
                              color: FaroColors.onPurple,
                            ),
                          ),
                          const SizedBox(height: 1),
                          Text(
                            'Gastos, enfoque y agenda en orden.',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: FaroText.bodySm.copyWith(
                              color: FaroColors.onPurple.withValues(alpha: 0.78),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    _HeroSpendChip(amount: monthlySpending),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroStatusChip extends StatelessWidget {
  const _HeroStatusChip({required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 27,
      padding: const EdgeInsets.symmetric(horizontal: 11),
      decoration: BoxDecoration(
        color: FaroColors.paper,
        borderRadius: BorderRadius.circular(FaroRadii.full),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: FaroColors.ink.withValues(alpha: 0.28),
            blurRadius: 16,
            spreadRadius: -10,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          const Icon(
            MingCuteIcons.mgc_check_line,
            size: 13,
            color: FaroColors.purple,
          ),
          const SizedBox(width: 5),
          Text(
            status,
            style: FaroText.bodyMd.copyWith(
              fontSize: 11.5,
              color: FaroColors.purpleInk,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroSpendChip extends StatelessWidget {
  const _HeroSpendChip({required this.amount});

  final double amount;

  @override
  Widget build(BuildContext context) {
    return faroBackdropBlur(
      sigma: 10,
      borderRadius: BorderRadius.circular(FaroRadii.full),
      child: Container(
        height: 28,
        padding: const EdgeInsets.symmetric(horizontal: 11),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: FaroGlass.heroChipTint,
          borderRadius: BorderRadius.circular(FaroRadii.full),
          border: Border.all(color: FaroGlass.specularDark),
        ),
        child: Text(
          faroFormatBs(amount),
          style: FaroText.bodyMd.copyWith(
            fontSize: 11.5,
            color: FaroColors.onPurple,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }
}

class _MiniSpark extends StatelessWidget {
  const _MiniSpark({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _SparkPainter()),
    );
  }
}

class _SparkPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final path = Path()
      ..moveTo(w * 0.5, 0)
      ..cubicTo(w * 0.55, h * 0.4, w * 0.6, h * 0.45, w, h * 0.5)
      ..cubicTo(w * 0.6, h * 0.55, w * 0.55, h * 0.6, w * 0.5, h)
      ..cubicTo(w * 0.45, h * 0.6, w * 0.4, h * 0.55, 0, h * 0.5)
      ..cubicTo(w * 0.4, h * 0.45, w * 0.45, h * 0.4, w * 0.5, 0)
      ..close();
    canvas.drawPath(path, Paint()..color = FaroColors.spark);
  }

  @override
  bool shouldRepaint(covariant _SparkPainter oldDelegate) => false;
}

class _HeroSheenPainter extends CustomPainter {
  const _HeroSheenPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final whiteGlow = Paint()
      ..shader = RadialGradient(
        colors: <Color>[
          FaroColors.paper.withValues(alpha: 0.20),
          FaroColors.paper.withValues(alpha: 0),
        ],
      ).createShader(
        Rect.fromCircle(
          center: Offset(size.width + 58, -70),
          radius: 220,
        ),
      );
    canvas.drawRect(Offset.zero & size, whiteGlow);

    final warmGlow = Paint()
      ..shader = RadialGradient(
        colors: <Color>[
          FaroColors.pink.withValues(alpha: 0.22),
          FaroColors.pink.withValues(alpha: 0),
        ],
      ).createShader(
        Rect.fromCircle(
          center: Offset(-40, size.height + 60),
          radius: 170,
        ),
      );
    canvas.drawRect(Offset.zero & size, warmGlow);

    final sheen = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: <Color>[
          FaroColors.paper.withValues(alpha: 0.18),
          FaroColors.paper.withValues(alpha: 0.07),
          FaroColors.paper.withValues(alpha: 0),
        ],
        stops: const <double>[0, 0.24, 0.46],
      ).createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, sheen);
  }

  @override
  bool shouldRepaint(covariant _HeroSheenPainter oldDelegate) => false;
}

/// Doodle del faro calcado del SVG de `01-inicio-ref5.html` (viewBox 132).
class _FaroDoodlePainter extends CustomPainter {
  const _FaroDoodlePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final scale = math.min(size.width, size.height) / 132;
    canvas.save();
    canvas.translate(
      (size.width - 132 * scale) / 2,
      (size.height - 132 * scale) / 2,
    );
    canvas.scale(scale);

    final fill = Paint()..style = PaintingStyle.fill;
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    // Halo
    fill.color = FaroColors.purpleSoft.withValues(alpha: 0.55);
    canvas.drawCircle(const Offset(72, 66), 52, fill);

    // Haz de luz
    fill.color = FaroColors.spark.withValues(alpha: 0.92);
    canvas.drawPath(
      Path()
        ..moveTo(52, 34)
        ..lineTo(12, 22)
        ..lineTo(18, 46)
        ..close(),
      fill,
    );
    fill.color = FaroColors.spark.withValues(alpha: 0.5);
    canvas.drawPath(
      Path()
        ..moveTo(52, 34)
        ..lineTo(96, 14)
        ..lineTo(100, 34)
        ..close(),
      fill,
    );

    // Torre con franjas naranjas
    final tower = Path()
      ..moveTo(40, 96)
      ..lineTo(47, 46)
      ..lineTo(67, 46)
      ..lineTo(74, 96)
      ..close();
    fill.color = FaroColors.paper;
    canvas.drawPath(tower, fill);
    stroke
      ..color = FaroColors.ink
      ..strokeWidth = 3.2;
    canvas.drawPath(tower, stroke);
    stroke
      ..color = FaroColors.orange
      ..strokeWidth = 5;
    canvas.drawLine(const Offset(45, 70), const Offset(69, 70), stroke);
    canvas.drawLine(const Offset(42.6, 84), const Offset(71.4, 84), stroke);

    // Linterna
    final lantern = RRect.fromRectAndRadius(
      const Rect.fromLTWH(46, 32, 22, 15),
      const Radius.circular(4),
    );
    fill.color = FaroColors.butter;
    canvas.drawRRect(lantern, fill);
    stroke
      ..color = FaroColors.ink
      ..strokeWidth = 3.2;
    canvas.drawRRect(lantern, stroke);

    // Corona rosa
    final crown = Path()
      ..moveTo(44, 32)
      ..lineTo(57, 18)
      ..lineTo(70, 32)
      ..close();
    fill.color = FaroColors.pink;
    canvas.drawPath(crown, fill);
    canvas.drawPath(crown, stroke);

    // Puerta
    fill.color = FaroColors.ink;
    final door = Path()
      ..moveTo(53, 96)
      ..lineTo(53, 86)
      ..arcToPoint(
        const Offset(61, 86),
        radius: const Radius.circular(4),
        clockwise: true,
      )
      ..lineTo(61, 96)
      ..close();
    canvas.drawPath(door, fill);

    // Roca
    final rock = Path()
      ..moveTo(28, 98)
      ..quadraticBezierTo(40, 90, 57, 94)
      ..quadraticBezierTo(76, 98, 94, 92)
      ..lineTo(92, 102)
      ..quadraticBezierTo(70, 110, 48, 106)
      ..quadraticBezierTo(36, 104, 28, 104)
      ..close();
    fill.color = FaroColors.butter;
    canvas.drawPath(rock, fill);
    stroke
      ..color = FaroColors.ink
      ..strokeWidth = 3.2;
    canvas.drawPath(rock, stroke);

    // Trazos decorativos
    stroke
      ..color = FaroColors.paper.withValues(alpha: 0.8)
      ..strokeWidth = 3;
    canvas.drawLine(const Offset(100, 64), const Offset(106, 70), stroke);
    canvas.drawLine(const Offset(106, 58), const Offset(111, 63), stroke);

    // Estrellas
    fill.color = FaroColors.spark;
    final star = Path()
      ..moveTo(96, 40)
      ..cubicTo(96.7, 45, 98.4, 46.7, 103.4, 47.4)
      ..cubicTo(98.4, 48.1, 96.7, 49.8, 96, 54.8)
      ..cubicTo(95.3, 49.8, 93.6, 48.1, 88.6, 47.4)
      ..cubicTo(93.6, 46.7, 95.3, 45, 96, 40)
      ..close();
    canvas.drawPath(star, fill);
    canvas.drawCircle(const Offset(24, 74), 4, fill);
    fill.color = FaroColors.paper.withValues(alpha: 0.85);
    canvas.drawCircle(const Offset(112, 84), 3, fill);

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _FaroDoodlePainter oldDelegate) => false;
}
