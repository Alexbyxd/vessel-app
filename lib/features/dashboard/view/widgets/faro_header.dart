import 'package:flutter/material.dart';
import 'package:ming_cute_icons/ming_cute_icons.dart';
import 'package:vessel_app/features/dashboard/view/widgets/faro_ui.dart';
import 'package:vessel_app/shared/ui/faro_tokens.dart';

class FaroHeader extends StatelessWidget {
  const FaroHeader({
    super.key,
    required this.userName,
    required this.score,
    required this.onAvatarTap,
  });

  final String userName;
  final double score;
  final VoidCallback onAvatarTap;

  @override
  Widget build(BuildContext context) {
    final cleanName = userName.trim().isEmpty ? 'Capitán' : userName.trim();
    final today = faroSpanishDate(DateTime.now());

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: <Widget>[
        FaroPressable(
          key: const ValueKey('dashboard_avatar'),
          semanticLabel: 'Ajustes y perfil',
          scale: 0.96,
          onTap: onAvatarTap,
          child: const _AvatarBadge(),
        ),
        const SizedBox(width: 11),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                'Hola, $cleanName 👋',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: FaroText.titleScreen.copyWith(color: FaroColors.ink),
              ),
              const SizedBox(height: 3),
              Text(
                '⚡ Armonía: ${score.round()}% · $today',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: FaroText.bodySm.copyWith(
                  color: FaroColors.muted,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        const _LikeBell(),
      ],
    );
  }
}

class _AvatarBadge extends StatelessWidget {
  const _AvatarBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 46,
      height: 46,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[FaroColors.butterSoft, FaroColors.apricot],
        ),
        border: Border.all(color: FaroColors.paper, width: 2.5),
        boxShadow: <BoxShadow>[
          const BoxShadow(
            color: FaroColors.apricotDeep,
            spreadRadius: 1.5,
            blurRadius: 0,
          ),
          BoxShadow(
            color: FaroColors.ink.withValues(alpha: 0.18),
            blurRadius: 16,
            spreadRadius: -10,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Center(
        child: CustomPaint(
          size: const Size(28, 28),
          painter: const _SmileyFacePainter(),
        ),
      ),
    );
  }
}

class _SmileyFacePainter extends CustomPainter {
  const _SmileyFacePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.shortestSide / 32;
    canvas.save();
    canvas.scale(scale, scale);
    final center = const Offset(16, 16);
    final fill = Paint()..color = FaroColors.butter;
    canvas.drawCircle(center, 12, fill);

    final stroke = Paint()
      ..color = FaroColors.faceInk
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    canvas.drawCircle(center, 12, stroke);

    final eye = Paint()..color = FaroColors.faceInk;
    canvas.drawCircle(const Offset(11.6, 14), 1.5, eye);
    canvas.drawCircle(const Offset(20.4, 14), 1.5, eye);

    final smile = Path()
      ..moveTo(11, 19.4)
      ..cubicTo(13.4, 23.6, 18.6, 23.6, 21, 19.4);
    canvas.drawPath(smile, stroke);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _SmileyFacePainter oldDelegate) => false;
}

class _LikeBell extends StatefulWidget {
  const _LikeBell();

  @override
  State<_LikeBell> createState() => _LikeBellState();
}

class _LikeBellState extends State<_LikeBell>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _bounce;
  bool _on = true;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: FaroMotion.bounce,
    );
    _bounce = TweenSequence<double>(<TweenSequenceItem<double>>[
      TweenSequenceItem<double>(
        tween: Tween<double>(begin: 1, end: 1.16)
            .chain(CurveTween(curve: FaroMotion.ease)),
        weight: 45,
      ),
      TweenSequenceItem<double>(
        tween: Tween<double>(begin: 1.16, end: 1)
            .chain(CurveTween(curve: FaroMotion.ease)),
        weight: 55,
      ),
    ]).animate(_controller);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _handleTap() {
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    setState(() => _on = !_on);
    if (reduce) {
      _controller.value = 0;
    } else {
      _controller.forward(from: 0);
    }
  }

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    return Semantics(
      key: const ValueKey('dashboard_bell'),
      container: true,
      button: true,
      enabled: true,
      toggled: _on,
      label: 'Notificaciones',
      onTap: _handleTap,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        excludeFromSemantics: true,
        onTap: _handleTap,
        child: ScaleTransition(
          scale: _bounce,
          child: SizedBox(
            width: 44,
            height: 44,
            child: faroBackdropBlur(
              sigma: 18,
              borderRadius: BorderRadius.circular(FaroRadii.full),
              child: Stack(
                alignment: Alignment.center,
                children: <Widget>[
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: <Color>[
                          FaroColors.paper.withValues(alpha: 0.62),
                          FaroColors.paper.withValues(alpha: 0.46),
                        ],
                      ),
                      border: Border.all(color: FaroGlass.borderLight),
                      boxShadow: <BoxShadow>[
                        BoxShadow(
                          color: FaroColors.ink.withValues(alpha: 0.22),
                          blurRadius: 16,
                          spreadRadius: -12,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                  ),
                  Positioned(
                    top: 2,
                    left: 12,
                    right: 12,
                    child: Container(
                      height: 1,
                      decoration: BoxDecoration(
                        color: FaroColors.paper.withValues(alpha: 0.95),
                        borderRadius: BorderRadius.circular(FaroRadii.full),
                      ),
                    ),
                  ),
                  Icon(
                    MingCuteIcons.mgc_bell_ringing_line,
                    size: 20,
                    color: FaroColors.ink,
                  ),
                  Positioned(
                    top: 9,
                    right: 10,
                    child: AnimatedOpacity(
                      key: const ValueKey('dashboard_bell_dot'),
                      opacity: _on ? 1 : 0,
                      duration: reduce ? Duration.zero : FaroMotion.state,
                      curve: FaroMotion.ease,
                      child: Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: FaroColors.pink,
                          boxShadow: <BoxShadow>[
                            BoxShadow(
                              color: FaroColors.paper.withValues(alpha: 0.92),
                              spreadRadius: 2,
                              blurRadius: 0,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
