import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ming_cute_icons/ming_cute_icons.dart';
import 'package:vessel_app/database/database.dart';
import 'package:vessel_app/features/dashboard/view/widgets/faro_ui.dart';
import 'package:vessel_app/shared/ui/faro_tokens.dart';
import '../../viewmodel/diary_vm.dart';
import 'diary_shared.dart';

/// Faro tones derived from the approved diary mockup for a mood.
class _MoodTone {
  const _MoodTone({
    required this.strong,
    required this.rail,
    required this.wash,
    required this.soft,
  });

  final Color strong;
  final Color rail;
  final Color wash;
  final Color soft;
}

_MoodTone _moodTone(String mood) {
  switch (mood) {
    case 'happy':
      return const _MoodTone(
        strong: FaroColors.orangeDeep,
        rail: FaroColors.orange,
        wash: FaroColors.orange,
        soft: FaroColors.butter,
      );
    case 'sad':
      return const _MoodTone(
        strong: FaroColors.purpleInk,
        rail: FaroColors.purple,
        wash: FaroColors.purple,
        soft: FaroColors.lavender,
      );
    case 'stressed':
      return const _MoodTone(
        strong: FaroColors.pinkInk,
        rail: FaroColors.pink,
        wash: FaroColors.pink,
        soft: FaroColors.pinkSoft,
      );
    case 'anxious':
      return const _MoodTone(
        strong: FaroColors.faceInk,
        rail: FaroColors.apricotDeep,
        wash: FaroColors.apricot,
        soft: FaroColors.peach,
      );
    case 'calm':
      return const _MoodTone(
        strong: FaroColors.mintInk,
        rail: FaroColors.mintDeep,
        wash: FaroColors.mintDeep,
        soft: FaroColors.mint,
      );
    case 'neutral':
    default:
      return const _MoodTone(
        strong: FaroColors.ink,
        rail: FaroColors.muted,
        wash: FaroColors.surfaceContainerHighest,
        soft: FaroColors.paperPill,
      );
  }
}

class DiaryDashboardView extends ConsumerStatefulWidget {
  const DiaryDashboardView({
    super.key,
    this.onWrite,
    this.onOpenEntry,
  });

  final VoidCallback? onWrite;
  final ValueChanged<DiaryEntry>? onOpenEntry;

  @override
  ConsumerState<DiaryDashboardView> createState() => _DiaryDashboardViewState();
}

class _DiaryDashboardViewState extends ConsumerState<DiaryDashboardView> {
  String? _selectedMood;

  bool _isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  List<DiaryEntry> _sortedDescending(List<DiaryEntry> entries) {
    final sorted = List<DiaryEntry>.from(entries);
    sorted.sort((a, b) => b.date.compareTo(a.date));
    return sorted;
  }

  @override
  Widget build(BuildContext context) {
    final stateAsync = ref.watch(diaryVmProvider);
    final bottom = MediaQuery.paddingOf(context).bottom + 112;

    return stateAsync.when(
      data: (state) => _buildData(context, state, bottom),
      loading: () => DiaryShimmerList(
        padding: EdgeInsets.fromLTRB(
          FaroSpacing.page,
          12,
          FaroSpacing.page,
          bottom,
        ),
      ),
      error: (error, stackTrace) => DiaryErrorPanel(
        error: error,
        onRetry: () => ref.read(diaryVmProvider.notifier).refresh(),
        padding: EdgeInsets.fromLTRB(
          FaroSpacing.page,
          24,
          FaroSpacing.page,
          bottom,
        ),
      ),
    );
  }

  Widget _buildData(
    BuildContext context,
    DiaryState state,
    double bottom,
  ) {
    final entries = _sortedDescending(state.entries);
    final now = DateTime.now();
    final todayEntries = entries
        .where((entry) => _isSameDay(entry.date, now))
        .toList();
    final todayEntry = todayEntries.isEmpty ? null : todayEntries.first;
    final latestEntry = entries.isEmpty ? null : entries.first;
    final recentEntries = entries
        .where((entry) => !_isSameDay(entry.date, now))
        .toList();

    final activeMood =
        _selectedMood ?? todayEntry?.mood ?? latestEntry?.mood ?? 'neutral';
    final activeMoodDetails = getMoodDetails(activeMood);

    final monthDate = state.selectedFilterDate;
    final monthCount = entries
        .where(
          (entry) =>
              entry.date.year == monthDate.year &&
              entry.date.month == monthDate.month,
        )
        .length;

    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: EdgeInsets.fromLTRB(
        FaroSpacing.page,
        12,
        FaroSpacing.page,
        bottom,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          DiaryFadeInUp(
            index: 0,
            child: _TodayEntryCard(
              entry: todayEntry,
              onWrite: widget.onWrite ?? () {},
            ),
          ),
          const SizedBox(height: 12),
          DiaryFadeInUp(
            index: 1,
            child: _MoodSelector(
              selectedMood: activeMood,
              onSelected: (mood) {
                setState(() => _selectedMood = mood);
              },
            ),
          ),
          const SizedBox(height: 14),
          DiaryFadeInUp(
            index: 2,
            child: _StatsRow(
              monthCount: monthCount,
              monthLabel: '${getMonthName(monthDate.month)} ${monthDate.year}',
              moodKey: activeMood,
              mood: activeMoodDetails,
            ),
          ),
          const SizedBox(height: 18),
          DiaryFadeInUp(
            index: 3,
            child: _RecentHeader(
              visibleCount: math.min(recentEntries.length, 3),
              totalCount: entries.length,
            ),
          ),
          const SizedBox(height: 10),
          if (recentEntries.isEmpty)
            const _EmptyRecentRow()
          else
            for (int index = 0; index < recentEntries.length; index++) ...<Widget>[
              DiaryFadeInUp(
                index: 4 + index,
                child: _EntryRow(
                  entry: recentEntries[index],
                  onTap: widget.onOpenEntry == null
                      ? null
                      : () => widget.onOpenEntry!.call(recentEntries[index]),
                ),
              ),
              if (index != recentEntries.length - 1)
                const SizedBox(height: 9),
            ],
        ],
      ),
    );
  }
}

class _TodayEntryCard extends StatelessWidget {
  const _TodayEntryCard({
    required this.entry,
    required this.onWrite,
  });

  final DiaryEntry? entry;
  final VoidCallback onWrite;

  @override
  Widget build(BuildContext context) {
    final hasEntry = entry != null;
    final mood = hasEntry ? getMoodDetails(entry!.mood) : null;
    final tone = hasEntry ? _moodTone(entry!.mood) : null;

    return Semantics(
      key: const ValueKey('diary_today_card'),
      container: true,
      label: 'Entrada de hoy',
      explicitChildNodes: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(FaroRadii.hero),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: hasEntry
                ? <Color>[
                    FaroColors.mint,
                    FaroColors.lavender.withValues(alpha: 0.9),
                    FaroColors.paper.withValues(alpha: 0.78),
                  ]
                : <Color>[
                    FaroColors.lavender,
                    FaroColors.lavender.withValues(alpha: 0.78),
                    FaroColors.paper.withValues(alpha: 0.86),
                  ],
            stops: hasEntry
                ? const <double>[0, 0.72, 1]
                : const <double>[0, 0.55, 1],
          ),
          border: Border.all(
            color: FaroColors.paper.withValues(alpha: 0.9),
          ),
          boxShadow: FaroShadows.card,
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(FaroRadii.hero),
          child: Stack(
            children: <Widget>[
              Positioned(
                right: -32,
                bottom: -48,
                width: 148,
                height: 148,
                child: IgnorePointer(
                  child: ExcludeSemantics(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: FaroColors.paper.withValues(alpha: 0.5),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 15, 16, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: <Widget>[
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            Container(
                              width: 28,
                              height: 28,
                              decoration: BoxDecoration(
                                color: FaroColors.paper.withValues(alpha: 0.66),
                                borderRadius:
                                    BorderRadius.circular(FaroRadii.sm - 2),
                                border: Border.all(
                                  color:
                                      FaroColors.paper.withValues(alpha: 0.92),
                                ),
                              ),
                              child: Icon(
                                MingCuteIcons.mgc_book_5_line,
                                size: 14,
                                color: hasEntry
                                    ? FaroColors.mintInk
                                    : FaroColors.purpleInk,
                              ),
                            ),
                            const SizedBox(width: 7),
                            Text(
                              'Entrada de hoy',
                              style: FaroText.microLabel.copyWith(
                                fontSize: 10,
                                height: 13 / 10,
                                letterSpacing: 1.4,
                                color: FaroColors.purpleInk,
                              ),
                            ),
                          ],
                        ),
                        if (hasEntry && mood != null && tone != null)
                          Container(
                            height: 30,
                            padding: const EdgeInsets.fromLTRB(5, 0, 11, 0),
                            decoration: BoxDecoration(
                              color: FaroColors.paper.withValues(alpha: 0.76),
                              borderRadius:
                                  BorderRadius.circular(FaroRadii.full),
                              border: Border.all(
                                color: tone.rail.withValues(alpha: 0.26),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: <Widget>[
                                Container(
                                  width: 20,
                                  height: 20,
                                  decoration: BoxDecoration(
                                    color: tone.soft,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    mood.icon,
                                    size: 12,
                                    color: tone.strong,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  mood.baseEmotion,
                                  style: FaroText.bodyMd.copyWith(
                                    fontSize: 10.5,
                                    height: 14 / 10.5,
                                    fontWeight: FontWeight.w800,
                                    color: tone.strong,
                                  ),
                                ),
                              ],
                            ),
                          )
                        else
                          Container(
                            height: 26,
                            padding: const EdgeInsets.fromLTRB(5, 0, 9, 0),
                            decoration: BoxDecoration(
                              color: FaroColors.paper.withValues(alpha: 0.68),
                              borderRadius:
                                  BorderRadius.circular(FaroRadii.full),
                              border: Border.all(
                                color: FaroColors.lavenderDeep
                                    .withValues(alpha: 0.24),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: <Widget>[
                                Container(
                                  width: 16,
                                  height: 16,
                                  decoration: BoxDecoration(
                                    color: FaroColors.lavender,
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: const Icon(
                                    MingCuteIcons.mgc_clouds_line,
                                    size: 10,
                                    color: FaroColors.purpleInk,
                                  ),
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  'Sin registro',
                                  style: FaroText.labelXs.copyWith(
                                    fontSize: 9.5,
                                    height: 12 / 9.5,
                                    letterSpacing: 0.95,
                                    color: FaroColors.purpleInk,
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    if (hasEntry) ...<Widget>[
                      Text(
                        entry!.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: FaroText.titleTile.copyWith(
                          fontSize: 23,
                          height: 26 / 23,
                          letterSpacing: -0.69,
                          color: FaroColors.ink,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: <Widget>[
                          Icon(
                            MingCuteIcons.mgc_time_line,
                            size: 13,
                            color: tone!.strong,
                          ),
                          const SizedBox(width: 5),
                          Expanded(
                            child: Text(
                              '${formatDiaryDate(entry!.date)} · '
                              '${formatDiaryTime(entry!.date)}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: FaroText.bodySm.copyWith(
                                fontSize: 11,
                                height: 15 / 11,
                                fontWeight: FontWeight.w700,
                                color:
                                    FaroColors.ink.withValues(alpha: 0.68),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 9),
                      Text(
                        entry!.content,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: FaroText.bodyMd.copyWith(
                          fontSize: 12.5,
                          height: 1.5,
                          fontWeight: FontWeight.w600,
                          color: FaroColors.ink,
                        ),
                      ),
                    ] else ...<Widget>[
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: <Widget>[
                          Container(
                            width: 66,
                            height: 66,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(22),
                              gradient: const LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: <Color>[
                                  FaroColors.paper,
                                  FaroColors.lavender,
                                  FaroColors.mint,
                                ],
                                stops: <double>[0, 0.68, 1],
                              ),
                              border: Border.all(
                                color: FaroColors.paper.withValues(alpha: 0.92),
                              ),
                              boxShadow: FaroShadows.card,
                            ),
                            child: const Icon(
                              MingCuteIcons.mgc_quill_pen_line,
                              size: 30,
                              color: FaroColors.purpleInk,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: <Widget>[
                                Text(
                                  'Aún no registraste tu día',
                                  style: FaroText.titleTile.copyWith(
                                    fontSize: 20,
                                    height: 1.16,
                                    letterSpacing: -0.6,
                                    color: FaroColors.ink,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  'Escribir en el diario aclara tus ideas y '
                                  'relaja la mente.',
                                  style: FaroText.bodyMd.copyWith(
                                    fontSize: 12,
                                    height: 1.45,
                                    fontWeight: FontWeight.w600,
                                    color: FaroColors.ink
                                        .withValues(alpha: 0.78),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 12),
                    FaroPressable(
                      semanticLabel: 'Escribir',
                      scale: 0.96,
                      onTap: onWrite,
                      child: Container(
                        height: 48,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(FaroRadii.full),
                          color: hasEntry ? FaroColors.ink : null,
                          gradient: hasEntry
                              ? null
                              : LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: <Color>[
                                    FaroColors.paper.withValues(alpha: 0.82),
                                    FaroColors.lavender.withValues(alpha: 0.92),
                                  ],
                                ),
                          border: hasEntry
                              ? null
                              : Border.all(
                                  color: FaroColors.paper.withValues(alpha: 0.92),
                                ),
                          boxShadow: hasEntry
                              ? FaroShadows.card
                              : <BoxShadow>[
                                  BoxShadow(
                                    color: FaroColors.lavenderDeep
                                        .withValues(alpha: 0.55),
                                    blurRadius: 20,
                                    spreadRadius: -14,
                                    offset: const Offset(0, 12),
                                  ),
                                ],
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: <Widget>[
                            Container(
                              width: 28,
                              height: 28,
                              decoration: BoxDecoration(
                                color: hasEntry
                                    ? FaroColors.paper.withValues(alpha: 0.16)
                                    : FaroColors.lavenderDeep
                                        .withValues(alpha: 0.18),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Icon(
                                MingCuteIcons.mgc_quill_pen_line,
                                size: 16,
                                color: hasEntry
                                    ? FaroColors.paper
                                    : FaroColors.purpleInk,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'Escribir',
                              style: FaroText.bodyMd.copyWith(
                                fontSize: 13,
                                height: 17 / 13,
                                fontWeight: FontWeight.w900,
                                letterSpacing: -0.13,
                                color: hasEntry
                                    ? FaroColors.paper
                                    : FaroColors.purpleInk,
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
          ),
        ),
      ),
    );
  }
}

class _MoodSelector extends StatelessWidget {
  const _MoodSelector({
    required this.selectedMood,
    required this.onSelected,
  });

  final String selectedMood;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: Row(
            children: <Widget>[
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(FaroRadii.sm),
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: <Color>[FaroColors.lavender, FaroColors.mint],
                  ),
                  border: Border.all(
                    color: FaroColors.paper.withValues(alpha: 0.92),
                  ),
                ),
                child: const Icon(
                  MingCuteIcons.mgc_compass_line,
                  size: 16,
                  color: FaroColors.purpleInk,
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  '¿Cómo te sentís hoy?',
                  style: FaroText.titleTile.copyWith(
                    fontSize: 18,
                    height: 22 / 18,
                    letterSpacing: -0.45,
                    color: FaroColors.ink,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        LayoutBuilder(
          builder: (context, constraints) {
            final chipWidth = (constraints.maxWidth - 16) / 3;
            return Wrap(
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                for (final mood in kDiaryMoodKeys)
                  SizedBox(
                    width: chipWidth,
                    height: 58,
                    child: _MoodChip(
                      mood: mood,
                      details: getMoodDetails(mood),
                      selected: selectedMood == mood,
                      onTap: () => onSelected(mood),
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _MoodChip extends StatefulWidget {
  const _MoodChip({
    required this.mood,
    required this.details,
    required this.selected,
    required this.onTap,
  });

  final String mood;
  final MoodDesign details;
  final bool selected;
  final VoidCallback onTap;

  @override
  State<_MoodChip> createState() => _MoodChipState();
}

class _MoodChipState extends State<_MoodChip>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: FaroMotion.bounce,
    );
    _scale = TweenSequence<double>(<TweenSequenceItem<double>>[
      TweenSequenceItem<double>(
        tween: Tween<double>(begin: 1.0, end: 1.16),
        weight: 40,
      ),
      TweenSequenceItem<double>(
        tween: Tween<double>(begin: 1.16, end: 0.95),
        weight: 35,
      ),
      TweenSequenceItem<double>(
        tween: Tween<double>(begin: 0.95, end: 1.0),
        weight: 25,
      ),
    ]).animate(_controller);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _handleTap() {
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (!reduceMotion) {
      _controller.forward(from: 0);
    }
    widget.onTap();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final selected = widget.selected;
    final details = widget.details;
    final tone = _moodTone(widget.mood);

    return Semantics(
      key: ValueKey<String>('diary_mood_chip_${widget.mood}'),
      button: true,
      selected: selected,
      label: details.baseEmotion,
      onTap: _handleTap,
      excludeSemantics: true,
      child: FaroPressable(
        onTap: _handleTap,
        scale: 0.96,
        button: true,
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, child) {
            final scale = reduceMotion ? 1.0 : _scale.value;
            return Transform.scale(
              key: ValueKey<String>('diary_mood_bounce_${widget.mood}'),
              scale: scale,
              child: child,
            );
          },
          child: AnimatedContainer(
            duration: reduceMotion ? Duration.zero : FaroMotion.state,
            curve: FaroMotion.ease,
            padding: const EdgeInsets.symmetric(horizontal: 8),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: selected
                    ? <Color>[
                        tone.wash.withValues(alpha: 0.54),
                        tone.soft,
                        FaroColors.paper.withValues(alpha: 0.95),
                      ]
                    : <Color>[
                        tone.wash.withValues(alpha: 0.30),
                        tone.soft.withValues(alpha: 0.72),
                        FaroColors.paper.withValues(alpha: 0.88),
                      ],
                stops: const <double>[0, 0.56, 1],
              ),
              border: Border.all(
                color: selected
                    ? tone.rail
                    : FaroColors.paper.withValues(alpha: 0.92),
                width: selected ? 2 : 1.5,
              ),
              boxShadow: <BoxShadow>[
                if (selected)
                  BoxShadow(
                    color: tone.rail.withValues(alpha: 0.28),
                    blurRadius: 0,
                    spreadRadius: 3,
                  ),
                BoxShadow(
                  color: tone.strong.withValues(alpha: 0.16),
                  blurRadius: 16,
                  spreadRadius: -14,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.start,
              children: <Widget>[
                Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    color: FaroColors.paper.withValues(alpha: 0.74),
                    borderRadius: BorderRadius.circular(11),
                    border: Border.all(
                      color: selected
                          ? tone.rail
                          : FaroColors.paper.withValues(alpha: 0.92),
                      width: selected ? 1.5 : 1,
                    ),
                  ),
                  child: Icon(
                    details.icon,
                    size: 16,
                    color: tone.strong,
                  ),
                ),
                const SizedBox(width: 7),
                Flexible(
                  child: Text(
                    details.baseEmotion,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: FaroText.bodyMd.copyWith(
                      fontSize: 11.5,
                      height: 15 / 11.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.115,
                      color: selected ? tone.strong : FaroColors.ink,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StatsRow extends StatelessWidget {
  const _StatsRow({
    required this.monthCount,
    required this.monthLabel,
    required this.moodKey,
    required this.mood,
  });

  final int monthCount;
  final String monthLabel;
  final String moodKey;
  final MoodDesign mood;

  @override
  Widget build(BuildContext context) {
    final tone = _moodTone(moodKey);
    return Row(
      children: <Widget>[
        Expanded(
          child: _StatTile(
            icon: MingCuteIcons.mgc_book_5_line,
            iconBackground: FaroColors.lavender,
            iconForeground: FaroColors.purpleInk,
            label: 'Entradas del Mes',
            value: '$monthCount',
            subtitle: monthLabel,
            backgroundColors: <Color>[
              FaroColors.paper,
              FaroColors.peach.withValues(alpha: 0.42),
              FaroColors.lavender.withValues(alpha: 0.58),
            ],
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _StatTile(
            icon: mood.icon,
            iconBackground: FaroColors.mint,
            iconForeground: tone.strong,
            label: 'Ánimo Actual',
            value: mood.baseEmotion,
            subtitle: mood.label,
            backgroundColors: <Color>[
              FaroColors.mint,
              FaroColors.mint.withValues(alpha: 0.76),
              FaroColors.paper.withValues(alpha: 0.9),
            ],
          ),
        ),
      ],
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.icon,
    required this.iconBackground,
    required this.iconForeground,
    required this.label,
    required this.value,
    required this.subtitle,
    required this.backgroundColors,
  });

  final IconData icon;
  final Color iconBackground;
  final Color iconForeground;
  final String label;
  final String value;
  final String subtitle;
  final List<Color> backgroundColors;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(FaroRadii.card),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: backgroundColors,
        ),
        border: Border.all(
          color: FaroColors.paper.withValues(alpha: 0.92),
        ),
        boxShadow: FaroShadows.card,
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(13, 13, 13, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Row(
              children: <Widget>[
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: iconBackground,
                    borderRadius: BorderRadius.circular(11),
                    border: Border.all(
                      color: FaroColors.paper.withValues(alpha: 0.9),
                    ),
                  ),
                  child: Icon(icon, size: 17, color: iconForeground),
                ),
                const SizedBox(width: 7),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: FaroText.labelXs.copyWith(
                      fontSize: 10,
                      height: 13 / 10,
                      fontWeight: FontWeight.w700,
                      color: FaroColors.ink.withValues(alpha: 0.68),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 9),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                value,
                maxLines: 1,
                style: FaroText.titleTile.copyWith(
                  fontSize: 26,
                  height: 1,
                  letterSpacing: -1.17,
                  color: FaroColors.ink,
                  fontFeatures: const <ui.FontFeature>[
                    ui.FontFeature.tabularFigures(),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 3),
            Text(
              subtitle,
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
    );
  }
}

class _RecentHeader extends StatelessWidget {
  const _RecentHeader({
    required this.visibleCount,
    required this.totalCount,
  });

  final int visibleCount;
  final int totalCount;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: <Widget>[
          Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(FaroRadii.sm),
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: <Color>[FaroColors.lavender, FaroColors.mint],
                  ),
                  border: Border.all(
                    color: FaroColors.paper.withValues(alpha: 0.92),
                  ),
                ),
                child: const Icon(
                  MingCuteIcons.mgc_list_check_line,
                  size: 16,
                  color: FaroColors.purpleInk,
                ),
              ),
              const SizedBox(width: 9),
              Text(
                'Entradas Recientes',
                style: FaroText.titleTile.copyWith(
                  fontSize: 18,
                  height: 22 / 18,
                  letterSpacing: -0.45,
                  color: FaroColors.ink,
                ),
              ),
            ],
          ),
          Container(
            height: 26,
            padding: const EdgeInsets.fromLTRB(5, 0, 9, 0),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(FaroRadii.full),
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: <Color>[
                  FaroColors.paper,
                  FaroColors.lavender.withValues(alpha: 0.82),
                ],
              ),
              border: Border.all(
                color: FaroColors.purple.withValues(alpha: 0.22),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Container(
                  width: 17,
                  height: 17,
                  decoration: BoxDecoration(
                    color: FaroColors.lavender,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Icon(
                    MingCuteIcons.mgc_book_5_line,
                    size: 10,
                    color: FaroColors.purpleInk,
                  ),
                ),
                const SizedBox(width: 4),
                Text(
                  '$visibleCount DE $totalCount',
                  style: FaroText.labelXs.copyWith(
                    fontSize: 9.5,
                    height: 12 / 9.5,
                    letterSpacing: 0.76,
                    fontWeight: FontWeight.w800,
                    color: FaroColors.purpleInk,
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

class _EntryRow extends StatelessWidget {
  const _EntryRow({
    required this.entry,
    required this.onTap,
  });

  final DiaryEntry entry;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final details = getMoodDetails(entry.mood);
    final tone = _moodTone(entry.mood);
    final dateLabel =
        '${formatDiaryShortDate(entry.date)} · ${formatDiaryTime(entry.date)}';

    return Semantics(
      key: ValueKey<String>('diary_entry_row_${entry.id}'),
      container: true,
      button: onTap != null,
      label: 'Abrir entrada: ${entry.title}',
      onTap: onTap,
      excludeSemantics: true,
      child: FaroPressable(
        onTap: onTap ?? () {},
        scale: 0.985,
        button: onTap != null,
        child: Container(
          decoration: BoxDecoration(
            color: FaroColors.paper,
            borderRadius: BorderRadius.circular(FaroRadii.lg),
            border: Border.all(
              color: FaroColors.paper.withValues(alpha: 0.92),
            ),
            boxShadow: FaroShadows.card,
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(FaroRadii.lg),
            child: Stack(
              children: <Widget>[
                Positioned(
                  left: 0,
                  top: 0,
                  bottom: 0,
                  width: 5,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: const BorderRadius.horizontal(
                        right: Radius.circular(5),
                      ),
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: <Color>[tone.rail, tone.soft],
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(15, 11, 10, 11),
                  child: Row(
                    children: <Widget>[
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(15),
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: <Color>[
                              tone.soft,
                              FaroColors.paper.withValues(alpha: 0.9),
                            ],
                          ),
                          border: Border.all(
                            color: FaroColors.paper.withValues(alpha: 0.9),
                          ),
                          boxShadow: FaroShadows.card,
                        ),
                        child: Icon(
                          details.icon,
                          size: 21,
                          color: tone.strong,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            Text(
                              entry.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: FaroText.bodyMd.copyWith(
                                fontSize: 14,
                                height: 18 / 14,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.21,
                                color: FaroColors.ink,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Row(
                              children: <Widget>[
                                Container(
                                  height: 22,
                                  padding:
                                      const EdgeInsets.fromLTRB(4, 0, 7, 0),
                                  decoration: BoxDecoration(
                                    color: tone.soft,
                                    borderRadius:
                                        BorderRadius.circular(FaroRadii.full),
                                    border: Border.all(
                                      color: FaroColors.paper
                                          .withValues(alpha: 0.86),
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: <Widget>[
                                      Container(
                                        width: 14,
                                        height: 14,
                                        decoration: BoxDecoration(
                                          color: FaroColors.paper
                                              .withValues(alpha: 0.76),
                                          borderRadius:
                                              BorderRadius.circular(5),
                                        ),
                                        child: Icon(
                                          details.icon,
                                          size: 10,
                                          color: tone.strong,
                                        ),
                                      ),
                                      const SizedBox(width: 3),
                                      Text(
                                        details.baseEmotion,
                                        style: FaroText.labelXs.copyWith(
                                          fontSize: 9.5,
                                          height: 12 / 9.5,
                                          fontWeight: FontWeight.w800,
                                          color: tone.strong,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    entry.content,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: FaroText.bodySm.copyWith(
                                      fontSize: 11,
                                      height: 15 / 11,
                                      fontWeight: FontWeight.w600,
                                      color: FaroColors.muted,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Row(
                              children: <Widget>[
                                Icon(
                                  MingCuteIcons.mgc_time_line,
                                  size: 10,
                                  color: tone.strong,
                                ),
                                const SizedBox(width: 3),
                                Text(
                                  dateLabel,
                                  style: FaroText.labelXs.copyWith(
                                    fontSize: 9.5,
                                    height: 12 / 9.5,
                                    fontWeight: FontWeight.w700,
                                    color: FaroColors.muted,
                                  ),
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
                          color: FaroColors.ink.withValues(alpha: 0.05),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.chevron_right_rounded,
                          size: 18,
                          color: FaroColors.ink.withValues(alpha: 0.55),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _EmptyRecentRow extends StatelessWidget {
  const _EmptyRecentRow();

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: FaroColors.paper,
        borderRadius: BorderRadius.circular(FaroRadii.lg),
        border: Border.all(
          color: FaroColors.paper.withValues(alpha: 0.92),
        ),
        boxShadow: FaroShadows.card,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
        child: Row(
          children: <Widget>[
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: FaroColors.lavender,
                borderRadius: BorderRadius.circular(FaroRadii.sm),
              ),
              child: const Icon(
                MingCuteIcons.mgc_compass_line,
                size: 17,
                color: FaroColors.purpleInk,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Todavía no hay entradas en tu bitácora.',
                style: FaroText.bodyMd.copyWith(
                  color: FaroColors.muted,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
