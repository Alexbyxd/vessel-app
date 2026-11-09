import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:ming_cute_icons/ming_cute_icons.dart';
import 'package:vessel_app/database/database.dart';
import '../../viewmodel/diary_vm.dart';
import 'diary_shared.dart';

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

    return stateAsync.when(
      data: (state) {
        final activeDate = state.selectedFilterDate;
        // Filter entries of the current month
        final monthEntries = state.entries
            .where(
              (e) =>
                  e.date.year == activeDate.year &&
                  e.date.month == activeDate.month,
            )
            .toList();

        // Calculate Monthly stats
        final totalEntries = monthEntries.length;

        // Longest word count entry
        int maxWordCount = 0;
        DiaryEntry? longestEntry;
        for (final entry in monthEntries) {
          final words = entry.content
              .trim()
              .split(RegExp(r'\s+'))
              .where((w) => w.isNotEmpty)
              .length;
          if (words > maxWordCount) {
            maxWordCount = words;
            longestEntry = entry;
          }
        }

        // Predominant mood
        String predominantMood = 'Ninguno';
        Color predominantColor = NauticalColors.tealDark;
        IconData predominantIcon = MingCuteIcons.mgc_clouds_line;
        if (monthEntries.isNotEmpty) {
          final counts = <String, int>{};
          for (final entry in monthEntries) {
            counts[entry.mood] = (counts[entry.mood] ?? 0) + 1;
          }
          String bestMood = 'neutral';
          int maxCount = -1;
          counts.forEach((key, val) {
            if (val > maxCount) {
              maxCount = val;
              bestMood = key;
            }
          });
          final details = getMoodDetails(bestMood);
          predominantMood = details.label;
          predominantColor = details.color;
          predominantIcon = details.icon;
        }

        // Group entries by day of month (keeping the latest entry for each day)
        final entriesByDay = <int, DiaryEntry>{};
        for (final entry in monthEntries) {
          final day = entry.date.day;
          final existing = entriesByDay[day];
          if (existing == null || entry.date.isAfter(existing.date)) {
            entriesByDay[day] = entry;
          }
        }

        // Calendar calculations
        final firstDayOfMonth = DateTime(activeDate.year, activeDate.month, 1);
        final daysInMonth =
            DateTime(activeDate.year, activeDate.month + 1, 0).day;
        // Sunday-based offset (Sunday = 0, Monday = 1, ..., Saturday = 6)
        final startOffset = firstDayOfMonth.weekday % 7;

        final isCurrentMonth = activeDate.year >= DateTime.now().year &&
            activeDate.month >= DateTime.now().month;

        // Get all entries for the selected day (newest first)
        final selectedDayEntries = monthEntries
            .where(
              (e) =>
                  e.date.year == activeDate.year &&
                  e.date.month == activeDate.month &&
                  e.date.day == activeDate.day,
            )
            .toList();
        selectedDayEntries.sort((a, b) => b.date.compareTo(a.date));

        return SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 1. Top Card: Monthly Stats
              _buildStatsCard(
                totalEntries: totalEntries,
                predominantMood: predominantMood,
                predominantColor: predominantColor,
                predominantIcon: predominantIcon,
                maxWordCount: maxWordCount,
                longestEntry: longestEntry,
                monthName: getMonthName(activeDate.month),
              )
                  .animate()
                  .fade(duration: 400.ms)
                  .scale(begin: const Offset(0.95, 0.95)),

              const SizedBox(height: 24),

              // 2. Calendar Grid Card
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(
                    color: NauticalColors.borderLight,
                    width: 1.0,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: NauticalColors.roseAccent.withValues(alpha: 0.08),
                      blurRadius: 20,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                padding: const EdgeInsets.all(20.0),
                child: Column(
                  children: [
                    // Header Navigation Row
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        // Left button
                        GestureDetector(
                          onTap: () {
                            final prevMonth = DateTime(
                              activeDate.year,
                              activeDate.month - 1,
                              1,
                            );
                            ref
                                .read(diaryVmProvider.notifier)
                                .setFilterDate(prevMonth);
                          },
                          child: Container(
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(
                              color: NauticalColors.parchmentCard,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: NauticalColors.borderGold,
                                width: 1,
                              ),
                            ),
                            child: const Icon(
                              MingCuteIcons.mgc_arrow_left_line,
                              color: NauticalColors.burgundy,
                              size: 18,
                            ),
                          ),
                        ),
                        // Title: "[Mes] [Año]"
                        InkWell(
                          onTap: () async {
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
                                      primary: NauticalColors.burgundy,
                                      onPrimary: Colors.white,
                                      surface: NauticalColors.background,
                                      onSurface: NauticalColors.textDark,
                                    ),
                                  ),
                                  child: child!,
                                );
                              },
                            );
                            if (picked != null) {
                              ref
                                  .read(diaryVmProvider.notifier)
                                  .setFilterDate(picked);
                            }
                          },
                          borderRadius: BorderRadius.circular(8),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            child: Text(
                              '${getMonthName(activeDate.month)} ${activeDate.year}',
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                color: NauticalColors.textDark,
                                fontFamily: 'Plus Jakarta Sans',
                              ),
                            ),
                          ),
                        ),
                        // Right button
                        GestureDetector(
                          onTap: isCurrentMonth
                              ? null
                              : () {
                                  final nextMonth = DateTime(
                                    activeDate.year,
                                    activeDate.month + 1,
                                    1,
                                  );
                                  ref
                                      .read(diaryVmProvider.notifier)
                                      .setFilterDate(nextMonth);
                                },
                          child: Opacity(
                            opacity: isCurrentMonth ? 0.35 : 1.0,
                            child: Container(
                              width: 38,
                              height: 38,
                              decoration: BoxDecoration(
                                color: NauticalColors.parchmentCard,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: NauticalColors.borderGold,
                                  width: 1,
                                ),
                              ),
                              child: const Icon(
                                MingCuteIcons.mgc_arrow_right_line,
                                color: NauticalColors.burgundy,
                                size: 18,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    // Weekdays Row
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children:
                          [
                            'DOM',
                            'LUN',
                            'MAR',
                            'MIE',
                            'JUE',
                            'VIE',
                            'SAB',
                          ].map((day) {
                            return SizedBox(
                              width: 36,
                              child: Text(
                                day,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 11,
                                  color: NauticalColors.textMuted,
                                  fontFamily: 'Plus Jakarta Sans',
                                ),
                              ),
                            );
                          }).toList(),
                    ),
                    const SizedBox(height: 10),
                    const Divider(
                      color: NauticalColors.borderLight,
                      height: 1,
                    ),
                    const SizedBox(height: 14),
                    // Day Grid
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 7,
                            mainAxisSpacing: 8,
                            crossAxisSpacing: 8,
                            childAspectRatio: 1.0,
                          ),
                      itemCount: startOffset + daysInMonth,
                      itemBuilder: (context, index) {
                        if (index < startOffset) {
                          return const SizedBox.shrink();
                        }

                        final day = index - startOffset + 1;
                        final entry = entriesByDay[day];
                        final hasEntry = entry != null;
                        final isSelected = day == activeDate.day;

                        Color? cellColor;
                        Border? cellBorder;
                        TextStyle textStyle;
                        List<BoxShadow>? cellShadow;

                        if (isSelected) {
                          cellColor = NauticalColors.burgundy;
                          cellBorder = null;
                          textStyle = const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                            color: Colors.white,
                            fontFamily: 'Plus Jakarta Sans',
                          );
                          cellShadow = [
                            BoxShadow(
                              color: NauticalColors.burgundy.withValues(
                                alpha: 0.3,
                              ),
                              blurRadius: 8,
                              offset: const Offset(0, 3),
                            ),
                          ];
                        } else if (hasEntry) {
                          final details = getMoodDetails(entry.mood);
                          cellColor = details.color.withValues(alpha: 0.12);
                          cellBorder = Border.all(
                            color: details.color,
                            width: 1.5,
                          );
                          textStyle = const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                            color: NauticalColors.textDark,
                            fontFamily: 'Plus Jakarta Sans',
                          );
                        } else {
                          cellColor = Colors.transparent;
                          cellBorder = Border.all(
                            color: NauticalColors.borderLight,
                            width: 1.0,
                          );
                          textStyle = const TextStyle(
                            fontWeight: FontWeight.normal,
                            fontSize: 12,
                            color: NauticalColors.textMuted,
                            fontFamily: 'Plus Jakarta Sans',
                          );
                        }

                        return InkWell(
                          onTap: () {
                            if (activeDate.day == day) {
                              if (hasEntry) {
                                onOpenDetail(entry);
                              }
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
                          borderRadius: BorderRadius.circular(14),
                          child: Container(
                            decoration: BoxDecoration(
                              color: cellColor,
                              borderRadius: BorderRadius.circular(14),
                              border: cellBorder,
                              boxShadow: cellShadow,
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  '$day',
                                  style: textStyle,
                                ),
                                if (hasEntry) ...[
                                  const SizedBox(height: 1),
                                  Text(
                                    _getMoodEmoji(entry.mood),
                                    style: const TextStyle(fontSize: 13),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ).animate().fade(duration: 400.ms, delay: 150.ms).slideY(
                    begin: 0.05,
                  ),

              const SizedBox(height: 20),

              // 3. Bento Style entry preview section - Responsive Layout
              LayoutBuilder(
                builder: (context, constraints) {
                  final bool isNarrow = constraints.maxWidth < 420;

                  final previewColumn = selectedDayEntries.isEmpty
                      ? Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(24),
                            border: Border.all(
                              color: NauticalColors.borderLight,
                              width: 1.0,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: NauticalColors.roseAccent.withValues(
                                  alpha: 0.06,
                                ),
                                blurRadius: 10,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    width: 8,
                                    height: 8,
                                    decoration: const BoxDecoration(
                                      color: NauticalColors.tealMedium,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  const Text(
                                    'BITÁCORA',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                      color: NauticalColors.tealDark,
                                      letterSpacing: 1.2,
                                      fontFamily: 'Plus Jakarta Sans',
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              const Text(
                                'Sin registros hoy',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold,
                                  color: NauticalColors.textDark,
                                  fontFamily: 'Plus Jakarta Sans',
                                ),
                              ),
                              const SizedBox(height: 4),
                              const Text(
                                'Añadí tu primera bitácora del día',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: NauticalColors.textMuted,
                                  fontFamily: 'Plus Jakarta Sans',
                                ),
                              ),
                            ],
                          ),
                        )
                      : Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            for (
                              int i = 0;
                              i < selectedDayEntries.length;
                              i++
                            ) ...[
                              if (i > 0) const SizedBox(height: 10),
                              _buildPreviewCard(selectedDayEntries[i]),
                            ],
                          ],
                        );

                  final addEntryCard = InkWell(
                    onTap: onAddEntry,
                    borderRadius: BorderRadius.circular(24),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 20,
                      ),
                      decoration: BoxDecoration(
                        color: NauticalColors.roseLight,
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(
                          color: NauticalColors.roseAccent.withValues(
                            alpha: 0.3,
                          ),
                          width: 1.5,
                        ),
                      ),
                      child: const Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            MingCuteIcons.mgc_add_circle_fill,
                            color: NauticalColors.burgundy,
                            size: 36,
                          ),
                          SizedBox(height: 8),
                          Text(
                            'Añadir bitácora',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: NauticalColors.burgundy,
                              fontSize: 13.5,
                              fontFamily: 'Plus Jakarta Sans',
                            ),
                          ),
                        ],
                      ),
                    ),
                  );

                  if (isNarrow) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        previewColumn,
                        const SizedBox(height: 12),
                        addEntryCard,
                      ],
                    );
                  }

                  return IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(child: previewColumn),
                        const SizedBox(width: 12),
                        Expanded(child: addEntryCard),
                      ],
                    ),
                  );
                },
              ).animate().fade(duration: 400.ms, delay: 200.ms).slideY(
                    begin: 0.05,
                  ),
              const SizedBox(height: 24),
            ],
          ),
        );
      },
      loading: () => const Center(
        child: CircularProgressIndicator(
          valueColor: AlwaysStoppedAnimation<Color>(NauticalColors.burgundy),
        ),
      ),
      error: (err, stack) => Center(
        child: Text(
          'Error: $err',
          style: const TextStyle(color: NauticalColors.burgundy),
        ),
      ),
    );
  }

  Widget _buildStatsCard({
    required int totalEntries,
    required String predominantMood,
    required Color predominantColor,
    required IconData predominantIcon,
    required int maxWordCount,
    required DiaryEntry? longestEntry,
    required String monthName,
  }) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(
          color: NauticalColors.borderGold,
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: NauticalColors.roseAccent.withValues(alpha: 0.08),
            blurRadius: 20,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Stack(
        children: [
          // Background decorative glow
          Positioned(
            top: -50,
            right: -50,
            child: Container(
              width: 160,
              height: 160,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    NauticalColors.roseAccent.withValues(alpha: 0.2),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Estadísticas de $monthName',
                      style: const TextStyle(
                        fontFamily: 'Plus Jakarta Sans',
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: NauticalColors.burgundy,
                      ),
                    ),
                    Icon(
                      MingCuteIcons.mgc_trending_up_line,
                      color: NauticalColors.burgundy.withValues(alpha: 0.7),
                      size: 20,
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    // Column 1 (Entradas)
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          vertical: 16,
                          horizontal: 12,
                        ),
                        decoration: BoxDecoration(
                          color: NauticalColors.roseLight,
                          border: Border.all(
                            color: NauticalColors.roseAccent.withValues(
                              alpha: 0.25,
                            ),
                            width: 1.2,
                          ),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(
                              MingCuteIcons.mgc_book_5_line,
                              color: NauticalColors.burgundy,
                              size: 24,
                            ),
                            const SizedBox(height: 6),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                '$totalEntries',
                                style: const TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.bold,
                                  color: NauticalColors.burgundy,
                                  fontFamily: 'Plus Jakarta Sans',
                                ),
                              ),
                            ),
                            const SizedBox(height: 2),
                            const Text(
                              'Entradas',
                              style: TextStyle(
                                fontSize: 11,
                                color: NauticalColors.textMedium,
                                fontFamily: 'Plus Jakarta Sans',
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    // Column 2 (Clima Predominante)
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          vertical: 16,
                          horizontal: 12,
                        ),
                        decoration: BoxDecoration(
                          color: predominantColor.withValues(alpha: 0.08),
                          border: Border.all(
                            color: predominantColor.withValues(alpha: 0.25),
                            width: 1.2,
                          ),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              predominantIcon,
                              color: predominantColor,
                              size: 24,
                            ),
                            const SizedBox(height: 6),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                predominantMood,
                                style: TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                  color: predominantColor,
                                  fontFamily: 'Plus Jakarta Sans',
                                ),
                              ),
                            ),
                            const SizedBox(height: 2),
                            const Text(
                              'Clima Predominante',
                              style: TextStyle(
                                fontSize: 11,
                                color: NauticalColors.textMedium,
                                fontFamily: 'Plus Jakarta Sans',
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                if (longestEntry != null) ...[
                  const SizedBox(height: 16),
                  const Divider(
                    color: NauticalColors.borderLight,
                    height: 1,
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Icon(
                        MingCuteIcons.mgc_quill_pen_line,
                        color: NauticalColors.burgundy.withValues(alpha: 0.8),
                        size: 16,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Mayor reflexión mensual',
                              style: TextStyle(
                                fontSize: 11,
                                color: NauticalColors.textMuted,
                                fontFamily: 'Plus Jakarta Sans',
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '"${longestEntry.title}" ($maxWordCount palabras)',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.bold,
                                color: NauticalColors.textDark,
                                fontFamily: 'Plus Jakarta Sans',
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPreviewCard(DiaryEntry entry) {
    final details = getMoodDetails(entry.mood);
    return InkWell(
      onTap: () => onOpenDetail(entry),
      borderRadius: BorderRadius.circular(24),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: NauticalColors.borderLight,
            width: 1.0,
          ),
          boxShadow: [
            BoxShadow(
              color: NauticalColors.roseAccent.withValues(alpha: 0.06),
              blurRadius: 10,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: details.color,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  details.baseEmotion.toUpperCase(),
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: details.color,
                    letterSpacing: 1.0,
                    fontFamily: 'Plus Jakarta Sans',
                  ),
                ),
                const Spacer(),
                Text(
                  _formatTime(entry.date),
                  style: const TextStyle(
                    fontSize: 11,
                    color: NauticalColors.textMuted,
                    fontFamily: 'Plus Jakarta Sans',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              entry.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: NauticalColors.textDark,
                fontFamily: 'Plus Jakarta Sans',
              ),
            ),
            const SizedBox(height: 4),
            Text(
              entry.content,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 12.5,
                color: NauticalColors.textMedium,
                height: 1.35,
                fontFamily: 'Plus Jakarta Sans',
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatTime(DateTime date) {
    final hour = date.hour;
    final minute = date.minute.toString().padLeft(2, '0');
    final period = hour >= 12 ? 'PM' : 'AM';
    final displayHour = hour == 0 ? 12 : (hour > 12 ? hour - 12 : hour);
    return '${displayHour.toString().padLeft(2, '0')}:$minute $period';
  }
}
