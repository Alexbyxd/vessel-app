import 'package:flutter/material.dart';
import 'package:vessel_app/shared/ui/tokens.dart';

/// Skeleton block with a sweeping highlight (1.4 s, repeating).
///
/// Uses `surfaceContainerHighest` as the base and a white sweep derived from
/// the `surfaceContainerLowest` token. With `MediaQuery.disableAnimations` it
/// renders a static block and creates no repeating animation.
class ShimmerSkeleton extends StatefulWidget {
  const ShimmerSkeleton({
    super.key,
    this.width,
    this.height,
    this.radius,
    this.child,
    this.semanticLabel = 'Cargando',
  });

  /// Convenience constructor for a bare skeleton box.
  const ShimmerSkeleton.box({
    super.key,
    this.width,
    this.height,
    this.radius,
    this.semanticLabel = 'Cargando',
  }) : child = null;

  static const Key blockKey = ValueKey<String>('ShimmerSkeleton.block');
  static const Key semanticsKey = ValueKey<String>('ShimmerSkeleton.semantics');

  static const Duration _period = Duration(milliseconds: 1400);

  final double? width;
  final double? height;

  /// Defaults to `AppRadii.standard.md` (12).
  final double? radius;
  final Widget? child;
  final String semanticLabel;

  @override
  State<ShimmerSkeleton> createState() => _ShimmerSkeletonState();
}

class _ShimmerSkeletonState extends State<ShimmerSkeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: ShimmerSkeleton._period,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (reduceMotion != _reduceMotion) {
      _reduceMotion = reduceMotion;
      if (_reduceMotion) {
        _controller.stop();
      } else {
        _controller.repeat();
      }
    } else if (!_reduceMotion && !_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final radius = widget.radius ?? AppRadii.standard.md;

    final base = DecoratedBox(
      key: ShimmerSkeleton.blockKey,
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(radius),
      ),
      child: widget.child,
    );

    final Widget block;
    if (_reduceMotion) {
      block = base;
    } else {
      final highlight = AppColors.surfaceContainerLowest.withValues(alpha: 0.75);
      final clear = AppColors.surfaceContainerLowest.withValues(alpha: 0);
      block = AnimatedBuilder(
        animation: _controller,
        child: base,
        builder: (context, child) {
          final slide = -1.5 + 3.0 * _controller.value;
          return ShaderMask(
            blendMode: BlendMode.srcATop,
            shaderCallback: (bounds) {
              return LinearGradient(
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
                colors: <Color>[clear, highlight, clear],
                stops: const <double>[0.35, 0.5, 0.65],
                transform: _SlidingGradientTransform(slide),
              ).createShader(bounds);
            },
            child: child,
          );
        },
      );
    }

    return Semantics(
      key: ShimmerSkeleton.semanticsKey,
      container: true,
      liveRegion: false,
      label: widget.semanticLabel,
      explicitChildNodes: true,
      child: SizedBox(
        width: widget.width,
        height: widget.height,
        child: block,
      ),
    );
  }
}

class _SlidingGradientTransform extends GradientTransform {
  const _SlidingGradientTransform(this.slide);

  final double slide;

  @override
  Matrix4 transform(Rect bounds, {TextDirection? textDirection}) {
    return Matrix4.translationValues(bounds.width * slide, 0, 0);
  }
}
