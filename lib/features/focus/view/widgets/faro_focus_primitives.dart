import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:vessel_app/database/database.dart';
import 'package:vessel_app/shared/ui/app_button.dart';
import 'package:vessel_app/shared/ui/faro_tokens.dart';
import 'package:vessel_app/shared/ui/press_scale.dart';

// -----------------------------------------------------------------------------
// Formatting helpers shared by the focus screen and its surfaces
// -----------------------------------------------------------------------------

String faroFocusGreeting(int hour) {
  if (hour < 12) return 'Buen día';
  if (hour < 18) return 'Buenas tardes';
  return 'Buenas noches';
}

String faroFocusFormatTimer(int totalSeconds) {
  final minutes = totalSeconds ~/ 60;
  final seconds = totalSeconds % 60;
  return '${minutes.toString().padLeft(2, '0')}:'
      '${seconds.toString().padLeft(2, '0')}';
}

String faroFocusFormatRest(int minutes) {
  return '${minutes.toString().padLeft(2, '0')}:00';
}

String faroFocusFormatDate(DateTime date) {
  return '${date.year}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';
}

String faroFocusFormatClock(DateTime date) {
  return '${date.hour.toString().padLeft(2, '0')}:'
      '${date.minute.toString().padLeft(2, '0')}';
}

String faroFocusFormatDurationMinutes(int minutes) {
  if (minutes < 60) return '$minutes min';
  final hours = minutes ~/ 60;
  final remainder = minutes % 60;
  return remainder == 0 ? '$hours h' : '$hours h $remainder min';
}

bool faroFocusIsSameDay(DateTime a, DateTime b) {
  return a.year == b.year && a.month == b.month && a.day == b.day;
}

// -----------------------------------------------------------------------------
// Faro button — reuses AppButton with the Faro color scheme per tone
// -----------------------------------------------------------------------------

class FaroFocusButton extends StatelessWidget {
  const FaroFocusButton({
    super.key,
    required this.label,
    this.icon,
    this.onPressed,
    this.variant = AppButtonVariant.filled,
    this.background,
    this.foreground,
    this.outline,
    this.semanticLabel,
    this.expand = true,
  });

  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final AppButtonVariant variant;
  final Color? background;
  final Color? foreground;
  final Color? outline;
  final String? semanticLabel;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final base = Theme.of(context);
    final scheme = base.colorScheme;
    final bg = background ?? scheme.primary;
    final fg = foreground ?? scheme.onPrimary;
    final isOutlined = variant == AppButtonVariant.outlined ||
        variant == AppButtonVariant.text;
    final themed = base.copyWith(
      colorScheme: scheme.copyWith(
        primary: isOutlined ? fg : bg,
        onPrimary: fg,
        primaryFixed: bg,
        onPrimaryContainer: fg,
        error: bg,
        onError: fg,
        outline: outline ?? fg,
      ),
    );

    return Theme(
      data: themed,
      child: AppButton(
        label: label,
        icon: icon,
        onPressed: onPressed,
        variant: variant,
        expand: expand,
        semanticLabel: semanticLabel,
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// Focus session row
// -----------------------------------------------------------------------------

class FaroFocusBounce extends StatelessWidget {
  const FaroFocusBounce({
    super.key,
    required this.child,
    required this.reduceMotion,
    this.enabled = true,
  });

  final Widget child;
  final bool reduceMotion;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    if (!enabled) return child;
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: reduceMotion ? Duration.zero : FaroMotion.bounce,
      curve: FaroMotion.ease,
      builder: (context, t, child) {
        final scale = 1 + 0.16 * math.sin(math.pi * t);
        return Transform.scale(scale: scale, child: child);
      },
      child: child,
    );
  }
}

class FaroFocusMetaChip extends StatelessWidget {
  const FaroFocusMetaChip({
    super.key,
    required this.icon,
    required this.text,
  });

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 18,
      padding: const EdgeInsets.symmetric(horizontal: 6),
      decoration: BoxDecoration(
        color: FaroColors.surfaceContainer,
        borderRadius: BorderRadius.circular(7),
        border: Border.all(
          color: FaroColors.hairline.withValues(alpha: 0.85),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: 10, color: FaroColors.muted),
          const SizedBox(width: 3),
          Text(
            text,
            style: FaroText.labelXs.copyWith(
              fontSize: 9.5,
              height: 12 / 9.5,
              fontWeight: FontWeight.w800,
              color: FaroColors.muted,
            ),
          ),
        ],
      ),
    );
  }
}

class FaroFocusSessionRow extends StatelessWidget {
  const FaroFocusSessionRow({
    super.key,
    required this.session,
    required this.onTap,
  });

  final FocusSession session;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final wasCompleted = session.wasCompleted;
    final plannedMin = session.plannedDurationSecs ~/ 60;
    final actualMin = session.actualDurationSecs ~/ 60;
    final restMin = session.restDurationSecs ~/ 60;
    final title = wasCompleted ? 'Sesión completada' : 'Sesión interrumpida';
    final clock = faroFocusFormatClock(session.timestamp);
    final semanticLabel = '$title, $actualMin de $plannedMin minutos, '
        'descanso $restMin minutos, $clock. Abrir detalle.';

    final row = Container(
      decoration: BoxDecoration(
        color: FaroColors.paper,
        borderRadius: BorderRadius.circular(FaroRadii.squircle),
        boxShadow: FaroShadows.card,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(FaroRadii.squircle),
        child: Stack(
          children: <Widget>[
            Positioned(
              left: 0,
              top: 0,
              bottom: 0,
              width: 4,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: wasCompleted
                      ? FaroColors.mintDeep
                      : FaroColors.pink,
                  borderRadius: const BorderRadius.horizontal(
                    right: Radius.circular(4),
                  ),
                ),
              ),
            ),
            ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 62),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 9, 11, 9),
                child: Row(
                  children: <Widget>[
                    Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: wasCompleted
                            ? FaroColors.mint
                            : FaroColors.pinkSoft,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Center(
                        child: FaroFocusBounce(
                          reduceMotion: reduceMotion,
                          enabled: wasCompleted,
                          child: Icon(
                            wasCompleted
                                ? Icons.check_circle_rounded
                                : Icons.close_rounded,
                            size: 19,
                            color: wasCompleted
                                ? FaroColors.mintInk
                                : FaroColors.pinkInk,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Text(
                            title,
                            style: FaroText.bodyMd.copyWith(
                              fontSize: 13,
                              height: 16 / 13,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.195,
                              color: FaroColors.ink,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Wrap(
                            spacing: 4,
                            runSpacing: 4,
                            children: <Widget>[
                              FaroFocusMetaChip(
                                icon: Icons.timer_outlined,
                                text: '$actualMin/$plannedMin min',
                              ),
                              FaroFocusMetaChip(
                                icon: Icons.local_cafe_rounded,
                                text: 'Descanso $restMin min',
                              ),
                              FaroFocusMetaChip(
                                icon: Icons.schedule_rounded,
                                text: clock,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 6),
                    Icon(
                      Icons.chevron_right_rounded,
                      size: 18,
                      color: FaroColors.ink.withValues(alpha: 0.55),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );

    return PressScale(
      onTap: onTap,
      scale: 0.985,
      semanticLabel: semanticLabel,
      child: ExcludeSemantics(child: row),
    );
  }
}

// -----------------------------------------------------------------------------
// Stats tile & empty sessions
// -----------------------------------------------------------------------------

class FaroFocusStatTile extends StatelessWidget {
  const FaroFocusStatTile({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    required this.caption,
    required this.iconBackground,
    required this.iconForeground,
  });

  final IconData icon;
  final String label;
  final String value;
  final String caption;
  final Color iconBackground;
  final Color iconForeground;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      label: '$label: $value, $caption',
      child: Container(
        constraints: const BoxConstraints(minHeight: 86),
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 11),
        decoration: BoxDecoration(
          color: FaroColors.paper,
          borderRadius: BorderRadius.circular(FaroRadii.xl),
          border: Border.all(
            color: FaroColors.paper.withValues(alpha: 0.9),
          ),
          boxShadow: FaroShadows.card,
        ),
        child: Row(
          children: <Widget>[
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: iconBackground,
                borderRadius: BorderRadius.circular(13),
              ),
              child: Icon(icon, size: 18, color: iconForeground),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: FaroText.bodySm.copyWith(
                      fontSize: 10.5,
                      height: 13 / 10.5,
                      fontWeight: FontWeight.w700,
                      color: FaroColors.ink.withValues(alpha: 0.66),
                    ),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: FaroText.titleTile.copyWith(
                      fontSize: 23,
                      height: 25 / 23,
                      fontWeight: FontWeight.w900,
                      color: FaroColors.ink,
                      fontFeatures: const <FontFeature>[
                        FontFeature.tabularFigures(),
                      ],
                    ),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    caption,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: FaroText.bodySm.copyWith(
                      fontSize: 10,
                      height: 13 / 10,
                      fontWeight: FontWeight.w700,
                      color: FaroColors.muted,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class FaroFocusEmptySessionsCard extends StatelessWidget {
  const FaroFocusEmptySessionsCard({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 18),
      decoration: BoxDecoration(
        color: FaroColors.paper,
        borderRadius: BorderRadius.circular(FaroRadii.xl),
        border: Border.all(
          color: FaroColors.ink.withValues(alpha: 0.06),
        ),
        boxShadow: FaroShadows.card,
      ),
      child: Column(
        children: <Widget>[
          Container(
            width: 44,
            height: 44,
            decoration: const BoxDecoration(
              color: FaroColors.mint,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.explore_rounded,
              color: FaroColors.mintDeep,
              size: 22,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'No hay sesiones registradas hoy.',
            textAlign: TextAlign.center,
            style: FaroText.bodySm.copyWith(
              fontSize: 11.5,
              height: 15 / 11.5,
              fontWeight: FontWeight.w800,
              color: FaroColors.ink,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Iniciá un bloque para ver tu primera sesión acá.',
            textAlign: TextAlign.center,
            style: FaroText.bodyMd.copyWith(
              fontSize: 12,
              height: 16 / 12,
              fontWeight: FontWeight.w700,
              color: FaroColors.muted,
            ),
          ),
        ],
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// Session detail row
// -----------------------------------------------------------------------------

class FaroFocusDetailRow extends StatelessWidget {
  const FaroFocusDetailRow({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    required this.iconBackground,
    required this.iconForeground,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color iconBackground;
  final Color iconForeground;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: <Widget>[
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: iconBackground,
            borderRadius: BorderRadius.circular(11),
          ),
          child: Icon(icon, size: 16, color: iconForeground),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                label,
                style: FaroText.bodySm.copyWith(
                  fontSize: 11,
                  height: 14 / 11,
                  fontWeight: FontWeight.w700,
                  color: FaroColors.muted,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: FaroText.bodyMd.copyWith(
                  fontSize: 13,
                  height: 17 / 13,
                  fontWeight: FontWeight.w800,
                  color: FaroColors.ink,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// -----------------------------------------------------------------------------
// Error shake
// -----------------------------------------------------------------------------

class FaroFocusErrorShake extends StatelessWidget {
  const FaroFocusErrorShake({
    super.key,
    required this.reduceMotion,
    required this.child,
  });

  final bool reduceMotion;
  final Widget child;

  double _dx(double t) {
    const keyframes = <double>[0, -8, 8, -6.5, 6.5, -4, 4, -1.5, 0];
    if (t >= 1) return 0;
    if (t <= 0) return keyframes.first;
    final scaled = t * (keyframes.length - 1);
    final index = scaled.floor();
    final local = scaled - index;
    return keyframes[index] +
        (keyframes[index + 1] - keyframes[index]) * local;
  }

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: reduceMotion ? Duration.zero : FaroMotion.bounce,
      curve: FaroMotion.ease,
      builder: (context, t, child) {
        return Transform.translate(offset: Offset(_dx(t), 0), child: child);
      },
      child: child,
    );
  }
}

// -----------------------------------------------------------------------------
// Bitácora completa sheet (root navigator, so the glass dock stays below)
// -----------------------------------------------------------------------------

Future<void> showFaroFocusBitacoraSheet(
  BuildContext context,
  List<FocusSession> history, {
  ValueChanged<FocusSession>? onSelectSession,
  bool? reduceMotion,
}) {
  final reduce =
      reduceMotion ?? (MediaQuery.maybeOf(context)?.disableAnimations ?? false);
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    elevation: 0,
    barrierColor: FaroColors.ink.withValues(alpha: 0.32),
    sheetAnimationStyle: AnimationStyle(
      duration: reduce ? Duration.zero : FaroMotion.sheet,
      reverseDuration:
          reduce ? Duration.zero : const Duration(milliseconds: 260),
    ),
    builder: (sheetContext) {
      final media = MediaQuery.of(sheetContext);
      final maxHeight = media.size.height * 0.68;
      return Semantics(
        container: true,
        explicitChildNodes: true,
        scopesRoute: true,
        namesRoute: true,
        label: 'Bitácora completa',
        child: Padding(
          padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
          child: Align(
            alignment: Alignment.bottomCenter,
            child: ConstrainedBox(
              constraints: BoxConstraints(maxHeight: maxHeight, maxWidth: 430),
              child: Container(
                decoration: BoxDecoration(
                  color: FaroColors.paper,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(FaroRadii.card),
                  ),
                  boxShadow: FaroShadows.card,
                ),
                child: ClipRRect(
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(FaroRadii.card),
                  ),
                  child: SafeArea(
                    top: false,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        const SizedBox(height: 10),
                        Container(
                          width: 42,
                          height: 5,
                          decoration: BoxDecoration(
                            color: FaroColors.ink.withValues(alpha: 0.18),
                            borderRadius:
                                BorderRadius.circular(FaroRadii.full),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(18, 10, 8, 12),
                          child: Row(
                            children: <Widget>[
                              Container(
                                width: 42,
                                height: 42,
                                decoration: BoxDecoration(
                                  color: FaroColors.lavender,
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: const Icon(
                                  Icons.history_rounded,
                                  size: 20,
                                  color: FaroColors.lavenderDeep,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  'Bitácora completa',
                                  style: FaroText.titleScreen.copyWith(
                                    fontSize: 19,
                                    fontWeight: FontWeight.w900,
                                    color: FaroColors.ink,
                                  ),
                                ),
                              ),
                              PressScale(
                                onTap: () =>
                                    Navigator.of(sheetContext).pop(),
                                scale: 0.96,
                                semanticLabel: 'Cerrar bitácora completa',
                                child: ExcludeSemantics(
                                  child: Container(
                                    width: 44,
                                    height: 44,
                                    decoration: const BoxDecoration(
                                      color: FaroColors.paperPill,
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(
                                      Icons.close_rounded,
                                      size: 17,
                                      color: FaroColors.ink,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Flexible(
                          child: history.isEmpty
                              ? Padding(
                                  padding: const EdgeInsets.fromLTRB(
                                    24,
                                    52,
                                    24,
                                    64,
                                  ),
                                  child: Center(
                                    child: Text(
                                      'Aún no hay travesías registradas.',
                                      textAlign: TextAlign.center,
                                      style: FaroText.bodyMd.copyWith(
                                        fontSize: 12.5,
                                        height: 17.5 / 12.5,
                                        fontWeight: FontWeight.w700,
                                        color: FaroColors.muted,
                                      ),
                                    ),
                                  ),
                                )
                              : ListView.separated(
                                  shrinkWrap: true,
                                  padding:
                                      const EdgeInsets.fromLTRB(16, 4, 16, 24),
                                  itemCount: history.length,
                                  separatorBuilder: (context, index) =>
                                      const SizedBox(height: 8),
                                  itemBuilder: (context, index) {
                                    final session = history[index];
                                    return FaroFocusSessionRow(
                                      session: session,
                                      onTap: () =>
                                          onSelectSession?.call(session),
                                    );
                                  },
                                ),
                        ),
                      ],
                    ),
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
