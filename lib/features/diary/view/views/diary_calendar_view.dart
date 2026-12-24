import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ming_cute_icons/ming_cute_icons.dart';
import 'package:vessel_app/database/database.dart';
import 'package:vessel_app/shared/ui/faro_tokens.dart';
import 'package:vessel_app/shared/ui/press_scale.dart';
import '../../viewmodel/diary_vm.dart';
import 'diary_shared.dart';

class _FaroMood {
  const _FaroMood({
    required this.rail,
    required this.soft,
    required this.strong,
    required this.accent,
  });

  final Color rail;
  final Color soft;
  final Color strong;
  final Color accent;
}

const _FaroMood _happyMood = _FaroMood(
  rail: FaroColors.orange,
  soft: FaroColors.butter,
  strong: FaroColors.orangeDeep,
  accent: FaroColors.spark,
);
const _FaroMood _sadMood = _FaroMood(
  rail: FaroColors.purple,
  soft: FaroColors.lavender,
  strong: FaroColors.purpleInk,
  accent: FaroColors.purpleTint,
);
const _FaroMood _neutralMood = _FaroMood(
  rail: FaroColors.muted,
  soft: FaroColors.paperPill,
  strong: FaroColors.muted,
  accent: FaroColors.muted,
);
const _FaroMood _stressedMood = _FaroMood(
  rail: FaroColors.pink,
  soft: FaroColors.pinkSoft,
  strong: FaroColors.pinkInk,
  accent: FaroColors.pinkInk,
);
const _FaroMood _anxiousMood = _FaroMood(
  rail: FaroColors.apricot,
  soft: FaroColors.peach,
  strong: FaroColors.faceInk,
  accent: FaroColors.apricotDeep,
);
const _FaroMood _calmMood = _FaroMood(
  rail: FaroColors.mintDeep,
  soft: FaroColors.mint,
  strong: FaroColors.mintInk,
  accent: FaroColors.mintInk,
);

_FaroMood _faroMood(String mood) {
  switch (mood) {
    case 'happy':
      return _happyMood;
    case 'sad':
      return _sadMood;
    case 'neutral':
      return _neutralMood;
    case 'stressed':
      return _stressedMood;
    case 'anxious':
      return _anxiousMood;
    case 'calm':
      return _calmMood;
    default:
      return _neutralMood;
  }
}

Color _moodSegmentEnd(String mood) {
  switch (mood) {
    case 'happy':
      return FaroColors.orangeDeep;
    case 'sad':
      return FaroColors.purpleDeep;
    case 'neutral':
      return FaroColors.muted;
    case 'stressed':
      return FaroColors.pink;
    case 'anxious':
      return FaroColors.apricotDeep;
    case 'calm':
      return FaroColors.mintDeep;
    default:
      return FaroColors.muted;
  }
}

Color _cellBackground(String mood) {
  switch (mood) {
    case 'happy':
      return FaroColors.orange.withValues(alpha: 0.17);
    case 'sad':
      return FaroColors.lavender.withValues(alpha: 0.42);
    case 'neutral':
      return FaroColors.surfaceContainerHigh.withValues(alpha: 0.92);
    case 'stressed':
      return FaroColors.pink.withValues(alpha: 0.15);
    case 'anxious':
      return FaroColors.apricot.withValues(alpha: 0.34);
    case 'calm':
      return FaroColors.mint.withValues(alpha: 0.36);
    default:
      return FaroColors.surfaceContainerHigh.withValues(alpha: 0.92);
  }
}

int _wordCount(String content) {
  return content
      .trim()
      .split(RegExp(r'\s+'))
      .where((word) => word.isNotEmpty)
      .length;
}

int _readingSeconds(int words) {
  if (words <= 0) return 1;
  return (words / 3).round().clamp(1, 9999);
}

String _weekdayShort(DateTime date) {
  const days = <String>['Dom', 'Lun', 'Mar', 'Mié', 'Jue', 'Vie', 'Sáb'];
  return days[date.weekday % 7];
}

String _weekdayLong(DateTime date) {
  const days = <String>[
    'lunes',
    'martes',
    'miércoles',
    'jueves',
    'viernes',
    'sábado',
    'domingo',
  ];
  return days[date.weekday - 1];
}

bool _isSameDay(DateTime a, DateTime b) {
  return a.year == b.year && a.month == b.month && a.day == b.day;
}

class DiaryCalendarView extends ConsumerWidget {
  final Function(DiaryEntry) onOpenDetail;
  final VoidCallback onAddEntry;

  const DiaryCalendarView({
    super.key,
    required this.onOpenDetail,
    required this.onAddEntry,
  });

  String _getMoodEmoji(String mood) {
    switch (mood) {
      case 'happy':
        return '☀️';
      case 'sad':
        return '🌧️';
      case 'neutral':
        return '☁️';
      case 'stressed':
        return '🌊';
      case 'anxious':
        return '🌫️';
      case 'calm':
        return '⛵';
      default:
        return '☁️';
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stateAsync = ref.watch(diaryVmProvider);
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;

    return stateAsync.when(
      data: (state) {
        final activeDate = state.selectedFilterDate;
        final now = DateTime.now();
        final nowDate = DateTime(now.year, now.month, now.day);
        final monthName = getMonthName(activeDate.month);

        final monthEntries = state.entries
            .where(
              (entry) =>
                  entry.date.year == activeDate.year &&
                  entry.date.month == activeDate.month,
            )
            .toList();

        final totalEntries = monthEntries.length;

        int maxWordCount = 0;
        DiaryEntry? longestEntry;
        for (final entry in monthEntries) {
          final words = _wordCount(entry.content);
          if (words > maxWordCount) {
            maxWordCount = words;
            longestEntry = entry;
          }
        }

        String predominantMood = 'Ninguno';
        IconData predominantIcon = MingCuteIcons.mgc_clouds_line;
        String predominantEmotion = '';
        Color predominantColor = FaroColors.muted;
        final moodCounts = <String, int>{};
        for (final entry in monthEntries) {
          moodCounts[entry.mood] = (moodCounts[entry.mood] ?? 0) + 1;
        }
        if (monthEntries.isNotEmpty) {
          String bestMood = 'neutral';
          int maxCount = -1;
          moodCounts.forEach((key, value) {
            if (value > maxCount) {
              maxCount = value;
              bestMood = key;
            }
          });
          final details = getMoodDetails(bestMood);
          final palette = _faroMood(bestMood);
          predominantMood = details.label;
          predominantEmotion = details.baseEmotion;
          predominantIcon = details.icon;
          predominantColor = palette.rail;
        }

        final entriesByDay = <int, List<DiaryEntry>>{};
        for (final entry in monthEntries) {
          entriesByDay.putIfAbsent(entry.date.day, () => <DiaryEntry>[]).add(entry);
        }
        for (final dayEntries in entriesByDay.values) {
          dayEntries.sort((a, b) => b.date.compareTo(a.date));
        }

        final firstDayOfMonth = DateTime(activeDate.year, activeDate.month, 1);
        final daysInMonth =
            DateTime(activeDate.year, activeDate.month + 1, 0).day;
        final startOffset = firstDayOfMonth.weekday % 7;

        final isCurrentMonth = activeDate.year > now.year ||
            (activeDate.year == now.year && activeDate.month >= now.month);

        final weekCount =
            ((startOffset + daysInMonth - 1) ~/ 7) + 1;
        final weekCounts = List<int>.filled(weekCount, 0);
        for (final entry in monthEntries) {
          final bucket = ((entry.date.day - 1 + startOffset) ~/ 7)
              .clamp(0, weekCount - 1);
          weekCounts[bucket]++;
        }

        final previousMonth = DateTime(activeDate.year, activeDate.month - 1, 1);
        final previousCount = state.entries
            .where(
              (entry) =>
                  entry.date.year == previousMonth.year &&
                  entry.date.month == previousMonth.month,
            )
            .length;
        final delta = totalEntries - previousCount;

        final selectedDayEntries =
            entriesByDay[activeDate.day] ?? const <DiaryEntry>[];
        final sortedMoodCounts = moodCounts.entries.toList()
          ..sort((a, b) => b.value.compareTo(a.value));

        return SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              DiaryFadeInUp(
                index: 0,
                child: _buildMonthNav(
                  context: context,
                  ref: ref,
                  activeDate: activeDate,
                  monthName: monthName,
                  isCurrentMonth: isCurrentMonth,
                ),
              ),
              const SizedBox(height: 10),
              DiaryFadeInUp(
                index: 1,
                child: _buildStatsCard(
                  monthName: monthName,
                  totalEntries: totalEntries,
                  daysInMonth: daysInMonth,
                  weekCounts: weekCounts,
                  delta: delta,
                  previousMonth: previousMonth,
                  predominantMood: predominantMood,
                  predominantEmotion: predominantEmotion,
                  predominantIcon: predominantIcon,
                  predominantColor: predominantColor,
                  moodCounts: sortedMoodCounts,
                  maxWordCount: maxWordCount,
                  longestEntry: longestEntry,
                  reduceMotion: reduceMotion,
                ),
              ),
              const SizedBox(height: 10),
              DiaryFadeInUp(
                index: 2,
                child: _buildCalendarCard(
                  ref: ref,
                  activeDate: activeDate,
                  monthName: monthName,
                  daysInMonth: daysInMonth,
                  startOffset: startOffset,
                  entriesByDay: entriesByDay,
                  nowDate: nowDate,
                  moodCounts: sortedMoodCounts,
                  reduceMotion: reduceMotion,
                ),
              ),
              const SizedBox(height: 14),
              DiaryFadeInUp(
                index: 3,
                child: _buildPreviewSection(
                  activeDate: activeDate,
                  entries: selectedDayEntries,
                  reduceMotion: reduceMotion,
                ),
              ),
            ],
          ),
        );
      },
      loading: () => const DiaryShimmerList(
        includeHero: false,
        padding: EdgeInsets.fromLTRB(16, 12, 16, 24),
      ),
      error: (error, stackTrace) => DiaryErrorPanel(
        error: error,
        onRetry: () => ref.read(diaryVmProvider.notifier).refresh(),
        padding: const EdgeInsets.fromLTRB(16, 24, 16, 24),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Header de mes
  // ---------------------------------------------------------------------------

  Widget _buildMonthNav({
    required BuildContext context,
    required WidgetRef ref,
    required DateTime activeDate,
    required String monthName,
    required bool isCurrentMonth,
  }) {
    return Container(
      constraints: const BoxConstraints(minHeight: 64),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[
            FaroColors.lavender.withValues(alpha: 0.62),
            FaroColors.paper.withValues(alpha: 0.84),
            FaroColors.mint.withValues(alpha: 0.36),
          ],
          stops: const <double>[0, 0.54, 1],
        ),
        borderRadius: BorderRadius.circular(FaroRadii.xl),
        border: Border.all(
          color: FaroColors.paper.withValues(alpha: 0.92),
        ),
        boxShadow: FaroShadows.card,
      ),
      child: Row(
        children: <Widget>[
          _CircleIconButton(
            icon: MingCuteIcons.mgc_arrow_left_line,
            semanticLabel: 'Mes anterior',
            onTap: () {
              final previous = DateTime(
                activeDate.year,
                activeDate.month - 1,
                1,
              );
              ref.read(diaryVmProvider.notifier).setFilterDate(previous);
            },
          ),
          Expanded(
            child: Semantics(
              container: true,
              label: '$monthName ${activeDate.year}',
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: FaroColors.paper.withValues(alpha: 0.76),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: FaroColors.purple.withValues(alpha: 0.22),
                      ),
                    ),
                    child: const Icon(
                      MingCuteIcons.mgc_calendar_line,
                      size: 17,
                      color: FaroColors.purpleInk,
                    ),
                  ),
                  const SizedBox(width: 7),
                  Flexible(
                    child: Text(
                      monthName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: FaroText.titleTile.copyWith(
                        fontSize: 25,
                        height: 28 / 25,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -1,
                        color: FaroColors.ink,
                      ),
                    ),
                  ),
                  const SizedBox(width: 7),
                  PressScale(
                    onTap: () => _pickMonth(context, ref, activeDate),
                    scale: 0.96,
                    semanticLabel:
                        'Elegir mes y año: $monthName ${activeDate.year}',
                    child: ExcludeSemantics(
                      child: SizedBox(
                        height: 44,
                        child: Center(
                          child: Container(
                            height: 30,
                            padding: const EdgeInsets.fromLTRB(10, 0, 8, 0),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: <Color>[
                                  FaroColors.paper.withValues(alpha: 0.9),
                                  FaroColors.lavender.withValues(alpha: 0.72),
                                ],
                              ),
                              borderRadius:
                                  BorderRadius.circular(FaroRadii.full),
                              border: Border.all(
                                color:
                                    FaroColors.purple.withValues(alpha: 0.26),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: <Widget>[
                                Text(
                                  '${activeDate.year}',
                                  style: FaroText.bodyMd.copyWith(
                                    fontSize: 11.5,
                                    height: 15 / 11.5,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -0.115,
                                    color: FaroColors.purpleInk,
                                  ),
                                ),
                                const SizedBox(width: 2),
                                const Icon(
                                  MingCuteIcons.mgc_down_line,
                                  size: 13,
                                  color: FaroColors.purpleInk,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          _CircleIconButton(
            icon: MingCuteIcons.mgc_arrow_right_line,
            semanticLabel: 'Mes siguiente',
            onTap: isCurrentMonth
                ? null
                : () {
                    final next = DateTime(
                      activeDate.year,
                      activeDate.month + 1,
                      1,
                    );
                    ref.read(diaryVmProvider.notifier).setFilterDate(next);
                  },
          ),
        ],
      ),
    );
  }

  Future<void> _pickMonth(
    BuildContext context,
    WidgetRef ref,
    DateTime activeDate,
  ) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: activeDate,
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
      initialDatePickerMode: DatePickerMode.year,
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: FaroColors.lavenderDeep,
              onPrimary: FaroColors.onPurple,
              surface: FaroColors.surface,
              onSurface: FaroColors.ink,
              onSurfaceVariant: FaroColors.muted,
              outline: FaroColors.hairline,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null && context.mounted) {
      ref.read(diaryVmProvider.notifier).setFilterDate(picked);
    }
  }

  // ---------------------------------------------------------------------------
  // Estadísticas del mes
  // ---------------------------------------------------------------------------

  Widget _buildStatsCard({
    required String monthName,
    required int totalEntries,
    required int daysInMonth,
    required List<int> weekCounts,
    required int delta,
    required DateTime previousMonth,
    required String predominantMood,
    required String predominantEmotion,
    required IconData predominantIcon,
    required Color predominantColor,
    required List<MapEntry<String, int>> moodCounts,
    required int maxWordCount,
    required DiaryEntry? longestEntry,
    required bool reduceMotion,
  }) {
    final weeks = weekCounts.length;
    final average = weeks == 0 ? 0.0 : totalEntries / weeks;
    final averageLabel = average.toStringAsFixed(1).replaceAll('.', ',');
    final monthShort = getShortMonthName(previousMonth.month);
    final deltaLabel = '${delta >= 0 ? '+' : ''}$delta vs. $monthShort';
    final predominantPercent = totalEntries == 0
        ? 0
        : ((moodCounts.isNotEmpty ? moodCounts.first.value : 0) * 100 / totalEntries)
            .round();

    return ClipRRect(
      borderRadius: BorderRadius.circular(FaroRadii.card),
      child: Container(
        decoration: BoxDecoration(
          color: FaroColors.paper,
          borderRadius: BorderRadius.circular(FaroRadii.card),
          border: Border.all(
            color: FaroColors.paper.withValues(alpha: 0.92),
          ),
          boxShadow: FaroShadows.card,
        ),
        child: Stack(
          children: <Widget>[
            Positioned(
              right: -36,
              top: -44,
              child: Container(
                width: 190,
                height: 160,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: <Color>[
                      FaroColors.pinkSoft.withValues(alpha: 0.30),
                      FaroColors.pinkSoft.withValues(alpha: 0),
                    ],
                  ),
                ),
              ),
            ),
            Positioned(
              left: -40,
              bottom: -50,
              child: Container(
                width: 190,
                height: 170,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: <Color>[
                      FaroColors.lavender.withValues(alpha: 0.28),
                      FaroColors.lavender.withValues(alpha: 0),
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      const _Squircle(
                        size: 32,
                        radius: 12,
                        background: FaroColors.lavender,
                        foreground: FaroColors.purpleInk,
                        icon: MingCuteIcons.mgc_trending_up_line,
                        iconSize: 17,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Estadísticas de $monthName',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: FaroText.titleSection.copyWith(
                            fontSize: 17,
                            height: 20 / 17,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -0.51,
                            color: FaroColors.ink,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        height: 26,
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        decoration: BoxDecoration(
                          color: FaroColors.mint.withValues(alpha: 0.62),
                          borderRadius: BorderRadius.circular(FaroRadii.full),
                          border: Border.all(
                            color: FaroColors.mintDeep.withValues(alpha: 0.22),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            const Icon(
                              MingCuteIcons.mgc_calendar_line,
                              size: 12,
                              color: FaroColors.mintInk,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              '$totalEntries ${totalEntries == 1 ? 'registro' : 'registros'}',
                              style: FaroText.labelXs.copyWith(
                                color: FaroColors.mintInk,
                                letterSpacing: 0.3,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  // Entradas
                  Container(
                    padding: const EdgeInsets.fromLTRB(13, 12, 13, 12),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: <Color>[
                          Color.alphaBlend(
                            FaroColors.lavender.withValues(alpha: 0.24),
                            FaroColors.paper,
                          ),
                          FaroColors.paper,
                          Color.alphaBlend(
                            FaroColors.orange.withValues(alpha: 0.17),
                            FaroColors.paper,
                          ),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(26),
                      border: Border.all(
                        color: FaroColors.hairline.withValues(alpha: 0.9),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        Row(
                          children: <Widget>[
                            const _Squircle(
                              size: 32,
                              radius: 12,
                              background: FaroColors.mint,
                              foreground: FaroColors.mintInk,
                              icon: MingCuteIcons.mgc_book_5_line,
                              iconSize: 17,
                            ),
                            const SizedBox(width: 9),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: <Widget>[
                                  Text(
                                    'Entradas',
                                    style: FaroText.bodyMd.copyWith(
                                      fontSize: 11.5,
                                      height: 14 / 11.5,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 0.115,
                                      color: FaroColors.ink,
                                    ),
                                  ),
                                  const SizedBox(height: 1),
                                  Text(
                                    '$monthName · $totalEntries de $daysInMonth días',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: FaroText.bodySm.copyWith(
                                      fontSize: 10.5,
                                      height: 13 / 10.5,
                                      fontWeight: FontWeight.w700,
                                      color: FaroColors.muted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 6),
                            Container(
                              height: 24,
                              padding: const EdgeInsets.symmetric(horizontal: 9),
                              decoration: BoxDecoration(
                                color: FaroColors.mint.withValues(alpha: 0.66),
                                borderRadius:
                                    BorderRadius.circular(FaroRadii.full),
                                border: Border.all(
                                  color: FaroColors.mintDeep
                                      .withValues(alpha: 0.24),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: <Widget>[
                                  const Icon(
                                    MingCuteIcons.mgc_trending_up_line,
                                    size: 11,
                                    color: FaroColors.mintInk,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    deltaLabel,
                                    style: FaroText.labelXs.copyWith(
                                      color: FaroColors.mintInk,
                                      letterSpacing: -0.05,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: <Widget>[
                            SizedBox(
                              width: 74,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: <Widget>[
                                  Text(
                                    '$totalEntries',
                                    style: FaroText.displayScore.copyWith(
                                      fontSize: 38,
                                      height: 34 / 38,
                                      fontWeight: FontWeight.w900,
                                      letterSpacing: -2.09,
                                      color: FaroColors.ink,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '$averageLabel por semana',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: FaroText.bodySm.copyWith(
                                      fontSize: 10.5,
                                      height: 13 / 10.5,
                                      fontWeight: FontWeight.w700,
                                      color: FaroColors.muted,
                                    ),
                                  ),
                                  const SizedBox(height: 1),
                                  Text(
                                    '$totalEntries · $weeks semanas',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: FaroText.labelXs.copyWith(
                                      color: FaroColors.purpleInk,
                                      letterSpacing: 0.19,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _WeekBarChart(
                                counts: weekCounts,
                                reduceMotion: reduceMotion,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  // Clima predominante
                  Container(
                    padding: const EdgeInsets.fromLTRB(13, 12, 13, 12),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: <Color>[
                          Color.alphaBlend(
                            FaroColors.mint.withValues(alpha: 0.28),
                            FaroColors.paper,
                          ),
                          FaroColors.paper,
                          Color.alphaBlend(
                            FaroColors.butter.withValues(alpha: 0.17),
                            FaroColors.paper,
                          ),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(26),
                      border: Border.all(
                        color: FaroColors.hairline.withValues(alpha: 0.9),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        Row(
                          children: <Widget>[
                            const _Squircle(
                              size: 32,
                              radius: 12,
                              background: FaroColors.lavender,
                              foreground: FaroColors.purpleInk,
                              icon: MingCuteIcons.mgc_compass_line,
                              iconSize: 17,
                            ),
                            const SizedBox(width: 9),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: <Widget>[
                                  Text(
                                    'Clima Predominante',
                                    style: FaroText.bodyMd.copyWith(
                                      fontSize: 11.5,
                                      height: 14 / 11.5,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 0.115,
                                      color: FaroColors.ink,
                                    ),
                                  ),
                                  const SizedBox(height: 1),
                                  Text(
                                    'El viento que más sopló este mes',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: FaroText.bodySm.copyWith(
                                      fontSize: 10.5,
                                      height: 13 / 10.5,
                                      fontWeight: FontWeight.w700,
                                      color: FaroColors.muted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: <Widget>[
                            Container(
                              width: 56,
                              height: 56,
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: <Color>[
                                    Color.alphaBlend(
                                      FaroColors.paper.withValues(alpha: 0.9),
                                      predominantColor,
                                    ),
                                    Color.alphaBlend(
                                      FaroColors.paper.withValues(alpha: 0.22),
                                      predominantColor,
                                    ),
                                  ],
                                ),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: predominantColor.withValues(alpha: 0.3),
                                ),
                                boxShadow: <BoxShadow>[
                                  BoxShadow(
                                    color: predominantColor.withValues(alpha: 0.55),
                                    blurRadius: 20,
                                    spreadRadius: -14,
                                    offset: const Offset(0, 10),
                                  ),
                                ],
                              ),
                              child: Icon(
                                predominantIcon,
                                size: 31,
                                color: predominantColor,
                              ),
                            ),
                            const SizedBox(width: 11),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: <Widget>[
                                  Text(
                                    predominantMood,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: FaroText.titleTile.copyWith(
                                      fontSize: 19,
                                      height: 21 / 19,
                                      fontWeight: FontWeight.w900,
                                      letterSpacing: -0.665,
                                      color: FaroColors.ink,
                                    ),
                                  ),
                                  if (predominantEmotion.isNotEmpty) ...<Widget>[
                                    const SizedBox(height: 4),
                                    Container(
                                      height: 24,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 9,
                                      ),
                                      decoration: BoxDecoration(
                                        color: predominantColor.withValues(
                                          alpha: 0.18,
                                        ),
                                        borderRadius:
                                            BorderRadius.circular(FaroRadii.full),
                                        border: Border.all(
                                          color: predominantColor.withValues(
                                            alpha: 0.32,
                                          ),
                                        ),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: <Widget>[
                                          Icon(
                                            predominantIcon,
                                            size: 11,
                                            color: predominantColor,
                                          ),
                                          const SizedBox(width: 4),
                                          Text(
                                            predominantEmotion,
                                            style: FaroText.labelXs.copyWith(
                                              fontSize: 10,
                                              height: 13 / 10,
                                              color: predominantColor,
                                              letterSpacing: 0.1,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              mainAxisSize: MainAxisSize.min,
                              children: <Widget>[
                                Text(
                                  '$predominantPercent%',
                                  style: FaroText.bodyMd.copyWith(
                                    fontSize: 12,
                                    height: 15 / 12,
                                    fontWeight: FontWeight.w800,
                                    color: FaroColors.ink,
                                  ),
                                ),
                                Text(
                                  'de los registros',
                                  style: FaroText.bodySm.copyWith(
                                    fontSize: 10.5,
                                    height: 13 / 10.5,
                                    fontWeight: FontWeight.w700,
                                    color: FaroColors.muted,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: 11),
                        Container(
                          padding: const EdgeInsets.only(top: 9),
                          decoration: BoxDecoration(
                            border: Border(
                              top: BorderSide(
                                color: FaroColors.hairline.withValues(alpha: 0.95),
                              ),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: <Widget>[
                              Row(
                                children: <Widget>[
                                  Text(
                                    'REPARTO POR ÁNIMO',
                                    style: FaroText.labelXs.copyWith(
                                      fontSize: 10,
                                      height: 13 / 10,
                                      letterSpacing: 1.4,
                                      color: FaroColors.muted,
                                    ),
                                  ),
                                  const Spacer(),
                                  Text(
                                    '$totalEntries ${totalEntries == 1 ? 'registro' : 'registros'}',
                                    style: FaroText.bodySm.copyWith(
                                      fontSize: 10,
                                      height: 13 / 10,
                                      fontWeight: FontWeight.w700,
                                      color: FaroColors.muted,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              _DistroBar(
                                moodCounts: moodCounts,
                                total: totalEntries,
                                reduceMotion: reduceMotion,
                              ),
                              if (moodCounts.isNotEmpty) ...<Widget>[
                                const SizedBox(height: 7),
                                Wrap(
                                  spacing: 10,
                                  runSpacing: 4,
                                  children: <Widget>[
                                    for (final entry in moodCounts)
                                      _distroLegendItem(
                                        entry.key,
                                        entry.value,
                                        totalEntries,
                                      ),
                                  ],
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (longestEntry != null) ...<Widget>[
                    const SizedBox(height: 10),
                    _buildReflectionCard(
                      entry: longestEntry,
                      maxWordCount: maxWordCount,
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _distroLegendItem(String mood, int count, int total) {
    final details = getMoodDetails(mood);
    final palette = _faroMood(mood);
    final percent = total == 0 ? 0 : (count * 100 / total).round();
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(
            color: palette.rail,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 4),
        Text(
          '${details.baseEmotion} $percent%',
          style: FaroText.labelXs.copyWith(
            fontSize: 10,
            height: 13 / 10,
            color: FaroColors.muted,
          ),
        ),
      ],
    );
  }

  Widget _buildReflectionCard({
    required DiaryEntry entry,
    required int maxWordCount,
  }) {
    final details = getMoodDetails(entry.mood);
    final palette = _faroMood(entry.mood);
    final time = formatDiaryTime(entry.date);
    final dateLabel =
        '${_weekdayShort(entry.date)} ${entry.date.day} · ${getShortMonthName(entry.date.month)}';

    return Semantics(
      container: true,
      label:
          'Mayor reflexión mensual: "${entry.title}", $maxWordCount palabras, ${details.baseEmotion}, $dateLabel',
      child: Container(
        constraints: const BoxConstraints(minHeight: 92),
        padding: const EdgeInsets.fromLTRB(13, 12, 13, 12),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: <Color>[
              Color.alphaBlend(
                FaroColors.butter.withValues(alpha: 0.30),
                FaroColors.paper,
              ),
              FaroColors.paper,
              Color.alphaBlend(
                FaroColors.apricot.withValues(alpha: 0.22),
                FaroColors.paper,
              ),
            ],
          ),
          borderRadius: BorderRadius.circular(26),
          border: Border.all(
            color: FaroColors.orangeDeep.withValues(alpha: 0.28),
          ),
          boxShadow: <BoxShadow>[
            BoxShadow(
              color: FaroColors.faceInk.withValues(alpha: 0.55),
              blurRadius: 24,
              spreadRadius: -20,
              offset: const Offset(0, 12),
            ),
          ],
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: <Widget>[
            const _Squircle(
              size: 38,
              radius: 14,
              background: FaroColors.butter,
              foreground: FaroColors.faceInk,
              icon: MingCuteIcons.mgc_quill_pen_line,
              iconSize: 20,
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      const Icon(
                        MingCuteIcons.mgc_trending_up_line,
                        size: 11,
                        color: FaroColors.muted,
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          'Mayor reflexión mensual',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: FaroText.bodySm.copyWith(
                            fontSize: 11,
                            height: 14 / 11,
                            fontWeight: FontWeight.w800,
                            color: FaroColors.muted,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        height: 22,
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        decoration: BoxDecoration(
                          color: FaroColors.butter.withValues(alpha: 0.68),
                          borderRadius: BorderRadius.circular(FaroRadii.full),
                          border: Border.all(
                            color: FaroColors.orangeDeep.withValues(alpha: 0.30),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            const Icon(
                              MingCuteIcons.mgc_quill_pen_line,
                              size: 10,
                              color: FaroColors.faceInk,
                            ),
                            const SizedBox(width: 3),
                            Text(
                              '$maxWordCount palabras',
                              style: FaroText.labelXs.copyWith(
                                fontSize: 10,
                                height: 12 / 10,
                                color: FaroColors.faceInk,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '"${entry.title}"',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: FaroText.titleTile.copyWith(
                      fontSize: 18,
                      height: 21 / 18,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -0.54,
                      color: FaroColors.ink,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 5,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: <Widget>[
                      _MetaChip(
                        icon: MingCuteIcons.mgc_calendar_line,
                        text: dateLabel,
                      ),
                      _MetaChip(
                        leading: Container(
                          width: 6,
                          height: 6,
                          decoration: BoxDecoration(
                            color: palette.rail,
                            shape: BoxShape.circle,
                          ),
                        ),
                        text: details.baseEmotion,
                      ),
                      _MetaChip(
                        icon: MingCuteIcons.mgc_time_line,
                        text: time,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Grilla del calendario
  // ---------------------------------------------------------------------------

  Widget _buildCalendarCard({
    required WidgetRef ref,
    required DateTime activeDate,
    required String monthName,
    required int daysInMonth,
    required int startOffset,
    required Map<int, List<DiaryEntry>> entriesByDay,
    required DateTime nowDate,
    required List<MapEntry<String, int>> moodCounts,
    required bool reduceMotion,
  }) {
    final totalCells = ((startOffset + daysInMonth + 6) ~/ 7) * 7;

    return ClipRRect(
      borderRadius: BorderRadius.circular(FaroRadii.card),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: FaroColors.paper,
          borderRadius: BorderRadius.circular(FaroRadii.card),
          border: Border.all(
            color: FaroColors.paper.withValues(alpha: 0.92),
          ),
          boxShadow: FaroShadows.card,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              children: <Widget>[
                for (int index = 0; index < 7; index++)
                  Expanded(
                    child: Center(
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 3),
                        decoration: BoxDecoration(
                          color: (index == 0 || index == 6)
                              ? FaroColors.lavender.withValues(alpha: 0.34)
                              : null,
                          borderRadius: BorderRadius.circular(FaroRadii.full),
                        ),
                        child: Text(
                          const <String>[
                            'DOM',
                            'LUN',
                            'MAR',
                            'MIE',
                            'JUE',
                            'VIE',
                            'SAB',
                          ][index],
                          textAlign: TextAlign.center,
                          style: FaroText.labelXs.copyWith(
                            fontSize: 9.5,
                            height: 12 / 9.5,
                            letterSpacing: 1.045,
                            color: (index == 0 || index == 6)
                                ? FaroColors.purpleInk
                                : FaroColors.muted,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            Container(
              height: 1,
              margin: const EdgeInsets.symmetric(vertical: 8),
              color: FaroColors.hairline.withValues(alpha: 0.9),
            ),
            GridView.builder(
              shrinkWrap: true,
              padding: EdgeInsets.zero,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 7,
                mainAxisSpacing: 7,
                crossAxisSpacing: 7,
                mainAxisExtent: 68,
              ),
              itemCount: totalCells,
              itemBuilder: (context, index) {
                if (index < startOffset || index >= startOffset + daysInMonth) {
                  return const SizedBox.shrink();
                }
                final day = index - startOffset + 1;
                final dayEntries =
                    entriesByDay[day] ?? const <DiaryEntry>[];
                final latest = dayEntries.isEmpty ? null : dayEntries.first;
                final cellDate = DateTime(
                  activeDate.year,
                  activeDate.month,
                  day,
                );
                final isSelected = day == activeDate.day;
                final isToday = _isSameDay(cellDate, nowDate);
                final isFuture = cellDate.isAfter(nowDate);
                final isWeekend = cellDate.weekday == DateTime.sunday ||
                    cellDate.weekday == DateTime.saturday;

                return _buildDayCell(
                  day: day,
                  activeDate: activeDate,
                  entries: dayEntries,
                  latest: latest,
                  isSelected: isSelected,
                  isToday: isToday,
                  isFuture: isFuture,
                  isWeekend: isWeekend,
                  reduceMotion: reduceMotion,
                  onTap: () {
                    if (activeDate.day == day) {
                      if (latest != null) onOpenDetail(latest);
                    } else {
                      ref.read(diaryVmProvider.notifier).setFilterDate(
                            DateTime(
                              activeDate.year,
                              activeDate.month,
                              day,
                            ),
                          );
                    }
                  },
                );
              },
            ),
            if (moodCounts.isNotEmpty) ...<Widget>[
              Container(
                height: 1,
                margin: const EdgeInsets.only(top: 11, bottom: 10),
                color: FaroColors.hairline.withValues(alpha: 0.95),
              ),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                child: Row(
                  children: <Widget>[
                    const Icon(
                      MingCuteIcons.mgc_compass_line,
                      size: 11,
                      color: FaroColors.muted,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'ÁNIMOS DEL MES',
                      style: FaroText.labelXs.copyWith(
                        fontSize: 10,
                        height: 13 / 10,
                        letterSpacing: 1.0,
                        color: FaroColors.muted,
                      ),
                    ),
                    const SizedBox(width: 8),
                    for (final entry in moodCounts)
                      Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: Container(
                          height: 24,
                          padding: const EdgeInsets.symmetric(horizontal: 7),
                          decoration: BoxDecoration(
                            color: FaroColors.paper.withValues(alpha: 0.68),
                            borderRadius: BorderRadius.circular(FaroRadii.full),
                            border: Border.all(
                              color: FaroColors.hairline.withValues(alpha: 0.9),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              Container(
                                width: 7,
                                height: 7,
                                decoration: BoxDecoration(
                                  color: _faroMood(entry.key).rail,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 4),
                              Text(
                                '${_getMoodEmoji(entry.key)} ${getMoodDetails(entry.key).baseEmotion}',
                                style: FaroText.labelXs.copyWith(
                                  fontSize: 10,
                                  height: 12 / 10,
                                  color: FaroColors.ink,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildDayCell({
    required int day,
    required DateTime activeDate,
    required List<DiaryEntry> entries,
    required DiaryEntry? latest,
    required bool isSelected,
    required bool isToday,
    required bool isFuture,
    required bool isWeekend,
    required bool reduceMotion,
    required VoidCallback onTap,
  }) {
    final hasEntry = latest != null;
    final mood = latest?.mood;
    final palette = mood == null ? null : _faroMood(mood);

    Color background;
    Color borderColor;
    double borderWidth = 1;
    Color numberColor;
    final List<BoxShadow> shadows = <BoxShadow>[];

    if (isToday) {
      background = FaroColors.paper.withValues(alpha: 0.92);
      borderColor = FaroColors.mintDeep.withValues(alpha: 0.55);
      borderWidth = 1.5;
      numberColor = FaroColors.mintInk;
      shadows.addAll(<BoxShadow>[
        BoxShadow(
          color: FaroColors.mint.withValues(alpha: 0.95),
          spreadRadius: 2.5,
        ),
        BoxShadow(
          color: FaroColors.ink.withValues(alpha: 0.45),
          blurRadius: 18,
          spreadRadius: -12,
          offset: const Offset(0, 12),
        ),
      ]);
    } else if (hasEntry && palette != null) {
      background = _cellBackground(mood!);
      borderColor = palette.rail.withValues(alpha: isSelected ? 0.9 : 0.5);
      borderWidth = 1.5;
      numberColor = isSelected ? palette.strong : FaroColors.ink;
      shadows.addAll(<BoxShadow>[
        if (isSelected)
          BoxShadow(
            color: palette.rail.withValues(alpha: 0.55),
            spreadRadius: 2.5,
          ),
        BoxShadow(
          color: FaroColors.ink.withValues(alpha: 0.55),
          blurRadius: 18,
          spreadRadius: -12,
          offset: const Offset(0, 12),
        ),
      ]);
    } else {
      background = isWeekend
          ? FaroColors.paperWarm.withValues(alpha: 0.58)
          : FaroColors.paper.withValues(alpha: 0.38);
      borderColor = isSelected
          ? FaroColors.lavenderDeep.withValues(alpha: 0.6)
          : FaroColors.hairline.withValues(alpha: 0.85);
      borderWidth = isSelected ? 1.5 : 1;
      numberColor = isSelected
          ? FaroColors.ink
          : (isWeekend
              ? FaroColors.purpleInk.withValues(alpha: 0.72)
              : FaroColors.muted);
      if (isSelected) {
        shadows.addAll(<BoxShadow>[
          BoxShadow(
            color: FaroColors.lavender.withValues(alpha: 0.75),
            spreadRadius: 2.5,
          ),
          BoxShadow(
            color: FaroColors.ink.withValues(alpha: 0.55),
            blurRadius: 18,
            spreadRadius: -12,
            offset: const Offset(0, 12),
          ),
        ]);
      }
    }

    final label = StringBuffer()
      ..write(_weekdayLong(DateTime(activeDate.year, activeDate.month, day)))
      ..write(' $day de ${getMonthName(activeDate.month).toLowerCase()}');
    if (isToday) label.write(', hoy');
    if (hasEntry) {
      final count = entries.length;
      label.write(', $count ${count == 1 ? 'entrada' : 'entradas'}');
      label.write(', ${getMoodDetails(mood!).baseEmotion}');
    } else {
      label.write(', sin registros');
    }
    if (isSelected) label.write('. Seleccionado');

    final ringColor = isToday
        ? FaroColors.mintDeep
        : (palette?.rail ?? FaroColors.lavenderDeep);
    final ringBackground = isToday
        ? FaroColors.mint.withValues(alpha: 0.85)
        : (palette?.soft.withValues(alpha: 0.78) ??
            FaroColors.lavender.withValues(alpha: 0.45));

    final cell = AnimatedContainer(
      duration: reduceMotion ? Duration.zero : FaroMotion.state,
      curve: FaroMotion.ease,
      padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: borderColor, width: borderWidth),
        boxShadow: shadows,
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(
            '$day',
            style: FaroText.labelXs.copyWith(
              fontSize: 13,
              height: 15 / 13,
              fontWeight:
                  (isSelected || isToday || hasEntry) ? FontWeight.w900 : FontWeight.w800,
              letterSpacing: -0.26,
              color: numberColor,
            ),
          ),
          if (hasEntry) ...<Widget>[
            const SizedBox(height: 1),
            Container(
              width: 25,
              height: 25,
              decoration: BoxDecoration(
                color: ringBackground,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: ringColor, width: 1.5),
              ),
              child: Center(
                child: _CellEmoji(
                  animate: isSelected,
                  reduceMotion: reduceMotion,
                  child: Text(
                    _getMoodEmoji(mood!),
                    style: const TextStyle(fontSize: 15, height: 16 / 15),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 1),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                for (int index = 0; index < entries.length && index < 3; index++)
                  Container(
                    width: 6,
                    height: 3,
                    margin: EdgeInsets.only(right: index == 2 ? 0 : 2),
                    decoration: BoxDecoration(
                      color: index == 0
                          ? (palette?.rail ?? FaroColors.muted)
                          : FaroColors.orangeDeep,
                      borderRadius: BorderRadius.circular(FaroRadii.full),
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );

    return Opacity(
      opacity: isFuture ? 0.42 : 1,
      child: PressScale(
        onTap: onTap,
        scale: 0.96,
        semanticLabel: label.toString(),
        child: ExcludeSemantics(child: cell),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Preview del día seleccionado
  // ---------------------------------------------------------------------------

  Widget _buildPreviewSection({
    required DateTime activeDate,
    required List<DiaryEntry> entries,
    required bool reduceMotion,
  }) {
    final dateLabel =
        '${_weekdayShort(activeDate)} ${activeDate.day} · ${getShortMonthName(activeDate.month)}';
    final count = entries.length;
    final countLabel = '$count ${count == 1 ? 'entrada' : 'entradas'}';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Container(
          padding: const EdgeInsets.fromLTRB(12, 9, 12, 9),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: <Color>[
                FaroColors.lavender.withValues(alpha: 0.42),
                FaroColors.paper.withValues(alpha: 0.88),
                FaroColors.mint.withValues(alpha: 0.30),
              ],
              stops: const <double>[0, 0.52, 1],
            ),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: FaroColors.paper.withValues(alpha: 0.92),
            ),
            boxShadow: FaroShadows.card,
          ),
          child: Row(
            children: <Widget>[
              const _Squircle(
                size: 34,
                radius: 12,
                background: FaroColors.lavender,
                foreground: FaroColors.purpleInk,
                icon: MingCuteIcons.mgc_quill_pen_line,
                iconSize: 18,
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(
                      'BITÁCORA',
                      style: FaroText.microLabel.copyWith(
                        color: FaroColors.purpleInk,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Row(
                      children: <Widget>[
                        const Icon(
                          MingCuteIcons.mgc_calendar_line,
                          size: 12,
                          color: FaroColors.muted,
                        ),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            dateLabel,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: FaroText.titleSection.copyWith(
                              fontSize: 16,
                              height: 19 / 16,
                              fontWeight: FontWeight.w900,
                              letterSpacing: -0.48,
                              color: FaroColors.ink,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Semantics(
                liveRegion: true,
                label: countLabel,
                child: ExcludeSemantics(
                  child: Container(
                    height: 28,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    decoration: BoxDecoration(
                      color: FaroColors.paper.withValues(alpha: 0.74),
                      borderRadius: BorderRadius.circular(FaroRadii.full),
                      border: Border.all(
                        color: FaroColors.hairline.withValues(alpha: 0.95),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        const Icon(
                          MingCuteIcons.mgc_book_5_line,
                          size: 13,
                          color: FaroColors.purpleInk,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          countLabel,
                          style: FaroText.labelXs.copyWith(
                            fontSize: 10.5,
                            height: 13 / 10.5,
                            color: FaroColors.ink,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        if (entries.isEmpty)
          _EmptyDayCard(activeDate: activeDate)
        else
          for (int index = 0; index < entries.length; index++) ...<Widget>[
            DiaryFadeInUp(
              index: index,
              child: _buildPreviewCard(entries[index], reduceMotion),
            ),
            if (index != entries.length - 1) const SizedBox(height: 9),
          ],
        const SizedBox(height: 11),
        Semantics(
          button: true,
          label: 'Añadir bitácora',
          onTap: onAddEntry,
          excludeSemantics: true,
          child: PressScale(
            onTap: onAddEntry,
            scale: 0.96,
            child: Container(
              height: 50,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: <Color>[
                    Color.alphaBlend(
                      FaroColors.paper.withValues(alpha: 0.16),
                      FaroColors.lavenderDeep,
                    ),
                    FaroColors.lavenderDeep,
                  ],
                ),
                borderRadius: BorderRadius.circular(FaroRadii.full),
                border: Border.all(
                  color: FaroColors.paper.withValues(alpha: 0.28),
                ),
                boxShadow: <BoxShadow>[
                  BoxShadow(
                    color: FaroColors.ink.withValues(alpha: 0.75),
                    blurRadius: 28,
                    spreadRadius: -18,
                    offset: const Offset(0, 18),
                  ),
                ],
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  const Icon(
                    MingCuteIcons.mgc_add_circle_fill,
                    size: 22,
                    color: FaroColors.paper,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Añadir bitácora',
                    style: FaroText.titleSection.copyWith(
                      fontSize: 13.5,
                      height: 16 / 13.5,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -0.135,
                      color: FaroColors.paper,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPreviewCard(DiaryEntry entry, bool reduceMotion) {
    final details = getMoodDetails(entry.mood);
    final palette = _faroMood(entry.mood);
    final time = formatDiaryTime(entry.date);
    final words = _wordCount(entry.content);
    final readingSec = _readingSeconds(words);

    final card = ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: Stack(
        children: <Widget>[
          Positioned(
            left: 0,
            top: 11,
            bottom: 11,
            width: 4,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: palette.rail,
                borderRadius: const BorderRadius.horizontal(
                  right: Radius.circular(FaroRadii.full),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 11, 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: <Widget>[
                _Squircle(
                  size: 40,
                  radius: 16,
                  background: palette.soft,
                  foreground: palette.strong,
                  icon: details.icon,
                  iconSize: 20,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Container(
                            width: 6,
                            height: 6,
                            decoration: BoxDecoration(
                              color: palette.rail,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              details.baseEmotion.toUpperCase(),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: FaroText.labelXs.copyWith(
                                fontSize: 10,
                                height: 12 / 10,
                                letterSpacing: 1.2,
                                color: palette.strong,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            time,
                            style: FaroText.labelXs.copyWith(
                              fontSize: 10,
                              height: 12 / 10,
                              color: FaroColors.muted,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        entry.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: FaroText.titleSection.copyWith(
                          fontSize: 17,
                          height: 20 / 17,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -0.51,
                          color: FaroColors.ink,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        entry.content,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: FaroText.bodyMd.copyWith(
                          fontSize: 11.5,
                          height: 15 / 11.5,
                          fontWeight: FontWeight.w700,
                          color: FaroColors.muted,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 5,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: <Widget>[
                          _MetaChip(
                            icon: MingCuteIcons.mgc_time_line,
                            text: time,
                          ),
                          _MetaChip(
                            icon: MingCuteIcons.mgc_quill_pen_line,
                            text: '$words palabras',
                          ),
                          _MetaChip(
                            icon: MingCuteIcons.mgc_book_5_line,
                            text: 'Lectura de $readingSec seg',
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: FaroColors.surfaceContainer.withValues(alpha: 0.86),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: FaroColors.hairline.withValues(alpha: 0.9),
                    ),
                  ),
                  child: const Icon(
                    MingCuteIcons.mgc_arrow_right_line,
                    size: 14,
                    color: FaroColors.muted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );

    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[
            Color.alphaBlend(
              palette.soft.withValues(alpha: 0.24),
              FaroColors.paper,
            ),
            FaroColors.paper.withValues(alpha: 0.93),
            FaroColors.paper,
          ],
          stops: const <double>[0, 0.42, 1],
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: FaroColors.paper.withValues(alpha: 0.9),
        ),
        boxShadow: FaroShadows.card,
      ),
      child: PressScale(
        onTap: () => onOpenDetail(entry),
        scale: 0.985,
        semanticLabel: 'Abrir entrada: ${entry.title}',
        child: ExcludeSemantics(child: card),
      ),
    );
  }
}

class _EmptyDayCard extends StatelessWidget {
  const _EmptyDayCard({required this.activeDate});

  final DateTime activeDate;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[
            Color.alphaBlend(
              FaroColors.lavender.withValues(alpha: 0.24),
              FaroColors.paper,
            ),
            FaroColors.paper.withValues(alpha: 0.9),
            Color.alphaBlend(
              FaroColors.mint.withValues(alpha: 0.20),
              FaroColors.paper,
            ),
          ],
          stops: const <double>[0, 0.55, 1],
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: FaroColors.lavenderDeep.withValues(alpha: 0.35),
        ),
      ),
      child: Row(
        children: <Widget>[
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: FaroColors.paper.withValues(alpha: 0.76),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: FaroColors.hairline.withValues(alpha: 0.9),
              ),
            ),
            child: const Icon(
              MingCuteIcons.mgc_book_5_line,
              size: 30,
              color: FaroColors.lavenderDeep,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  'Sin registros hoy',
                  style: FaroText.titleSection.copyWith(
                    fontSize: 15,
                    height: 18 / 15,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.3,
                    color: FaroColors.ink,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  'Añadí tu primera bitácora del día',
                  style: FaroText.bodyMd.copyWith(
                    fontSize: 11.5,
                    height: 15 / 11.5,
                    fontWeight: FontWeight.w700,
                    color: FaroColors.muted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CircleIconButton extends StatelessWidget {
  const _CircleIconButton({
    required this.icon,
    required this.semanticLabel,
    required this.onTap,
  });

  final IconData icon;
  final String semanticLabel;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: onTap == null ? 0.35 : 1,
      child: Semantics(
        button: true,
        enabled: onTap != null,
        label: semanticLabel,
        onTap: onTap,
        excludeSemantics: true,
        child: PressScale(
          onTap: onTap,
          scale: 0.96,
          child: Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: FaroColors.paper.withValues(alpha: 0.72),
              shape: BoxShape.circle,
              border: Border.all(
                color: FaroColors.ink.withValues(alpha: 0.08),
              ),
              boxShadow: <BoxShadow>[
                BoxShadow(
                  color: FaroColors.ink.withValues(alpha: 0.45),
                  blurRadius: 16,
                  spreadRadius: -12,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Icon(icon, size: 19, color: FaroColors.ink),
          ),
        ),
      ),
    );
  }
}

class _MetaChip extends StatelessWidget {
  const _MetaChip({this.icon, this.leading, required this.text});

  final IconData? icon;
  final Widget? leading;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 21,
      padding: const EdgeInsets.symmetric(horizontal: 7),
      decoration: BoxDecoration(
        color: FaroColors.surfaceContainer.withValues(alpha: 0.88),
        borderRadius: BorderRadius.circular(9),
        border: Border.all(
          color: FaroColors.hairline.withValues(alpha: 0.9),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (icon != null) ...<Widget>[
            Icon(icon, size: 10, color: FaroColors.muted),
            const SizedBox(width: 3),
          ],
          if (leading != null) ...<Widget>[
            leading!,
            const SizedBox(width: 3),
          ],
          Text(
            text,
            style: FaroText.labelXs.copyWith(
              fontSize: 10,
              height: 12 / 10,
              color: FaroColors.muted,
            ),
          ),
        ],
      ),
    );
  }
}

class _Squircle extends StatelessWidget {
  const _Squircle({
    required this.size,
    required this.radius,
    required this.background,
    required this.foreground,
    required this.icon,
    required this.iconSize,
  });

  final double size;
  final double radius;
  final Color background;
  final Color foreground;
  final IconData icon;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[
            Color.alphaBlend(
              FaroColors.paper.withValues(alpha: 0.55),
              background,
            ),
            Color.alphaBlend(
              FaroColors.paper.withValues(alpha: 0.06),
              background,
            ),
          ],
        ),
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(
          color: FaroColors.paper.withValues(alpha: 0.8),
        ),
      ),
      child: Center(child: Icon(icon, size: iconSize, color: foreground)),
    );
  }
}

class _CellEmoji extends StatelessWidget {
  const _CellEmoji({
    required this.animate,
    required this.reduceMotion,
    required this.child,
  });

  final bool animate;
  final bool reduceMotion;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (!animate || reduceMotion) return child;
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: FaroMotion.bounce,
      curve: FaroMotion.ease,
      builder: (context, t, child) {
        final scale = 1 + 0.16 * math.sin(math.pi * t);
        return Transform.scale(scale: scale, child: child);
      },
      child: child,
    );
  }
}

class _WeekBarChart extends StatefulWidget {
  const _WeekBarChart({required this.counts, required this.reduceMotion});

  final List<int> counts;
  final bool reduceMotion;

  @override
  State<_WeekBarChart> createState() => _WeekBarChartState();
}

class _WeekBarChartState extends State<_WeekBarChart>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  int _maxCount = 0;

  Duration get _totalDuration {
    final extra = widget.counts.length <= 1
        ? 0
        : (widget.counts.length - 1) * FaroMotion.stagger.inMilliseconds;
    return Duration(milliseconds: FaroMotion.bars.inMilliseconds + extra);
  }

  @override
  void initState() {
    super.initState();
    _maxCount = _maxOf(widget.counts);
    _controller = AnimationController(vsync: this, duration: _totalDuration);
    if (widget.reduceMotion) {
      _controller.value = 1;
    } else {
      _controller.forward();
    }
  }

  @override
  void didUpdateWidget(covariant _WeekBarChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    final changed = !_sameCounts(oldWidget.counts, widget.counts) ||
        oldWidget.reduceMotion != widget.reduceMotion;
    if (!changed) return;
    _maxCount = _maxOf(widget.counts);
    _controller.duration = _totalDuration;
    if (widget.reduceMotion) {
      _controller.value = 1;
    } else {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  int _maxOf(List<int> values) {
    var max = 0;
    for (final value in values) {
      if (value > max) max = value;
    }
    return max;
  }

  bool _sameCounts(List<int> a, List<int> b) {
    if (a.length != b.length) return false;
    for (int index = 0; index < a.length; index++) {
      if (a[index] != b[index]) return false;
    }
    return true;
  }

  double _barScale(int index) {
    final total = _totalDuration.inMilliseconds;
    if (total == 0) return widget.reduceMotion ? 1 : _controller.value;
    final delay = index * FaroMotion.stagger.inMilliseconds;
    final start = delay / total;
    final end = ((delay + FaroMotion.bars.inMilliseconds) / total).clamp(0.0, 1.0);
    final span = end - start;
    if (span <= 0) return 1;
    final t = ((_controller.value - start) / span).clamp(0.0, 1.0);
    return FaroMotion.barsCurve.transform(t);
  }

  @override
  Widget build(BuildContext context) {
    final counts = widget.counts;
    final axisMax = _maxCount == 0 ? 1 : _maxCount;
    final axisMid = (axisMax / 2).ceil();

    return SizedBox(
      height: 92,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.only(bottom: 18),
                child: SizedBox(
                  width: 16,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: <Widget>[
                      Text('$axisMax', style: _axisStyle),
                      if (axisMax >= 2) Text('$axisMid', style: _axisStyle),
                      Text('0', style: _axisStyle),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Column(
                  children: <Widget>[
                    Expanded(
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          final plotHeight = constraints.maxHeight;
                          final barSpace = math.max(0.0, plotHeight - 14);
                          return Stack(
                            children: <Widget>[
                              Positioned.fill(
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    border: Border(
                                      top: BorderSide(
                                        color: FaroColors.muted
                                            .withValues(alpha: 0.22),
                                        width: 0.8,
                                      ),
                                      bottom: BorderSide(
                                        color: FaroColors.muted
                                            .withValues(alpha: 0.38),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              Positioned.fill(
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: <Widget>[
                                    for (int index = 0; index < counts.length; index++)
                                      Expanded(
                                        child: Column(
                                          mainAxisAlignment:
                                              MainAxisAlignment.end,
                                          children: <Widget>[
                                            if (counts[index] > 0)
                                              Padding(
                                                padding: const EdgeInsets.only(
                                                  bottom: 3,
                                                ),
                                                child: Text(
                                                  '${counts[index]}',
                                                  style: FaroText.labelXs
                                                      .copyWith(
                                                    fontSize: 9.5,
                                                    height: 11 / 9.5,
                                                    fontWeight: FontWeight.w800,
                                                    color: FaroColors.ink,
                                                  ),
                                                ),
                                              ),
                                            Transform.scale(
                                              scaleY: _barScale(index),
                                              alignment: Alignment.bottomCenter,
                                              child: Container(
                                                width: 18,
                                                height: counts[index] == 0
                                                    ? 5
                                                    : math.max(
                                                        6,
                                                        barSpace *
                                                            (counts[index] /
                                                                axisMax),
                                                      ),
                                                decoration: BoxDecoration(
                                                  gradient: counts[index] == 0
                                                      ? null
                                                      : const LinearGradient(
                                                          begin: Alignment.topCenter,
                                                          end: Alignment.bottomCenter,
                                                          colors: <Color>[
                                                            FaroColors.orange,
                                                            FaroColors.orangeHot,
                                                            FaroColors
                                                                .lavenderStream,
                                                            FaroColors.lavenderDeep,
                                                          ],
                                                          stops: <double>[
                                                            0,
                                                            0.28,
                                                            0.72,
                                                            1,
                                                          ],
                                                        ),
                                                  color: counts[index] == 0
                                                      ? FaroColors
                                                          .surfaceContainerHighest
                                                          .withValues(alpha: 0.92)
                                                      : null,
                                                  borderRadius:
                                                      BorderRadius.circular(
                                                    FaroRadii.full,
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                    ),
                    SizedBox(
                      height: 18,
                      child: Row(
                        children: <Widget>[
                          for (int index = 0; index < counts.length; index++)
                            Expanded(
                              child: Center(
                                child: Text(
                                  'S${index + 1}',
                                  style: _weekStyle,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  TextStyle get _axisStyle => FaroText.labelXs.copyWith(
        fontSize: 9.5,
        height: 10 / 9.5,
        color: FaroColors.muted,
      );

  TextStyle get _weekStyle => FaroText.labelXs.copyWith(
        fontSize: 9.5,
        height: 11 / 9.5,
        letterSpacing: 0.19,
        color: FaroColors.muted,
      );
}

class _DistroBar extends StatefulWidget {
  const _DistroBar({
    required this.moodCounts,
    required this.total,
    required this.reduceMotion,
  });

  final List<MapEntry<String, int>> moodCounts;
  final int total;
  final bool reduceMotion;

  @override
  State<_DistroBar> createState() => _DistroBarState();
}

class _DistroBarState extends State<_DistroBar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  Duration get _totalDuration {
    final n = widget.moodCounts.length;
    final extra = n <= 1 ? 0 : (n - 1) * FaroMotion.stagger.inMilliseconds;
    return Duration(milliseconds: FaroMotion.bars.inMilliseconds + extra);
  }

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: _totalDuration);
    if (widget.reduceMotion) {
      _controller.value = 1;
    } else {
      _controller.forward();
    }
  }

  @override
  void didUpdateWidget(covariant _DistroBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.total == widget.total &&
        oldWidget.reduceMotion == widget.reduceMotion &&
        oldWidget.moodCounts.length == widget.moodCounts.length) {
      return;
    }
    _controller.duration = _totalDuration;
    if (widget.reduceMotion) {
      _controller.value = 1;
    } else {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  double _segmentScale(int index) {
    final total = _totalDuration.inMilliseconds;
    if (total == 0) return 1;
    final delay = index * FaroMotion.stagger.inMilliseconds;
    final start = delay / total;
    final end = ((delay + FaroMotion.bars.inMilliseconds) / total).clamp(0.0, 1.0);
    final span = end - start;
    if (span <= 0) return 1;
    final t = ((_controller.value - start) / span).clamp(0.0, 1.0);
    return FaroMotion.barsCurve.transform(t);
  }

  @override
  Widget build(BuildContext context) {
    if (widget.total == 0 || widget.moodCounts.isEmpty) {
      return Container(
        height: 10,
        decoration: BoxDecoration(
          color: FaroColors.surfaceContainer,
          borderRadius: BorderRadius.circular(FaroRadii.full),
        ),
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(FaroRadii.full),
      child: Container(
        height: 10,
        color: FaroColors.surfaceContainer,
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, child) {
            return Row(
              children: <Widget>[
                for (int index = 0; index < widget.moodCounts.length; index++)
                  Expanded(
                    flex: math.max(1, widget.moodCounts[index].value),
                    child: Padding(
                      padding: EdgeInsets.only(
                        right: index == widget.moodCounts.length - 1 ? 0 : 2,
                      ),
                      child: Transform.scale(
                        scaleX: _segmentScale(index),
                        alignment: Alignment.centerLeft,
                        child: Container(
                          height: 10,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: <Color>[
                                _faroMood(widget.moodCounts[index].key).soft,
                                _moodSegmentEnd(widget.moodCounts[index].key),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}
