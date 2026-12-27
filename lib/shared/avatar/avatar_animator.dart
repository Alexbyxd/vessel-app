import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../ui/faro_tokens.dart';
import 'avatar_composer.dart';
import 'avatar_types.dart';
import 'faro_avatar.dart';

enum AvatarAnimation { none, idle, equip, celebrate, storm, sail }

class AvatarAnimator extends StatefulWidget {
  const AvatarAnimator({
    super.key,
    required this.outfit,
    required this.size,
    this.face = AvatarFace.neutral,
    this.animation = AvatarAnimation.none,
    this.onFinished,
  });

  final AvatarOutfit outfit;
  final double size;
  final AvatarFace face;
  final AvatarAnimation animation;
  final VoidCallback? onFinished;

  @override
  State<AvatarAnimator> createState() => _AvatarAnimatorState();
}

class _AvatarAnimatorState extends State<AvatarAnimator>
    with TickerProviderStateMixin {
  late final AnimationController _controller;
  late final AnimationController _blinkController;
  bool _configured = false;
  bool _reduceMotion = false;
  bool _finishedNotified = false;
  int _cycle = 0;
  Timer? _loopFinishTimer;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this);
    _blinkController = AnimationController(vsync: this);
    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed) _notifyFinished();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (!_configured || reduce != _reduceMotion) {
      _reduceMotion = reduce;
      _configured = true;
      _configure();
    }
  }

  @override
  void didUpdateWidget(covariant AvatarAnimator oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.animation != widget.animation) {
      _configure();
    }
  }

  void _configure() {
    _controller.stop();
    _controller.reset();
    _blinkController.stop();
    _blinkController.reset();
    _loopFinishTimer?.cancel();
    _loopFinishTimer = null;
    _finishedNotified = false;
    final cycle = ++_cycle;

    if (_reduceMotion || widget.animation == AvatarAnimation.none) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || cycle != _cycle) return;
        _notifyFinished();
      });
      return;
    }

    switch (widget.animation) {
      case AvatarAnimation.none:
        break;
      case AvatarAnimation.idle:
        _controller.duration = const Duration(milliseconds: 2400);
        _controller.repeat();
        _blinkController.duration = const Duration(seconds: 4);
        _blinkController.repeat();
        _loopFinishTimer = Timer(
          const Duration(milliseconds: 2400),
          _notifyFinished,
        );
        break;
      case AvatarAnimation.sail:
        _controller.duration = const Duration(milliseconds: 1600);
        _controller.repeat();
        _loopFinishTimer = Timer(
          const Duration(milliseconds: 1600),
          _notifyFinished,
        );
        break;
      case AvatarAnimation.equip:
        _controller.duration = const Duration(milliseconds: 520);
        _controller.forward(from: 0);
        break;
      case AvatarAnimation.celebrate:
        _controller.duration = const Duration(milliseconds: 520);
        _controller.forward(from: 0);
        break;
      case AvatarAnimation.storm:
        _controller.duration = const Duration(milliseconds: 420);
        _controller.forward(from: 0);
        break;
    }
  }

  void _notifyFinished() {
    if (!mounted || _finishedNotified) return;
    _finishedNotified = true;
    widget.onFinished?.call();
  }

  AvatarFace _effectiveFace(AvatarAnimation animation, bool reduce) {
    if (animation == AvatarAnimation.celebrate) return AvatarFace.happy;
    if (animation == AvatarAnimation.storm) return AvatarFace.sad;
    if (!reduce && animation == AvatarAnimation.idle) {
      const blinkThreshold = (4000 - 180) / 4000;
      if (_blinkController.value >= blinkThreshold) return AvatarFace.blink;
    }
    return widget.face;
  }

  @override
  Widget build(BuildContext context) {
    final animation = widget.animation;
    final reduce = _reduceMotion;

    return AnimatedBuilder(
      animation: Listenable.merge(<Listenable>[
        _controller,
        _blinkController,
      ]),
      builder: (context, _) {
        final face = _effectiveFace(animation, reduce);
        final armsUp = animation == AvatarAnimation.celebrate;
        var dx = 0;
        var dy = 0;
        var angle = 0.0;
        var opacity = 1.0;

        if (!reduce) {
          switch (animation) {
            case AvatarAnimation.none:
              break;
            case AvatarAnimation.idle:
              final bob = (math.sin(math.pi * _controller.value)).round();
              dy = -bob;
              break;
            case AvatarAnimation.equip:
              final v = _controller.value;
              final elapsedMs = v * 520;
              opacity = (elapsedMs / 180).clamp(0.0, 1.0);
              final dropT = (elapsedMs / 420).clamp(0.0, 1.0);
              final drop = (2 * (1 - Curves.easeOut.transform(dropT))).round();
              final springT = FaroMotion.springCurve.transform(v);
              final jump = (-3 * (1 - springT)).round();
              dy = jump + drop;
              break;
            case AvatarAnimation.celebrate:
              final springT = FaroMotion.springCurve.transform(_controller.value);
              dy = (-3 * (1 - springT)).round();
              break;
            case AvatarAnimation.storm:
              final v = _controller.value;
              if (v < 1) {
                final elapsedMs = v * 420;
                final step = (elapsedMs / 180).floor();
                dx = step.isEven ? 1 : -1;
              }
              final tiltDeg = 2 * math.sin(math.pi * v);
              angle = tiltDeg * math.pi / 180;
              break;
            case AvatarAnimation.sail:
              final bob = (math.sin(math.pi * _controller.value)).round();
              dy = -bob;
              break;
          }
        }

        final artPx = widget.size / avatarGridWidth;
        Widget child = FaroAvatar(
          outfit: widget.outfit,
          size: widget.size,
          face: face,
          armsUp: armsUp,
        );
        if (opacity < 1) child = Opacity(opacity: opacity, child: child);
        if (angle != 0) child = Transform.rotate(angle: angle, child: child);
        return Transform.translate(
          offset: Offset(dx * artPx, dy * artPx),
          child: child,
        );
      },
    );
  }

  @override
  void dispose() {
    _loopFinishTimer?.cancel();
    _controller.dispose();
    _blinkController.dispose();
    super.dispose();
  }
}
