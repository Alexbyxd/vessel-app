import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:vessel_app/shared/ui/tokens.dart';

/// Liquid Glass surface (dock, sheets, dialogs, FABs, sticky headers).
///
/// Implements the `glass:` contract from `app/DESIGN.md`:
/// blur 26 px + saturation 170 %, vertical tint gradient, 1 px border and the
/// inset specular line. When `MediaQuery.disableAnimations` is true it falls
/// back to an opaque tonal surface with the same layout and no
/// [BackdropFilter].
class GlassSurface extends StatelessWidget {
  const GlassSurface({
    super.key,
    required this.child,
    this.borderRadius,
    this.padding,
    this.blur,
    this.tintTop,
    this.tintBottom,
    this.borderColor,
    this.showSpecular = true,
    this.width,
    this.height,
    this.onTap,
    this.semanticLabel,
  });

  /// Key of the 1 px specular highlight line painted at the top edge.
  static const Key specularKey = ValueKey<String>('GlassSurface.specular');

  final Widget child;

  /// Defaults to `AppRadii.standard.card` (30).
  final double? borderRadius;
  final EdgeInsetsGeometry? padding;

  /// Defaults to `AppGlass.standard.blur` (26).
  final double? blur;

  /// Defaults to `AppGlass.standard.tintTop`.
  final Color? tintTop;

  /// Defaults to `AppGlass.standard.tintBottom`.
  final Color? tintBottom;

  /// Defaults to `AppGlass.standard.border`.
  final Color? borderColor;

  final bool showSpecular;
  final double? width;
  final double? height;
  final VoidCallback? onTap;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final glass = AppGlass.standard;
    final radii = AppRadii.standard;
    final scheme = Theme.of(context).colorScheme;
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;

    final radius = borderRadius ?? radii.card;
    final effectiveBlur = blur ?? glass.blur;
    final effectiveTintTop = tintTop ?? glass.tintTop;
    final effectiveTintBottom = tintBottom ?? glass.tintBottom;
    final effectiveBorder = borderColor ?? glass.border;
    final saturationMatrix = _saturationMatrix(glass.saturation / 100);

    final tinted = DecoratedBox(
      decoration: BoxDecoration(
        color: reduceMotion ? scheme.surfaceContainerLowest : null,
        gradient: reduceMotion
            ? null
            : LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: <Color>[effectiveTintTop, effectiveTintBottom],
              ),
        border: Border.all(color: effectiveBorder, width: 1),
        borderRadius: BorderRadius.circular(radius),
      ),
      child: padding == null
          ? child
          : Padding(padding: padding!, child: child),
    );

    final Widget body = reduceMotion
        ? tinted
        : BackdropFilter(
            filter: ui.ImageFilter.compose(
              outer: ui.ColorFilter.matrix(saturationMatrix),
              inner: ui.ImageFilter.blur(
                sigmaX: effectiveBlur,
                sigmaY: effectiveBlur,
              ),
            ),
            child: tinted,
          );

    Widget surface = ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: Stack(
        fit: StackFit.passthrough,
        children: <Widget>[
          body,
          if (showSpecular)
            Positioned(
              left: 0,
              right: 0,
              top: 0,
              child: Container(
                key: specularKey,
                height: 1,
                color: glass.specular,
              ),
            ),
        ],
      ),
    );

    surface = SizedBox(width: width, height: height, child: surface);

    if (semanticLabel != null || onTap != null) {
      surface = Semantics(
        label: semanticLabel,
        button: onTap != null,
        container: semanticLabel != null,
        explicitChildNodes: semanticLabel != null,
        child: surface,
      );
    }

    if (onTap != null) {
      surface = GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: surface,
      );
    }

    return surface;
  }
}

List<double> _saturationMatrix(double saturation) {
  const double lumR = 0.2126;
  const double lumG = 0.7152;
  const double lumB = 0.0722;
  final double inv = 1 - saturation;
  return <double>[
    lumR * inv + saturation,
    lumG * inv,
    lumB * inv,
    0,
    0,
    lumR * inv,
    lumG * inv + saturation,
    lumB * inv,
    0,
    0,
    lumR * inv,
    lumG * inv,
    lumB * inv + saturation,
    0,
    0,
    0,
    0,
    0,
    1,
    0,
  ];
}
