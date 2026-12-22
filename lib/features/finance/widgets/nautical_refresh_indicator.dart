import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:vessel_app/shared/ui/faro_tokens.dart';

/// Faro Pastel pull-to-refresh: al arrastrar con resistencia .5 aparece una
/// brújula que gira (1.2 s) y, al soltar, el contenido hace snap con
/// `FaroMotion.sheet`. Respeta `MediaQuery.disableAnimations`.
///
/// El scroll hijo debe usar `BouncingScrollPhysics` (o equivalente) para que
/// el gesto de overscroll sea detectado.
class NauticalRefreshIndicator extends StatefulWidget {
  final Widget child;
  final Future<void> Function() onRefresh;

  const NauticalRefreshIndicator({
    super.key,
    required this.child,
    required this.onRefresh,
  });

  @override
  State<NauticalRefreshIndicator> createState() =>
      _NauticalRefreshIndicatorState();
}

class _NauticalRefreshIndicatorState extends State<NauticalRefreshIndicator>
    with SingleTickerProviderStateMixin {
  double _pullDistance = 0;
  bool _isRefreshing = false;
  bool _reduceMotion = false;
  late final AnimationController _spinController;

  static const double _threshold = 80.0;
  static const double _resistance = 0.5;
  static const double _size = 46.0;

  @override
  void initState() {
    super.initState();
    _spinController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (reduce == _reduceMotion) return;
    _reduceMotion = reduce;
    if (_reduceMotion) {
      _spinController.stop();
      _spinController.value = 0;
    } else if (_isRefreshing) {
      _spinController.repeat();
    }
  }

  @override
  void dispose() {
    _spinController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final showIndicator = _pullDistance > 0 || _isRefreshing;
    final snapDuration = _reduceMotion ? Duration.zero : FaroMotion.sheet;
    final progress =
        (_pullDistance / _threshold).clamp(0.0, 1.0).toDouble();

    return NotificationListener<ScrollNotification>(
      onNotification: _onScrollNotification,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.topCenter,
        children: <Widget>[
          AnimatedContainer(
            duration: snapDuration,
            curve: FaroMotion.sheetCurve,
            padding: EdgeInsets.only(
              top: showIndicator ? _size + 12 : 0,
            ),
            child: widget.child,
          ),
          AnimatedPositioned(
            duration: snapDuration,
            curve: FaroMotion.sheetCurve,
            top: showIndicator ? 4 : -_size,
            child: Semantics(
              label: _isRefreshing ? 'Actualizando' : 'Deslizá para actualizar',
              container: true,
              child: Opacity(
                opacity: _isRefreshing ? 1.0 : progress.clamp(0.0, 1.0),
                child: _buildCompass(progress),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCompass(double progress) {
    final rotation = _isRefreshing
        ? (_reduceMotion ? 0.0 : _spinController.value * 2 * math.pi)
        : progress * 2 * math.pi;

    return Container(
      width: _size,
      height: _size,
      decoration: BoxDecoration(
        color: FaroColors.paper,
        shape: BoxShape.circle,
        border: Border.all(color: FaroColors.hairline),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: FaroColors.lavenderDeep.withValues(alpha: 0.24),
            blurRadius: 12,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Transform.rotate(
        angle: rotation,
        child: const Icon(
          Icons.explore_rounded,
          size: 25,
          color: FaroColors.lavenderDeep,
        ),
      ),
    );
  }

  bool _onScrollNotification(ScrollNotification notification) {
    if (_isRefreshing) return false;

    if (notification is ScrollUpdateNotification) {
      // Solo el arrastre del usuario mueve la brújula; el rebote mecánico no
      // debe borrar la distancia acumulada antes del snap.
      if (notification.dragDetails == null) return false;
      final metrics = notification.metrics;
      if (metrics.pixels < metrics.minScrollExtent) {
        final overscroll = metrics.minScrollExtent - metrics.pixels;
        _pullDistance = (overscroll * _resistance).clamp(0.0, _threshold * 1.5);
      } else {
        _pullDistance = 0;
      }
      if (mounted) setState(() {});
    }

    if (notification is ScrollEndNotification) {
      if (_pullDistance >= _threshold) {
        _startRefresh();
      } else if (_pullDistance != 0) {
        setState(() => _pullDistance = 0);
      }
    }

    return false;
  }

  Future<void> _startRefresh() async {
    setState(() => _isRefreshing = true);
    if (!_reduceMotion) {
      _spinController.repeat();
    }

    try {
      await widget.onRefresh();
    } finally {
      _spinController.stop();
      _spinController.reset();
      if (mounted) {
        setState(() {
          _isRefreshing = false;
          _pullDistance = 0;
        });
      }
    }
  }
}
