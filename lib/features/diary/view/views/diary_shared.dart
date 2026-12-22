import 'package:flutter/material.dart';
import 'package:ming_cute_icons/ming_cute_icons.dart';
import 'package:vessel_app/shared/ui/app_alert.dart';
import 'package:vessel_app/shared/ui/app_button.dart';
import 'package:vessel_app/shared/ui/shimmer_skeleton.dart';
import 'package:vessel_app/shared/ui/tokens.dart';

/// Nautical theme color constants for the Diary feature.
///
/// Every value is an alias of an `AppColors` token so legacy diary widgets
/// (such as the calendar view) keep compiling without introducing new hex
/// literals.
class NauticalColors {
  // Burgundy / Rose
  static const Color burgundy = AppColors.primary;
  static const Color rose = AppColors.primary;
  static const Color roseLight = AppColors.primaryFixed;
  static const Color roseAccent = AppColors.primaryContainer;

  // Nautical Teal
  static const Color tealDark = AppColors.tertiary;
  static const Color tealMedium = AppColors.tertiary;
  static const Color tealLight = AppColors.tertiary;
  static const Color tealSurface = AppColors.tertiaryFixed;

  // Parchment & Creams
  static const Color parchment = AppColors.surface;
  static const Color parchmentCard = AppColors.surfaceContainerLowest;
  static const Color background = AppColors.surface;
  static const Color borderGold = AppColors.outlineVariant;
  static const Color borderLight = AppColors.outlineVariant;

  // Text
  static const Color textDark = AppColors.onSurface;
  static const Color textMedium = AppColors.onSurfaceVariant;
  static const Color textMuted = AppColors.outline;
}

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
    this.background = AppColors.surfaceContainer,
  });
}

MoodDesign getMoodDetails(String mood) {
  switch (mood) {
    case 'happy':
      return const MoodDesign(
        label: 'Mar Calmo y Soleado',
        baseEmotion: 'Feliz',
        icon: MingCuteIcons.mgc_sun_line,
        color: AppColors.primary,
        background: AppColors.primaryFixed,
      );
    case 'sad':
      return const MoodDesign(
        label: 'Lluvia Purificadora',
        baseEmotion: 'Triste',
        icon: MingCuteIcons.mgc_rain_line,
        color: AppColors.onSurfaceVariant,
        background: AppColors.surfaceContainer,
      );
    case 'neutral':
      return const MoodDesign(
        label: 'Brisa Ligera',
        baseEmotion: 'Neutral',
        icon: MingCuteIcons.mgc_clouds_line,
        color: AppColors.tertiary,
        background: AppColors.tertiaryFixed,
      );
    case 'stressed':
      return const MoodDesign(
        label: 'Ajustando Velas',
        baseEmotion: 'Estresado',
        icon: MingCuteIcons.mgc_wave_line,
        color: AppColors.error,
        background: AppColors.errorContainer,
      );
    case 'anxious':
      return const MoodDesign(
        label: 'Niebla Protectora',
        baseEmotion: 'Ansioso',
        icon: MingCuteIcons.mgc_fog_line,
        color: AppColors.onPrimaryContainer,
        background: AppColors.primaryFixed,
      );
    case 'calm':
      return const MoodDesign(
        label: 'Viento en Popa',
        baseEmotion: 'Calmado',
        icon: MingCuteIcons.mgc_sailboat_line,
        color: AppColors.tertiary,
        background: AppColors.tertiaryFixed,
      );
    default:
      return const MoodDesign(
        label: 'Brisa Ligera',
        baseEmotion: 'Neutral',
        icon: MingCuteIcons.mgc_clouds_line,
        color: AppColors.secondary,
        background: AppColors.surfaceContainer,
      );
  }
}

List<Color> getGradientColors(String mood) {
  switch (mood) {
    case 'happy':
      return const <Color>[
        AppColors.primary,
        AppColors.primaryContainer,
      ];
    case 'sad':
      return const <Color>[
        AppColors.secondary,
        AppColors.onSecondaryFixedVariant,
      ];
    case 'neutral':
      return const <Color>[
        AppColors.secondary,
        AppColors.tertiary,
      ];
    case 'stressed':
      return const <Color>[
        AppColors.error,
        AppColors.onPrimaryContainer,
      ];
    case 'anxious':
      return const <Color>[
        AppColors.onPrimaryContainer,
        AppColors.primaryContainer,
      ];
    case 'calm':
      return const <Color>[
        AppColors.tertiary,
        AppColors.tertiaryContainer,
      ];
    default:
      return const <Color>[
        AppColors.secondary,
        AppColors.tertiary,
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

/// FadeInUp with the 60 ms stagger delay from `AppMotion.standard`.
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
    final motion = AppMotion.standard;
    final delay = motion.stagger * widget.index;
    final total = motion.page + delay;
    _controller = AnimationController(vsync: this, duration: total);
    final start = total.inMilliseconds == 0
        ? 0.0
        : delay.inMilliseconds / total.inMilliseconds;
    final curved = CurvedAnimation(
      parent: _controller,
      curve: Interval(start.clamp(0.0, 0.99), 1.0, curve: motion.pageCurve),
    );
    _opacity = curved.drive(Tween<double>(begin: 0, end: 1));
    _offset = curved.drive(
      Tween<Offset>(begin: const Offset(0, 0.06), end: Offset.zero),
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

/// Shimmer placeholder used while the diary entries load.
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
    final radii = AppRadii.standard;
    return SingleChildScrollView(
      physics: const NeverScrollableScrollPhysics(),
      padding: padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          if (includeHero) ...<Widget>[
            ShimmerSkeleton.box(
              height: 148,
              radius: radii.card,
              semanticLabel: 'Cargando entrada de hoy',
            ),
            const SizedBox(height: 12),
          ],
          ShimmerSkeleton.box(
            height: 96,
            radius: radii.tile,
            semanticLabel: 'Cargando selector de ánimo',
          ),
          const SizedBox(height: 12),
          ShimmerSkeleton.box(
            height: 72,
            radius: radii.tile,
            semanticLabel: 'Cargando resumen del diario',
          ),
          const SizedBox(height: 10),
          for (int index = 0; index < 3; index++) ...<Widget>[
            ShimmerSkeleton.box(
              height: 68,
              radius: radii.xl,
              semanticLabel: 'Cargando entrada anterior',
            ),
            if (index != 2) const SizedBox(height: 8),
          ],
        ],
      ),
    );
  }
}

/// Tonal error panel with an [AppAlert] and a retry [AppButton].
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
          AppAlert(
            tone: AppAlertTone.error,
            message: 'Error al cargar la bitácora: $error',
          ),
          const SizedBox(height: 14),
          Align(
            alignment: Alignment.centerLeft,
            child: AppButton(
              label: 'Reintentar',
              icon: Icons.refresh_rounded,
              variant: AppButtonVariant.tonal,
              expand: false,
              onPressed: onRetry,
            ),
          ),
        ],
      ),
    );
  }
}
