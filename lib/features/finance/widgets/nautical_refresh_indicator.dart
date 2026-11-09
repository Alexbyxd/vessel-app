import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:ming_cute_icons/ming_cute_icons.dart';

/// A nautical-themed pull-to-refresh indicator that shows a rotating compass.
///
/// The child scrollable MUST use [BouncingScrollPhysics] or equivalent
/// overscroll-enabled physics so the pull gesture is detected.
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
  late AnimationController _spinController;

  static const double _threshold = 80.0;
  static const double _size = 46.0;

  @override
  void initState() {
    super.initState();
    _spinController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );
  }

  @override
  void dispose() {
    _spinController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final showIndicator = _pullDistance > 0 || _isRefreshing;

    return NotificationListener<ScrollNotification>(
      onNotification: _onScrollNotification,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.topCenter,
        children: [
          // Push content down when indicator is visible
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: EdgeInsets.only(
              top: showIndicator ? _size + 12 : 0,
            ),
            child: widget.child,
          ),
          // Compass indicator
          AnimatedPositioned(
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOutCubic,
            top: showIndicator ? 0 : -_size,
            child: _buildCompass(),
          ),
        ],
      ),
    );
  }

  Widget _buildCompass() {
    final progress = (_pullDistance / _threshold).clamp(0.0, 1.0);
    final rotation = _isRefreshing
        ? _spinController.value * 2 * math.pi
        : progress * 2 * math.pi;

    return Opacity(
      opacity: _isRefreshing ? 1.0 : progress.clamp(0.0, 1.0),
      child: Container(
        width: _size,
        height: _size,
        decoration: BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF2A6767).withValues(alpha: 0.2),
              blurRadius: 10,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Transform.rotate(
          angle: rotation,
          child: const Icon(
            MingCuteIcons.mgc_compass_line,
            size: 24,
            color: Color(0xFF2A6767),
          ),
        ),
      ),
    );
  }

  bool _onScrollNotification(ScrollNotification notification) {
    if (_isRefreshing) return false;

    if (notification is ScrollUpdateNotification) {
      final overscroll = notification.metrics.minScrollExtent -
          notification.metrics.pixels;
      if (notification.metrics.pixels < notification.metrics.minScrollExtent) {
        _pullDistance = overscroll.clamp(0, _threshold * 1.5);
      } else {
        _pullDistance = 0;
      }
      if (mounted) setState(() {});
    }

    if (notification is ScrollEndNotification) {
      if (_pullDistance >= _threshold) {
        _startRefresh();
      } else {
        _pullDistance = 0;
        if (mounted) setState(() {});
      }
    }

    return false;
  }

  Future<void> _startRefresh() async {
    setState(() => _isRefreshing = true);
    _spinController.repeat();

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
