import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ming_cute_icons/ming_cute_icons.dart';
import 'package:vessel_app/database/database.dart';
import 'package:vessel_app/shared/ui/app_alert.dart';
import 'package:vessel_app/shared/ui/app_snack_bar.dart';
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

LinearGradient _chipGradient(
  Color base, {
  double top = 0.62,
  double bottom = 0.18,
}) {
  return LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: <Color>[
      Color.alphaBlend(FaroColors.paper.withValues(alpha: top), base),
      Color.alphaBlend(FaroColors.paper.withValues(alpha: bottom), base),
    ],
  );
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

String _longDayLabel(DateTime date) {
  const weekdays = <String>[
    'lunes',
    'martes',
    'miércoles',
    'jueves',
    'viernes',
    'sábado',
    'domingo',
  ];
  final weekday = weekdays[date.weekday - 1];
  final month = getMonthName(date.month).toLowerCase();
  return '$weekday ${date.day} de $month';
}

class DiaryTimelineView extends ConsumerStatefulWidget {
  final Function(DiaryEntry) onOpenDetail;

  const DiaryTimelineView({super.key, required this.onOpenDetail});

  @override
  ConsumerState<DiaryTimelineView> createState() => _DiaryTimelineViewState();
}

class _DiaryTimelineViewState extends ConsumerState<DiaryTimelineView> {
  String? _selectedFilterMood; // null represents "Todos"
  String _quickPostMood = 'happy';
  final TextEditingController _quickPostController = TextEditingController();
  final FocusNode _quickPostFocusNode = FocusNode();

  @override
  void dispose() {
    _quickPostController.dispose();
    _quickPostFocusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final stateAsync = ref.watch(diaryVmProvider);
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;

    return Column(
      children: <Widget>[
        _buildFilterBar(reduceMotion),
        Expanded(
          child: Stack(
            children: <Widget>[
              Positioned.fill(
                child: stateAsync.when(
                  data: _buildTimelineData,
                  loading: () => const DiaryShimmerList(
                    includeHero: false,
                    padding: EdgeInsets.fromLTRB(16, 12, 16, 260),
                  ),
                  error: (error, stackTrace) => DiaryErrorPanel(
                    error: error,
                    onRetry: () => ref.read(diaryVmProvider.notifier).refresh(),
                    padding: const EdgeInsets.fromLTRB(16, 24, 16, 260),
                  ),
                ),
              ),
              Positioned(
                bottom: bottomInset > 0 ? bottomInset + 8 : 84,
                left: 0,
                right: 0,
                child: _buildQuickPostBar(reduceMotion),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildTimelineData(DiaryState state) {
    var filteredEntries = state.entries;
    if (_selectedFilterMood != null) {
      filteredEntries = filteredEntries
          .where((entry) => entry.mood == _selectedFilterMood)
          .toList();
    }

    final timelineEntries = List<DiaryEntry>.from(filteredEntries);
    timelineEntries.sort((a, b) => b.date.compareTo(a.date));

    if (timelineEntries.isEmpty) {
      return ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 260),
        physics: const BouncingScrollPhysics(),
        children: const <Widget>[
          DiaryFadeInUp(index: 0, child: _EmptyTimelineCard()),
        ],
      );
    }

    final flatItems = <TimelineItem>[];
    final groups = <_TimelineGroup>[];
    for (final entry in timelineEntries) {
      final header = getDiaryDateHeader(entry.date);
      if (groups.isEmpty || groups.last.title != header) {
        final group = _TimelineGroup(title: header, date: entry.date);
        groups.add(group);
        flatItems.add(HeaderItem(header, date: entry.date));
      }
      groups.last.entries.add(entry);
      flatItems.add(EntryItem(entry));
    }

    var rowIndex = 1;
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 260),
      physics: const BouncingScrollPhysics(),
      itemCount: groups.length,
      itemBuilder: (context, index) {
        final group = groups[index];
        final rows = <Widget>[];
        for (final entry in group.entries) {
          rows.add(
            DiaryFadeInUp(
              index: rowIndex++,
              child: Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: _buildTimelineRow(entry),
              ),
            ),
          );
        }
        return DiaryFadeInUp(
          index: index,
          child: Padding(
            padding: const EdgeInsets.only(bottom: 9),
            child: _buildDayGroup(group, rows),
          ),
        );
      },
    );
  }

  Widget _buildDayGroup(_TimelineGroup group, List<Widget> rows) {
    final isToday = group.title == 'Hoy';
    final count = group.entries.length;
    final countLabel = '$count ${count == 1 ? 'entrada' : 'entradas'}';

    return Container(
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 9),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: <Color>[
            FaroColors.surfaceContainerHigh.withValues(alpha: 0.72),
            FaroColors.surface.withValues(alpha: 0.26),
          ],
        ),
        borderRadius: BorderRadius.circular(32),
        border: Border.all(
          color: FaroColors.hairline.withValues(alpha: 0.72),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
            child: Row(
              children: <Widget>[
                _Squircle(
                  size: 30,
                  radius: 11,
                  background: isToday ? FaroColors.mint : FaroColors.lavender,
                  foreground:
                      isToday ? FaroColors.mintInk : FaroColors.purpleInk,
                  icon: isToday
                      ? MingCuteIcons.mgc_list_check_line
                      : MingCuteIcons.mgc_book_5_line,
                  iconSize: 15,
                ),
                const SizedBox(width: 7),
                Text(
                  group.title,
                  style: FaroText.titleSection.copyWith(
                    fontSize: 15.5,
                    height: 20 / 15.5,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.31,
                    color: FaroColors.ink,
                  ),
                ),
                const SizedBox(width: 7),
                Container(
                  height: 22,
                  padding: const EdgeInsets.fromLTRB(5, 0, 8, 0),
                  decoration: BoxDecoration(
                    color: FaroColors.paper.withValues(alpha: 0.72),
                    borderRadius: BorderRadius.circular(FaroRadii.full),
                    border: Border.all(
                      color: FaroColors.hairline.withValues(alpha: 0.9),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Icon(
                        MingCuteIcons.mgc_book_5_line,
                        size: 12,
                        color: isToday
                            ? FaroColors.mintDeep
                            : FaroColors.lavenderDeep,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        countLabel,
                        style: FaroText.labelXs.copyWith(
                          color: FaroColors.ink,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 7),
                Expanded(
                  child: Container(
                    height: 1,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: <Color>[
                          FaroColors.ink.withValues(alpha: 0.16),
                          FaroColors.ink.withValues(alpha: 0.02),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 7),
                Text(
                  _longDayLabel(group.date),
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
          ...rows,
        ],
      ),
    );
  }

  Widget _buildFilterBar(bool reduceMotion) {
    final moods = <String?>[null, ...kDiaryMoodKeys];

    return SizedBox(
      height: 56,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 6),
        itemCount: moods.length,
        itemBuilder: (context, index) {
          final mood = moods[index];
          final isAll = mood == null;
          final isSelected = _selectedFilterMood == mood;
          final details = isAll ? null : getMoodDetails(mood);
          final palette = isAll ? null : _faroMood(mood);
          final label = details?.baseEmotion ?? 'Todos';
          final icon = details?.icon ?? MingCuteIcons.mgc_list_check_line;
          final iconColor = isSelected
              ? FaroColors.paper
              : (isAll
                  ? FaroColors.ink
                  : (mood == 'neutral'
                      ? FaroColors.faceInk
                      : palette!.strong));

          void onTap() {
            setState(() {
              _selectedFilterMood = mood;
              if (mood != null) {
                _quickPostMood = mood;
              }
            });
          }

          final chip = _ChipPop(
            selected: isSelected,
            reduceMotion: reduceMotion,
            child: AnimatedContainer(
              duration: reduceMotion ? Duration.zero : FaroMotion.state,
              curve: FaroMotion.ease,
              height: 40,
              padding: EdgeInsets.fromLTRB(4, 0, isSelected ? 9 : 11, 0),
              decoration: BoxDecoration(
                color: isSelected ? FaroColors.ink : null,
                gradient: isSelected
                    ? null
                    : _chipGradient(
                        isAll ? FaroColors.surfaceContainer : palette!.soft,
                      ),
                borderRadius: BorderRadius.circular(FaroRadii.full),
                border: Border.all(
                  color: isSelected
                      ? (isAll
                          ? FaroColors.lavenderDeep
                          : palette!.rail)
                      : FaroColors.ink.withValues(alpha: 0.10),
                  width: isSelected ? 2 : 1,
                ),
                boxShadow: <BoxShadow>[
                  BoxShadow(
                    color: FaroColors.ink.withValues(
                      alpha: isSelected ? 0.85 : 0.18,
                    ),
                    blurRadius: isSelected ? 16 : 18,
                    spreadRadius: isSelected ? -12 : -18,
                    offset: Offset(0, isSelected ? 8 : 10),
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      color: isSelected
                          ? FaroColors.paper.withValues(alpha: 0.16)
                          : FaroColors.paper.withValues(alpha: 0.58),
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: Center(
                      child: Icon(icon, size: 15, color: iconColor),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    label,
                    style: FaroText.bodyMd.copyWith(
                      fontSize: 11,
                      height: 14 / 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.11,
                      color: isSelected ? FaroColors.paper : FaroColors.ink,
                    ),
                  ),
                  if (isSelected) ...<Widget>[
                    const SizedBox(width: 3),
                    _IconBounce(
                      animate: isSelected,
                      reduceMotion: reduceMotion,
                      child: const Icon(
                        MingCuteIcons.mgc_down_line,
                        size: 12,
                        color: FaroColors.paper,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          );

          return Padding(
            padding: const EdgeInsets.only(right: 7),
            child: Semantics(
              button: true,
              selected: isSelected,
              label: 'Filtrar por $label',
              onTap: onTap,
              excludeSemantics: true,
              child: PressScale(
                onTap: onTap,
                scale: 0.985,
                child: SizedBox(
                  height: 44,
                  child: Center(child: chip),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildTimelineRow(DiaryEntry entry) {
    final details = getMoodDetails(entry.mood);
    final palette = _faroMood(entry.mood);
    final formattedTime = formatDiaryTime(entry.date);
    final words = _wordCount(entry.content);
    final readingSec = _readingSeconds(words);

    final row = ClipRRect(
      borderRadius: BorderRadius.circular(FaroRadii.xl),
      child: Stack(
        children: <Widget>[
          Positioned.fill(
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                    colors: <Color>[
                      palette.soft.withValues(
                        alpha: entry.mood == 'neutral' ? 0.7 : 0.42,
                      ),
                      FaroColors.paper.withValues(alpha: 0),
                    ],
                    stops: const <double>[0, 0.62],
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            left: 0,
            top: 0,
            bottom: 0,
            width: 5,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: palette.rail,
                borderRadius: const BorderRadius.horizontal(
                  right: Radius.circular(5),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(15, 13, 10, 13),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                _Squircle(
                  size: 46,
                  radius: 16,
                  background: palette.soft,
                  foreground: palette.strong,
                  icon: details.icon,
                  iconSize: 23,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        entry.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: FaroText.titleSection.copyWith(
                          fontSize: 15.5,
                          height: 20 / 15.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.31,
                          color: FaroColors.ink,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        entry.content,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: FaroText.bodyMd.copyWith(
                          fontSize: 11.5,
                          height: 17.8 / 11.5,
                          fontWeight: FontWeight.w600,
                          color: FaroColors.ink.withValues(alpha: 0.76),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 5,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: <Widget>[
                          Container(
                            height: 22,
                            padding: const EdgeInsets.fromLTRB(6, 0, 8, 0),
                            decoration: BoxDecoration(
                              color: palette.soft,
                              borderRadius:
                                  BorderRadius.circular(FaroRadii.full),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: <Widget>[
                                Icon(
                                  details.icon,
                                  size: 11,
                                  color: palette.strong,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  details.baseEmotion,
                                  style: FaroText.labelXs.copyWith(
                                    color: palette.strong,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          _MetaChip(
                            icon: MingCuteIcons.mgc_time_line,
                            text: formattedTime,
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
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: FaroColors.surfaceContainerHigh.withValues(
                      alpha: 0.72,
                    ),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: FaroColors.hairline.withValues(alpha: 0.85),
                    ),
                  ),
                  child: Icon(
                    MingCuteIcons.mgc_arrow_right_line,
                    size: 18,
                    color: FaroColors.ink.withValues(alpha: 0.62),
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
        color: FaroColors.paper,
        borderRadius: BorderRadius.circular(FaroRadii.xl),
        border: Border.all(
          color: FaroColors.paper.withValues(alpha: 0.9),
        ),
        boxShadow: FaroShadows.card,
      ),
      child: PressScale(
        onTap: () => widget.onOpenDetail(entry),
        scale: 0.985,
        semanticLabel: 'Abrir entrada: ${entry.title}',
        child: ExcludeSemantics(child: row),
      ),
    );
  }

  Widget _buildQuickPostBar(bool reduceMotion) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(FaroRadii.xl),
        border: Border.all(
          color: FaroColors.ink.withValues(alpha: 0.08),
        ),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: FaroColors.ink.withValues(alpha: 0.55),
            blurRadius: 28,
            spreadRadius: -22,
            offset: const Offset(0, 18),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(FaroRadii.xl),
        child: BackdropFilter(
          filter: ImageFilter.blur(
            sigmaX: FaroGlass.blurSmall,
            sigmaY: FaroGlass.blurSmall,
          ),
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: <Color>[
                  Color.alphaBlend(
                    FaroColors.lavender.withValues(alpha: 0.20),
                    FaroColors.paper.withValues(alpha: 0.78),
                  ),
                  Color.alphaBlend(
                    FaroColors.mint.withValues(alpha: 0.16),
                    FaroColors.paper.withValues(alpha: 0.78),
                  ),
                  FaroColors.paper.withValues(alpha: 0.78),
                ],
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  child: Row(
                    children: <Widget>[
                      for (final mood in kDiaryMoodKeys)
                        Padding(
                          padding: const EdgeInsets.only(right: 5),
                          child: _buildQuickMoodChip(mood, reduceMotion),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 5),
                Row(
                  children: <Widget>[
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: <Color>[
                            FaroColors.lavender,
                            FaroColors.mint,
                          ],
                        ),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: FaroColors.paper.withValues(alpha: 0.85),
                        ),
                      ),
                      child: const Icon(
                        MingCuteIcons.mgc_quill_pen_line,
                        size: 19,
                        color: FaroColors.purpleInk,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Semantics(
                        label: 'Bitácora rápida',
                        child: TextField(
                          controller: _quickPostController,
                          focusNode: _quickPostFocusNode,
                          textInputAction: TextInputAction.send,
                          onSubmitted: (_) => _submitQuickPost(),
                          style: FaroText.bodyMd.copyWith(
                            fontSize: 12,
                            height: 16 / 12,
                            fontWeight: FontWeight.w700,
                            color: FaroColors.ink,
                          ),
                          decoration: InputDecoration(
                            isDense: true,
                            hintText: 'Añadir bitácora rápida...',
                            hintStyle: FaroText.bodyMd.copyWith(
                              fontSize: 12,
                              height: 16 / 12,
                              fontWeight: FontWeight.w600,
                              color: FaroColors.ink.withValues(alpha: 0.5),
                            ),
                            filled: true,
                            fillColor: FaroColors.paper.withValues(alpha: 0.76),
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 13,
                            ),
                            constraints: const BoxConstraints(minHeight: 44),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(FaroRadii.md),
                              borderSide: BorderSide(
                                color: FaroColors.ink.withValues(alpha: 0.10),
                              ),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(FaroRadii.md),
                              borderSide: BorderSide(
                                color: FaroColors.ink.withValues(alpha: 0.25),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Semantics(
                      label: 'Enviar bitácora rápida',
                      button: true,
                      excludeSemantics: true,
                      onTap: _submitQuickPost,
                      child: PressScale(
                        onTap: _submitQuickPost,
                        scale: 0.96,
                        child: Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: <Color>[
                                FaroColors.butter,
                                FaroColors.orange,
                                FaroColors.orangeDeep,
                              ],
                              stops: <double>[0, 0.58, 1],
                            ),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: FaroColors.paper.withValues(alpha: 0.65),
                            ),
                          ),
                          child: const Icon(
                            MingCuteIcons.mgc_send_line,
                            color: FaroColors.ink,
                            size: 18,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildQuickMoodChip(String mood, bool reduceMotion) {
    final details = getMoodDetails(mood);
    final palette = _faroMood(mood);
    final selected = _quickPostMood == mood;

    void onTap() {
      setState(() => _quickPostMood = mood);
    }

    return Semantics(
      button: true,
      selected: selected,
      label: 'Elegir ánimo ${details.baseEmotion}',
      onTap: onTap,
      excludeSemantics: true,
      child: PressScale(
        onTap: onTap,
        scale: 0.96,
        child: SizedBox(
          height: 44,
          child: Center(
            child: _ChipPop(
              selected: selected,
              reduceMotion: reduceMotion,
              child: AnimatedContainer(
                duration: reduceMotion ? Duration.zero : FaroMotion.state,
                curve: FaroMotion.ease,
                height: 31,
                padding: const EdgeInsets.symmetric(horizontal: 7),
                decoration: BoxDecoration(
                  gradient: selected
                      ? LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: <Color>[
                            Color.alphaBlend(
                              FaroColors.paper.withValues(alpha: 0.45),
                              palette.rail,
                            ),
                            Color.alphaBlend(
                              FaroColors.paper.withValues(alpha: 0.08),
                              palette.rail,
                            ),
                          ],
                        )
                      : _chipGradient(palette.soft, top: 0.66, bottom: 0.24),
                  borderRadius: BorderRadius.circular(FaroRadii.full),
                  border: Border.all(
                    color: selected
                        ? palette.strong
                        : FaroColors.ink.withValues(alpha: 0.10),
                    width: selected ? 1.5 : 1,
                  ),
                  boxShadow: <BoxShadow>[
                    BoxShadow(
                      color: FaroColors.ink.withValues(
                        alpha: selected ? 0.6 : 0.45,
                      ),
                      blurRadius: selected ? 12 : 10,
                      spreadRadius: selected ? -9 : -10,
                      offset: const Offset(0, 7),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    _IconBounce(
                      animate: selected,
                      reduceMotion: reduceMotion,
                      child: Icon(
                        details.icon,
                        size: 11.5,
                        color: selected ? FaroColors.ink : palette.strong,
                      ),
                    ),
                    const SizedBox(width: 3),
                    Text(
                      details.baseEmotion,
                      style: FaroText.labelXs.copyWith(
                        letterSpacing: -0.14,
                        color: FaroColors.ink,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _submitQuickPost() async {
    final text = _quickPostController.text.trim();
    if (text.isEmpty) {
      AppSnackBar.show(
        context,
        message: 'Escribe algo para crear tu bitácora rápida',
        tone: AppAlertTone.error,
      );
      return;
    }

    final title = 'Bitácora - ${DateTime.now().toString().split(' ')[0]}';
    final success = await ref
        .read(diaryVmProvider.notifier)
        .addEntry(
          title: title,
          content: text,
          mood: _quickPostMood,
          date: DateTime.now(),
        );

    if (!mounted) return;

    if (success) {
      _quickPostController.clear();
      _quickPostFocusNode.unfocus();
      AppSnackBar.show(
        context,
        message: '¡Bitácora rápida guardada con éxito!',
        tone: AppAlertTone.success,
      );
    } else {
      final vmError = ref.read(diaryVmProvider).value?.errorMessage;
      AppSnackBar.show(
        context,
        message: vmError ?? 'Error al crear la entrada de bitácora',
        tone: AppAlertTone.error,
      );
    }
  }
}

class _TimelineGroup {
  _TimelineGroup({required this.title, required this.date});

  final String title;
  final DateTime date;
  final List<DiaryEntry> entries = <DiaryEntry>[];
}

class _MetaChip extends StatelessWidget {
  const _MetaChip({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 22,
      padding: const EdgeInsets.fromLTRB(5, 0, 7, 0),
      decoration: BoxDecoration(
        color: FaroColors.surfaceContainer,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: FaroColors.hairline.withValues(alpha: 0.9),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: 11, color: FaroColors.ink),
          const SizedBox(width: 4),
          Text(
            text,
            style: FaroText.labelXs.copyWith(color: FaroColors.muted),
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
              FaroColors.paper.withValues(alpha: 0.62),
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
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: FaroColors.ink.withValues(alpha: 0.55),
            blurRadius: 16,
            spreadRadius: -14,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Center(child: Icon(icon, size: iconSize, color: foreground)),
    );
  }
}

class _ChipPop extends StatelessWidget {
  const _ChipPop({
    required this.selected,
    required this.reduceMotion,
    required this.child,
  });

  final bool selected;
  final bool reduceMotion;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (!selected || reduceMotion) return child;
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0.94, end: 1),
      duration: FaroMotion.spring,
      curve: FaroMotion.springCurve,
      builder: (context, scale, child) {
        return Transform.scale(scale: scale, child: child);
      },
      child: child,
    );
  }
}

class _IconBounce extends StatelessWidget {
  const _IconBounce({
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

class _EmptyTimelineCard extends StatelessWidget {
  const _EmptyTimelineCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[
            Color.alphaBlend(
              FaroColors.lavender.withValues(alpha: 0.44),
              FaroColors.paper,
            ),
            Color.alphaBlend(
              FaroColors.surfaceContainerHigh.withValues(alpha: 0.62),
              FaroColors.paper,
            ),
          ],
        ),
        borderRadius: BorderRadius.circular(FaroRadii.card),
        border: Border.all(
          color: FaroColors.ink.withValues(alpha: 0.16),
          width: 1.5,
        ),
        boxShadow: FaroShadows.card,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: <Widget>[
          _Squircle(
            size: 56,
            radius: 19,
            background: FaroColors.lavender,
            foreground: FaroColors.purpleInk,
            icon: MingCuteIcons.mgc_compass_line,
            iconSize: 27,
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  'Filtro sin resultados',
                  style: FaroText.microLabel.copyWith(
                    color: FaroColors.muted,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'No hay bitácoras registradas para este clima.',
                  style: FaroText.bodyMd.copyWith(
                    fontSize: 12.5,
                    height: 17.75 / 12.5,
                    fontWeight: FontWeight.w700,
                    color: FaroColors.ink,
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

abstract class TimelineItem {}

class HeaderItem extends TimelineItem {
  final String title;
  final DateTime? date;

  HeaderItem(this.title, {this.date});
}

class EntryItem extends TimelineItem {
  final DiaryEntry entry;

  EntryItem(this.entry);
}
