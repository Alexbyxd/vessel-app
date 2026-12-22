import 'package:flutter/material.dart';
import 'package:ming_cute_icons/ming_cute_icons.dart';
import 'package:vessel_app/features/dashboard/view/widgets/faro_ui.dart';
import 'package:vessel_app/shared/ui/faro_tokens.dart';

class FaroMoodCard extends StatelessWidget {
  const FaroMoodCard({
    super.key,
    required this.latestMood,
    required this.weekMoods,
    required this.onTap,
  });

  final String latestMood;
  final List<String?> weekMoods;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final moodLabel = faroMoodLabel(latestMood);
    final caption = faroMoodCaption(latestMood);
    final tagText = faroMoodTag(latestMood);
    final tagBg = faroMoodTagBackground(latestMood);
    final tagInk = faroMoodTagInk(latestMood);
    final todayIndex = DateTime.now().weekday - 1;
    const dayLabels = <String>[
      'Lun',
      'Mar',
      'Mié',
      'Jue',
      'Vie',
      'Sáb',
      'Dom',
    ];

    return FaroPressable(
      key: const ValueKey('dashboard_mood_card'),
      semanticLabel: 'Estado de ánimo: $moodLabel. Abrir diario',
      scale: 0.985,
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
        decoration: BoxDecoration(
          color: FaroColors.paper,
          borderRadius: BorderRadius.circular(FaroRadii.xl),
          boxShadow: FaroShadows.card,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const SizedBox(
                  width: 52,
                  height: 52,
                  child: CustomPaint(painter: _MoodBlobPainter()),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Text(
                        'Estado de ánimo',
                        style: FaroText.bodySm.copyWith(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: FaroColors.muted,
                        ),
                      ),
                      const SizedBox(height: 1),
                      Text(
                        moodLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: FaroText.headlineCard.copyWith(
                          fontSize: 24,
                          color: FaroColors.ink,
                        ),
                      ),
                      const SizedBox(height: 1),
                      Text(
                        caption,
                        style: FaroText.bodySm.copyWith(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                          color: FaroColors.muted,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Transform.rotate(
                      angle: -0.052,
                      child: Container(
                        height: 22,
                        padding: const EdgeInsets.symmetric(horizontal: 9),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: tagBg,
                          borderRadius: const BorderRadius.only(
                            topLeft: Radius.circular(12),
                            topRight: Radius.circular(14),
                            bottomRight: Radius.circular(12),
                            bottomLeft: Radius.circular(16),
                          ),
                        ),
                        child: Text(
                          tagText,
                          style: FaroText.bodySm.copyWith(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            color: tagInk,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      width: 22,
                      height: 22,
                      decoration: BoxDecoration(
                        color: FaroColors.ink,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        MingCuteIcons.mgc_check_line,
                        size: 12,
                        color: FaroColors.paper,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 4),
            Semantics(
              container: true,
              label: 'Ánimo de la semana',
              child: Row(
                children: <Widget>[
                  for (var i = 0; i < 7; i++)
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 2),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            _MoodDayPill(
                              index: i,
                              color: faroMoodDayColor(
                                i < weekMoods.length ? weekMoods[i] : null,
                              ),
                              isToday: i == todayIndex,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              dayLabels[i],
                              style: FaroText.labelXs.copyWith(
                                fontSize: 8.5,
                                fontWeight:
                                    i == todayIndex ? FontWeight.w800 : FontWeight.w700,
                                color: i == todayIndex
                                    ? FaroColors.ink
                                    : FaroColors.muted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MoodDayPill extends StatelessWidget {
  const _MoodDayPill({
    required this.index,
    required this.color,
    required this.isToday,
  });

  final int index;
  final Color? color;
  final bool isToday;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: ValueKey('dashboard_mood_day_$index'),
      width: 20,
      height: 8,
      decoration: BoxDecoration(
        color: color ?? FaroColors.surface,
        borderRadius: BorderRadius.circular(FaroRadii.full),
        border: color == null
            ? Border.all(color: FaroColors.hairline, width: 1.4)
            : null,
        boxShadow: isToday
            ? const <BoxShadow>[
                BoxShadow(
                  color: FaroColors.ink,
                  spreadRadius: 1.8,
                  blurRadius: 0,
                ),
              ]
            : null,
      ),
    );
  }
}

class _MoodBlobPainter extends CustomPainter {
  const _MoodBlobPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.shortestSide / 56;
    canvas.save();
    canvas.scale(scale, scale);

    final blob = Path()
      ..moveTo(28, 3.6)
      ..cubicTo(40.6, 3.6, 51, 12.4, 51, 25)
      ..cubicTo(51, 38.6, 41.6, 52.4, 27, 52.4)
      ..cubicTo(14.4, 52.4, 5, 42.8, 5, 29.2)
      ..cubicTo(5, 15.8, 14.6, 3.6, 28, 3.6)
      ..close();
    final fill = Paint()..color = FaroColors.mint;
    canvas.drawPath(blob, fill);

    final stroke = Paint()
      ..color = FaroColors.mintDeep
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final outline = Paint()
      ..color = FaroColors.mintDeep
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(blob, outline);

    final leftEye = Path()
      ..moveTo(17, 23.4)
      ..cubicTo(19.2, 20.8, 22, 20.8, 24.2, 23.4);
    canvas.drawPath(leftEye, stroke);
    final rightEye = Path()
      ..moveTo(31.8, 23.4)
      ..cubicTo(34, 20.8, 36.8, 20.8, 39, 23.4);
    canvas.drawPath(rightEye, stroke);

    final smile = Path()
      ..moveTo(22, 33.4)
      ..cubicTo(24.4, 36.4, 31.6, 36.4, 34, 33.4);
    canvas.drawPath(smile, stroke);

    final cheek = Paint()..color = FaroColors.peach.withValues(alpha: 0.85);
    canvas.drawCircle(const Offset(15.6, 30), 2.2, cheek);
    canvas.drawCircle(const Offset(40.4, 30), 2.2, cheek);

    final sparkle = Path()
      ..moveTo(43.4, 9.6)
      ..cubicTo(43.9, 12.8, 45.2, 14.1, 48.4, 14.6)
      ..cubicTo(45.2, 15.1, 43.9, 16.4, 43.4, 19.6)
      ..cubicTo(42.9, 16.4, 41.6, 15.1, 38.4, 14.6)
      ..cubicTo(41.6, 14.1, 42.9, 12.8, 43.4, 9.6)
      ..close();
    canvas.drawPath(
      sparkle,
      Paint()..color = FaroColors.paper.withValues(alpha: 0.75),
    );

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _MoodBlobPainter oldDelegate) => false;
}
