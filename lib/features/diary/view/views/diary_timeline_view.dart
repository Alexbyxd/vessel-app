import 'package:flutter/material.dart' hide TextField;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:ming_cute_icons/ming_cute_icons.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart'
    show Alert, Button, InputFeature, TextField, ToastLocation, showToast;
import 'package:vessel_app/database/database.dart';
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
      children: [
        // 1. Top Horizontal Scrollable Filter Bar
        _buildFilterBar(),

        // 2 & 3. Timeline List and Floating Quick Post Bar
        Expanded(
          child: Stack(
            children: [
              // Timeline List in background
              Positioned.fill(
                child: stateAsync.when(
                  data: (state) {
                    // Filter entries by selected mood
                    var filteredEntries = state.entries;
                    if (_selectedFilterMood != null) {
                      filteredEntries = filteredEntries
                          .where((e) => e.mood == _selectedFilterMood)
                          .toList();
                    }

                    // Sort chronologically (newest first for timeline)
                    final timelineEntries = List<DiaryEntry>.from(
                      filteredEntries,
                    );
                    timelineEntries.sort((a, b) => b.date.compareTo(a.date));

                    if (timelineEntries.isEmpty) {
                      return Center(
                        child: Padding(
                          padding: const EdgeInsets.all(32.0),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                MingCuteIcons.mgc_compass_line,
                                color: NauticalColors.tealLight.withValues(
                                  alpha: 0.35,
                                ),
                                size: 56,
                              )
                                  .animate(
                                    onPlay: (c) => c.repeat(reverse: true),
                                  )
                                  .moveY(
                                    begin: -4,
                                    end: 4,
                                    duration: 1.5.seconds,
                                  ),
                              const SizedBox(height: 16),
                              const Text(
                                "No hay bitácoras registradas para este clima.",
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: NauticalColors.textMuted,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  fontFamily: 'Plus Jakarta Sans',
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }

                    // Group entries by date header
                    final List<TimelineItem> flatItems = [];
                    String? currentHeader;
                    for (final entry in timelineEntries) {
                      final header = _getDateHeader(entry.date);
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
                        bottom: 220.0,
                      ),
                      physics: const BouncingScrollPhysics(),
                      itemCount: flatItems.length,
                      itemBuilder: (context, index) {
                        final item = flatItems[index];
                        if (item is HeaderItem) {
                          return Padding(
                            padding: const EdgeInsets.only(
                              left: 8.0,
                              right: 8.0,
                              top: 16.0,
                              bottom: 8.0,
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 6,
                                  height: 6,
                                  decoration: const BoxDecoration(
                                    color: NauticalColors.tealMedium,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  item.title,
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: NauticalColors.textDark,
                                    fontFamily: 'Plus Jakarta Sans',
                                  ),
                                ),
                              ],
                            ),
                          );
                        }
                        final entry = (item as EntryItem).entry;
                        return _buildTimelineRow(
                          context: context,
                          entry: entry,
                          index: index,
                          total: flatItems.length,
                        );
                      },
                    );
                  },
                  loading: () => const Center(
                    child: CircularProgressIndicator(
                      valueColor: AlwaysStoppedAnimation<Color>(
                        NauticalColors.burgundy,
                      ),
                    ),
                  ),
                  error: (err, stack) => Center(
                    child: Text(
                      'Error: $err',
                      style: const TextStyle(color: NauticalColors.burgundy),
                    ),
                  ),
                ),
              ),

              // Floating Quick Post Bar with keyboard and safe-area adaptation
              Positioned(
                bottom: bottomInset > 0 ? bottomInset + 8 : 80,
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

  Widget _buildFilterBar() {
    final moods = ['happy', 'calm', 'neutral', 'anxious', 'stressed', 'sad'];
    return Container(
      height: 58,
      decoration: BoxDecoration(
        color: NauticalColors.parchment,
        border: const Border(
          bottom: BorderSide(
            color: NauticalColors.borderGold,
            width: 1,
          ),
        ),
      ),
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        itemCount: moods.length + 1,
        itemBuilder: (context, index) {
          final isAll = index == 0;
          final mood = isAll ? null : moods[index - 1];
          final isSelected = _selectedFilterMood == mood;

          final label = isAll ? 'Todos' : getMoodDetails(mood!).label;
          final icon = isAll
              ? MingCuteIcons.mgc_list_check_line
              : getMoodDetails(mood!).icon;

          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4.0),
            child: GestureDetector(
              onTap: () {
                setState(() {
                  _selectedFilterMood = mood;
                  if (mood != null) {
                    _quickPostMood = mood;
                  }
                });
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(horizontal: 14),
                decoration: BoxDecoration(
                  color: isSelected
                      ? NauticalColors.tealDark
                      : NauticalColors.parchmentCard,
                  borderRadius: BorderRadius.circular(100),
                  border: Border.all(
                    color: isSelected
                        ? NauticalColors.tealDark
                        : NauticalColors.borderLight,
                    width: 1,
                  ),
                  boxShadow: isSelected
                      ? [
                          BoxShadow(
                            color: NauticalColors.tealDark.withValues(
                              alpha: 0.25,
                            ),
                            blurRadius: 8,
                            offset: const Offset(0, 3),
                          ),
                        ]
                      : null,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      icon,
                      color: isSelected
                          ? Colors.white
                          : NauticalColors.textMedium,
                      size: 14,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      label,
                      style: TextStyle(
                        color: isSelected
                            ? Colors.white
                            : NauticalColors.textMedium,
                        fontWeight: isSelected
                            ? FontWeight.bold
                            : FontWeight.w500,
                        fontFamily: 'Plus Jakarta Sans',
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildTimelineRow({
    required BuildContext context,
    required DiaryEntry entry,
    required int index,
    required int total,
  }) {
    final details = getMoodDetails(entry.mood);
    final moodColor = details.color;

    // Time formatting
    final hour = entry.date.hour;
    final minute = entry.date.minute.toString().padLeft(2, '0');
    final period = hour >= 12 ? 'PM' : 'AM';
    final displayHour = hour == 0 ? 12 : (hour > 12 ? hour - 12 : hour);
    final formattedTime =
        '${displayHour.toString().padLeft(2, '0')}:$minute $period';

    // Date formatting
    final formattedDate =
        '${entry.date.day} de ${getMonthName(entry.date.month)}, ${entry.date.year}';

    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: NauticalColors.borderLight,
            width: 1.0,
          ),
          boxShadow: [
            BoxShadow(
              color: NauticalColors.roseAccent.withValues(alpha: 0.08),
              blurRadius: 16,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () => widget.onOpenDetail(entry),
            borderRadius: BorderRadius.circular(24),
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Mood icon container
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: moodColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: moodColor.withValues(alpha: 0.25),
                        width: 1,
                      ),
                    ),
                    child: Center(
                      child: Icon(details.icon, color: moodColor, size: 24),
                    ),
                  ),
                  const SizedBox(width: 14),
                  // Text and metadata
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Row with Title and Time
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Text(
                                entry.title,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                  color: NauticalColors.burgundy,
                                  fontFamily: 'Plus Jakarta Sans',
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              formattedTime,
                              style: const TextStyle(
                                fontSize: 11,
                                color: NauticalColors.textMuted,
                                fontFamily: 'Plus Jakarta Sans',
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          formattedDate,
                          style: const TextStyle(
                            fontSize: 12,
                            color: NauticalColors.textMuted,
                            fontFamily: 'Plus Jakarta Sans',
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          entry.content,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 13,
                            height: 1.4,
                            color: NauticalColors.textDark,
                            fontFamily: 'Plus Jakarta Sans',
                          ),
                        ),
                        const SizedBox(height: 10),
                        // Capsule chip
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: moodColor.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(100),
                            border: Border.all(
                              color: moodColor.withValues(alpha: 0.2),
                              width: 1,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(details.icon, color: moodColor, size: 12),
                              const SizedBox(width: 5),
                              Text(
                                details.label,
                                style: TextStyle(
                                  color: moodColor,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 11,
                                  fontFamily: 'Plus Jakarta Sans',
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
      ).animate().fade(duration: 300.ms).slideY(begin: 0.04),
    );
  }

  Widget _buildQuickPostBar() {
    final activeMoodColor = getMoodDetails(_quickPostMood).color;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: NauticalColors.parchment.withValues(alpha: 0.96),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: NauticalColors.borderGold,
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: NauticalColors.burgundy.withValues(alpha: 0.08),
            blurRadius: 20,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Quick Mood Selector Row
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(
              children:
                  [
                    'happy',
                    'calm',
                    'neutral',
                    'anxious',
                    'stressed',
                    'sad',
                  ].map((mood) {
                    final isSelected = _quickPostMood == mood;
                    final details = getMoodDetails(mood);
                    return Padding(
                      padding: const EdgeInsets.only(right: 6.0),
                      child: GestureDetector(
                        onTap: () {
                          setState(() {
                            _quickPostMood = mood;
                          });
                        },
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? details.color.withValues(alpha: 0.15)
                                : Colors.white,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: isSelected
                                  ? details.color
                                  : NauticalColors.borderLight,
                              width: isSelected ? 1.5 : 1.0,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                details.icon,
                                color: isSelected
                                    ? details.color
                                    : NauticalColors.textMuted,
                                size: 13,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                details.baseEmotion,
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: isSelected
                                      ? FontWeight.bold
                                      : FontWeight.w500,
                                  color: isSelected
                                      ? details.color
                                      : NauticalColors.textDark,
                                  fontFamily: 'Plus Jakarta Sans',
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }).toList(),
            ),
          ),

          // Input TextField Row with shadcn Button
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _quickPostController,
                  focusNode: _quickPostFocusNode,
                  style: const TextStyle(
                    fontSize: 13.5,
                    color: NauticalColors.textDark,
                    fontFamily: 'Plus Jakarta Sans',
                  ),
                  placeholder: const Text('Añadir bitácora rápida...'),
                  features: [
                    InputFeature.leading(
                      Icon(
                        MingCuteIcons.mgc_quill_pen_line,
                        color: activeMoodColor,
                        size: 16,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                width: 40,
                height: 40,
                decoration: const BoxDecoration(
                  color: NauticalColors.burgundy,
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Button.ghost(
                    onPressed: _submitQuickPost,
                    child: const Icon(
                      MingCuteIcons.mgc_send_line,
                      color: Colors.white,
                      size: 16,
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
      showToast(
        context: context,
        location: ToastLocation.topCenter,
        showDuration: const Duration(milliseconds: 3000),
        builder: (context, overlay) => const Alert.destructive(
          title: Text('Escribe algo para crear tu bitácora rápida'),
        ),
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
      showToast(
        context: context,
        location: ToastLocation.topCenter,
        showDuration: const Duration(milliseconds: 3000),
        builder: (context, overlay) =>
            const Alert(title: Text('¡Bitácora rápida guardada con éxito!')),
      );
    } else {
      final vmError = ref.read(diaryVmProvider).value?.errorMessage;
      showToast(
        context: context,
        location: ToastLocation.topCenter,
        showDuration: const Duration(milliseconds: 3000),
        builder: (context, overlay) => Alert.destructive(
          title: Text(vmError ?? 'Error al crear la entrada de bitácora'),
        ),
      );
    }
  }

  String _getDateHeader(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));
    final entryDate = DateTime(date.year, date.month, date.day);

    if (entryDate == today) {
      return 'Hoy';
    } else if (entryDate == yesterday) {
      return 'Ayer';
    } else {
      return '${date.day} de ${getMonthName(date.month)}, ${date.year}';
    }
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
