import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ming_cute_icons/ming_cute_icons.dart';
import 'package:vessel_app/database/database.dart';
import 'package:vessel_app/shared/ui/app_button.dart';
import 'package:vessel_app/shared/ui/press_scale.dart';
import 'package:vessel_app/shared/ui/tokens.dart';
import '../../viewmodel/diary_vm.dart';
import 'diary_shared.dart';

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
        padding: EdgeInsets.fromLTRB(16, 12, 16, bottom),
      ),
      error: (error, stackTrace) => DiaryErrorPanel(
        error: error,
        onRetry: () => ref.read(diaryVmProvider.notifier).refresh(),
        padding: EdgeInsets.fromLTRB(16, 24, 16, bottom),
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
      padding: EdgeInsets.fromLTRB(16, 12, 16, bottom),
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
          const SizedBox(height: 12),
          DiaryFadeInUp(
            index: 2,
            child: _StatsRow(
              monthCount: monthCount,
              monthLabel: '${getMonthName(monthDate.month)} ${monthDate.year}',
              mood: activeMoodDetails,
            ),
          ),
          const SizedBox(height: 16),
          DiaryFadeInUp(
            index: 3,
            child: _RecentHeader(
              visibleCount: math.min(recentEntries.length, 3),
              totalCount: entries.length,
            ),
          ),
          const SizedBox(height: 8),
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
              if (index != recentEntries.length - 1) const SizedBox(height: 7),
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
    final radii = AppRadii.standard;
    final mood = entry == null ? null : getMoodDetails(entry!.mood);

    return Semantics(
      key: const ValueKey('diary_today_card'),
      container: true,
      label: 'Entrada de hoy',
      explicitChildNodes: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(radii.card),
          gradient: const LinearGradient(
            begin: Alignment(-0.7, -1),
            end: Alignment(0.7, 1),
            colors: <Color>[
              AppColors.primaryFixed,
              AppColors.primaryFixedDim,
              AppColors.secondaryContainer,
            ],
            stops: <double>[0, 0.5, 1],
          ),
          border: Border.all(
            color: AppColors.surfaceContainerLowest.withValues(alpha: 0.6),
          ),
          boxShadow: <BoxShadow>[
            AppShadows.standard.specular,
            ...AppShadows.standard.card,
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(radii.card),
          child: Stack(
            children: <Widget>[
              Positioned.fill(
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: RadialGradient(
                        center: const Alignment(-0.44, -1),
                        radius: 1.25,
                        colors: <Color>[
                          AppColors.surfaceContainerLowest
                              .withValues(alpha: 0.85),
                          AppColors.surfaceContainerLowest
                              .withValues(alpha: 0),
                        ],
                        stops: const <double>[0, 0.72],
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                right: -34,
                bottom: -52,
                width: 150,
                height: 150,
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: AppColors.primary.withValues(alpha: 0.16),
                      ),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 11, 14, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: <Widget>[
                        Text(
                          'Entrada de hoy',
                          style: AppTypography.microLabel.copyWith(
                            fontSize: 10.5,
                            height: 14 / 10.5,
                            letterSpacing: 0.13 * 10.5,
                            color: AppColors.onPrimaryContainer,
                          ),
                        ),
                        if (mood != null)
                          Container(
                            height: 26,
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            decoration: BoxDecoration(
                              color: mood.color,
                              borderRadius: BorderRadius.circular(radii.full),
                              boxShadow: <BoxShadow>[
                                BoxShadow(
                                  color: mood.color.withValues(alpha: 0.45),
                                  offset: const Offset(0, 8),
                                  blurRadius: 16,
                                  spreadRadius: -8,
                                ),
                              ],
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: <Widget>[
                                Icon(
                                  mood.icon,
                                  size: 13,
                                  color: AppColors.onPrimary,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  mood.baseEmotion,
                                  style: AppTypography.bodyMd.copyWith(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.onPrimary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    if (entry != null) ...<Widget>[
                      Text(
                        entry!.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.titleCard.copyWith(
                          color: AppColors.onPrimaryFixed,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '${formatDiaryDate(entry!.date)} · ${formatDiaryTime(entry!.date)}',
                        style: AppTypography.bodyMd.copyWith(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.onPrimaryContainer,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        entry!.content,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.bodyMd.copyWith(
                          fontSize: 12.5,
                          height: 1.42,
                          color: AppColors.onSurface,
                        ),
                      ),
                    ] else ...<Widget>[
                      Text(
                        'Aún no registraste tu día',
                        style: AppTypography.titleCard.copyWith(
                          color: AppColors.onPrimaryFixed,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Escribir en el diario aclara tus ideas y relaja la mente.',
                        style: AppTypography.bodyMd.copyWith(
                          fontSize: 12.5,
                          height: 1.42,
                          color: AppColors.onSurface,
                        ),
                      ),
                    ],
                    const SizedBox(height: 10),
                    AppButton(
                      label: 'Escribir',
                      icon: MingCuteIcons.mgc_quill_pen_line,
                      onPressed: onWrite,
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
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Text(
            '¿Cómo te sentís hoy?',
            style: AppTypography.headlineSm.copyWith(
              fontSize: 17,
              letterSpacing: -0.025 * 17,
              color: AppColors.onSurface,
            ),
          ),
        ),
        const SizedBox(height: 7),
        LayoutBuilder(
          builder: (context, constraints) {
            final chipWidth = (constraints.maxWidth - 12) / 3;
            return Wrap(
              spacing: 6,
              runSpacing: 6,
              children: <Widget>[
                for (final mood in kDiaryMoodKeys)
                  SizedBox(
                    width: chipWidth,
                    height: 40,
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
      duration: AppMotion.standard.state,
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

    return Semantics(
      key: ValueKey<String>('diary_mood_chip_${widget.mood}'),
      button: true,
      selected: selected,
      label: details.baseEmotion,
      onTap: _handleTap,
      excludeSemantics: true,
      child: PressScale(
        onTap: _handleTap,
        scale: 0.96,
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
            duration: reduceMotion ? Duration.zero : AppMotion.standard.state,
            curve: AppMotion.standard.stateCurve,
            decoration: BoxDecoration(
              color: selected
                  ? AppColors.primary
                  : AppColors.surfaceContainerLowest,
              borderRadius: BorderRadius.circular(AppRadii.standard.full),
              border: Border.all(
                color: selected
                    ? AppColors.primary
                    : AppColors.outlineVariant.withValues(alpha: 0.75),
              ),
              boxShadow: selected
                  ? <BoxShadow>[
                      BoxShadow(
                        color: AppColors.primary.withValues(alpha: 0.35),
                        offset: const Offset(0, 10),
                        blurRadius: 18,
                        spreadRadius: -14,
                      ),
                    ]
                  : <BoxShadow>[
                      BoxShadow(
                        color: AppColors.onSurface.withValues(alpha: 0.12),
                        offset: const Offset(0, 8),
                        blurRadius: 16,
                        spreadRadius: -16,
                      ),
                    ],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Icon(
                  details.icon,
                  size: 16,
                  color: selected ? AppColors.onPrimary : details.color,
                ),
                const SizedBox(width: 5),
                Flexible(
                  child: Text(
                    details.baseEmotion,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.bodyMd.copyWith(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: selected
                          ? AppColors.onPrimary
                          : AppColors.onSurfaceVariant,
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
    required this.mood,
  });

  final int monthCount;
  final String monthLabel;
  final MoodDesign mood;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Expanded(
          child: _StatTile(
            icon: MingCuteIcons.mgc_book_5_line,
            iconBackground: AppColors.primaryFixed,
            iconForeground: AppColors.onPrimaryContainer,
            label: 'Entradas del Mes',
            value: '$monthCount',
            subtitle: monthLabel,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _StatTile(
            icon: mood.icon,
            iconBackground: AppColors.tertiaryFixed,
            iconForeground: AppColors.onTertiaryContainer,
            label: 'Ánimo Actual',
            value: mood.baseEmotion,
            subtitle: mood.label,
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
  });

  final IconData icon;
  final Color iconBackground;
  final Color iconForeground;
  final String label;
  final String value;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(AppRadii.standard.tile),
        border: Border.all(
          color: AppColors.surfaceContainerLowest.withValues(alpha: 0.9),
        ),
        boxShadow: <BoxShadow>[
          AppShadows.standard.specular,
          ...AppShadows.standard.card,
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(10, 10, 10, 10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: <Widget>[
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: iconBackground,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, size: 18, color: iconForeground),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.labelCard.copyWith(
                      fontSize: 10,
                      color: AppColors.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 1),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      value,
                      maxLines: 1,
                      style: AppTypography.headlineSm.copyWith(
                        fontSize: 18,
                        letterSpacing: -0.03 * 18,
                        color: AppColors.onSurface,
                        fontFeatures: const <FontFeature>[
                          FontFeature.tabularFigures(),
                        ],
                      ),
                    ),
                  ),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.bodyMd.copyWith(
                      fontSize: 10,
                      color: AppColors.onSurfaceVariant,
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
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: <Widget>[
          Text(
            'Entradas Recientes',
            style: AppTypography.headlineSm.copyWith(
              fontSize: 17,
              letterSpacing: -0.025 * 17,
              color: AppColors.onSurface,
            ),
          ),
          Container(
            height: 22,
            padding: const EdgeInsets.symmetric(horizontal: 9),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(AppRadii.standard.full),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  '$visibleCount DE $totalCount',
                  style: AppTypography.labelSm.copyWith(
                    fontSize: 9.5,
                    letterSpacing: 0.10 * 9.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.onPrimaryContainer,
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
    final dateLabel =
        '${formatDiaryShortDate(entry.date)} · ${formatDiaryTime(entry.date)}';

    return Semantics(
      key: ValueKey<String>('diary_entry_row_${entry.id}'),
      container: true,
      button: onTap != null,
      label: 'Abrir entrada: ${entry.title}',
      child: PressScale(
        onTap: onTap,
        scale: 0.985,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: AppColors.surfaceContainerLowest,
            borderRadius: BorderRadius.circular(AppRadii.standard.xl),
            border: Border.all(
              color: AppColors.surfaceContainerLowest.withValues(alpha: 0.9),
            ),
            boxShadow: <BoxShadow>[
              AppShadows.standard.specular,
              ...AppShadows.standard.card,
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            child: Row(
              children: <Widget>[
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: details.background,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    details.icon,
                    size: 17,
                    color: details.color,
                  ),
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: Text(
                              entry.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.bodyMd.copyWith(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.01 * 12.5,
                                color: AppColors.onSurface,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            dateLabel,
                            style: AppTypography.bodyMd.copyWith(
                              fontSize: 9.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: <Widget>[
                          Container(
                            height: 18,
                            padding: const EdgeInsets.symmetric(horizontal: 6),
                            decoration: BoxDecoration(
                              color: details.background,
                              borderRadius:
                                  BorderRadius.circular(AppRadii.standard.full),
                            ),
                            child: Center(
                              child: Text(
                                details.baseEmotion,
                                style: AppTypography.labelCard.copyWith(
                                  fontSize: 9,
                                  color: details.color,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              entry.content,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.bodyMd.copyWith(
                                fontSize: 10.5,
                                color: AppColors.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 4),
                const Icon(
                  Icons.chevron_right_rounded,
                  size: 18,
                  color: AppColors.outlineVariant,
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
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(AppRadii.standard.xl),
        border: Border.all(
          color: AppColors.surfaceContainerLowest.withValues(alpha: 0.9),
        ),
        boxShadow: <BoxShadow>[
          AppShadows.standard.specular,
          ...AppShadows.standard.card,
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
        child: Text(
          'Todavía no hay entradas en tu bitácora.',
          textAlign: TextAlign.center,
          style: AppTypography.bodyMd.copyWith(
            color: AppColors.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}
