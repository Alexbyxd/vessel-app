import 'package:flutter/material.dart';
import 'package:ming_cute_icons/ming_cute_icons.dart';
import 'package:vessel_app/features/dashboard/view/widgets/faro_loading.dart';
import 'package:vessel_app/features/dashboard/view/widgets/faro_ui.dart';
import 'package:vessel_app/shared/ui/faro_tokens.dart';

/// Canonical order of the six diary moods used across the feature.
const List<String> kDiaryMoodKeys = <String>[
  'happy',
  'sad',
  'neutral',
  'stressed',
  'anxious',
  'calm',
];

class MoodDesign {
  final String label;
  final String baseEmotion;
  final IconData icon;
  final Color color;
  final Color background;

  const MoodDesign({
    required this.label,
    required this.baseEmotion,
    required this.icon,
    required this.color,
    this.background = FaroColors.paperPill,
  });
}

MoodDesign getMoodDetails(String mood) {
  switch (mood) {
    case 'happy':
      return const MoodDesign(
        label: 'Mar Calmo y Soleado',
        baseEmotion: 'Feliz',
        icon: MingCuteIcons.mgc_sun_line,
        color: FaroColors.orange,
        background: FaroColors.butter,
      );
    case 'sad':
      return const MoodDesign(
        label: 'Lluvia Purificadora',
        baseEmotion: 'Triste',
        icon: MingCuteIcons.mgc_rain_line,
        color: FaroColors.purple,
        background: FaroColors.lavender,
      );
    case 'neutral':
      return const MoodDesign(
        label: 'Brisa Ligera',
        baseEmotion: 'Neutral',
        icon: MingCuteIcons.mgc_clouds_line,
        color: FaroColors.surfaceContainerHigh,
        background: FaroColors.paperPill,
      );
    case 'stressed':
      return const MoodDesign(
        label: 'Ajustando Velas',
        baseEmotion: 'Estresado',
        icon: MingCuteIcons.mgc_wave_line,
        color: FaroColors.pink,
        background: FaroColors.pinkSoft,
      );
    case 'anxious':
      return const MoodDesign(
        label: 'Niebla Protectora',
        baseEmotion: 'Ansioso',
        icon: MingCuteIcons.mgc_fog_line,
        color: FaroColors.apricot,
        background: FaroColors.peach,
      );
    case 'calm':
      return const MoodDesign(
        label: 'Viento en Popa',
        baseEmotion: 'Calmado',
        icon: MingCuteIcons.mgc_sailboat_line,
        color: FaroColors.mint,
        background: FaroColors.mintDeep,
      );
    default:
      return const MoodDesign(
        label: 'Brisa Ligera',
        baseEmotion: 'Neutral',
        icon: MingCuteIcons.mgc_clouds_line,
        color: FaroColors.muted,
        background: FaroColors.paperPill,
      );
  }
}

List<Color> getGradientColors(String mood) {
  switch (mood) {
    case 'happy':
      return const <Color>[
        FaroColors.orange,
        FaroColors.butter,
      ];
    case 'sad':
      return const <Color>[
        FaroColors.purple,
        FaroColors.lavender,
      ];
    case 'neutral':
      return const <Color>[
        FaroColors.surfaceContainerHigh,
        FaroColors.paperPill,
      ];
    case 'stressed':
      return const <Color>[
        FaroColors.pink,
        FaroColors.pinkSoft,
      ];
    case 'anxious':
      return const <Color>[
        FaroColors.apricot,
        FaroColors.peach,
      ];
    case 'calm':
      return const <Color>[
        FaroColors.mint,
        FaroColors.mintDeep,
      ];
    default:
      return const <Color>[
        FaroColors.paperPill,
        FaroColors.surfaceContainerHigh,
      ];
  }
}

String getMonthName(int month) {
  const list = [
    'Enero',
    'Febrero',
    'Marzo',
    'Abril',
    'Mayo',
    'Junio',
    'Julio',
    'Agosto',
    'Septiembre',
    'Octubre',
    'Noviembre',
    'Diciembre',
  ];
  return list[month - 1];
}

String getShortMonthName(int month) {
  const list = [
    'ene',
    'feb',
    'mar',
    'abr',
    'may',
    'jun',
    'jul',
    'ago',
    'sep',
    'oct',
    'nov',
    'dic',
  ];
  return list[month - 1];
}

String formatDiaryDate(DateTime date) {
  return '${date.day} de ${getMonthName(date.month)}, ${date.year}';
}

String formatDiaryShortDate(DateTime date) {
  return '${date.day} ${getShortMonthName(date.month)}';
}

String formatDiaryTime(DateTime date) {
  final hour = date.hour.toString().padLeft(2, '0');
  final minute = date.minute.toString().padLeft(2, '0');
  return '$hour:$minute';
}

String getDiaryDateHeader(DateTime date) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final yesterday = today.subtract(const Duration(days: 1));
  final entryDate = DateTime(date.year, date.month, date.day);

  if (entryDate == today) {
    return 'Hoy';
  }
  if (entryDate == yesterday) {
    return 'Ayer';
  }
  return formatDiaryDate(date);
}

/// FadeInUp with the 60 ms stagger delay from `FaroMotion.stagger`.
class DiaryFadeInUp extends StatefulWidget {
  const DiaryFadeInUp({
    super.key,
    required this.child,
    this.index = 0,
  });

  final Widget child;
  final int index;

  @override
  State<DiaryFadeInUp> createState() => _DiaryFadeInUpState();
}

class _DiaryFadeInUpState extends State<DiaryFadeInUp>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _opacity;
  late final Animation<Offset> _offset;
  bool _started = false;

  @override
  void initState() {
    super.initState();
    final delay = FaroMotion.stagger * widget.index;
    final total = FaroMotion.page + delay;
    _controller = AnimationController(vsync: this, duration: total);
    final start = total.inMilliseconds == 0
        ? 0.0
        : delay.inMilliseconds / total.inMilliseconds;
    final curved = CurvedAnimation(
      parent: _controller,
      curve: Interval(start.clamp(0.0, 0.99), 1.0, curve: FaroMotion.ease),
    );
    _opacity = curved.drive(Tween<double>(begin: 0, end: 1));
    _offset = curved.drive(
      Tween<Offset>(begin: const Offset(0, 0.04), end: Offset.zero),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (reduceMotion) {
      _controller.value = 1;
    } else if (!_started) {
      _started = true;
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _opacity,
      child: SlideTransition(position: _offset, child: widget.child),
    );
  }
}

/// Faro shimmer placeholder used while the diary entries load.
class DiaryShimmerList extends StatelessWidget {
  const DiaryShimmerList({
    super.key,
    this.padding = const EdgeInsets.fromLTRB(16, 12, 16, 24),
    this.includeHero = true,
  });

  final EdgeInsets padding;
  final bool includeHero;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      physics: const NeverScrollableScrollPhysics(),
      padding: padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          if (includeHero) ...<Widget>[
            const FaroShimmerBlock(
              height: 148,
              radius: FaroRadii.card,
              semanticLabel: 'Cargando entrada de hoy',
            ),
            const SizedBox(height: 12),
          ],
          const FaroShimmerBlock(
            height: 96,
            radius: FaroRadii.xl,
            semanticLabel: 'Cargando selector de ánimo',
          ),
          const SizedBox(height: 12),
          const FaroShimmerBlock(
            height: 72,
            radius: FaroRadii.xl,
            semanticLabel: 'Cargando resumen del diario',
          ),
          const SizedBox(height: 10),
          for (int index = 0; index < 3; index++) ...<Widget>[
            const FaroShimmerBlock(
              height: 68,
              radius: FaroRadii.lg,
              semanticLabel: 'Cargando entrada anterior',
            ),
            if (index != 2) const SizedBox(height: 8),
          ],
        ],
      ),
    );
  }
}

/// Faro tonal error panel with a retry action.
class DiaryErrorPanel extends StatelessWidget {
  const DiaryErrorPanel({
    super.key,
    required this.error,
    required this.onRetry,
    this.padding = const EdgeInsets.fromLTRB(16, 24, 16, 24),
  });

  final Object error;
  final VoidCallback onRetry;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Semantics(
            container: true,
            liveRegion: true,
            child: Container(
              key: const ValueKey('diary_error_panel'),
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
                      'Error al cargar la bitácora: $error',
                      style: FaroText.bodyMd.copyWith(
                        color: FaroColors.pinkInk,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          Align(
            alignment: Alignment.centerLeft,
            child: FaroPressable(
              key: const ValueKey('diary_retry_button'),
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
