import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:vessel_app/shared/ui/tokens.dart';

/// ButtonScale press micro-interaction without InkWell/GestureDetector chrome.
///
/// Scales [child] down on pointer press and restores on release/cancel. With
/// `MediaQuery.disableAnimations` it never scales but still fires [onTap].
class PressScale extends StatefulWidget {
  const PressScale({
    super.key,
    required this.child,
    this.onTap,
    this.scale = 0.985,
    this.duration,
    this.semanticLabel,
  });

  static const Key semanticsKey = ValueKey<String>('PressScale.semantics');

  final Widget child;
  final VoidCallback? onTap;
  final double scale;

  /// Defaults to `AppMotion.standard.press` (140 ms).
  final Duration? duration;
  final String? semanticLabel;

  @override
  State<PressScale> createState() => _PressScaleState();
}

class _PressScaleState extends State<PressScale> {
  bool _pressed = false;

  void _setPressed(bool pressed) {
    if (_pressed == pressed || !mounted) return;
    setState(() => _pressed = pressed);
  }

  @override
  Widget build(BuildContext context) {
    final motion = AppMotion.standard;
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final duration = reduceMotion
        ? Duration.zero
        : (widget.duration ?? motion.press);
    final scale =
        (reduceMotion || !_pressed) ? 1.0 : widget.scale;

    return Semantics(
      key: PressScale.semanticsKey,
      container: true,
      button: true,
      enabled: widget.onTap != null,
      label: widget.semanticLabel,
      explicitChildNodes: widget.semanticLabel != null,
      onTap: widget.onTap,
      child: Listener(
        behavior: HitTestBehavior.opaque,
        onPointerDown: (_) => _setPressed(true),
        onPointerUp: (_) => _setPressed(false),
        onPointerCancel: (_) => _setPressed(false),
        child: RawGestureDetector(
          behavior: HitTestBehavior.opaque,
          gestures: <Type, GestureRecognizerFactory>{
            TapGestureRecognizer:
                GestureRecognizerFactoryWithHandlers<TapGestureRecognizer>(
              TapGestureRecognizer.new,
              (TapGestureRecognizer instance) {
                instance.onTap = widget.onTap;
                instance.onTapCancel = () => _setPressed(false);
              },
            ),
          },
          child: AnimatedScale(
            scale: scale,
            duration: duration,
            curve: motion.pressCurve,
            child: widget.child,
          ),
        ),
      ),
    );
  }
}
