import 'package:flutter/material.dart';
import 'package:vessel_app/features/dashboard/view/widgets/faro_ui.dart';
import 'package:vessel_app/shared/ui/faro_tokens.dart';

/// Bloque de carga local de Inicio (Faro Pastel): base `surfaceContainerHighest`
/// con un barrido de brillo `paper`; con motion reducido queda estático.
class FaroShimmerBlock extends StatefulWidget {
  const FaroShimmerBlock({
    super.key,
    this.width,
    this.height,
    this.radius = FaroRadii.md,
    this.semanticLabel,
  });

  final double? width;
  final double? height;
  final double radius;
  final String? semanticLabel;

  @override
  State<FaroShimmerBlock> createState() => _FaroShimmerBlockState();
}

class _FaroShimmerBlockState extends State<FaroShimmerBlock>
    with SingleTickerProviderStateMixin {
  static const _period = Duration(milliseconds: 1400);
  late final AnimationController _controller;
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: _period);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (_reduceMotion != reduce) {
      _reduceMotion = reduce;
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
    final base = DecoratedBox(
      decoration: BoxDecoration(
        color: FaroColors.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(widget.radius),
      ),
    );

    final Widget block;
    if (_reduceMotion) {
      block = base;
    } else {
      final highlight = FaroColors.paper.withValues(alpha: 0.75);
      final clear = FaroColors.paper.withValues(alpha: 0);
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
                transform: _FaroShimmerTransform(slide),
              ).createShader(bounds);
            },
            child: child,
          );
        },
      );
    }

    return Semantics(
      container: true,
      label: widget.semanticLabel,
      child: SizedBox(
        width: widget.width,
        height: widget.height,
        child: block,
      ),
    );
  }
}

class _FaroShimmerTransform extends GradientTransform {
  const _FaroShimmerTransform(this.slide);

  final double slide;

  @override
  Matrix4 transform(Rect bounds, {TextDirection? textDirection}) {
    return Matrix4.translationValues(bounds.width * slide, 0, 0);
  }
}

/// Estado de carga de Inicio: cabecera, héroe, tiles y gráfico shimmer.
class FaroLoadingView extends StatelessWidget {
  const FaroLoadingView({super.key});

  @override
  Widget build(BuildContext context) {
    final padding = MediaQuery.paddingOf(context);
    return SingleChildScrollView(
      key: const ValueKey('faro_loading'),
      physics: const NeverScrollableScrollPhysics(),
      padding: EdgeInsets.fromLTRB(
        16,
        padding.top + 14,
        16,
        padding.bottom + 96,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Semantics(
            container: true,
            label: 'Cargando panel',
            child: Row(
              children: <Widget>[
                FaroShimmerBlock(
                  key: ValueKey('faro_shimmer_avatar'),
                  width: 46,
                  height: 46,
                  radius: FaroRadii.full,
                ),
                SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      FaroShimmerBlock(
                        key: ValueKey('faro_shimmer_greeting'),
                        height: 16,
                        radius: FaroRadii.sm,
                      ),
                      SizedBox(height: 7),
                      FaroShimmerBlock(
                        key: ValueKey('faro_shimmer_date'),
                        height: 11,
                        width: 190,
                        radius: FaroRadii.sm,
                      ),
                    ],
                  ),
                ),
                SizedBox(width: 11),
                FaroShimmerBlock(
                  key: ValueKey('faro_shimmer_bell'),
                  width: 44,
                  height: 44,
                  radius: FaroRadii.full,
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const Row(
            children: <Widget>[
              FaroShimmerBlock(
                key: ValueKey('faro_shimmer_title'),
                width: 180,
                height: 30,
                radius: FaroRadii.sm,
              ),
              Spacer(),
              FaroShimmerBlock(
                key: ValueKey('faro_shimmer_live'),
                width: 96,
                height: 26,
                radius: FaroRadii.full,
              ),
            ],
          ),
          const SizedBox(height: 14),
          const FaroShimmerBlock(
            key: ValueKey('faro_shimmer_hero'),
            height: 236,
            radius: FaroRadii.hero,
          ),
          const SizedBox(height: 10),
          const Row(
            children: <Widget>[
              Expanded(
                child: FaroShimmerBlock(
                  key: ValueKey('faro_shimmer_tile_peach'),
                  height: 98,
                  radius: FaroRadii.xl,
                ),
              ),
              SizedBox(width: 10),
              Expanded(
                child: FaroShimmerBlock(
                  key: ValueKey('faro_shimmer_tile_lavender'),
                  height: 98,
                  radius: FaroRadii.xl,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const FaroShimmerBlock(
            key: ValueKey('faro_shimmer_chart'),
            height: 250,
            radius: FaroRadii.card,
          ),
          const SizedBox(height: 12),
          const FaroShimmerBlock(
            key: ValueKey('faro_shimmer_mood'),
            height: 128,
            radius: FaroRadii.xl,
          ),
        ],
      ),
    );
  }
}

/// Error de carga con tarjeta rosa y botón tinta para reintentar.
class FaroErrorView extends StatelessWidget {
  const FaroErrorView({
    super.key,
    required this.error,
    required this.onRetry,
    this.prefix = 'Error al cargar el panel: ',
  });

  final Object error;
  final VoidCallback onRetry;

  /// Copy que antecede al error; vacío para pantallas con su propio mensaje.
  final String prefix;

  @override
  Widget build(BuildContext context) {
    final padding = MediaQuery.paddingOf(context);
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        16,
        padding.top + 14,
        16,
        padding.bottom + 96,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          const SizedBox(height: 80),
          Container(
            key: const ValueKey('dashboard_error'),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: FaroColors.pinkSoft,
              borderRadius: BorderRadius.circular(FaroRadii.xl),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const Icon(
                  Icons.error_outline_rounded,
                  color: FaroColors.pinkInk,
                  size: 20,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    '$prefix$error',
                    style: FaroText.bodyMd.copyWith(
                      color: FaroColors.pinkInk,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Align(
            alignment: Alignment.centerLeft,
            child: FaroPressable(
              key: const ValueKey('dashboard_retry'),
              semanticLabel: 'Reintentar',
              scale: 0.96,
              onTap: onRetry,
              child: Container(
                height: 44,
                padding: const EdgeInsets.symmetric(horizontal: 24),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: FaroColors.ink,
                  borderRadius: BorderRadius.circular(FaroRadii.full),
                ),
                child: Text(
                  'Reintentar',
                  style: FaroText.bodyMd.copyWith(
                    color: FaroColors.paper,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
