import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:vessel_app/database/database.dart';
import 'package:vessel_app/features/dashboard/view/widgets/faro_ui.dart';
import 'package:vessel_app/shared/ui/faro_tokens.dart';
import 'package:vessel_app/shared/utils/ming_cute_icons_map.dart';

// -----------------------------------------------------------------------------
// Finance copy / date / formatting helpers (Faro tokens only)
// -----------------------------------------------------------------------------

String faroFinanceGreeting(DateTime now) {
  if (now.hour < 12) return 'Buen día,';
  if (now.hour < 18) return 'Buenas tardes,';
  return 'Buenas noches,';
}

String faroFinanceEyebrow(DateTime date) {
  const weekdays = <String>[
    'LUNES',
    'MARTES',
    'MIÉRCOLES',
    'JUEVES',
    'VIERNES',
    'SÁBADO',
    'DOMINGO',
  ];
  const months = <String>[
    'ENERO',
    'FEBRERO',
    'MARZO',
    'ABRIL',
    'MAYO',
    'JUNIO',
    'JULIO',
    'AGOSTO',
    'SEPTIEMBRE',
    'OCTUBRE',
    'NOVIEMBRE',
    'DICIEMBRE',
  ];
  return '${weekdays[date.weekday - 1]} · ${date.day} DE ${months[date.month - 1]}';
}

const List<String> _monthsLower = <String>[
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

const List<String> _monthsShort = <String>[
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

String faroFinanceLongDate(DateTime date, {bool includeYear = false}) {
  final base = '${date.day} de ${_monthsLower[date.month - 1]}';
  return includeYear ? '$base de ${date.year}' : base;
}

String faroFinanceShortMonth(int month) => _monthsShort[month - 1];

String faroFinanceDayHeader(DateTime day, DateTime reference) {
  final today = DateTime(reference.year, reference.month, reference.day);
  final target = DateTime(day.year, day.month, day.day);
  if (target == today) return 'Hoy';
  if (target == today.subtract(const Duration(days: 1))) return 'Ayer';
  return '${target.day} de ${_monthsShort[target.month - 1]}, ${target.year}';
}

int faroFinanceDaysLeftInMonth(DateTime now) {
  final lastDay = DateTime(now.year, now.month + 1, 0).day;
  return math.max(0, lastDay - now.day);
}

String faroFinancePercent(double value, {int decimals = 0}) {
  return value.toStringAsFixed(decimals).replaceAll('.', ',');
}

String faroFinanceSignedPercent(double value, {int decimals = 1}) {
  final sign = value >= 0 ? '+' : '−';
  return '$sign${faroFinancePercent(value.abs(), decimals: decimals)}';
}

String faroFinanceTime(DateTime date) {
  final hour = date.hour.toString().padLeft(2, '0');
  final minute = date.minute.toString().padLeft(2, '0');
  return '$hour:$minute';
}

/// Compact editable number without trailing `.00` for quick amount chips.
String faroFinanceInputNumber(double value) {
  if (value == value.roundToDouble()) return value.round().toString();
  return value.toStringAsFixed(2);
}

String _normalizeLabel(String? value) {
  if (value == null) return '';
  return value
      .trim()
      .toLowerCase()
      .replaceAll('á', 'a')
      .replaceAll('é', 'e')
      .replaceAll('í', 'i')
      .replaceAll('ó', 'o')
      .replaceAll('ú', 'u');
}

IconData faroFinanceIconFor(Category? category) {
  final icon = category?.icon;
  if (icon != null && mingCuteIconsMap.containsKey(icon)) {
    return mingCuteIconsMap[icon]!;
  }
  final key = _normalizeLabel(icon);
  if (key.contains('food') || key.contains('cookie')) {
    return Icons.restaurant_rounded;
  }
  if (key.contains('transport') || key.contains('car') || key.contains('bus')) {
    return Icons.directions_bus_rounded;
  }
  if (key.contains('game') || key.contains('entertainment')) {
    return Icons.celebration_rounded;
  }
  if (key.contains('flash') || key.contains('utilities')) {
    return Icons.bolt_rounded;
  }
  if (key.contains('heart') || key.contains('health')) {
    return Icons.favorite_rounded;
  }
  if (key.contains('book') || key.contains('study')) {
    return Icons.menu_book_rounded;
  }
  if (key.contains('salary') || key.contains('freelance')) {
    return Icons.payments_rounded;
  }
  if (key.contains('card') || key.contains('bank')) {
    return Icons.credit_card_rounded;
  }
  switch (_normalizeLabel(category?.name)) {
    case 'comida':
      return Icons.restaurant_rounded;
    case 'transporte':
      return Icons.directions_bus_rounded;
    case 'salidas':
      return Icons.local_cafe_rounded;
    case 'estudio':
      return Icons.menu_book_rounded;
    case 'salud':
      return Icons.favorite_rounded;
    case 'salario':
      return Icons.payments_rounded;
    default:
      return Icons.sell_rounded;
  }
}

Category faroFinanceCategoryOrFallback(
  Map<int, Category> byId,
  Transaction tx,
) {
  return byId[tx.categoryId] ??
      Category(id: tx.categoryId, name: 'Sin categoría', type: tx.type);
}

// -----------------------------------------------------------------------------
// Buttons, fields, chips and rings
// -----------------------------------------------------------------------------

enum FaroFinanceButtonVariant { solid, tonal, ghost, outlined, danger, softLavender }

class FaroFinanceButton extends StatelessWidget {
  const FaroFinanceButton({
    super.key,
    required this.label,
    this.icon,
    this.onPressed,
    this.variant = FaroFinanceButtonVariant.solid,
    this.expand = true,
    this.semanticLabel,
    this.enabled = true,
    this.height = 46,
  });

  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final FaroFinanceButtonVariant variant;
  final bool expand;
  final String? semanticLabel;
  final bool enabled;
  final double height;

  @override
  Widget build(BuildContext context) {
    late final Color background;
    late final Color foreground;
    Color? border;
    switch (variant) {
      case FaroFinanceButtonVariant.solid:
        background = FaroColors.ink;
        foreground = FaroColors.paper;
        border = null;
        break;
      case FaroFinanceButtonVariant.tonal:
        background = FaroColors.lavender;
        foreground = FaroColors.purpleInk;
        border = null;
        break;
      case FaroFinanceButtonVariant.softLavender:
        background = FaroColors.lavenderDeep;
        foreground = FaroColors.paper;
        border = null;
        break;
      case FaroFinanceButtonVariant.ghost:
        background = FaroColors.paper;
        foreground = FaroColors.ink;
        border = FaroColors.hairline;
        break;
      case FaroFinanceButtonVariant.outlined:
        background = Colors.transparent;
        foreground = FaroColors.ink;
        border = FaroColors.ink.withValues(alpha: 0.28);
        break;
      case FaroFinanceButtonVariant.danger:
        background = FaroColors.pinkInk;
        foreground = FaroColors.paper;
        border = null;
        break;
    }

    final button = FaroPressable(
      onTap: enabled ? (onPressed ?? () {}) : () {},
      semanticLabel: semanticLabel ?? label,
      scale: 0.96,
      child: Opacity(
        opacity: enabled ? 1 : 0.55,
        child: Container(
          height: height,
          constraints: const BoxConstraints(minHeight: 44, minWidth: 44),
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: background,
            borderRadius: BorderRadius.circular(FaroRadii.full),
            border: border == null ? null : Border.all(color: border),
          ),
          child: Row(
            mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              if (icon != null) ...<Widget>[
                Icon(icon, size: 17, color: foreground),
                const SizedBox(width: 6),
              ],
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: FaroText.bodyMd.copyWith(
                    color: foreground,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    return expand ? SizedBox(width: double.infinity, child: button) : button;
  }
}

class FaroFinanceTextField extends StatefulWidget {
  const FaroFinanceTextField({
    super.key,
    this.controller,
    this.label,
    this.hint,
    this.prefixText,
    this.keyboardType,
    this.onChanged,
    this.errorText,
    this.semanticLabel,
    this.maxLines = 1,
    this.enabled = true,
  });

  final TextEditingController? controller;
  final String? label;
  final String? hint;
  final String? prefixText;
  final TextInputType? keyboardType;
  final ValueChanged<String>? onChanged;
  final String? errorText;
  final String? semanticLabel;
  final int maxLines;
  final bool enabled;

  @override
  State<FaroFinanceTextField> createState() => _FaroFinanceTextFieldState();
}

class _FaroFinanceTextFieldState extends State<FaroFinanceTextField> {
  late final FocusNode _focusNode;
  bool _focused = false;

  @override
  void initState() {
    super.initState();
    _focusNode = FocusNode()..addListener(_onFocus);
  }

  void _onFocus() {
    if (!mounted) return;
    setState(() => _focused = _focusNode.hasFocus);
  }

  @override
  void dispose() {
    _focusNode
      ..removeListener(_onFocus)
      ..dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final hasError = widget.errorText != null;
    final borderColor = hasError
        ? FaroColors.pinkInk
        : (_focused ? FaroColors.ink : FaroColors.hairline);
    final borderWidth = hasError || _focused ? 1.5 : 1.0;
    final hasPrefix =
        widget.prefixText != null && widget.prefixText!.isNotEmpty;

    Widget field = TextField(
      controller: widget.controller,
      focusNode: _focusNode,
      keyboardType: widget.keyboardType,
      onChanged: widget.onChanged,
      enabled: widget.enabled,
      maxLines: widget.maxLines,
      style: FaroText.bodyMd.copyWith(
        fontSize: 14,
        height: 18 / 14,
        fontWeight: FontWeight.w700,
        color: FaroColors.ink,
      ),
      decoration: InputDecoration(
        hintText: widget.hint,
        hintStyle: FaroText.bodyMd.copyWith(
          fontSize: 13,
          color: FaroColors.ink.withValues(alpha: 0.45),
        ),
        border: InputBorder.none,
        enabledBorder: InputBorder.none,
        focusedBorder: InputBorder.none,
        disabledBorder: InputBorder.none,
        errorBorder: InputBorder.none,
        focusedErrorBorder: InputBorder.none,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(vertical: 13),
        counterText: '',
      ),
    );
    if (widget.semanticLabel != null) {
      field = Semantics(label: widget.semanticLabel, child: field);
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        if (widget.label != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 6, left: 2),
            child: Text(
              widget.label!,
              style: FaroText.bodySm.copyWith(
                fontSize: 11.5,
                fontWeight: FontWeight.w800,
                color: FaroColors.ink.withValues(alpha: 0.72),
              ),
            ),
          ),
        Container(
          constraints: const BoxConstraints(minHeight: 48),
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: FaroColors.paper,
            borderRadius: BorderRadius.circular(FaroRadii.lg),
            border: Border.all(color: borderColor, width: borderWidth),
          ),
          child: Row(
            crossAxisAlignment: widget.maxLines > 1
                ? CrossAxisAlignment.start
                : CrossAxisAlignment.center,
            children: <Widget>[
              if (hasPrefix) ...<Widget>[
                Padding(
                  padding: EdgeInsets.only(top: widget.maxLines > 1 ? 13 : 0),
                  child: Text(
                    widget.prefixText!,
                    style: FaroText.bodyMd.copyWith(
                      fontWeight: FontWeight.w900,
                      color: FaroColors.ink.withValues(alpha: 0.72),
                    ),
                  ),
                ),
                const SizedBox(width: 6),
              ],
              Expanded(child: field),
            ],
          ),
        ),
        if (hasError)
          Padding(
            padding: const EdgeInsets.only(top: 6, left: 4),
            child: Semantics(
              liveRegion: true,
              child: Text(
                widget.errorText!,
                style: FaroText.bodySm.copyWith(
                  color: FaroColors.pinkInk,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class FaroFinanceSegmentOption {
  const FaroFinanceSegmentOption({
    required this.value,
    required this.label,
    required this.icon,
  });

  final String value;
  final String label;
  final IconData icon;
}

class FaroFinanceSegmented extends StatelessWidget {
  const FaroFinanceSegmented({
    super.key,
    required this.selected,
    required this.onChanged,
    required this.options,
    this.semanticLabel,
    this.keyPrefix,
  });

  final String selected;
  final ValueChanged<String> onChanged;
  final List<FaroFinanceSegmentOption> options;
  final String? semanticLabel;
  final String? keyPrefix;

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    return Semantics(
      container: true,
      label: semanticLabel,
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: FaroColors.surfaceContainer,
          borderRadius: BorderRadius.circular(FaroRadii.full),
          border: Border.all(color: FaroColors.hairline),
        ),
        child: Row(
          children: options.map((option) {
            final isSelected = option.value == selected;
            final item = FaroPressable(
              key: keyPrefix == null
                  ? null
                  : ValueKey<String>('${keyPrefix}_${option.value}'),
              onTap: () => onChanged(option.value),
              semanticLabel: option.label,
              selected: isSelected,
              scale: 0.96,
              child: AnimatedContainer(
                duration: reduce ? Duration.zero : FaroMotion.state,
                curve: FaroMotion.ease,
                height: 44,
                padding: const EdgeInsets.symmetric(horizontal: 10),
                decoration: BoxDecoration(
                  color: isSelected ? FaroColors.ink : Colors.transparent,
                  borderRadius: BorderRadius.circular(FaroRadii.full),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    Icon(
                      option.icon,
                      size: 16,
                      color: isSelected ? FaroColors.paper : FaroColors.ink,
                    ),
                    const SizedBox(width: 5),
                    Flexible(
                      child: Text(
                        option.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: FaroText.bodyMd.copyWith(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                          color: isSelected
                              ? FaroColors.paper
                              : FaroColors.ink,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
            return Expanded(child: item);
          }).toList(),
        ),
      ),
    );
  }
}

class FaroFinanceAmountChip extends StatelessWidget {
  const FaroFinanceAmountChip({
    super.key,
    required this.label,
    required this.onTap,
    this.selected = false,
    this.semanticLabel,
  });

  final String label;
  final VoidCallback onTap;
  final bool selected;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    return FaroPressable(
      onTap: onTap,
      semanticLabel: semanticLabel ?? label,
      scale: 0.96,
      selected: selected,
      child: AnimatedContainer(
        duration: reduce ? Duration.zero : FaroMotion.state,
        curve: FaroMotion.ease,
        height: 44,
        constraints: const BoxConstraints(minHeight: 44, minWidth: 44),
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: selected ? FaroColors.lavender : FaroColors.paperWarm,
          borderRadius: BorderRadius.circular(FaroRadii.full),
          border: Border.all(
            color: selected ? FaroColors.lavenderDeep : FaroColors.hairline,
          ),
        ),
        child: Text(
          label,
          style: FaroText.bodyMd.copyWith(
            fontSize: 11.5,
            fontWeight: FontWeight.w800,
            color: FaroColors.ink,
          ),
        ),
      ),
    );
  }
}

class FaroFinanceRing extends StatelessWidget {
  const FaroFinanceRing({
    super.key,
    required this.value,
    this.size = 64,
    this.strokeWidth = 6.5,
    this.color = FaroColors.mintDeep,
    this.trackColor = FaroColors.surfaceContainer,
    this.child,
    this.semanticLabel,
  });

  final double value;
  final double size;
  final double strokeWidth;
  final Color color;
  final Color trackColor;
  final Widget? child;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final target = value.clamp(0.0, 1.0).toDouble();
    return Semantics(
      container: true,
      label: semanticLabel,
      child: SizedBox(
        width: size,
        height: size,
        child: TweenAnimationBuilder<double>(
          tween: Tween<double>(begin: reduce ? target : 0, end: target),
          duration: reduce ? Duration.zero : FaroMotion.ring,
          curve: FaroMotion.barsCurve,
          builder: (context, animated, _) {
            return CustomPaint(
              painter: _FaroFinanceRingPainter(
                progress: animated.clamp(0.0, 1.0).toDouble(),
                color: color,
                trackColor: trackColor,
                strokeWidth: strokeWidth,
              ),
              child: Center(
                child: child == null ? null : ExcludeSemantics(child: child!),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _FaroFinanceRingPainter extends CustomPainter {
  const _FaroFinanceRingPainter({
    required this.progress,
    required this.color,
    required this.trackColor,
    required this.strokeWidth,
  });

  final double progress;
  final Color color;
  final Color trackColor;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = (size.shortestSide - strokeWidth) / 2;
    final track = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    canvas.drawCircle(center, radius, track);
    if (progress <= 0) return;
    final rect = Rect.fromCircle(center: center, radius: radius);
    final arc = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      rect,
      -math.pi / 2,
      math.pi * 2 * progress.clamp(0.0, 1.0),
      false,
      arc,
    );
  }

  @override
  bool shouldRepaint(covariant _FaroFinanceRingPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.color != color ||
        oldDelegate.trackColor != trackColor ||
        oldDelegate.strokeWidth != strokeWidth;
  }
}

/// Faint vertical bar matching the financial motion recipe (bars + stagger).
class FaroFinanceGrowBar extends StatefulWidget {
  const FaroFinanceGrowBar({
    super.key,
    required this.fraction,
    required this.color,
    this.trackColor = FaroColors.surfaceContainerHighest,
    this.height = 6,
    this.index = 0,
    this.staggerMilliseconds = 60,
    this.radius,
  });

  final double fraction;
  final Color color;
  final Color trackColor;
  final double height;
  final int index;
  final int staggerMilliseconds;
  final double? radius;

  @override
  State<FaroFinanceGrowBar> createState() => _FaroFinanceGrowBarState();
}

class _FaroFinanceGrowBarState extends State<FaroFinanceGrowBar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    final total = FaroMotion.bars.inMilliseconds +
        widget.staggerMilliseconds * widget.index;
    _controller = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: total),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (_reduceMotion != reduce) {
      _reduceMotion = reduce;
      if (reduce) {
        _controller.value = 1;
      } else {
        _controller.forward(from: 0);
      }
    } else if (!reduce && !_controller.isAnimating && _controller.value == 0) {
      _controller.forward(from: 0);
    }
  }

  @override
  void didUpdateWidget(covariant FaroFinanceGrowBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.fraction != widget.fraction ||
        oldWidget.index != widget.index) {
      if (_reduceMotion) {
        _controller.value = 1;
      } else {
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
    final radius = widget.radius ?? widget.height / 2;
    final bar = ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: SizedBox(
        height: widget.height,
        child: ColoredBox(
          color: widget.trackColor,
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, child) {
              final total = FaroMotion.bars.inMilliseconds +
                  widget.staggerMilliseconds * widget.index;
              final delay =
                  widget.staggerMilliseconds * widget.index / total;
              final span = FaroMotion.bars.inMilliseconds / total;
              final t = _reduceMotion
                  ? 1.0
                  : ((_controller.value - delay) / span).clamp(0.0, 1.0);
              final curved = FaroMotion.barsCurve.transform(t);
              final factor =
                  (widget.fraction.clamp(0.0, 1.0) * curved).clamp(0.0, 1.0);
              return Align(
                alignment: Alignment.centerLeft,
                child: FractionallySizedBox(
                  widthFactor: factor,
                  heightFactor: 1,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: widget.color,
                      borderRadius: BorderRadius.circular(radius),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
    return bar;
  }
}

// -----------------------------------------------------------------------------
// Faro modal sheet shell + snackbar
// -----------------------------------------------------------------------------

Future<T?> showFaroFinanceSheet<T>(
  BuildContext context, {
  required String title,
  String? subtitle,
  String? eyebrow,
  IconData? leadingIcon,
  required WidgetBuilder builder,
  Key? sheetKey,
}) {
  final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
  return showModalBottomSheet<T>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    elevation: 0,
    barrierColor: FaroColors.ink.withValues(alpha: 0.42),
    sheetAnimationStyle: AnimationStyle(
      duration: reduce ? Duration.zero : FaroMotion.sheet,
      reverseDuration:
          reduce ? Duration.zero : const Duration(milliseconds: 260),
    ),
    builder: (sheetContext) {
      final media = MediaQuery.of(sheetContext);
      final topRadius = BorderRadius.circular(34);
      return Padding(
        padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: media.size.height * 0.9),
          child: Semantics(
            container: true,
            explicitChildNodes: true,
            scopesRoute: true,
            namesRoute: true,
            label: title,
            child: Container(
              key: sheetKey ?? const ValueKey('finance_sheet'),
              decoration: BoxDecoration(
                color: FaroColors.surface,
                borderRadius: BorderRadius.vertical(top: Radius.circular(34)),
                boxShadow: FaroShadows.card,
              ),
              child: ClipRRect(
                borderRadius: topRadius,
                child: SafeArea(
                  top: false,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      const SizedBox(height: 10),
                      Container(
                        width: 44,
                        height: 4,
                        decoration: BoxDecoration(
                          color: FaroColors.ink.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(FaroRadii.full),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 10, 8, 8),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: <Widget>[
                            if (leadingIcon != null) ...<Widget>[
                              Container(
                                width: 38,
                                height: 38,
                                decoration: BoxDecoration(
                                  color: FaroColors.lavender,
                                  borderRadius:
                                      BorderRadius.circular(FaroRadii.sm),
                                ),
                                child: Icon(
                                  leadingIcon,
                                  size: 20,
                                  color: FaroColors.purpleInk,
                                ),
                              ),
                              const SizedBox(width: 10),
                            ],
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: <Widget>[
                                  if (eyebrow != null)
                                    Padding(
                                      padding: const EdgeInsets.only(bottom: 2),
                                      child: Text(
                                        eyebrow.toUpperCase(),
                                        style: FaroText.microLabel.copyWith(
                                          fontSize: 9,
                                          color: FaroColors.ink
                                              .withValues(alpha: 0.62),
                                        ),
                                      ),
                                    ),
                                  Text(
                                    title,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: FaroText.titleScreen.copyWith(
                                      color: FaroColors.ink,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                  if (subtitle != null)
                                    Padding(
                                      padding: const EdgeInsets.only(top: 3),
                                      child: Text(
                                        subtitle,
                                        style: FaroText.bodySm.copyWith(
                                          color: FaroColors.ink
                                              .withValues(alpha: 0.72),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            FaroPressable(
                              key: const ValueKey('finance_sheet_close'),
                              onTap: () => Navigator.of(sheetContext).pop(),
                              semanticLabel: 'Cerrar',
                              scale: 0.96,
                              child: SizedBox(
                                width: 44,
                                height: 44,
                                child: Center(
                                  child: Container(
                                    width: 34,
                                    height: 34,
                                    decoration: BoxDecoration(
                                      color: FaroColors.surfaceContainer,
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(
                                      Icons.close_rounded,
                                      size: 18,
                                      color: FaroColors.ink,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Flexible(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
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
      );
    },
  );
}

void faroFinanceSnack(
  BuildContext context,
  String message, {
  bool error = false,
}) {
  final messenger = ScaffoldMessenger.maybeOf(context);
  if (messenger == null) return;
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: error ? FaroColors.pinkInk : FaroColors.ink,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(FaroRadii.md),
        ),
        content: Text(
          message,
          style: FaroText.bodyMd.copyWith(
            color: FaroColors.paper,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
}

/// Small painter used by the Faro doodles (smiley avatar, beam stars).
void paintFaroSpark(Canvas canvas, Offset center, double radius, Color color) {
  final paint = Paint()..color = color;
  final path = Path();
  for (var i = 0; i < 8; i++) {
    final angle = -math.pi / 2 + i * math.pi / 4;
    final r = i.isEven ? radius : radius * 0.38;
    final point = center + Offset(math.cos(angle) * r, math.sin(angle) * r);
    if (i == 0) {
      path.moveTo(point.dx, point.dy);
    } else {
      path.lineTo(point.dx, point.dy);
    }
  }
  path.close();
  canvas.drawPath(path, paint);
}

/// Tiny decorative glow used on the hero card.
void paintFaroSoftGlow(Canvas canvas, Offset center, double radius, Color color) {
  final rect = Rect.fromCircle(center: center, radius: radius);
  final paint = Paint()
    ..shader = ui.Gradient.radial(
      center,
      radius,
      <Color>[color, color.withValues(alpha: 0)],
    );
  canvas.drawRect(rect, paint);
}
