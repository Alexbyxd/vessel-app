import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ming_cute_icons/ming_cute_icons.dart';
import 'package:vessel_app/database/database.dart';
import 'package:vessel_app/shared/ui/app_alert.dart';
import 'package:vessel_app/shared/ui/app_snack_bar.dart';
import 'package:vessel_app/shared/ui/app_text_field.dart';
import 'package:vessel_app/shared/ui/press_scale.dart';
import 'package:vessel_app/shared/ui/tokens.dart';
import '../../viewmodel/diary_vm.dart';
import 'diary_shared.dart';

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

    return Column(
      children: <Widget>[
        _buildFilterBar(),
        Expanded(
          child: Stack(
            children: <Widget>[
              Positioned.fill(
                child: stateAsync.when(
                  data: _buildTimelineData,
                  loading: () => const DiaryShimmerList(
                    includeHero: false,
                    padding: EdgeInsets.fromLTRB(16, 12, 16, 230),
                  ),
                  error: (error, stackTrace) => DiaryErrorPanel(
                    error: error,
                    onRetry: () => ref.read(diaryVmProvider.notifier).refresh(),
                    padding: const EdgeInsets.fromLTRB(16, 24, 16, 230),
                  ),
                ),
              ),
              Positioned(
                bottom: bottomInset > 0 ? bottomInset + 8 : 84,
                left: 0,
                right: 0,
                child: _buildQuickPostBar(),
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
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: AppColors.surfaceContainerLowest,
                  borderRadius: BorderRadius.circular(AppRadii.standard.xl),
                  boxShadow: AppShadows.standard.card,
                ),
                child: const Icon(
                  MingCuteIcons.mgc_compass_line,
                  color: AppColors.tertiary,
                  size: 30,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'No hay bitácoras registradas para este clima.',
                textAlign: TextAlign.center,
                style: AppTypography.bodyMd.copyWith(
                  fontWeight: FontWeight.w600,
                  color: AppColors.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      );
    }

    final flatItems = <TimelineItem>[];
    String? currentHeader;
    for (final entry in timelineEntries) {
      final header = getDiaryDateHeader(entry.date);
      if (header != currentHeader) {
        currentHeader = header;
        flatItems.add(HeaderItem(header));
      }
      flatItems.add(EntryItem(entry));
    }

    return ListView.builder(
      padding: const EdgeInsets.only(
        left: 16,
        right: 16,
        top: 12,
        bottom: 230,
      ),
      physics: const BouncingScrollPhysics(),
      itemCount: flatItems.length,
      itemBuilder: (context, index) {
        final item = flatItems[index];
        if (item is HeaderItem) {
          return Padding(
            padding: const EdgeInsets.only(
              left: 8,
              right: 8,
              top: 14,
              bottom: 8,
            ),
            child: Row(
              children: <Widget>[
                Container(
                  width: 6,
                  height: 6,
                  decoration: const BoxDecoration(
                    color: AppColors.tertiary,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  item.title,
                  style: AppTypography.headlineSm.copyWith(
                    color: AppColors.onSurface,
                  ),
                ),
              ],
            ),
          );
        }
        final entry = (item as EntryItem).entry;
        return DiaryFadeInUp(
          index: index,
          child: _buildTimelineRow(entry),
        );
      },
    );
  }

  Widget _buildFilterBar() {
    final moods = <String?>[null, ...kDiaryMoodKeys];
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;

    return SizedBox(
      height: 52,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        itemCount: moods.length,
        itemBuilder: (context, index) {
          final mood = moods[index];
          final isAll = mood == null;
          final isSelected = _selectedFilterMood == mood;
          final details = isAll ? null : getMoodDetails(mood);
          final label = details?.baseEmotion ?? 'Todos';
          final icon = details?.icon ?? MingCuteIcons.mgc_list_check_line;
          final iconColor = isSelected
              ? AppColors.onPrimary
              : (details?.color ?? AppColors.onSurfaceVariant);

          void onTap() {
            setState(() {
              _selectedFilterMood = mood;
              if (mood != null) {
                _quickPostMood = mood;
              }
            });
          }

          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 3),
            child: Semantics(
              button: true,
              selected: isSelected,
              label: label,
              onTap: onTap,
              excludeSemantics: true,
              child: PressScale(
                onTap: onTap,
                scale: 0.96,
                child: AnimatedContainer(
                  duration: reduceMotion
                      ? Duration.zero
                      : AppMotion.standard.state,
                  curve: AppMotion.standard.stateCurve,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? AppColors.primary
                        : AppColors.surfaceContainerLowest,
                    borderRadius: BorderRadius.circular(AppRadii.standard.full),
                    border: Border.all(
                      color: isSelected
                          ? AppColors.primary
                          : AppColors.outlineVariant.withValues(alpha: 0.75),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Icon(icon, color: iconColor, size: 14),
                      const SizedBox(width: 6),
                      Text(
                        label,
                        style: AppTypography.bodyMd.copyWith(
                          fontSize: 12,
                          fontWeight:
                              isSelected ? FontWeight.w800 : FontWeight.w600,
                          color: isSelected
                              ? AppColors.onPrimary
                              : AppColors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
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
    final formattedTime = formatDiaryTime(entry.date);
    final formattedDate = formatDiaryDate(entry.date);

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Semantics(
        button: true,
        label: 'Abrir entrada: ${entry.title}',
        child: PressScale(
          onTap: () => widget.onOpenDetail(entry),
          scale: 0.985,
          child: DecoratedBox(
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
              padding: const EdgeInsets.all(14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: details.background,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(
                      details.icon,
                      color: details.color,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Expanded(
                              child: Text(
                                entry.title,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.bodyLg.copyWith(
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.onSurface,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              formattedTime,
                              style: AppTypography.bodyMd.copyWith(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: AppColors.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          formattedDate,
                          style: AppTypography.bodyMd.copyWith(
                            fontSize: 11,
                            color: AppColors.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          entry.content,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.bodyMd.copyWith(
                            fontSize: 12.5,
                            height: 1.4,
                            color: AppColors.onSurface,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: details.background,
                            borderRadius:
                                BorderRadius.circular(AppRadii.standard.full),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              Icon(details.icon, color: details.color, size: 12),
                              const SizedBox(width: 5),
                              Text(
                                details.baseEmotion,
                                style: AppTypography.labelCard.copyWith(
                                  color: details.color,
                                ),
                              ),
                            ],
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
      ),
    );
  }

  Widget _buildQuickPostBar() {
    final activeMood = getMoodDetails(_quickPostMood);

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(AppRadii.standard.card),
        border: Border.all(
          color: AppColors.surfaceContainerLowest.withValues(alpha: 0.92),
        ),
        boxShadow: <BoxShadow>[
          AppShadows.standard.specular,
          ...AppShadows.standard.dock,
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              children: <Widget>[
                for (final mood in kDiaryMoodKeys)
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: _QuickMoodChip(
                      mood: mood,
                      selected: _quickPostMood == mood,
                      onTap: () {
                        setState(() => _quickPostMood = mood);
                      },
                    ),
                  ),
              ],
            ),
          ),
          Row(
            children: <Widget>[
              Expanded(
                child: AppTextField(
                  controller: _quickPostController,
                  focusNode: _quickPostFocusNode,
                  hint: 'Añadir bitácora rápida...',
                  semanticLabel: 'Bitácora rápida',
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
                  scale: 0.94,
                  child: Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: activeMood.color,
                      borderRadius: BorderRadius.circular(AppRadii.standard.lg),
                    ),
                    child: const Icon(
                      MingCuteIcons.mgc_send_line,
                      color: AppColors.onPrimary,
                      size: 18,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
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

class _QuickMoodChip extends StatelessWidget {
  const _QuickMoodChip({
    required this.mood,
    required this.selected,
    required this.onTap,
  });

  final String mood;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final details = getMoodDetails(mood);
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    return Semantics(
      button: true,
      selected: selected,
      label: details.baseEmotion,
      onTap: onTap,
      excludeSemantics: true,
      child: PressScale(
        onTap: onTap,
        scale: 0.96,
        child: AnimatedContainer(
          duration: reduceMotion
              ? Duration.zero
              : AppMotion.standard.state,
          curve: AppMotion.standard.stateCurve,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: selected
                ? details.background
                : AppColors.surfaceContainerLowest,
            borderRadius: BorderRadius.circular(AppRadii.standard.full),
            border: Border.all(
              color: selected
                  ? details.color
                  : AppColors.outlineVariant.withValues(alpha: 0.75),
              width: selected ? 1.5 : 1.0,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(
                details.icon,
                color: selected ? details.color : AppColors.onSurfaceVariant,
                size: 13,
              ),
              const SizedBox(width: 4),
              Text(
                details.baseEmotion,
                style: AppTypography.bodyMd.copyWith(
                  fontSize: 11,
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
                  color: selected ? details.color : AppColors.onSurface,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

abstract class TimelineItem {}

class HeaderItem extends TimelineItem {
  final String title;
  HeaderItem(this.title);
}

class EntryItem extends TimelineItem {
  final DiaryEntry entry;
  EntryItem(this.entry);
}
