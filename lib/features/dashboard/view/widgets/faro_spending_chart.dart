import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:vessel_app/features/dashboard/view/widgets/faro_ui.dart';
import 'package:vessel_app/shared/ui/faro_tokens.dart';

enum FaroSpendingRange { week, month }

class FaroSpendingChart extends StatefulWidget {
  const FaroSpendingChart({
    super.key,
    required this.weekSpending,
    required this.weekPreviousTotal,
    required this.monthSpendingByWeek,
    required this.monthPreviousTotal,
    required this.weekCashShare,
    required this.weekCardShare,
  });

  final List<double> weekSpending;
  final double weekPreviousTotal;
  final List<double> monthSpendingByWeek;
  final double monthPreviousTotal;
  final double weekCashShare;
  final double weekCardShare;

  @override
  State<FaroSpendingChart> createState() => _FaroSpendingChartState();
}

class _FaroSpendingChartState extends State<FaroSpendingChart> {
  FaroSpendingRange _range = FaroSpendingRange.week;

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final isWeek = _range == FaroSpendingRange.week;
    final values = isWeek ? widget.weekSpending : widget.monthSpendingByWeek;
    final labels = isWeek
        ? const <String>['Lun', 'Mar', 'Mié', 'Jue', 'Vie', 'Sáb', 'Dom']
        : const <String>['S1', 'S2', 'S3', 'S4', 'S5'];
    final previous = isWeek
        ? widget.weekPreviousTotal
        : widget.monthPreviousTotal;
    final total = values.fold<double>(0, (sum, value) => sum + value);
    final delta = total - previous;
    final empty = total <= 0;

    var peakIndex = -1;
    if (!empty) {
      var peakValue = -1.0;
      for (var i = 0; i < values.length; i++) {
        if (values[i] > peakValue) {
          peakValue = values[i];
          peakIndex = i;
        }
      }
    }
    final activeIndex = isWeek
        ? (DateTime.now().weekday - 1).clamp(0, values.length - 1)
        : (peakIndex >= 0 ? peakIndex : 0);

    final deltaText = delta >= 0
        ? '+${faroFormatWholeBs(delta)}'
        : '−${faroFormatWholeBs(delta.abs())}';
    final deltaSuffix = isWeek ? ' vs. semana pasada' : ' vs. mes pasado';
    final emptyLabel = isWeek
        ? 'Sin gastos esta semana'
        : 'Sin gastos este mes';

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 8, 14, 10),
      decoration: BoxDecoration(
        color: FaroColors.paper,
        borderRadius: BorderRadius.circular(FaroRadii.card),
        boxShadow: FaroShadows.card,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: <Widget>[
              Expanded(
                child: Text(
                  'Gastos de la semana',
                  style: FaroText.titleSection.copyWith(color: FaroColors.ink),
                ),
              ),
              const SizedBox(width: 8),
              _RangeToggle(
                range: _range,
                reduceMotion: reduce,
                onChanged: (value) => setState(() => _range = value),
              ),
            ],
          ),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              Text(
                faroFormatBs(total),
                style: FaroText.headlineCard.copyWith(
                  fontSize: 28,
                  height: 1,
                  letterSpacing: -0.98,
                  color: FaroColors.ink,
                ),
              ),
              Container(
                constraints: const BoxConstraints(minHeight: 20),
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
                decoration: BoxDecoration(
                  color: FaroColors.mint,
                  borderRadius: BorderRadius.circular(FaroRadii.full),
                ),
                child: Text(
                  '$deltaText$deltaSuffix',
                  style: FaroText.labelXs.copyWith(
                    fontSize: 9.5,
                    color: FaroColors.mintInk,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          _ChartPlot(
            values: values,
            labels: labels,
            activeIndex: activeIndex,
            peakIndex: peakIndex,
            empty: empty,
            emptyLabel: emptyLabel,
            reduceMotion: reduce,
            rangeKey: isWeek ? 'week' : 'month',
          ),
          const SizedBox(height: 2),
          _CashCardLegend(
            cashShare: widget.weekCashShare,
            cardShare: widget.weekCardShare,
          ),
        ],
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// Segmented toggle (glass track + sliding ink thumb)
// -----------------------------------------------------------------------------

class _RangeToggle extends StatelessWidget {
  const _RangeToggle({
    required this.range,
    required this.reduceMotion,
    required this.onChanged,
  });

  final FaroSpendingRange range;
  final bool reduceMotion;
  final ValueChanged<FaroSpendingRange> onChanged;

  @override
  Widget build(BuildContext context) {
    final isWeek = range == FaroSpendingRange.week;
    return SizedBox(
      width: 100,
      height: 44,
      child: Stack(
        clipBehavior: Clip.none,
        children: <Widget>[
          Positioned(
            left: 0,
            right: 0,
            top: 9,
            bottom: 9,
            child: faroBackdropBlur(
              sigma: 16,
              borderRadius: BorderRadius.circular(FaroRadii.full),
              child: Container(
                decoration: BoxDecoration(
                  color: FaroColors.paper.withValues(alpha: 0.55),
                  borderRadius: BorderRadius.circular(FaroRadii.full),
                  border: Border.all(color: FaroGlass.borderLight),
                  boxShadow: <BoxShadow>[
                    BoxShadow(
                      color: FaroColors.ink.withValues(alpha: 0.18),
                      blurRadius: 12,
                      spreadRadius: -10,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            top: 10,
            child: Center(
              child: Container(
                width: 60,
                height: 1,
                color: FaroColors.paper.withValues(alpha: 0.95),
              ),
            ),
          ),
          AnimatedPositioned(
            duration: reduceMotion ? Duration.zero : FaroMotion.state,
            curve: FaroMotion.ease,
            left: isWeek ? 2 : 50,
            top: 11,
            width: 48,
            height: 22,
            child: Container(
              decoration: BoxDecoration(
                color: FaroColors.ink,
                borderRadius: BorderRadius.circular(FaroRadii.full),
                boxShadow: <BoxShadow>[
                  BoxShadow(
                    color: FaroColors.ink.withValues(alpha: 0.35),
                    blurRadius: 8,
                    spreadRadius: -5,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
            ),
          ),
          Positioned.fill(
            child: Row(
              children: <Widget>[
                Expanded(
                  child: _SegButton(
                    semanticsKey: const ValueKey('dashboard_range_semana'),
                    label: 'Semana',
                    selected: isWeek,
                    reduceMotion: reduceMotion,
                    onTap: () => onChanged(FaroSpendingRange.week),
                  ),
                ),
                Expanded(
                  child: _SegButton(
                    semanticsKey: const ValueKey('dashboard_range_mes'),
                    label: 'Mes',
                    selected: !isWeek,
                    reduceMotion: reduceMotion,
                    onTap: () => onChanged(FaroSpendingRange.month),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SegButton extends StatefulWidget {
  const _SegButton({
    required this.semanticsKey,
    required this.label,
    required this.selected,
    required this.reduceMotion,
    required this.onTap,
  });

  final Key semanticsKey;
  final String label;
  final bool selected;
  final bool reduceMotion;
  final VoidCallback onTap;

  @override
  State<_SegButton> createState() => _SegButtonState();
}

class _SegButtonState extends State<_SegButton> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (_pressed == value || !mounted) return;
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      key: widget.semanticsKey,
      container: true,
      button: true,
      selected: widget.selected,
      label: widget.label,
      onTap: widget.onTap,
      child: FocusableActionDetector(
        enabled: true,
        shortcuts: <ShortcutActivator, Intent>{
          const SingleActivator(LogicalKeyboardKey.enter):
              const ActivateIntent(),
          const SingleActivator(LogicalKeyboardKey.space):
              const ActivateIntent(),
        },
        actions: <Type, Action<Intent>>{
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              widget.onTap();
              return null;
            },
          ),
        },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          excludeFromSemantics: true,
          onTap: widget.onTap,
          onTapDown: (_) => _setPressed(true),
          onTapUp: (_) => _setPressed(false),
          onTapCancel: () => _setPressed(false),
          child: AnimatedScale(
            scale: !widget.reduceMotion && _pressed ? 0.96 : 1,
            duration: widget.reduceMotion ? Duration.zero : FaroMotion.press,
            curve: FaroMotion.ease,
            child: Center(
              child: Text(
                widget.label,
                style: FaroText.bodySm.copyWith(
                  fontSize: 10,
                  height: 1,
                  fontWeight: FontWeight.w800,
                  color: widget.selected ? FaroColors.paper : FaroColors.muted,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// Plot
// -----------------------------------------------------------------------------

class _ChartPlot extends StatelessWidget {
  const _ChartPlot({
    required this.values,
    required this.labels,
    required this.activeIndex,
    required this.peakIndex,
    required this.empty,
    required this.emptyLabel,
    required this.reduceMotion,
    required this.rangeKey,
  });

  final List<double> values;
  final List<String> labels;
  final int activeIndex;
  final int peakIndex;
  final bool empty;
  final String emptyLabel;
  final bool reduceMotion;
  final String rangeKey;

  static const double _plotHeight = 132;
  static const double _labelZone = 24;
  static const double _maxBarHeight = 76;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: _plotHeight,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          final count = values.length;
          final colWidth = count == 0 ? 0.0 : width / count;
          final barBottomY = _plotHeight - _labelZone;
          double peakValue = 0;
          for (final value in values) {
            if (value > peakValue) peakValue = value;
          }
          final heights = <double>[
            for (final value in values)
              if (empty || peakValue <= 0 || value <= 0)
                0.0
              else
                math.max(
                  8.0,
                  (value / peakValue).clamp(0.0, 1.0) * _maxBarHeight,
                ),
          ];
          final points = <Offset>[
            for (var i = 0; i < values.length; i++)
              Offset(colWidth * (i + 0.5), barBottomY - heights[i]),
          ];

          final bubbles = <Widget>[];
          double? maxPositive;
          var maxPositiveIndex = -1;
          double? maxNegative;
          var maxNegativeIndex = -1;
          for (var i = 1; i < values.length; i++) {
            final diff = values[i] - values[i - 1];
            if (diff > 0 && (maxPositive == null || diff > maxPositive)) {
              maxPositive = diff;
              maxPositiveIndex = i;
            }
            if (diff < 0 && (maxNegative == null || diff < maxNegative)) {
              maxNegative = diff;
              maxNegativeIndex = i;
            }
          }
          if (!empty && maxPositive != null && maxPositiveIndex >= 0) {
            bubbles.add(
              _bubble(
                key: const ValueKey('dashboard_bubble_up'),
                text: '+${faroFormatWholeBs(maxPositive)}',
                background: FaroColors.mint,
                foreground: FaroColors.mintInk,
                centerX: colWidth * (maxPositiveIndex + 0.5),
                topY: barBottomY - heights[maxPositiveIndex] - 20,
                plotWidth: width,
              ),
            );
          }
          if (!empty && maxNegative != null && maxNegativeIndex >= 0) {
            bubbles.add(
              _bubble(
                key: const ValueKey('dashboard_bubble_down'),
                text: '−${faroFormatWholeBs(maxNegative.abs())}',
                background: FaroColors.pinkSoft,
                foreground: FaroColors.pinkInk,
                centerX: colWidth * (maxNegativeIndex + 0.5),
                topY: barBottomY - heights[maxNegativeIndex] - 20,
                plotWidth: width,
              ),
            );
          }

          return Stack(
            clipBehavior: Clip.none,
            children: <Widget>[
              Positioned.fill(
                child: CustomPaint(
                  painter: _ChartGuidesPainter(
                    empty: empty,
                    baselineY: barBottomY,
                  ),
                ),
              ),
              if (!empty)
                Positioned.fill(
                  child: IgnorePointer(
                    child: TweenAnimationBuilder<double>(
                      key: ValueKey('faro_rose_line_$rangeKey'),
                      tween: Tween<double>(begin: 0, end: 1),
                      duration: reduceMotion ? Duration.zero : FaroMotion.bars,
                      curve: FaroMotion.barsCurve,
                      builder: (context, progress, child) {
                        return CustomPaint(
                          painter: _RoseLinePainter(
                            points: points,
                            progress: progress,
                          ),
                        );
                      },
                    ),
                  ),
                ),
              Positioned(
                left: 0,
                right: 0,
                top: 0,
                height: barBottomY,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: <Widget>[
                    for (var i = 0; i < values.length; i++)
                      Expanded(
                        child: Center(
                          child: _AnimatedBar(
                            key: ValueKey('dashboard_bar_$i'),
                            targetHeight: heights[i],
                            isPeak: i == peakIndex,
                            valueText: (i == peakIndex || values[i] <= 0)
                                ? ''
                                : values[i].round().toString(),
                            duration: reduceMotion
                                ? Duration.zero
                                : FaroMotion.bars,
                            reduceMotion: reduceMotion,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                height: _labelZone,
                child: Row(
                  children: <Widget>[
                    for (var i = 0; i < labels.length; i++)
                      Expanded(
                        child: Center(
                          child: _DayLabel(
                            label: labels[i],
                            active: i == activeIndex,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              if (empty)
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: _labelZone + 12,
                  child: Center(
                    child: Text(
                      emptyLabel,
                      style: FaroText.bodySm.copyWith(
                        color: FaroColors.muted,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              if (!empty && peakIndex >= 0)
                Positioned(
                  left: (colWidth * (peakIndex + 0.5) - 45).clamp(
                    0.0,
                    math.max(0.0, width - 90),
                  ),
                  top: math.max(0.0, barBottomY - heights[peakIndex] - 30),
                  width: 90,
                  child: Center(
                    child: TweenAnimationBuilder<double>(
                      key: ValueKey('faro_callout_$rangeKey'),
                      tween: Tween<double>(begin: 0, end: 1),
                      duration: reduceMotion
                          ? Duration.zero
                          : const Duration(milliseconds: 350),
                      curve: FaroMotion.barsCurve,
                      builder: (context, progress, child) {
                        return Opacity(
                          opacity: progress.clamp(0.0, 1.0),
                          child: Transform.scale(
                            scale: 0.8 + 0.2 * progress,
                            child: child,
                          ),
                        );
                      },
                      child: _DarkCallout(
                        text: faroFormatWholeBs(values[peakIndex]),
                      ),
                    ),
                  ),
                ),
              ...bubbles,
            ],
          );
        },
      ),
    );
  }

  Widget _bubble({
    required Key key,
    required String text,
    required Color background,
    required Color foreground,
    required double centerX,
    required double topY,
    required double plotWidth,
  }) {
    return Positioned(
      key: key,
      left: (centerX - 24).clamp(0.0, math.max(0.0, plotWidth - 48)),
      top: topY.clamp(0.0, _plotHeight - 18),
      width: 48,
      child: Center(
        child: Container(
          height: 16,
          padding: const EdgeInsets.symmetric(horizontal: 5),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: background,
            borderRadius: BorderRadius.circular(FaroRadii.full),
          ),
          child: Text(
            text,
            maxLines: 1,
            style: FaroText.labelXs.copyWith(
              fontSize: 8.5,
              height: 1,
              fontWeight: FontWeight.w800,
              color: foreground,
            ),
          ),
        ),
      ),
    );
  }
}

class _AnimatedBar extends StatefulWidget {
  const _AnimatedBar({
    super.key,
    required this.targetHeight,
    required this.isPeak,
    required this.valueText,
    required this.duration,
    required this.reduceMotion,
  });

  final double targetHeight;
  final bool isPeak;
  final String valueText;
  final Duration duration;
  final bool reduceMotion;

  @override
  State<_AnimatedBar> createState() => _AnimatedBarState();
}

class _AnimatedBarState extends State<_AnimatedBar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  double _from = 0;
  double _to = 0;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.duration);
    _to = widget.targetHeight;
    if (widget.reduceMotion) {
      _controller.duration = Duration.zero;
      _controller.value = 1;
      _from = _to;
    } else {
      _from = 0;
      _controller.forward();
    }
  }

  @override
  void didUpdateWidget(covariant _AnimatedBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.targetHeight != widget.targetHeight ||
        oldWidget.reduceMotion != widget.reduceMotion ||
        oldWidget.duration != widget.duration) {
      if (widget.reduceMotion) {
        _controller.duration = Duration.zero;
        _controller.value = 1;
        _from = widget.targetHeight;
        _to = widget.targetHeight;
      } else {
        final current = _from + (_to - _from) * _controller.value;
        _from = current;
        _to = widget.targetHeight;
        _controller.duration = widget.duration;
        _controller.forward(from: 0);
      }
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
      animation: _controller,
      builder: (context, child) {
        final progress = _controller.value;
        final height = widget.reduceMotion
            ? widget.targetHeight
            : _from + (_to - _from) * FaroMotion.barsCurve.transform(progress);
        if (height <= 0) {
          return const SizedBox(width: 26, height: 0);
        }
        final colors = widget.isPeak
            ? const <Color>[FaroColors.orangeHot, FaroColors.lavenderStreamDeep]
            : const <Color>[FaroColors.orange, FaroColors.lavenderStream];
        return SizedBox(
          width: 26,
          height: height,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(FaroRadii.full),
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: colors,
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Align(
                  alignment: Alignment.topCenter,
                  child: widget.valueText.isEmpty
                      ? const SizedBox.shrink()
                      : Text(
                          widget.valueText,
                          style: FaroText.labelXs.copyWith(
                            fontSize: 8.5,
                            height: 1,
                            fontWeight: FontWeight.w800,
                            color: FaroColors.paper,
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

class _DayLabel extends StatelessWidget {
  const _DayLabel({required this.label, required this.active});

  final String label;
  final bool active;

  @override
  Widget build(BuildContext context) {
    if (!active) {
      return Text(
        label,
        style: FaroText.labelXs.copyWith(
          fontSize: 9.5,
          height: 1,
          fontWeight: FontWeight.w700,
          color: FaroColors.muted,
        ),
      );
    }
    return Container(
      height: 16,
      padding: const EdgeInsets.symmetric(horizontal: 6),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: FaroColors.ink,
        borderRadius: BorderRadius.circular(FaroRadii.full),
      ),
      child: Text(
        label,
        style: FaroText.labelXs.copyWith(
          fontSize: 9.5,
          height: 1,
          fontWeight: FontWeight.w800,
          color: FaroColors.paper,
        ),
      ),
    );
  }
}

class _DarkCallout extends StatelessWidget {
  const _DarkCallout({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Column(
      key: const ValueKey('dashboard_callout'),
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Container(
          height: 20,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: FaroColors.ink,
            borderRadius: BorderRadius.circular(10),
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: FaroColors.ink.withValues(alpha: 0.45),
                blurRadius: 10,
                spreadRadius: -6,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Text(
            text,
            style: FaroText.bodyMd.copyWith(
              fontSize: 10.5,
              height: 1,
              fontWeight: FontWeight.w800,
              color: FaroColors.paper,
            ),
          ),
        ),
        Transform.translate(
          offset: const Offset(0, -3),
          child: Transform.rotate(
            angle: math.pi / 4,
            child: Container(width: 7, height: 7, color: FaroColors.ink),
          ),
        ),
      ],
    );
  }
}

class _ChartGuidesPainter extends CustomPainter {
  const _ChartGuidesPainter({required this.empty, required this.baselineY});

  final bool empty;
  final double baselineY;

  void _dashedLine(Canvas canvas, double y, double width) {
    final paint = Paint()
      ..color = FaroColors.hairline
      ..strokeWidth = 1;
    for (var x = 0.0; x < width; x += 9) {
      canvas.drawLine(Offset(x, y), Offset(math.min(x + 4, width), y), paint);
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (empty) {
      _dashedLine(canvas, baselineY, size.width);
      return;
    }
    _dashedLine(canvas, 28, size.width);
    _dashedLine(canvas, 56, size.width);
    _dashedLine(canvas, 84, size.width);
  }

  @override
  bool shouldRepaint(covariant _ChartGuidesPainter oldDelegate) {
    return oldDelegate.empty != empty || oldDelegate.baselineY != baselineY;
  }
}

class _RoseLinePainter extends CustomPainter {
  const _RoseLinePainter({required this.points, required this.progress});

  final List<Offset> points;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.length < 2 || progress <= 0) return;

    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (var i = 1; i < points.length; i++) {
      path.lineTo(points[i].dx, points[i].dy);
    }

    final linePaint = Paint()
      ..color = FaroColors.rose
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final metrics = path.computeMetrics().first;
    final drawLength = metrics.length * progress.clamp(0.0, 1.0);
    if (drawLength > 0) {
      canvas.drawPath(metrics.extractPath(0, drawLength), linePaint);
    }

    final dotFill = Paint()
      ..color = FaroColors.paper
      ..style = PaintingStyle.fill;
    final dotStroke = Paint()
      ..color = FaroColors.rose
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5;

    for (var i = 0; i < points.length; i++) {
      final pointProgress = i / (points.length - 1);
      if (progress < pointProgress) continue;
      canvas.drawCircle(points[i], 4.2, dotFill);
      canvas.drawCircle(points[i], 4.2, dotStroke);
    }
  }

  @override
  bool shouldRepaint(covariant _RoseLinePainter oldDelegate) {
    return oldDelegate.points != points || oldDelegate.progress != progress;
  }
}

class _CashCardLegend extends StatelessWidget {
  const _CashCardLegend({required this.cashShare, required this.cardShare});

  final double cashShare;
  final double cardShare;

  @override
  Widget build(BuildContext context) {
    final cash = cashShare.clamp(0.0, 1.0);
    final card = cardShare.clamp(0.0, 1.0);
    final hasSplit = cash > 0 || card > 0;
    final labelStyle = FaroText.bodySm.copyWith(
      fontSize: 9.5,
      fontWeight: FontWeight.w700,
      color: FaroColors.muted,
    );
    return Row(
      children: <Widget>[
        SizedBox(
          width: 46,
          height: 8,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(FaroRadii.full),
            child: Container(
              color: FaroColors.paperPill,
              child: hasSplit
                  ? Row(
                      children: <Widget>[
                        if (cash > 0)
                          Expanded(
                            flex: math.max(1, (cash * 1000).round()),
                            child: const ColoredBox(color: FaroColors.mint),
                          ),
                        if (cash > 0 && card > 0) const SizedBox(width: 1.5),
                        if (card > 0)
                          Expanded(
                            flex: math.max(1, (card * 1000).round()),
                            child: const ColoredBox(color: FaroColors.lavender),
                          ),
                      ],
                    )
                  : null,
            ),
          ),
        ),
        const SizedBox(width: 6),
        Text('Efectivo ${(cash * 100).round()}%', style: labelStyle),
        const SizedBox(width: 4),
        Text(
          '·',
          style: labelStyle.copyWith(
            color: FaroColors.muted.withValues(alpha: 0.5),
          ),
        ),
        const SizedBox(width: 4),
        Text('Tarjeta ${(card * 100).round()}%', style: labelStyle),
      ],
    );
  }
}
