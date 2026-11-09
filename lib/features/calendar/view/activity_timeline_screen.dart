import 'package:flutter/material.dart' hide showDialog;
import 'package:shadcn_flutter/shadcn_flutter.dart'
    show Button, OverlayPosition, openSheet, showDialog;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:ming_cute_icons/ming_cute_icons.dart';
import 'package:vessel_app/database/database.dart';
import 'dart:math' as math;
import 'dart:convert';
import '../models/activity_location.dart';
import '../widgets/location_picker_dialog.dart';
import '../viewmodel/calendar_vm.dart';

// ─── Nautical Palette ────────────────────────────────────────────────────────
const _kBurgundy = Color(0xFF7E2742);
const _kRoseDark = Color(0xFF9C3F59);
const _kTeal = Color(0xFF095050);
const _kTealMedium = Color(0xFF1A5C5F);
const _kTealLight = Color(0xFFE6F3F3);
const _kParchment = Color(0xFFFAF6F2);
const _kParchmentCard = Color(0xFFFCFBF7);
const _kBorder = Color(0xFFF0E9D3);
const _kTextPrimary = Color(0xFF1C1B1B);
const _kTextSecondary = Color(0xFF544245);
const _kTextMuted = Color(0xFF877275);

const List<String> _kDayShort = [
  'Dom',
  'Lun',
  'Mar',
  'Mié',
  'Jue',
  'Vie',
  'Sáb',
];
const List<String> _kMonthFull = [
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

// ─── Screen ───────────────────────────────────────────────────────────────────

class ActivityTimelineScreen extends ConsumerStatefulWidget {
  const ActivityTimelineScreen({super.key});

  @override
  ConsumerState<ActivityTimelineScreen> createState() =>
      _ActivityTimelineScreenState();
}

class _ActivityTimelineScreenState extends ConsumerState<ActivityTimelineScreen>
    with TickerProviderStateMixin {
  late AnimationController _waveController;
  late DateTime _selectedDay;
  late DateTime _focusedMonth;

  // Cache activities indexed by day so the custom calendar can access them
  Map<DateTime, List<Activity>> _byDay = {};

  // Horizontal scroll for the day strip
  final ScrollController _stripScroll = ScrollController();
  static const double _kDayPillWidth = 54.0;

  @override
  void initState() {
    super.initState();
    _waveController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat();

    _selectedDay = _stripTime(DateTime.now());
    _focusedMonth = DateTime(_selectedDay.year, _selectedDay.month, 1);

    Future.microtask(() => ref.read(calendarVmProvider.notifier).refresh());
  }

  @override
  void dispose() {
    _waveController.dispose();
    _stripScroll.dispose();
    super.dispose();
  }

  // ── helpers ────────────────────────────────────────────────────────────────

  DateTime _stripTime(DateTime d) => DateTime(d.year, d.month, d.day);

  /// All days of [_focusedMonth]
  List<DateTime> _daysInMonth() {
    final count = DateUtils.getDaysInMonth(
      _focusedMonth.year,
      _focusedMonth.month,
    );
    return List.generate(
      count,
      (i) => DateTime(_focusedMonth.year, _focusedMonth.month, i + 1),
    );
  }

  /// Auto-scrolls the strip so the selected day is centered
  void _scrollToDay(List<DateTime> days) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_stripScroll.hasClients) return;
      final idx = days.indexWhere((d) => d == _selectedDay);
      if (idx < 0) return;
      final target =
          (idx * _kDayPillWidth) -
          (_stripScroll.position.viewportDimension / 2) +
          (_kDayPillWidth / 2);
      _stripScroll.animateTo(
        target.clamp(0.0, _stripScroll.position.maxScrollExtent),
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    });
  }

  String _formattedHeader() {
    final d = _selectedDay;
    return '${_kDayShort[d.weekday % 7]}, ${d.day} de ${_kMonthFull[d.month - 1]}';
  }

  String _formattedMonth(DateTime m) => '${_kMonthFull[m.month - 1]} ${m.year}';

  String _formatTime(DateTime t) {
    final h = t.hour > 12 ? t.hour - 12 : (t.hour == 0 ? 12 : t.hour);
    final ampm = t.hour >= 12 ? 'PM' : 'AM';
    return '${h.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')} $ampm';
  }

  List<Activity> _activitiesFor(DateTime day) =>
      (_byDay[day] ?? [])
        ..sort((a, b) => a.activityTime.compareTo(b.activityTime));

  Map<DateTime, List<Activity>> _buildIndex(List<Activity> all) {
    final map = <DateTime, List<Activity>>{};
    for (final a in all) {
      map.putIfAbsent(_stripTime(a.activityTime), () => []).add(a);
    }
    return map;
  }

  void _prevMonth() {
    setState(() {
      _focusedMonth = DateTime(_focusedMonth.year, _focusedMonth.month - 1, 1);
      _selectedDay = _focusedMonth;
    });
    _scrollToDay(_daysInMonth());
  }

  void _nextMonth() {
    setState(() {
      _focusedMonth = DateTime(_focusedMonth.year, _focusedMonth.month + 1, 1);
      _selectedDay = _focusedMonth;
    });
    _scrollToDay(_daysInMonth());
  }

  Future<void> _showCustomCalendar() async {
    await openSheet<void>(
      context: context,
      position: OverlayPosition.bottom,
      builder: (_) => _CustomCalendarModal(
        initialMonth: _focusedMonth,
        initialSelected: _selectedDay,
        byDay: _byDay,
        onDaySelected: (day) {
          setState(() {
            _selectedDay = day;
            _focusedMonth = DateTime(day.year, day.month, 1);
          });
          Navigator.of(context).pop();
        },
      ),
    );
  }

  static IconData iconFor(String? name) {
    switch (name) {
      case 'study':
        return MingCuteIcons.mgc_book_6_line;
      case 'social':
        return MingCuteIcons.mgc_group_line;
      case 'health':
        return MingCuteIcons.mgc_heart_line;
      case 'travel':
        return MingCuteIcons.mgc_flight_takeoff_line;
      case 'vessel':
      case 'sailboat':
        return MingCuteIcons.mgc_sailboat_fill;
      case 'compass':
        return MingCuteIcons.mgc_compass_line;
      case 'lighthouse':
        return MingCuteIcons.mgc_lighthouse_line;
      case 'anchor':
        return MingCuteIcons.mgc_anchor_line;
      default:
        return MingCuteIcons.mgc_movie_line;
    }
  }

  static const List<Color> _kFallbackColors = [
    _kTealMedium,
    _kBurgundy,
    _kRoseDark,
    Color(0xFF2A6767),
  ];

  // ── build ──────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final stateAsync = ref.watch(calendarVmProvider);

    return Scaffold(
      backgroundColor: _kParchment,
      body: stateAsync.when(
        data: (state) {
          _byDay = _buildIndex(state.activities);
          final dayActs = _activitiesFor(_selectedDay);
          return AnimatedBuilder(
            animation: _waveController,
            builder: (_, ignored) => Column(
              children: [
                _buildHeader(),
                Expanded(
                  child: dayActs.isEmpty
                      ? _buildEmptyState()
                      : _buildTimeline(dayActs),
                ),
              ],
            ),
          );
        },
        loading: () => Column(
          children: [
            _buildHeader(),
            Expanded(child: _buildLoadingState()),
          ],
        ),
        error: (e, _) => Center(child: Text('Error: $e')),
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════════════════
  // HEADER
  // ══════════════════════════════════════════════════════════════════════════

  Widget _buildHeader() {
    final monthDays = _daysInMonth();

    return Container(
      decoration: const BoxDecoration(
        color: _kParchmentCard,
        border: Border(
          bottom: BorderSide(color: _kBorder, width: 1),
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Column(
          children: [
            // ── Tiny back button row ───────────────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Align(
                alignment: Alignment.centerLeft,
                child: GestureDetector(
                  onTap: () => Navigator.of(context).pop(),
                  child: Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      border: Border.all(color: _kBorder),
                    ),
                    child: const Icon(
                      MingCuteIcons.mgc_arrow_left_line,
                      color: _kTealMedium,
                      size: 18,
                    ),
                  ),
                ),
              ),
            ),

            // ── Centered title + date ──────────────────────────────────────
            const SizedBox(height: 6),
            const Text(
              'Agenda Diaria',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.bold,
                color: _kBurgundy,
                fontFamily: 'serif',
                letterSpacing: -0.4,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              _formattedHeader(),
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: _kTealMedium,
              ),
            ),

            const SizedBox(height: 16),

            // ── Month/year navigation row ──────────────────────────────────
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _NavBtn(
                    icon: MingCuteIcons.mgc_arrow_left_line,
                    onTap: _prevMonth,
                  ),
                  GestureDetector(
                    onTap: _showCustomCalendar,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: _kTealLight,
                        borderRadius: BorderRadius.circular(100),
                        border: Border.all(
                          color: _kTealMedium.withValues(alpha: 0.25),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            _formattedMonth(_focusedMonth),
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: _kTeal,
                            ),
                          ),
                          const SizedBox(width: 6),
                          const Icon(
                            MingCuteIcons.mgc_calendar_line,
                            size: 14,
                            color: _kTeal,
                          ),
                        ],
                      ),
                    ),
                  ),
                  _NavBtn(
                    icon: MingCuteIcons.mgc_arrow_right_line,
                    onTap: _nextMonth,
                  ),
                ],
              ),
            ),

            const SizedBox(height: 14),

            // ── Day strip ──────────────────────────────────────────────────
            SizedBox(
              height: 74,
              child: ListView.builder(
                controller: _stripScroll,
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                itemCount: monthDays.length,
                itemBuilder: (_, i) {
                  final day = monthDays[i];
                  final isSelected = day == _selectedDay;
                  final isToday = day == _stripTime(DateTime.now());
                  final dayActs = _byDay[day] ?? [];
                  final Color? accentColor =
                      dayActs.isNotEmpty && dayActs.first.color != null
                      ? Color(dayActs.first.color!)
                      : null;

                  return GestureDetector(
                    onTap: () {
                      setState(() {
                        _selectedDay = day;
                        _focusedMonth = DateTime(day.year, day.month, 1);
                      });
                      _scrollToDay(monthDays);
                    },
                    child: SizedBox(
                      width: _kDayPillWidth,
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 220),
                        curve: Curves.easeOut,
                        margin: const EdgeInsets.symmetric(
                          horizontal: 2,
                          vertical: 4,
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 4,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? _kTealMedium
                              : accentColor != null
                              ? accentColor.withValues(alpha: 0.10)
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(100),
                          border: isSelected
                              ? Border.all(color: _kTealMedium, width: 1.5)
                              : isToday
                              ? Border.all(
                                  color: _kBurgundy.withValues(alpha: 0.50),
                                  width: 1.5,
                                )
                              : Border.all(color: Colors.transparent),
                          boxShadow: [
                            BoxShadow(
                              color: isSelected
                                  ? _kTealMedium.withValues(alpha: 0.3)
                                  : Colors.transparent,
                              blurRadius: isSelected ? 8.0 : 0.0,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              _kDayShort[day.weekday % 7],
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                                color: isSelected
                                    ? Colors.white.withValues(alpha: 0.85)
                                    : _kTextMuted,
                                height: 1.1,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              '${day.day}',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: isSelected
                                    ? FontWeight.bold
                                    : FontWeight.w600,
                                color: isSelected
                                    ? Colors.white
                                    : _kTextPrimary,
                                height: 1.1,
                              ),
                            ),
                            const SizedBox(height: 3),
                            SizedBox(
                              height: 10,
                              child: _DayDots(
                                activities: dayActs,
                                isSelected: isSelected,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════════════════
  // TIMELINE
  // ══════════════════════════════════════════════════════════════════════════

  Widget _buildTimeline(List<Activity> activities) {
    return Stack(
      children: [
        Positioned(
          left: 20 + 56 + 8,
          top: 0,
          bottom: 0,
          child: Container(width: 1.5, color: _kBorder),
        ),
        ListView.builder(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 100),
          itemCount: activities.length,
          itemBuilder: (_, i) => _buildTimelineItem(activities[i], i),
        ),
      ],
    );
  }

  Widget _buildTimelineItem(Activity act, int index) {
    final Color cardColor = act.color != null
        ? Color(act.color!)
        : _kFallbackColors[index % _kFallbackColors.length];

    final bool isLight = cardColor.computeLuminance() > 0.35;
    final Color text = isLight ? _kTextPrimary : Colors.white;
    final Color sub = isLight
        ? _kTextSecondary.withValues(alpha: 0.75)
        : Colors.white70;
    final Color iconBg = isLight
        ? Colors.black.withValues(alpha: 0.08)
        : Colors.white.withValues(alpha: 0.22);

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Time column
          SizedBox(
            width: 56,
            child: Padding(
              padding: const EdgeInsets.only(top: 16),
              child: Text(
                _formatTime(act.activityTime),
                textAlign: TextAlign.right,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: _kTextMuted,
                  height: 1.3,
                ),
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: GestureDetector(
              onTap: () => _showActivityDetailDialog(context, act),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: cardColor,
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(
                      color: cardColor.withValues(alpha: 0.24),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: iconBg,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(iconFor(act.icon), color: text, size: 20),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  act.title,
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.bold,
                                    color: text,
                                    decoration: act.isCompleted
                                        ? TextDecoration.lineThrough
                                        : null,
                                    decorationColor: text,
                                  ),
                                ),
                              ),
                              if (hasAlarms(act.alarmsJson)) ...[
                                const SizedBox(width: 6),
                                Icon(
                                  MingCuteIcons.mgc_alarm_2_line,
                                  size: 14,
                                  color: text.withValues(alpha: 0.75),
                                ),
                              ],
                            ],
                          ),
                          () {
                            final loc = ActivityLocation.parse(act.location);
                            if (loc.isEmpty) return const SizedBox.shrink();
                            return Padding(
                              padding: const EdgeInsets.only(top: 4),
                              child: Row(
                                children: [
                                  Icon(
                                    loc.hasCoordinates
                                        ? MingCuteIcons.mgc_map_pin_fill
                                        : MingCuteIcons.mgc_location_line,
                                    size: 12,
                                    color: sub,
                                  ),
                                  const SizedBox(width: 4),
                                  Expanded(
                                    child: Text(
                                      loc.displayText,
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: sub,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }(),
                          if (act.isCompleted) ...[
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                Icon(
                                  MingCuteIcons.mgc_check_circle_line,
                                  size: 12,
                                  color: isLight ? _kTealMedium : Colors.white70,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  'Completada',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                    color: isLight
                                        ? _kTealMedium
                                        : Colors.white70,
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
              ),
            ),
          ),
        ],
      ),
    )
        .animate(delay: Duration(milliseconds: 50 * index))
        .fadeIn(duration: 250.ms)
        .slideY(begin: 0.05, curve: Curves.easeOut);
  }

  void _showActivityDetailDialog(BuildContext context, Activity activity) {
    final color = Color(activity.color ?? _kBurgundy.toARGB32());

    showDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'DetailDialog',
      barrierColor: Colors.black.withValues(alpha: 0.35),
      builder: (context) {
        return Center(
          child: SingleChildScrollView(
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 24),
              decoration: BoxDecoration(
                color: _kParchmentCard,
                borderRadius: BorderRadius.circular(28),
                border: Border.all(color: _kBorder),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(28),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Top header block
                    Container(
                      color: color.withValues(alpha: 0.12),
                      padding: const EdgeInsets.symmetric(
                        vertical: 24,
                        horizontal: 20,
                      ),
                      child: Column(
                        children: [
                          Container(
                            width: 58,
                            height: 58,
                            decoration: BoxDecoration(
                              color: color,
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: color.withValues(alpha: 0.3),
                                  blurRadius: 8,
                                  offset: const Offset(0, 3),
                                ),
                              ],
                            ),
                            child: Icon(
                              iconFor(activity.icon),
                              color: Colors.white,
                              size: 26,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            activity.title,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.bold,
                              color: _kTextPrimary,
                              fontFamily: 'serif',
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Information List
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
                      child: Column(
                        children: [
                          _buildDetailRow(
                            icon: MingCuteIcons.mgc_time_line,
                            label: 'Fecha y Hora',
                            value: _formatActivityTime(activity.activityTime),
                            accentColor: color,
                          ),
                          const SizedBox(height: 14),

                          // Location Row (only if present)
                          () {
                            final loc = ActivityLocation.parse(activity.location);
                            if (loc.isEmpty) return const SizedBox.shrink();
                            return Column(
                              children: [
                                _buildDetailRow(
                                  icon: loc.hasCoordinates
                                      ? MingCuteIcons.mgc_map_pin_fill
                                      : MingCuteIcons.mgc_location_line,
                                  label: 'Ubicación',
                                  value: loc.displayText,
                                  accentColor: color,
                                  trailing: loc.hasCoordinates
                                      ? Button.outline(
                                          onPressed: () {
                                            LocationPickerDialog.show(
                                              context,
                                              initialLocation: loc,
                                              mode: LocationPickerMode.viewer,
                                            );
                                          },
                                          leading: const Icon(
                                            MingCuteIcons.mgc_map_pin_line,
                                            size: 14,
                                          ),
                                          child: const Text(
                                            'Ver en mapa',
                                            style: TextStyle(fontSize: 12),
                                          ),
                                        )
                                      : null,
                                ),
                                const SizedBox(height: 14),
                              ],
                            );
                          }(),

                          if (activity.description != null &&
                              activity.description!.isNotEmpty) ...[
                            _buildDetailRow(
                              icon: MingCuteIcons.mgc_align_left_line,
                              label: 'Descripción',
                              value: activity.description!,
                              accentColor: color,
                            ),
                            const SizedBox(height: 14),
                          ],

                          _buildDetailRow(
                            icon: activity.isCompleted
                                ? MingCuteIcons.mgc_check_circle_line
                                : MingCuteIcons.mgc_time_line,
                            label: 'Estado',
                            value: activity.isCompleted
                                ? 'Completada'
                                : 'Pendiente',
                            accentColor: activity.isCompleted
                                ? _kTealMedium
                                : Colors.orange,
                          ),

                          if (hasAlarms(activity.alarmsJson)) ...[
                            const SizedBox(height: 14),
                            _buildDetailRow(
                              icon: MingCuteIcons.mgc_alarm_2_line,
                              label: 'Recordatorios',
                              value: _formatAlarms(activity.alarmsJson!),
                              accentColor: color,
                            ),
                          ],
                        ],
                      ),
                    ),

                    // Actions row
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                      child: Button.outline(
                        onPressed: () => Navigator.pop(context),
                        child: const Text(
                          'Cerrar',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildDetailRow({
    required IconData icon,
    required String label,
    required String value,
    required Color accentColor,
    Widget? trailing,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: accentColor.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, size: 16, color: accentColor),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: _kTextMuted,
                  letterSpacing: 0.5,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: _kTextPrimary,
                  height: 1.3,
                ),
              ),
            ],
          ),
        ),
        if (trailing != null) ...[
          const SizedBox(width: 8),
          trailing,
        ],
      ],
    );
  }

  String _formatActivityTime(DateTime time) {
    final now = DateTime.now();
    final isToday =
        time.year == now.year && time.month == now.month && time.day == now.day;
    final isTomorrow =
        time.year == now.year &&
        time.month == now.month &&
        time.day == now.day + 1;
    final hour = time.hour > 12
        ? time.hour - 12
        : (time.hour == 0 ? 12 : time.hour);
    final ampm = time.hour >= 12 ? 'PM' : 'AM';
    final timeStr =
        '${hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')} $ampm';

    if (isToday) {
      return 'Hoy $timeStr';
    } else if (isTomorrow) {
      return 'Mañana $timeStr';
    } else {
      final months = [
        'Ene', 'Feb', 'Mar', 'Abr', 'May', 'Jun',
        'Jul', 'Ago', 'Sep', 'Oct', 'Nov', 'Dic',
      ];
      return '${time.day} de ${months[time.month - 1]}, $timeStr';
    }
  }

  String _formatAlarms(String alarmsJson) {
    try {
      final List<dynamic> decoded = jsonDecode(alarmsJson);
      if (decoded.isEmpty) {
        return 'Sin recordatorios';
      }

      final labels = decoded.map((item) {
        final val = item['value'] as int;
        final unitStr = item['unit'] as String;
        final unitLabel = switch (unitStr) {
          'minutes' => 'minutos',
          'hours' => 'horas',
          'days' => 'días',
          'weeks' => 'semanas',
          'months' => 'meses',
          _ => unitStr,
        };
        return '$val $unitLabel antes';
      }).toList();

      return labels.join(', ');
    } catch (_) {
      return 'Sin recordatorios';
    }
  }

  // ══════════════════════════════════════════════════════════════════════════
  // EMPTY & LOADING
  // ══════════════════════════════════════════════════════════════════════════

  Widget _buildEmptyState() {
    return Center(
      child: AnimatedBuilder(
        animation: _waveController,
        builder: (_, ignored) {
          final wave = _waveController.value * 2 * math.pi;
          return Column(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 180,
                height: 90,
                child: CustomPaint(
                  painter: _MiniWavePainter(wavePhase: wave),
                  child: Center(
                    child: Transform.translate(
                      offset: Offset(0, -10 + 4 * math.sin(wave)),
                      child: Transform.rotate(
                        angle: 0.06 * math.sin(wave),
                        child: const Icon(
                          MingCuteIcons.mgc_sailboat_fill,
                          size: 38,
                          color: _kTealMedium,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'Sin actividades este día',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: _kTealMedium,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Navegá hacia un nuevo rumbo\nagregando una actividad.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  color: _kTextMuted,
                  height: 1.4,
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildLoadingState() {
    return Center(
      child: AnimatedBuilder(
        animation: _waveController,
        builder: (_, ignored) {
          final angle = _waveController.value * 2 * math.pi;
          return Column(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 60,
                height: 60,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Container(
                      width: 60,
                      height: 60,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: _kTealMedium.withValues(alpha: 0.15),
                          width: 2,
                        ),
                      ),
                    ),
                    Transform.rotate(
                      angle: angle,
                      child: const Icon(
                        MingCuteIcons.mgc_compass_line,
                        size: 32,
                        color: _kTealMedium,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Cargando actividades…',
                style: TextStyle(
                  color: _kTealMedium,
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// _DayDots
// ═══════════════════════════════════════════════════════════════════════════════

class _DayDots extends StatelessWidget {
  final List<Activity> activities;
  final bool isSelected;

  const _DayDots({required this.activities, required this.isSelected});

  @override
  Widget build(BuildContext context) {
    if (activities.isEmpty) return const SizedBox.shrink();

    if (activities.length == 1) {
      final color = activities.first.color != null
          ? Color(activities.first.color!)
          : _kTealMedium;
      return Container(
        width: 12,
        height: 12,
        decoration: BoxDecoration(
          color: isSelected
              ? Colors.white.withValues(alpha: 0.30)
              : color.withValues(alpha: 0.22),
          shape: BoxShape.circle,
        ),
        child: Icon(
          _ActivityTimelineScreenState.iconFor(activities.first.icon),
          size: 7,
          color: isSelected ? Colors.white : color,
        ),
      );
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: activities.take(3).map((a) {
        final color = a.color != null ? Color(a.color!) : _kTealMedium;
        return Container(
          width: 5,
          height: 5,
          margin: const EdgeInsets.symmetric(horizontal: 1),
          decoration: BoxDecoration(
            color: isSelected ? Colors.white.withValues(alpha: 0.85) : color,
            shape: BoxShape.circle,
          ),
        );
      }).toList(),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// _NavBtn
// ═══════════════════════════════════════════════════════════════════════════════

class _NavBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const _NavBtn({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 34,
        height: 34,
        decoration: BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          border: Border.all(color: _kBorder),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 4,
            ),
          ],
        ),
        child: Icon(icon, size: 15, color: _kTealMedium),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// _CustomCalendarModal
// ═══════════════════════════════════════════════════════════════════════════════

class _CustomCalendarModal extends StatefulWidget {
  final DateTime initialMonth;
  final DateTime initialSelected;
  final Map<DateTime, List<Activity>> byDay;
  final ValueChanged<DateTime> onDaySelected;

  const _CustomCalendarModal({
    required this.initialMonth,
    required this.initialSelected,
    required this.byDay,
    required this.onDaySelected,
  });

  @override
  State<_CustomCalendarModal> createState() => _CustomCalendarModalState();
}

class _CustomCalendarModalState extends State<_CustomCalendarModal> {
  late DateTime _month;
  late DateTime _selected;

  @override
  void initState() {
    super.initState();
    _month = widget.initialMonth;
    _selected = widget.initialSelected;
  }

  DateTime _strip(DateTime d) => DateTime(d.year, d.month, d.day);

  void _prevMonth() =>
      setState(() => _month = DateTime(_month.year, _month.month - 1, 1));

  void _nextMonth() =>
      setState(() => _month = DateTime(_month.year, _month.month + 1, 1));

  List<DateTime?> _buildGrid() {
    final first = DateTime(_month.year, _month.month, 1);
    final leadingNulls = (first.weekday - 1) % 7;
    final daysInMonth = DateUtils.getDaysInMonth(_month.year, _month.month);
    final cells = <DateTime?>[];
    for (var i = 0; i < leadingNulls; i++) {
      cells.add(null);
    }
    for (var d = 1; d <= daysInMonth; d++) {
      cells.add(DateTime(_month.year, _month.month, d));
    }
    while (cells.length % 7 != 0) {
      cells.add(null);
    }
    return cells;
  }

  @override
  Widget build(BuildContext context) {
    final today = _strip(DateTime.now());
    final cells = _buildGrid();

    return Container(
      height: MediaQuery.of(context).size.height * 0.72,
      decoration: const BoxDecoration(
        color: _kParchment,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Column(
        children: [
          // Handle
          const SizedBox(height: 12),
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: _kBorder,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 16),

          // Month navigation
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _NavBtn(
                  icon: MingCuteIcons.mgc_arrow_left_line,
                  onTap: _prevMonth,
                ),
                Text(
                  '${_kMonthFull[_month.month - 1]} ${_month.year}',
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                    color: _kBurgundy,
                    fontFamily: 'serif',
                  ),
                ),
                _NavBtn(
                  icon: MingCuteIcons.mgc_arrow_right_line,
                  onTap: _nextMonth,
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // Day names header
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: const ['Lun', 'Mar', 'Mié', 'Jue', 'Vie', 'Sáb', 'Dom']
                  .map(
                    (d) => Expanded(
                      child: Center(
                        child: Text(
                          d,
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: _kTextMuted,
                          ),
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ),
          const SizedBox(height: 8),

          // Calendar grid
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: GridView.builder(
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 7,
                  mainAxisSpacing: 6,
                  crossAxisSpacing: 4,
                  childAspectRatio: 0.68,
                ),
                itemCount: cells.length,
                itemBuilder: (_, i) => _buildCell(cells[i], today),
              ),
            ),
          ),

          const SizedBox(height: 16),
        ],
      ),
    );
  }

  Widget _buildCell(DateTime? day, DateTime today) {
    if (day == null) return const SizedBox.shrink();

    final stripped = _strip(day);
    final acts = widget.byDay[stripped] ?? [];
    final hasActs = acts.isNotEmpty;
    final isSelected = stripped == _selected;
    final isToday = stripped == today;
    final multiDay = acts.length > 1;

    final actColor = hasActs
        ? Color(acts.first.color ?? _kTealMedium.toARGB32())
        : Colors.transparent;

    return GestureDetector(
      onTap: () {
        setState(() => _selected = stripped);
        widget.onDaySelected(stripped);
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOut,
        decoration: BoxDecoration(
          color: isSelected
              ? _kTealMedium
              : hasActs
              ? actColor.withValues(alpha: 0.13)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          border: isSelected
              ? Border.all(color: _kTealMedium, width: 1.5)
              : isToday
              ? Border.all(color: _kBurgundy, width: 1.5)
              : Border.all(color: Colors.transparent),
          boxShadow: [
            BoxShadow(
              color: isSelected
                  ? _kTealMedium.withValues(alpha: 0.30)
                  : Colors.transparent,
              blurRadius: isSelected ? 8.0 : 0.0,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            if (hasActs)
              Positioned(
                top: 2,
                right: 2,
                child: Icon(
                  MingCuteIcons.mgc_star_fill,
                  size: 7,
                  color: isSelected
                      ? Colors.white.withValues(alpha: 0.80)
                      : actColor,
                ),
              ),
            Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (hasActs)
                    Container(
                      width: 24,
                      height: 24,
                      decoration: BoxDecoration(
                        color: isSelected
                            ? Colors.white.withValues(alpha: 0.22)
                            : actColor.withValues(alpha: 0.22),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: isSelected
                              ? Colors.white.withValues(alpha: 0.40)
                              : actColor.withValues(alpha: 0.50),
                          width: 1,
                        ),
                      ),
                      child: Icon(
                        _ActivityTimelineScreenState.iconFor(acts.first.icon),
                        size: 13,
                        color: isSelected ? Colors.white : actColor,
                      ),
                    )
                  else
                    const SizedBox(height: 24),
                  const SizedBox(height: 3),
                  Text(
                    '${day.day}',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: (isSelected || isToday)
                          ? FontWeight.bold
                          : FontWeight.w500,
                      color: isSelected
                          ? Colors.white
                          : _kTextPrimary,
                    ),
                  ),
                  const SizedBox(height: 3),
                  if (hasActs)
                    multiDay
                        ? Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 4,
                              vertical: 1,
                            ),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? Colors.white.withValues(alpha: 0.28)
                                  : actColor,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              '+${acts.length}',
                              style: const TextStyle(
                                fontSize: 8,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                          )
                        : Container(
                            width: 5,
                            height: 5,
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? Colors.white.withValues(alpha: 0.80)
                                  : actColor,
                              shape: BoxShape.circle,
                            ),
                          )
                  else
                    const SizedBox(height: 5),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// Painters
// ═══════════════════════════════════════════════════════════════════════════════

class _MiniWavePainter extends CustomPainter {
  final double wavePhase;
  const _MiniWavePainter({required this.wavePhase});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    for (final (double amp, double k, double ph, double alpha) in [
      (6.0, 2 * math.pi / w, wavePhase, 0.18),
      (4.0, 3 * math.pi / w, -wavePhase, 0.30),
    ]) {
      final path = Path()..moveTo(0, h);
      for (double x = 0; x <= w; x++) {
        path.lineTo(x, h * 0.55 + amp * math.sin(x * k + ph));
      }
      path
        ..lineTo(w, h)
        ..close();
      canvas.drawPath(
        path,
        Paint()
          ..color = _kTealMedium.withValues(alpha: alpha)
          ..style = PaintingStyle.fill,
      );
    }
  }

  @override
  bool shouldRepaint(_MiniWavePainter old) => old.wavePhase != wavePhase;
}
