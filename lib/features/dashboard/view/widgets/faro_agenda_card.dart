import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:ming_cute_icons/ming_cute_icons.dart';
import 'package:vessel_app/database/database.dart';
import 'package:vessel_app/features/dashboard/view/widgets/faro_ui.dart';
import 'package:vessel_app/shared/ui/faro_tokens.dart';

class FaroAgendaCard extends StatelessWidget {
  const FaroAgendaCard({
    super.key,
    required this.completedCount,
    required this.totalCount,
    required this.activities,
    required this.onTap,
  });

  final int completedCount;
  final int totalCount;
  final List<Activity> activities;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final total = totalCount < 0 ? 0 : totalCount;
    final completed = completedCount.clamp(0, total == 0 ? 0 : total);
    final progress = total == 0 ? 0.0 : completed / total;
    final pct = (progress * 100).round();
    final visible = activities.take(2).toList();

    return FaroPressable(
      key: const ValueKey('dashboard_agenda_card'),
      semanticLabel: 'Ver agenda de hoy, $completed de $total completadas',
      scale: 0.985,
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
        decoration: BoxDecoration(
          color: FaroColors.paper,
          borderRadius: BorderRadius.circular(FaroRadii.xl),
          boxShadow: FaroShadows.card,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            _ProgressRing(
              progress: progress,
              pct: pct,
              completed: completed,
              total: total,
              reduceMotion: reduce,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          'Actividades de hoy',
                          style: FaroText.bodySm.copyWith(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            color: FaroColors.muted,
                          ),
                        ),
                      ),
                      Text(
                        'Ver agenda →',
                        style: FaroText.bodySm.copyWith(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w800,
                          color: FaroColors.ink,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 1),
                  Text(
                    '$completed de $total completadas',
                    style: FaroText.titleSection.copyWith(
                      fontSize: 16.5,
                      color: FaroColors.ink,
                    ),
                  ),
                  const SizedBox(height: 6),
                  if (visible.isEmpty)
                    Text(
                      'Sin actividades agendadas hoy',
                      style: FaroText.bodySm.copyWith(
                        fontWeight: FontWeight.w600,
                        color: FaroColors.muted,
                      ),
                    )
                  else
                    Padding(
                      padding: const EdgeInsets.only(right: 52),
                      child: Column(
                        children: <Widget>[
                          for (var i = 0; i < visible.length; i++) ...<Widget>[
                            _ActivityRow(
                              activity: visible[i],
                              index: i,
                            ),
                            if (i != visible.length - 1)
                              const SizedBox(height: 6),
                          ],
                        ],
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

class _ProgressRing extends StatelessWidget {
  const _ProgressRing({
    required this.progress,
    required this.pct,
    required this.completed,
    required this.total,
    required this.reduceMotion,
  });

  final double progress;
  final int pct;
  final int completed;
  final int total;
  final bool reduceMotion;

  @override
  Widget build(BuildContext context) {
    final smallText = total == 0 ? 'Sin actividades' : '$completed de $total';
    return SizedBox(
      width: 52,
      height: 52,
      child: Stack(
        alignment: Alignment.center,
        children: <Widget>[
          TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: 0, end: progress),
            duration: reduceMotion ? Duration.zero : FaroMotion.ring,
            curve: FaroMotion.barsCurve,
            builder: (context, value, child) {
              return CustomPaint(
                size: const Size(52, 52),
                painter: _ProgressRingPainter(progress: value),
              );
            },
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                '$pct%',
                style: FaroText.bodyMd.copyWith(
                  fontSize: 14,
                  height: 1,
                  fontWeight: FontWeight.w900,
                  color: FaroColors.ink,
                ),
              ),
              const SizedBox(height: 1),
              SizedBox(
                width: 38,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    smallText,
                    style: FaroText.labelXs.copyWith(
                      fontSize: 8,
                      height: 1,
                      fontWeight: FontWeight.w700,
                      color: FaroColors.muted,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ProgressRingPainter extends CustomPainter {
  const _ProgressRingPainter({required this.progress});

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    const strokeWidth = 6.5;
    final center = size.center(Offset.zero);
    final radius = (size.shortestSide - strokeWidth) / 2;
    final track = Paint()
      ..color = FaroColors.surfaceContainer
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    canvas.drawCircle(center, radius, track);

    final clamped = progress.clamp(0.0, 1.0);
    if (clamped <= 0) return;
    final arc = Paint()
      ..color = FaroColors.orangeDeep
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      2 * math.pi * clamped,
      false,
      arc,
    );
  }

  @override
  bool shouldRepaint(covariant _ProgressRingPainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}

class _ActivityRow extends StatelessWidget {
  const _ActivityRow({required this.activity, required this.index});

  final Activity activity;
  final int index;

  @override
  Widget build(BuildContext context) {
    final time = activity.activityTime;
    final timeLabel =
        '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
    final icon = index == 0
        ? MingCuteIcons.mgc_calendar_line
        : MingCuteIcons.mgc_book_2_line;
    final iconBackground =
        index == 0 ? FaroColors.lavender : FaroColors.peach;

    return Row(
      children: <Widget>[
        Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            color: iconBackground,
            borderRadius: BorderRadius.circular(FaroRadii.sm),
          ),
          child: Center(
            child: Icon(icon, size: 14, color: FaroColors.ink),
          ),
        ),
        const SizedBox(width: 6),
        Container(
          height: 16,
          padding: const EdgeInsets.symmetric(horizontal: 5),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: FaroColors.paperPill,
            borderRadius: BorderRadius.circular(FaroRadii.full),
          ),
          child: Text(
            timeLabel,
            style: FaroText.labelXs.copyWith(
              fontSize: 8.5,
              height: 1,
              fontWeight: FontWeight.w800,
              color: FaroColors.muted,
            ),
          ),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            activity.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: FaroText.titleHero.copyWith(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: activity.isCompleted
                  ? FaroColors.mintInk
                  : FaroColors.ink,
            ),
          ),
        ),
        const SizedBox(width: 6),
        if (activity.isCompleted)
          Container(
            width: 16,
            height: 16,
            decoration: const BoxDecoration(
              color: FaroColors.mint,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              MingCuteIcons.mgc_check_line,
              size: 10,
              color: FaroColors.mintDeep,
            ),
          )
        else
          Container(
            width: 16,
            height: 16,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: FaroColors.ink.withValues(alpha: 0.20),
                width: 1.5,
              ),
            ),
          ),
      ],
    );
  }
}
