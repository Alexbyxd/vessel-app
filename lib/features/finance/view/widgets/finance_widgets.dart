import 'package:flutter/material.dart';
import 'package:vessel_app/database/database.dart';
import 'package:vessel_app/shared/ui/faro_tokens.dart';
import 'package:vessel_app/features/finance/view/widgets/faro_finance_primitives.dart'
    as primitives;

/// Formats a bolivar amount using es-ES grouping: `Bs. 2.140,50`.
String financeFormatBs(double value, {int decimals = 2}) {
  if (decimals == 2) return primitives.financeFormatBs(value);
  final negative = value < 0;
  final fixed = value.abs().toStringAsFixed(decimals);
  final parts = fixed.split('.');
  final intPart = parts[0];
  final grouped = StringBuffer();
  for (var i = 0; i < intPart.length; i++) {
    if (i > 0 && (intPart.length - i) % 3 == 0) {
      grouped.write('.');
    }
    grouped.write(intPart[i]);
  }
  final decimalPart = decimals > 0 && parts.length > 1 ? ',${parts[1]}' : '';
  return '${negative ? '-' : ''}Bs. $grouped$decimalPart';
}

String financeSignedBs(double amount, {required bool isExpense}) {
  return primitives.financeFormatSigned(amount, isExpense: isExpense);
}

String financeEyebrowDate(DateTime date) {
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

String financeTransactionTime(DateTime dt) {
  return '${dt.hour.toString().padLeft(2, '0')}:'
      '${dt.minute.toString().padLeft(2, '0')}';
}

/// Enriched movement row (Faro Pastel) over `FaroFinanceMovementRow`.
class FinanceMovementRow extends StatelessWidget {
  const FinanceMovementRow({
    super.key,
    required this.transaction,
    required this.category,
    required this.shareOfDay,
    required this.onTap,
  });

  final Transaction transaction;
  final Category category;
  final double shareOfDay;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return primitives.FaroFinanceMovementRow(
      transaction: transaction,
      category: category,
      dayShare: shareOfDay,
      onTap: onTap,
    );
  }
}


/// FadeThrough secuencial Faro: el contenido saliente se desvanece en el
/// primer 35 % y el entrante aparece con fade + escala leve en el 65 %
/// restante. Con `disableAnimations` (duration [Duration.zero]) cambia directo.
class FaroFadeThrough extends StatefulWidget {
  const FaroFadeThrough({
    super.key,
    required this.child,
    this.duration = FaroMotion.state,
  });

  final Widget child;
  final Duration duration;

  @override
  State<FaroFadeThrough> createState() => _FaroFadeThroughState();
}

class _FaroFadeThroughState extends State<FaroFadeThrough>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late Widget _current;
  Widget? _previous;
  bool _switching = false;

  @override
  void initState() {
    super.initState();
    _current = widget.child;
    _controller = AnimationController(vsync: this, duration: widget.duration)
      ..value = 1
      ..addStatusListener((status) {
        if (status == AnimationStatus.completed && _switching && mounted) {
          setState(() {
            _previous = null;
            _switching = false;
          });
        }
      });
  }

  @override
  void didUpdateWidget(covariant FaroFadeThrough oldWidget) {
    super.didUpdateWidget(oldWidget);
    _controller.duration = widget.duration;
    if (widget.child.key == oldWidget.child.key) {
      _current = widget.child;
      return;
    }
    if (widget.duration == Duration.zero) {
      _controller.stop();
      _controller.value = 1;
      _current = widget.child;
      _previous = null;
      _switching = false;
      return;
    }
    _previous = _current;
    _current = widget.child;
    _switching = true;
    _controller.forward(from: 0);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_switching || _previous == null) return _current;
    final outCurve = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.0, 0.35, curve: FaroMotion.ease),
    );
    final inCurve = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.35, 1.0, curve: FaroMotion.ease),
    );
    return Stack(
      alignment: Alignment.topCenter,
      children: <Widget>[
        IgnorePointer(
          child: FadeTransition(
            opacity: Tween<double>(begin: 1, end: 0).animate(outCurve),
            child: _previous,
          ),
        ),
        FadeTransition(
          opacity: Tween<double>(begin: 0, end: 1).animate(inCurve),
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.92, end: 1).animate(inCurve),
            child: _current,
          ),
        ),
      ],
    );
  }
}
