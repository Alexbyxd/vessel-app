import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:vessel_app/features/dashboard/view/widgets/faro_ui.dart';
import 'package:vessel_app/features/finance/view/widgets/faro_finance_primitives.dart';
import 'package:vessel_app/shared/ui/faro_tokens.dart';

class NauticalSavingsProgress extends StatefulWidget {
  final double progress;
  final String goalName;
  final double savedAmount;
  final double targetAmount;
  final DateTime targetDate;
  final VoidCallback onAllocatePressed;
  final VoidCallback? onDeletePressed;
  final bool isNewGoal;
  final VoidCallback? onLaunchAnimationComplete;

  /// Acción opcional de retiro (la usa el Archipiélago de Metas).
  final VoidCallback? onWithdrawPressed;

  /// Identificador estable para keys de acciones (opcional).
  final int? goalId;

  const NauticalSavingsProgress({
    super.key,
    required this.progress,
    required this.goalName,
    required this.savedAmount,
    required this.targetAmount,
    required this.targetDate,
    required this.onAllocatePressed,
    this.onDeletePressed,
    this.isNewGoal = false,
    this.onLaunchAnimationComplete,
    this.onWithdrawPressed,
    this.goalId,
  });

  @override
  State<NauticalSavingsProgress> createState() =>
      _NauticalSavingsProgressState();
}

class _NauticalSavingsProgressState extends State<NauticalSavingsProgress>
    with SingleTickerProviderStateMixin {
  late final AnimationController _fillController;
  bool _reduceMotion = false;
  bool _initialized = false;
  bool _launchNotified = false;

  @override
  void initState() {
    super.initState();
    _fillController = AnimationController(
      vsync: this,
      duration: FaroMotion.ring,
    )..addStatusListener(_onFillStatus);
  }

  void _onFillStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed) {
      _notifyLaunchComplete();
    }
  }

  void _notifyLaunchComplete() {
    if (!widget.isNewGoal || _launchNotified) return;
    if (_reduceMotion) {
      _launchNotified = true;
    } else if (_fillController.status != AnimationStatus.completed) {
      return;
    } else {
      _launchNotified = true;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.onLaunchAnimationComplete?.call();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (_initialized && reduce == _reduceMotion) return;
    _reduceMotion = reduce;
    _initialized = true;
    _fillController.duration =
        _reduceMotion ? Duration.zero : FaroMotion.ring;
    if (_reduceMotion) {
      _fillController.value = 1;
      _notifyLaunchComplete();
    } else {
      _fillController.forward(from: 0);
    }
  }

  @override
  void didUpdateWidget(covariant NauticalSavingsProgress oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.progress != widget.progress && !_reduceMotion) {
      _fillController.forward(from: 0);
    }
    if (!oldWidget.isNewGoal && widget.isNewGoal) {
      _launchNotified = false;
      if (_reduceMotion) {
        _notifyLaunchComplete();
      } else {
        _fillController.forward(from: 0);
      }
    }
  }

  @override
  void dispose() {
    _fillController.removeStatusListener(_onFillStatus);
    _fillController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduce =
        MediaQuery.maybeOf(context)?.disableAnimations ?? _reduceMotion;
    final progress = widget.progress.clamp(0.0, 1.0).toDouble();
    final pctInt = (progress * 100).round();
    final remaining =
        (widget.targetAmount - widget.savedAmount).clamp(0.0, double.infinity);
    final completed = progress >= 1.0;
    final accent = completed
        ? FaroColors.mintDeep
        : progress >= 0.6
            ? FaroColors.orangeDeep
            : FaroColors.lavenderDeep;
    final tint = completed
        ? FaroColors.mint
        : progress >= 0.6
            ? FaroColors.peach
            : FaroColors.lavender;
    final daysLeft =
        widget.targetDate.difference(DateTime.now()).inDays.clamp(0, 9999);

    return AnimatedBuilder(
      animation: _fillController,
      builder: (context, _) {
        final eased = reduce
            ? 1.0
            : FaroMotion.barsCurve.transform(_fillController.value);
        final animated = (progress * eased).clamp(0.0, 1.0).toDouble();

        return Container(
          margin: const EdgeInsets.only(bottom: 2),
          padding: const EdgeInsets.fromLTRB(12, 12, 14, 13),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: <Color>[
                tint.withValues(alpha: 0.55),
                FaroColors.paper,
              ],
            ),
            borderRadius: BorderRadius.circular(FaroRadii.card),
            border: Border.all(color: FaroColors.hairline),
            boxShadow: FaroShadows.card,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: <Widget>[
                  Semantics(
                    label: 'Progreso de ${widget.goalName}: $pctInt por ciento',
                    child: ExcludeSemantics(
                      child: SizedBox(
                        width: 64,
                        height: 64,
                        child: Stack(
                          alignment: Alignment.center,
                          children: <Widget>[
                            CustomPaint(
                              size: const Size(64, 64),
                              painter: _FaroRingPainter(
                                progress: animated,
                                color: accent,
                                trackColor: FaroColors.surfaceContainer,
                              ),
                            ),
                            Text(
                              '$pctInt%',
                              style: FaroText.bodyMd.copyWith(
                                fontSize: 14,
                                fontWeight: FontWeight.w900,
                                letterSpacing: -0.5,
                                color: FaroColors.ink,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Row(
                          children: <Widget>[
                            Icon(
                              completed
                                  ? Icons.anchor_rounded
                                  : Icons.sailing_rounded,
                              size: 12,
                              color: accent,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              completed ? 'EN PUERTO' : 'ISLA ACTIVA',
                              style: FaroText.microLabel.copyWith(
                                fontSize: 8,
                                height: 11 / 8,
                                letterSpacing: 1,
                                color:
                                    FaroColors.ink.withValues(alpha: 0.62),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          widget.goalName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: FaroText.bodyMd.copyWith(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w900,
                            color: FaroColors.ink,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${financeFormatBs(widget.savedAmount)} de '
                          '${financeFormatBs(widget.targetAmount)}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: FaroText.bodyMd.copyWith(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            color: FaroColors.ink.withValues(alpha: 0.72),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: FaroColors.paperPill,
                      borderRadius: BorderRadius.circular(FaroRadii.full),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        const Icon(
                          Icons.calendar_today_rounded,
                          size: 11,
                          color: FaroColors.lavenderDeep,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          _formatTargetDate(widget.targetDate),
                          style: FaroText.bodyMd.copyWith(
                            fontSize: 8.5,
                            fontWeight: FontWeight.w800,
                            color: FaroColors.ink.withValues(alpha: 0.72),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: <Widget>[
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(FaroRadii.full),
                      child: Container(
                        height: 8,
                        color: FaroColors.surfaceContainer,
                        alignment: Alignment.centerLeft,
                        child: FractionallySizedBox(
                          widthFactor: animated <= 0 ? 0 : animated,
                          heightFactor: 1,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              borderRadius:
                                  BorderRadius.circular(FaroRadii.full),
                              gradient: LinearGradient(
                                colors: <Color>[
                                  accent,
                                  FaroColors.lavenderDeep,
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 9),
                  Icon(
                    completed
                        ? Icons.check_circle_rounded
                        : Icons.flag_rounded,
                    size: 13,
                    color: accent,
                  ),
                  const SizedBox(width: 4),
                  Flexible(
                    child: Text(
                      completed
                          ? 'Meta cumplida'
                          : 'Faltan ${financeFormatBs(remaining)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: FaroText.bodyMd.copyWith(
                        fontSize: 10,
                        fontWeight: FontWeight.w900,
                        color: FaroColors.ink,
                      ),
                    ),
                  ),
                ],
              ),
              if (daysLeft >= 0) ...<Widget>[
                const SizedBox(height: 6),
                Text(
                  completed
                      ? 'Ahorro completado · ${_formatTargetDate(widget.targetDate)}'
                      : 'Faltan $daysLeft días para la meta',
                  style: FaroText.bodyMd.copyWith(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w700,
                    color: FaroColors.ink.withValues(alpha: 0.66),
                  ),
                ),
              ],
              const SizedBox(height: 11),
              Row(
                children: <Widget>[
                  if (!completed)
                    Expanded(
                      child: FaroPressable(
                        key: widget.goalId == null
                            ? null
                            : ValueKey('allocate_goal_${widget.goalId}'),
                        onTap: widget.onAllocatePressed,
                        semanticLabel:
                            'Asignar fondos a ${widget.goalName}',
                        scale: 0.96,
                        child: Container(
                          height: 44,
                          decoration: BoxDecoration(
                            color: FaroColors.ink,
                            borderRadius:
                                BorderRadius.circular(FaroRadii.full),
                            boxShadow: <BoxShadow>[
                              BoxShadow(
                                color:
                                    FaroColors.ink.withValues(alpha: 0.8),
                                blurRadius: 16,
                                spreadRadius: -12,
                                offset: const Offset(0, 10),
                              ),
                            ],
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: <Widget>[
                              const Icon(
                                Icons.add_rounded,
                                size: 16,
                                color: FaroColors.spark,
                              ),
                              const SizedBox(width: 5),
                              Flexible(
                                child: Text(
                                  'Asignar fondos',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: FaroText.bodyMd.copyWith(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w900,
                                    color: FaroColors.paper,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  if (!completed && widget.onWithdrawPressed != null)
                    const SizedBox(width: 7),
                  if (widget.onWithdrawPressed != null)
                    Expanded(
                      child: FaroPressable(
                        key: widget.goalId == null
                            ? null
                            : ValueKey('withdraw_goal_${widget.goalId}'),
                        onTap: widget.onWithdrawPressed!,
                        semanticLabel: 'Retirar de ${widget.goalName}',
                        scale: 0.96,
                        child: Container(
                          height: 44,
                          decoration: BoxDecoration(
                            color: FaroColors.paperPill,
                            borderRadius:
                                BorderRadius.circular(FaroRadii.full),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: <Widget>[
                              const Icon(
                                Icons.arrow_upward_rounded,
                                size: 15,
                                color: FaroColors.ink,
                              ),
                              const SizedBox(width: 5),
                              Flexible(
                                child: Text(
                                  'Retirar',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: FaroText.bodyMd.copyWith(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w900,
                                    color: FaroColors.ink,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  if (completed && widget.onWithdrawPressed == null) ...<Widget>[
                    Container(
                      height: 32,
                      padding: const EdgeInsets.symmetric(horizontal: 11),
                      decoration: BoxDecoration(
                        color: FaroColors.mint,
                        borderRadius: BorderRadius.circular(FaroRadii.full),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          const Icon(
                            Icons.flag_rounded,
                            size: 13,
                            color: FaroColors.mintInk,
                          ),
                          const SizedBox(width: 5),
                          Text(
                            'Completada',
                            style: FaroText.bodyMd.copyWith(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              color: FaroColors.mintInk,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Spacer(),
                  ],
                  if (widget.onDeletePressed != null) ...<Widget>[
                    const SizedBox(width: 7),
                    FaroPressable(
                      key: widget.goalId == null
                          ? null
                          : ValueKey('delete_goal_${widget.goalId}'),
                      onTap: widget.onDeletePressed!,
                      semanticLabel: 'Eliminar meta ${widget.goalName}',
                      scale: 0.94,
                      child: Container(
                        width: 44,
                        height: 44,
                        decoration: const BoxDecoration(
                          color: FaroColors.pinkSoft,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.delete_outline_rounded,
                          size: 19,
                          color: FaroColors.pinkInk,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  static String _formatTargetDate(DateTime date) {
    const months = <String>[
      'Ene',
      'Feb',
      'Mar',
      'Abr',
      'May',
      'Jun',
      'Jul',
      'Ago',
      'Sep',
      'Oct',
      'Nov',
      'Dic',
    ];
    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }
}

class _FaroRingPainter extends CustomPainter {
  const _FaroRingPainter({
    required this.progress,
    required this.color,
    required this.trackColor,
  });

  final double progress;
  final Color color;
  final Color trackColor;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width - 7) / 2;
    final track = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 7
      ..color = trackColor;
    canvas.drawCircle(center, radius, track);
    if (progress <= 0) return;
    final arc = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 7
      ..strokeCap = StrokeCap.round
      ..color = color;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      2 * math.pi * progress,
      false,
      arc,
    );
  }

  @override
  bool shouldRepaint(covariant _FaroRingPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.color != color ||
        oldDelegate.trackColor != trackColor;
  }
}
