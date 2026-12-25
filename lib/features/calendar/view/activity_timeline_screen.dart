import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show SystemUiOverlayStyle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ming_cute_icons/ming_cute_icons.dart';
import 'package:vessel_app/database/database.dart';
import 'package:vessel_app/features/dashboard/view/widgets/faro_ui.dart';
import 'package:vessel_app/shared/ui/app_alert.dart';
import 'package:vessel_app/shared/ui/app_sheet.dart';
import 'package:vessel_app/shared/ui/app_system_ui.dart';
import 'package:vessel_app/shared/ui/faro_tokens.dart';
import 'package:vessel_app/shared/ui/shimmer_skeleton.dart';
import 'package:vessel_app/shared/utils/ming_cute_icons_map.dart';

import '../models/activity_location.dart';
import '../viewmodel/calendar_vm.dart';
import '../widgets/location_picker_dialog.dart';

const List<String> _kDayShort = <String>[
  'Dom',
  'Lun',
  'Mar',
  'Mié',
  'Jue',
  'Vie',
  'Sáb',
];

const List<String> _kDayFull = <String>[
  'Lunes',
  'Martes',
  'Miércoles',
  'Jueves',
  'Viernes',
  'Sábado',
  'Domingo',
];

const List<String> _kMonthFull = <String>[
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

const List<String> _kMonthShort = <String>[
  'Ene',
  'Feb',
  'Mar',
  'Abr',
  'May',
  'Jun',
  'Jul',
  'Ago',
  'Sep',
  'Oct',
  'Nov',
  'Dic',
];

DateTime _stripDate(DateTime d) => DateTime(d.year, d.month, d.day);

String _formatTime(DateTime t) {
  final h = t.hour > 12 ? t.hour - 12 : (t.hour == 0 ? 12 : t.hour);
  final ampm = t.hour >= 12 ? 'PM' : 'AM';
  return '${h.toString().padLeft(2, '0')}:'
      '${t.minute.toString().padLeft(2, '0')} $ampm';
}

String _formatActivityTime(DateTime time) {
  final now = DateTime.now();
  final isToday = _stripDate(time) == _stripDate(now);
  final isTomorrow = _stripDate(time) ==
      _stripDate(now.add(const Duration(days: 1)));
  final timeStr = _formatTime(time);

  if (isToday) return 'Hoy $timeStr';
  if (isTomorrow) return 'Mañana $timeStr';
  return '${time.day} de ${_kMonthShort[time.month - 1]}, $timeStr';
}

String _formatAlarms(String alarmsJson) {
  try {
    final List<dynamic> decoded = jsonDecode(alarmsJson) as List<dynamic>;
    if (decoded.isEmpty) return 'Sin recordatorios';
    final labels = decoded.map((item) {
      final map = item as Map<String, dynamic>;
      final val = map['value'] as int;
      final unitStr = map['unit'] as String;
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

IconData _iconForActivity(String? name) {
  if (name != null) {
    final mapped = mingCuteIconsMap[name];
    if (mapped != null) return mapped;
  }
  switch (name) {
    case 'study':
      return MingCuteIcons.mgc_book_6_line;
    case 'social':
      return MingCuteIcons.mgc_group_line;
    case 'health':
      return MingCuteIcons.mgc_heart_line;
    case 'travel':
      return MingCuteIcons.mgc_flight_takeoff_line;
    case 'compass':
      return MingCuteIcons.mgc_compass_line;
    case 'lighthouse':
      return MingCuteIcons.mgc_lighthouse_line;
    case 'anchor':
      return MingCuteIcons.mgc_anchor_line;
    case 'vessel':
    case 'sailboat':
    default:
      return MingCuteIcons.mgc_sailboat_fill;
  }
}

// -----------------------------------------------------------------------------
// Label palettes — tokens Faro only. Stored ARGB values outside the Faro palette
// map deterministically by activity id and never mutate the stored value.
// -----------------------------------------------------------------------------

class _LabelPalette {
  const _LabelPalette({
    required this.rail,
    required this.soft,
    required this.strong,
  });

  final Color rail;
  final Color soft;
  final Color strong;

  Color get wash => soft.withValues(alpha: 0.52);
  Color get glow => rail.withValues(alpha: 0.38);
  Color get ring => rail.withValues(alpha: 0.22);
  Color get dayTint => rail.withValues(alpha: 0.10);
}

const _LabelPalette _kOrangePalette = _LabelPalette(
  rail: FaroColors.orangeDeep,
  soft: FaroColors.butter,
  strong: FaroColors.faceInk,
);

const _LabelPalette _kLavenderPalette = _LabelPalette(
  rail: FaroColors.lavenderDeep,
  soft: FaroColors.lavender,
  strong: FaroColors.purpleInk,
);

const _LabelPalette _kMintPalette = _LabelPalette(
  rail: FaroColors.mintDeep,
  soft: FaroColors.mint,
  strong: FaroColors.mintInk,
);

const _LabelPalette _kPinkPalette = _LabelPalette(
  rail: FaroColors.pink,
  soft: FaroColors.pinkSoft,
  strong: FaroColors.pinkInk,
);

const List<_LabelPalette> _kLabelPalettes = <_LabelPalette>[
  _kOrangePalette,
  _kLavenderPalette,
  _kMintPalette,
  _kPinkPalette,
];

const List<Color> _kOrangeFamily = <Color>[
  FaroColors.orange,
  FaroColors.orangeDeep,
  FaroColors.orangeHot,
  FaroColors.peach,
  FaroColors.butter,
  FaroColors.butterSoft,
  FaroColors.apricot,
  FaroColors.apricotDeep,
  FaroColors.spark,
  FaroColors.faceInk,
];

const List<Color> _kLavenderFamily = <Color>[
  FaroColors.purple,
  FaroColors.purpleDeep,
  FaroColors.purpleDeepest,
  FaroColors.purpleSoft,
  FaroColors.purpleInk,
  FaroColors.purpleTint,
  FaroColors.lavender,
  FaroColors.lavenderDeep,
  FaroColors.lavenderStream,
  FaroColors.lavenderStreamDeep,
];

const List<Color> _kMintFamily = <Color>[
  FaroColors.mint,
  FaroColors.mintDeep,
  FaroColors.mintInk,
  FaroColors.green,
];

const List<Color> _kPinkFamily = <Color>[
  FaroColors.pink,
  FaroColors.pinkSoft,
  FaroColors.pinkInk,
  FaroColors.rose,
];

final Set<int> _kOrangeFamilyArgb =
    _kOrangeFamily.map((Color c) => c.toARGB32()).toSet();
final Set<int> _kLavenderFamilyArgb =
    _kLavenderFamily.map((Color c) => c.toARGB32()).toSet();
final Set<int> _kMintFamilyArgb =
    _kMintFamily.map((Color c) => c.toARGB32()).toSet();
final Set<int> _kPinkFamilyArgb =
    _kPinkFamily.map((Color c) => c.toARGB32()).toSet();
final Set<int> _kFaroPaletteArgb =
    FaroColors.all.values.map((Color c) => c.toARGB32()).toSet();

_LabelPalette _paletteForActivity(Activity activity) {
  final argb = activity.color;
  final fallback = _kLabelPalettes[activity.id.abs() % _kLabelPalettes.length];
  if (argb == null) return fallback;

  _LabelPalette? family;
  if (_kOrangeFamilyArgb.contains(argb)) {
    family = _kOrangePalette;
  } else if (_kLavenderFamilyArgb.contains(argb)) {
    family = _kLavenderPalette;
  } else if (_kMintFamilyArgb.contains(argb)) {
    family = _kMintPalette;
  } else if (_kPinkFamilyArgb.contains(argb)) {
    family = _kPinkPalette;
  }

  if (family != null) {
    return _LabelPalette(
      rail: Color(argb),
      soft: family.soft,
      strong: family.strong,
    );
  }
  if (_kFaroPaletteArgb.contains(argb)) {
    return _LabelPalette(
      rail: Color(argb),
      soft: fallback.soft,
      strong: fallback.strong,
    );
  }
  return fallback;
}

class ActivityTimelineScreen extends ConsumerStatefulWidget {
  const ActivityTimelineScreen({super.key});

  @override
  ConsumerState<ActivityTimelineScreen> createState() =>
      _ActivityTimelineScreenState();
}

class _ActivityTimelineScreenState extends ConsumerState<ActivityTimelineScreen>
    with TickerProviderStateMixin {
  late DateTime _selectedDay;
  late DateTime _focusedMonth;

  Map<DateTime, List<Activity>> _byDay = <DateTime, List<Activity>>{};

  final ScrollController _stripScroll = ScrollController();
  static const double _kDayPillWidth = 54.0;

  @override
  void initState() {
    super.initState();
    _selectedDay = _stripDate(DateTime.now());
    _focusedMonth = DateTime(_selectedDay.year, _selectedDay.month, 1);
    Future.microtask(() {
      if (!mounted) return;
      ref.read(calendarVmProvider.notifier).refresh();
    });
  }

  @override
  void dispose() {
    _stripScroll.dispose();
    super.dispose();
  }

  List<DateTime> _daysInMonth() {
    final count = DateUtils.getDaysInMonth(
      _focusedMonth.year,
      _focusedMonth.month,
    );
    return List<DateTime>.generate(
      count,
      (i) => DateTime(_focusedMonth.year, _focusedMonth.month, i + 1),
    );
  }

  void _scrollToDay(List<DateTime> days) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_stripScroll.hasClients) return;
      final idx = days.indexWhere((d) => d == _selectedDay);
      if (idx < 0) return;
      final target = (idx * _kDayPillWidth) -
          (_stripScroll.position.viewportDimension / 2) +
          (_kDayPillWidth / 2);
      final reduceMotion =
          MediaQuery.maybeOf(context)?.disableAnimations ?? false;
      _stripScroll.animateTo(
        target.clamp(0.0, _stripScroll.position.maxScrollExtent),
        duration: reduceMotion ? Duration.zero : FaroMotion.state,
        curve: FaroMotion.ease,
      );
    });
  }

  String _formattedHeader() {
    final d = _selectedDay;
    return '${_kDayShort[d.weekday % 7]}, ${d.day} de '
        '${_kMonthFull[d.month - 1]}';
  }

  String _formattedMonth(DateTime m) => '${_kMonthFull[m.month - 1]} ${m.year}';

  List<Activity> _activitiesFor(DateTime day) {
    final list = List<Activity>.of(_byDay[day] ?? const <Activity>[]);
    list.sort((a, b) => a.activityTime.compareTo(b.activityTime));
    return list;
  }

  Map<DateTime, List<Activity>> _buildIndex(List<Activity> all) {
    final map = <DateTime, List<Activity>>{};
    for (final a in all) {
      map.putIfAbsent(_stripDate(a.activityTime), () => <Activity>[]).add(a);
    }
    return map;
  }

  int _progressPercentFor(DateTime day) {
    final acts = _activitiesFor(day);
    if (acts.isEmpty) return 0;
    final completed = acts.where((Activity a) => a.isCompleted).length;
    return ((completed / acts.length) * 100).round();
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
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final controller = AnimationController(
      vsync: this,
      duration: reduceMotion ? Duration.zero : FaroMotion.sheet,
      reverseDuration:
          reduceMotion ? Duration.zero : FaroMotion.sheetClose,
    );
    if (reduceMotion) {
      controller.value = 1;
    } else {
      controller.forward();
    }

    Future<void> closeSheet(BuildContext sheetContext) async {
      if (!reduceMotion && controller.value > 0) {
        await controller.reverse();
      }
      if (sheetContext.mounted) {
        Navigator.of(sheetContext).pop();
      }
    }

    try {
      await AppSheet.show<void>(
        context,
        title: 'Elegir día',
        leadingIcon: MingCuteIcons.mgc_calendar_line,
        builder: (sheetContext) {
          return _SheetMotion(
            controller: controller,
            child: ColoredBox(
              color: FaroColors.paper,
              child: _CustomCalendarModal(
                initialMonth: _focusedMonth,
                initialSelected: _selectedDay,
                byDay: _byDay,
                onDaySelected: (day) {
                  if (mounted) {
                    setState(() {
                      _selectedDay = day;
                      _focusedMonth = DateTime(day.year, day.month, 1);
                    });
                  }
                  closeSheet(sheetContext);
                },
              ),
            ),
          );
        },
      );
    } finally {
      controller.dispose();
    }
  }

  @override
  Widget build(BuildContext context) {
    final stateAsync = ref.watch(calendarVmProvider);
    final brightness = Theme.of(context).brightness;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppSystemUi.of(brightness),
      child: Scaffold(
        backgroundColor: FaroColors.surface,
        extendBody: true,
        body: Stack(
          children: <Widget>[
            const Positioned.fill(child: FaroBackdrop()),
            SafeArea(
              bottom: false,
              child: stateAsync.when(
                data: (CalendarState state) {
                  _byDay = _buildIndex(state.activities);
                  final dayActs = _activitiesFor(_selectedDay);
                  return Column(
                    children: <Widget>[
                      _buildHeader(),
                      Expanded(
                        child: dayActs.isEmpty
                            ? _EmptyState()
                            : _buildTimeline(dayActs),
                      ),
                    ],
                  );
                },
                loading: () => Column(
                  children: <Widget>[
                    _buildHeader(),
                    Expanded(child: _buildLoadingState()),
                  ],
                ),
                error: (Object e, _) => Column(
                  children: <Widget>[
                    _buildHeader(),
                    Expanded(child: _buildErrorState(e)),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    final monthDays = _daysInMonth();
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final percent = _progressPercentFor(_selectedDay);

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Semantics(
        header: true,
        container: true,
        explicitChildNodes: true,
        child: _FaroGlassPanel(
          radius: 34,
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
          child: Stack(
            children: <Widget>[
              Positioned(
                right: 4,
                top: -10,
                width: 170,
                height: 118,
                child: IgnorePointer(
                  child: ExcludeSemantics(
                    child: Opacity(
                      opacity: 0.72,
                      child: CustomPaint(painter: _HeaderDoodlePainter()),
                    ),
                  ),
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: <Widget>[
                      _BackButton(onTap: () => Navigator.of(context).pop()),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            _TitleWithSheen(
                              text: 'Agenda Diaria',
                              reduceMotion: reduceMotion,
                              style: FaroText.headlineCard.copyWith(
                                fontSize: 26,
                                height: 28 / 26,
                                fontWeight: FontWeight.w900,
                                letterSpacing: -0.78,
                                color: FaroColors.ink,
                              ),
                            ),
                            const SizedBox(height: 3),
                            _DateChip(text: _formattedHeader()),
                          ],
                        ),
                      ),
                      const SizedBox(width: 6),
                      _ProgressRing(
                        percent: percent,
                        reduceMotion: reduceMotion,
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: <Widget>[
                      _NavBtn(
                        icon: MingCuteIcons.mgc_arrow_left_line,
                        semanticLabel: 'Mes anterior',
                        onTap: _prevMonth,
                      ),
                      _MonthPill(
                        label: _formattedMonth(_focusedMonth),
                        onTap: _showCustomCalendar,
                      ),
                      _NavBtn(
                        icon: MingCuteIcons.mgc_arrow_right_line,
                        semanticLabel: 'Mes siguiente',
                        onTap: _nextMonth,
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    height: 74,
                    child: ListView.builder(
                      controller: _stripScroll,
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      itemCount: monthDays.length,
                      itemBuilder: (_, int i) {
                        final day = monthDays[i];
                        final isSelected = day == _selectedDay;
                        final isToday = day == _stripDate(DateTime.now());
                        final dayActs = _byDay[day] ?? const <Activity>[];
                        final palette = dayActs.isNotEmpty
                            ? _paletteForActivity(dayActs.first)
                            : null;
                        final semanticLabel =
                            '${_kDayFull[day.weekday - 1]} ${day.day} de '
                            '${_kMonthFull[day.month - 1].toLowerCase()}'
                            '${isToday ? ', hoy' : ''}'
                            '${dayActs.isNotEmpty ? ', ${dayActs.length} '
                                '${dayActs.length == 1 ? 'actividad' : 'actividades'}' : ''}';

                        return SizedBox(
                          width: _kDayPillWidth,
                          child: Center(
                            child: FaroPressable(
                              semanticLabel: semanticLabel,
                              selected: isSelected,
                              scale: 0.985,
                              onTap: () {
                                setState(() {
                                  _selectedDay = day;
                                  _focusedMonth = DateTime(
                                    day.year,
                                    day.month,
                                    1,
                                  );
                                });
                                _scrollToDay(monthDays);
                              },
                              child: ExcludeSemantics(
                                child: AnimatedContainer(
                                  duration: reduceMotion
                                      ? Duration.zero
                                      : FaroMotion.state,
                                  curve: FaroMotion.ease,
                                  width: 48,
                                  height: 66,
                                  decoration: BoxDecoration(
                                    color: isSelected
                                        ? FaroColors.ink
                                        : palette != null
                                            ? palette.dayTint
                                            : FaroColors.paper
                                                .withValues(alpha: 0),
                                    borderRadius:
                                        BorderRadius.circular(FaroRadii.full),
                                    border: Border.all(
                                      color: isSelected
                                          ? FaroColors.ink
                                          : palette != null
                                              ? FaroColors.paper
                                                  .withValues(alpha: 0.72)
                                              : isToday
                                                  ? FaroColors.lavenderDeep
                                                      .withValues(alpha: 0.55)
                                                  : FaroColors.paper
                                                      .withValues(alpha: 0),
                                      width: 1.5,
                                    ),
                                    boxShadow: isSelected
                                        ? <BoxShadow>[
                                            BoxShadow(
                                              color: FaroColors.lavenderDeep
                                                  .withValues(alpha: 0.38),
                                              spreadRadius: 3,
                                              blurRadius: 0,
                                            ),
                                            BoxShadow(
                                              color: FaroColors.ink
                                                  .withValues(alpha: 0.35),
                                              offset: const Offset(0, 10),
                                              blurRadius: 18,
                                              spreadRadius: -12,
                                            ),
                                          ]
                                        : null,
                                  ),
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    mainAxisSize: MainAxisSize.min,
                                    children: <Widget>[
                                      Text(
                                        _kDayShort[day.weekday % 7],
                                        style: FaroText.labelXs.copyWith(
                                          fontSize: 9.5,
                                          height: 12 / 9.5,
                                          fontWeight: FontWeight.w800,
                                          color: isSelected
                                              ? FaroColors.paper
                                                  .withValues(alpha: 0.78)
                                              : FaroColors.muted,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        '${day.day}',
                                        style: FaroText.bodyMd.copyWith(
                                          fontSize: 15,
                                          height: 17 / 15,
                                          fontWeight: (isSelected || isToday)
                                              ? FontWeight.w900
                                              : FontWeight.w800,
                                          letterSpacing: -0.3,
                                          color: isSelected
                                              ? FaroColors.paper
                                              : FaroColors.ink,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      SizedBox(
                                        height: 12,
                                        child: Center(
                                          child: _DayDots(
                                            activities: dayActs,
                                            isSelected: isSelected,
                                            reduceMotion: reduceMotion,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTimeline(List<Activity> activities) {
    final padding = MediaQuery.paddingOf(context);
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;

    return Stack(
      children: <Widget>[
        Positioned(
          left: 16 + 62 + 6 + 12 - 0.75,
          top: 0,
          bottom: 0,
          child: IgnorePointer(
            child: Container(
              width: 1.5,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: <Color>[
                    FaroColors.hairline.withValues(alpha: 0.2),
                    FaroColors.hairline.withValues(alpha: 0.95),
                    FaroColors.hairline.withValues(alpha: 0.95),
                    FaroColors.hairline.withValues(alpha: 0.2),
                  ],
                  stops: const <double>[0, 0.08, 0.92, 1],
                ),
              ),
            ),
          ),
        ),
        ListView.builder(
          padding: EdgeInsets.fromLTRB(16, 14, 16, padding.bottom + 32),
          itemCount: activities.length,
          itemBuilder: (_, int i) {
            final act = activities[i];
            final palette = _paletteForActivity(act);
            final location = ActivityLocation.parse(act.location);
            final timeLabel = _formatTime(act.activityTime);
            final semanticLabel = 'Abrir actividad: ${act.title}, $timeLabel'
                '${location.isNotEmpty ? ', Lugar: ${location.displayText}' : ''}'
                '${act.isCompleted ? ', Completada' : ''}';

            return FaroReveal(
              index: i + 1,
              child: Padding(
                padding: const EdgeInsets.only(bottom: 13),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    SizedBox(
                      width: 62,
                      child: Align(
                        alignment: Alignment.topRight,
                        child: Padding(
                          padding: const EdgeInsets.only(top: 11),
                          child: _TimePill(
                            timeLabel: timeLabel,
                            done: act.isCompleted,
                            palette: palette,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    SizedBox(
                      width: 24,
                      child: Padding(
                        padding: const EdgeInsets.only(top: 24),
                        child: Center(
                          child: _TimelineNode(
                            done: act.isCompleted,
                            palette: palette,
                            index: i,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: FaroPressable(
                        scale: 0.985,
                        semanticLabel: semanticLabel,
                        onTap: () => _showActivityDetailDialog(context, act),
                        child: ExcludeSemantics(
                          child: _ActivityCard(
                            activity: act,
                            palette: palette,
                            location: location,
                            reduceMotion: reduceMotion,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  Future<void> _showActivityDetailDialog(
    BuildContext context,
    Activity activity,
  ) async {
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final controller = AnimationController(
      vsync: this,
      duration: reduceMotion ? Duration.zero : FaroMotion.sheet,
      reverseDuration:
          reduceMotion ? Duration.zero : FaroMotion.sheetClose,
    );
    if (reduceMotion) {
      controller.value = 1;
    } else {
      controller.forward();
    }

    final palette = _paletteForActivity(activity);
    final location = ActivityLocation.parse(activity.location);

    Future<void> closeSheet(BuildContext sheetContext) async {
      if (!reduceMotion && controller.value > 0) {
        await controller.reverse();
      }
      if (sheetContext.mounted) {
        Navigator.of(sheetContext).pop();
      }
    }

    try {
      await AppSheet.show<void>(
        context,
        builder: (sheetContext) {
          return _SheetMotion(
            controller: controller,
            child: ColoredBox(
              color: FaroColors.surface,
              child: Semantics(
                container: true,
                explicitChildNodes: true,
                label: 'Detalle de ${activity.title}',
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      _DetailHero(
                        activity: activity,
                        palette: palette,
                        reduceMotion: reduceMotion,
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(14, 13, 14, 18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: <Widget>[
                            _DetailRow(
                              icon: MingCuteIcons.mgc_time_line,
                              label: 'Fecha y Hora',
                              value: _formatActivityTime(
                                activity.activityTime,
                              ),
                              palette: palette,
                            ),
                            if (location.isNotEmpty) ...<Widget>[
                              const SizedBox(height: 10),
                              _DetailRow(
                                icon: location.hasCoordinates
                                    ? MingCuteIcons.mgc_map_pin_fill
                                    : MingCuteIcons.mgc_location_line,
                                label: 'Ubicación',
                                value: location.displayText,
                                palette: palette,
                                trailing: location.hasCoordinates
                                    ? _OutlineActionButton(
                                        label: 'Ver en mapa',
                                        icon: MingCuteIcons.mgc_map_pin_line,
                                        onTap: () =>
                                            LocationPickerDialog.show(
                                          sheetContext,
                                          initialLocation: location,
                                          mode: LocationPickerMode.viewer,
                                        ),
                                      )
                                    : null,
                              ),
                            ],
                            if (activity.description != null &&
                                activity.description!.isNotEmpty) ...<Widget>[
                              const SizedBox(height: 10),
                              _DetailRow(
                                icon: MingCuteIcons.mgc_align_left_line,
                                label: 'Descripción',
                                value: activity.description!,
                                palette: palette,
                              ),
                            ],
                            if (hasAlarms(activity.alarmsJson)) ...<Widget>[
                              const SizedBox(height: 10),
                              _DetailRow(
                                icon: MingCuteIcons.mgc_alarm_2_line,
                                label: 'Recordatorios',
                                value: _formatAlarms(activity.alarmsJson!),
                                palette: palette,
                              ),
                            ],
                            const SizedBox(height: 16),
                            FaroPressable(
                              scale: 0.985,
                              semanticLabel: 'Cerrar',
                              onTap: () => closeSheet(sheetContext),
                              child: ExcludeSemantics(
                                child: Container(
                                  height: 52,
                                  decoration: BoxDecoration(
                                    color: FaroColors.paper,
                                    borderRadius: BorderRadius.circular(
                                      FaroRadii.squircle,
                                    ),
                                    border: Border.all(
                                      color:
                                          FaroColors.ink.withValues(alpha: 0.10),
                                    ),
                                    boxShadow: <BoxShadow>[
                                      BoxShadow(
                                        color: FaroColors.ink
                                            .withValues(alpha: 0.12),
                                        offset: const Offset(0, 10),
                                        blurRadius: 18,
                                        spreadRadius: -16,
                                      ),
                                    ],
                                  ),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: <Widget>[
                                      Container(
                                        width: 26,
                                        height: 26,
                                        decoration: BoxDecoration(
                                          color: FaroColors.surfaceContainer,
                                          borderRadius:
                                              BorderRadius.circular(9),
                                        ),
                                        child: const Icon(
                                          MingCuteIcons.mgc_close_line,
                                          size: 16,
                                          color: FaroColors.ink,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        'Cerrar',
                                        style: FaroText.bodyMd.copyWith(
                                          fontSize: 13,
                                          height: 17 / 13,
                                          fontWeight: FontWeight.w800,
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
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      );
    } finally {
      controller.dispose();
    }
  }

  Widget _buildLoadingState() {
    final padding = MediaQuery.paddingOf(context);
    return SingleChildScrollView(
      physics: const NeverScrollableScrollPhysics(),
      padding: EdgeInsets.fromLTRB(16, 16, 16, padding.bottom + 40),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          ShimmerSkeleton.box(
            height: 72,
            radius: FaroRadii.xl,
            semanticLabel: 'Cargando agenda',
          ),
          const SizedBox(height: 10),
          ShimmerSkeleton.box(
            height: 72,
            radius: FaroRadii.xl,
            semanticLabel: 'Cargando agenda',
          ),
          const SizedBox(height: 10),
          ShimmerSkeleton.box(
            height: 72,
            radius: FaroRadii.xl,
            semanticLabel: 'Cargando agenda',
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState(Object error) {
    final padding = MediaQuery.paddingOf(context);
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final base = Theme.of(context);
    final alertTheme = base.copyWith(
      colorScheme: base.colorScheme.copyWith(
        errorContainer: FaroColors.pinkSoft,
        onErrorContainer: FaroColors.pinkInk,
      ),
    );

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(16, 20, 16, padding.bottom + 40),
      child: _ErrorShake(
        reduceMotion: reduceMotion,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Theme(
              data: alertTheme,
              child: AppAlert(
                tone: AppAlertTone.error,
                message: 'Error al cargar la agenda diaria: $error',
              ),
            ),
            const SizedBox(height: 14),
            Align(
              alignment: Alignment.centerLeft,
              child: FaroPressable(
                semanticLabel: 'Reintentar',
                scale: 0.96,
                onTap: () => ref.read(calendarVmProvider.notifier).refresh(),
                child: ExcludeSemantics(
                  child: Container(
                    height: 46,
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: FaroColors.ink,
                      borderRadius: BorderRadius.circular(FaroRadii.full),
                      boxShadow: <BoxShadow>[
                        BoxShadow(
                          color: FaroColors.ink.withValues(alpha: 0.30),
                          offset: const Offset(0, 10),
                          blurRadius: 18,
                          spreadRadius: -12,
                        ),
                      ],
                    ),
                    child: Text(
                      'Reintentar',
                      style: FaroText.bodyMd.copyWith(
                        fontSize: 13,
                        height: 17 / 13,
                        fontWeight: FontWeight.w800,
                        color: FaroColors.paper,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// Header pieces
// -----------------------------------------------------------------------------

class _FaroGlassPanel extends StatelessWidget {
  const _FaroGlassPanel({
    required this.child,
    required this.radius,
    required this.padding,
  });

  final Widget child;
  final double radius;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final borderRadius = BorderRadius.circular(radius);
    final panel = DecoratedBox(
      decoration: BoxDecoration(
        color: reduceMotion ? FaroColors.paper : null,
        borderRadius: borderRadius,
        gradient: reduceMotion
            ? null
            : LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: <Color>[
                  FaroColors.lavender.withValues(alpha: 0.62),
                  FaroColors.paper.withValues(alpha: 0.58),
                  FaroColors.mint.withValues(alpha: 0.50),
                ],
                stops: const <double>[0, 0.48, 1],
              ),
        border: Border.all(
          color: FaroColors.paper.withValues(alpha: 0.92),
        ),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: FaroColors.purpleDeepest.withValues(alpha: 0.34),
            offset: const Offset(0, 22),
            blurRadius: 34,
            spreadRadius: -24,
          ),
          BoxShadow(
            color: FaroColors.ink.withValues(alpha: 0.22),
            offset: const Offset(0, 10),
            blurRadius: 22,
            spreadRadius: -18,
          ),
        ],
      ),
      child: Padding(padding: padding, child: child),
    );

    final glass = reduceMotion
        ? panel
        : BackdropFilter(
            filter: ui.ImageFilter.blur(
              sigmaX: FaroGlass.blurMedium,
              sigmaY: FaroGlass.blurMedium,
            ),
            child: panel,
          );

    return ClipRRect(
      borderRadius: borderRadius,
      child: Stack(
        children: <Widget>[
          glass,
          Positioned(
            left: 0,
            right: 0,
            top: 0,
            child: IgnorePointer(
              child: Container(
                height: 1,
                color: FaroColors.paper.withValues(alpha: 0.95),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BackButton extends StatelessWidget {
  const _BackButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return FaroPressable(
      semanticLabel: 'Volver',
      scale: 0.96,
      onTap: onTap,
      child: ExcludeSemantics(
        child: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: <Color>[
                FaroColors.paper.withValues(alpha: 0.92),
                FaroColors.paper.withValues(alpha: 0.62),
                FaroColors.lavender.withValues(alpha: 0.58),
              ],
              stops: const <double>[0, 0.56, 1],
            ),
            border: Border.all(
              color: FaroColors.paper.withValues(alpha: 0.95),
            ),
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: FaroColors.ink.withValues(alpha: 0.26),
                offset: const Offset(0, 12),
                blurRadius: 20,
                spreadRadius: -14,
              ),
            ],
          ),
          child: const Center(
            child: Icon(
              MingCuteIcons.mgc_arrow_left_line,
              color: FaroColors.ink,
              size: 19,
            ),
          ),
        ),
      ),
    );
  }
}

class _TitleWithSheen extends StatelessWidget {
  const _TitleWithSheen({
    required this.text,
    required this.reduceMotion,
    required this.style,
  });

  final String text;
  final bool reduceMotion;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.center,
      children: <Widget>[
        Text(text, maxLines: 1, overflow: TextOverflow.ellipsis, style: style),
        Positioned.fill(
          child: ClipRect(
            child: IgnorePointer(
              child: _SheenSweep(reduceMotion: reduceMotion),
            ),
          ),
        ),
      ],
    );
  }
}

class _SheenSweep extends StatefulWidget {
  const _SheenSweep({required this.reduceMotion});

  final bool reduceMotion;

  @override
  State<_SheenSweep> createState() => _SheenSweepState();
}

class _SheenSweepState extends State<_SheenSweep>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (widget.reduceMotion) {
      _controller
        ..stop()
        ..value = 0;
    } else if (!_controller.isAnimating && _controller.value == 0) {
      _controller.forward();
    }
  }

  @override
  void didUpdateWidget(covariant _SheenSweep oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.reduceMotion == oldWidget.reduceMotion) return;
    if (widget.reduceMotion) {
      _controller
        ..stop()
        ..value = 0;
    } else {
      _controller
        ..value = 0
        ..forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.reduceMotion) return const SizedBox.shrink();
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final t = FaroMotion.ease.transform(_controller.value);
        final dx = -0.7 + 1.4 * t;
        final opacity = t <= 0.22
            ? (t / 0.22) * 0.9
            : (1 - ((t - 0.22) / 0.78).clamp(0.0, 1.0)) * 0.9;
        return Opacity(
          opacity: opacity.clamp(0.0, 0.9),
          child: FractionalTranslation(
            translation: Offset(dx, 0),
            child: Transform.rotate(
              angle: 16 * math.pi / 180,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                    colors: <Color>[
                      FaroColors.paper.withValues(alpha: 0),
                      FaroColors.paper.withValues(alpha: 0.55),
                      FaroColors.paper.withValues(alpha: 0.82),
                      FaroColors.paper.withValues(alpha: 0.55),
                      FaroColors.paper.withValues(alpha: 0),
                    ],
                    stops: const <double>[0, 0.44, 0.5, 0.56, 1],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _DateChip extends StatelessWidget {
  const _DateChip({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 24,
      padding: const EdgeInsets.fromLTRB(6, 0, 10, 0),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(FaroRadii.full),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: <Color>[
            FaroColors.paper.withValues(alpha: 0.90),
            FaroColors.lavender.withValues(alpha: 0.58),
          ],
        ),
        border: Border.all(
          color: FaroColors.paper.withValues(alpha: 0.95),
        ),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: FaroColors.purpleDeep.withValues(alpha: 0.28),
            offset: const Offset(0, 6),
            blurRadius: 12,
            spreadRadius: -10,
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: <Widget>[
          const Icon(
            MingCuteIcons.mgc_calendar_line,
            size: 13,
            color: FaroColors.purpleInk,
          ),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: FaroText.labelXs.copyWith(
                fontSize: 10.5,
                height: 13 / 10.5,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.05,
                color: FaroColors.purpleInk,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProgressRing extends StatelessWidget {
  const _ProgressRing({required this.percent, required this.reduceMotion});

  final int percent;
  final bool reduceMotion;

  @override
  Widget build(BuildContext context) {
    final fraction = percent.clamp(0, 100) / 100.0;
    return Semantics(
      label: 'Progreso de Hoy: $percent por ciento completado',
      child: ExcludeSemantics(
        child: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: FaroColors.paper.withValues(alpha: 0.62),
            border: Border.all(
              color: FaroColors.ink.withValues(alpha: 0.08),
            ),
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: FaroColors.ink.withValues(alpha: 0.18),
                offset: const Offset(0, 8),
                blurRadius: 16,
                spreadRadius: -12,
              ),
            ],
          ),
          child: TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: 0, end: fraction),
            duration: reduceMotion ? Duration.zero : FaroMotion.ring,
            curve: FaroMotion.barsCurve,
            builder: (context, value, child) {
              return CustomPaint(
                painter: _ProgressRingPainter(progress: value),
                child: child,
              );
            },
            child: Center(
              child: Text(
                '$percent%',
                style: FaroText.bodySm.copyWith(
                  fontSize: 10.5,
                  height: 12 / 10.5,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.21,
                  color: FaroColors.ink,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NavBtn extends StatelessWidget {
  const _NavBtn({
    required this.icon,
    required this.semanticLabel,
    required this.onTap,
  });

  final IconData icon;
  final String semanticLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return FaroPressable(
      semanticLabel: semanticLabel,
      scale: 0.96,
      onTap: onTap,
      child: ExcludeSemantics(
        child: Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: <Color>[
                FaroColors.paper.withValues(alpha: 0.90),
                FaroColors.paper.withValues(alpha: 0.56),
                FaroColors.lavender.withValues(alpha: 0.52),
              ],
              stops: const <double>[0, 0.56, 1],
            ),
            border: Border.all(
              color: FaroColors.ink.withValues(alpha: 0.08),
            ),
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: FaroColors.ink.withValues(alpha: 0.24),
                offset: const Offset(0, 12),
                blurRadius: 20,
                spreadRadius: -12,
              ),
            ],
          ),
          child: Center(
            child: Icon(icon, size: 19, color: FaroColors.ink),
          ),
        ),
      ),
    );
  }
}

class _MonthPill extends StatelessWidget {
  const _MonthPill({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return FaroPressable(
      semanticLabel: 'Elegir mes y día',
      scale: 0.96,
      onTap: onTap,
      child: ExcludeSemantics(
        child: Container(
          height: 48,
          padding: const EdgeInsets.fromLTRB(8, 0, 16, 0),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(FaroRadii.full),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: <Color>[
                FaroColors.paper.withValues(alpha: 0.94),
                FaroColors.lavender.withValues(alpha: 0.86),
                FaroColors.mint.withValues(alpha: 0.78),
              ],
              stops: const <double>[0, 0.52, 1],
            ),
            border: Border.all(
              color: FaroColors.paper.withValues(alpha: 0.96),
            ),
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: FaroColors.lavenderDeep.withValues(alpha: 0.28),
                spreadRadius: 0,
                blurRadius: 0,
              ),
              BoxShadow(
                color: FaroColors.purpleDeep.withValues(alpha: 0.32),
                offset: const Offset(0, 14),
                blurRadius: 24,
                spreadRadius: -16,
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(11),
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: <Color>[
                      FaroColors.paper,
                      FaroColors.lavender,
                    ],
                  ),
                  border: Border.all(
                    color: FaroColors.paper.withValues(alpha: 0.95),
                  ),
                  boxShadow: <BoxShadow>[
                    BoxShadow(
                      color: FaroColors.purpleDeep.withValues(alpha: 0.28),
                      offset: const Offset(0, 6),
                      blurRadius: 12,
                      spreadRadius: -10,
                    ),
                  ],
                ),
                child: const Icon(
                  MingCuteIcons.mgc_calendar_line,
                  size: 16,
                  color: FaroColors.purpleInk,
                ),
              ),
              const SizedBox(width: 9),
              Text(
                label,
                style: FaroText.bodyMd.copyWith(
                  fontSize: 15,
                  height: 18 / 15,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.375,
                  color: FaroColors.ink,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// Day strip dots
// -----------------------------------------------------------------------------

class _DayDots extends StatelessWidget {
  const _DayDots({
    required this.activities,
    required this.isSelected,
    required this.reduceMotion,
  });

  final List<Activity> activities;
  final bool isSelected;
  final bool reduceMotion;

  @override
  Widget build(BuildContext context) {
    if (activities.isEmpty) return const SizedBox.shrink();

    if (activities.length == 1) {
      final activity = activities.first;
      final palette = _paletteForActivity(activity);
      return _BounceIn(
        kind: _BounceKind.pop,
        reduceMotion: reduceMotion,
        child: Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: isSelected
                ? FaroColors.paper.withValues(alpha: 0.30)
                : palette.soft.withValues(alpha: 0.55),
            shape: BoxShape.circle,
          ),
          child: Icon(
            _iconForActivity(activity.icon),
            size: 7,
            color: isSelected ? FaroColors.paper : palette.rail,
          ),
        ),
      );
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: activities.take(3).map((Activity activity) {
        final palette = _paletteForActivity(activity);
        return _BounceIn(
          kind: _BounceKind.dot,
          reduceMotion: reduceMotion,
          child: Container(
            width: 5,
            height: 5,
            margin: const EdgeInsets.symmetric(horizontal: 1),
            decoration: BoxDecoration(
              color: isSelected
                  ? FaroColors.paper.withValues(alpha: 0.85)
                  : palette.rail,
              shape: BoxShape.circle,
            ),
          ),
        );
      }).toList(),
    );
  }
}

enum _BounceKind { pop, dot }

class _BounceIn extends StatefulWidget {
  const _BounceIn({
    required this.kind,
    required this.reduceMotion,
    required this.child,
  });

  final _BounceKind kind;
  final bool reduceMotion;
  final Widget child;

  @override
  State<_BounceIn> createState() => _BounceInState();
}

class _BounceInState extends State<_BounceIn>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: FaroMotion.bounce,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (widget.reduceMotion) {
      _controller
        ..stop()
        ..value = 1;
    } else if (!_controller.isAnimating && _controller.value == 0) {
      _controller.forward();
    }
  }

  @override
  void didUpdateWidget(covariant _BounceIn oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.reduceMotion == oldWidget.reduceMotion) return;
    if (widget.reduceMotion) {
      _controller
        ..stop()
        ..value = 1;
    } else {
      _controller
        ..value = 0
        ..forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  double _piecewise(double t, List<double> times, List<double> values) {
    if (t <= times.first) return values.first;
    if (t >= times.last) return values.last;
    for (var i = 0; i < times.length - 1; i++) {
      if (t >= times[i] && t <= times[i + 1]) {
        final span = times[i + 1] - times[i];
        final local = span == 0 ? 0.0 : (t - times[i]) / span;
        return values[i] + (values[i + 1] - values[i]) * local;
      }
    }
    return values.last;
  }

  double _scaleAt(double t) {
    if (widget.kind == _BounceKind.pop) {
      return _piecewise(
        t,
        const <double>[0, 0.30, 0.62, 1],
        const <double>[1, 1.18, 0.94, 1],
      );
    }
    return _piecewise(
      t,
      const <double>[0, 0.45, 1],
      const <double>[0.6, 1.18, 1],
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      child: widget.child,
      builder: (context, child) {
        return Transform.scale(scale: _scaleAt(_controller.value), child: child);
      },
    );
  }
}

// -----------------------------------------------------------------------------
// Timeline items
// -----------------------------------------------------------------------------

class _TimePill extends StatelessWidget {
  const _TimePill({
    required this.timeLabel,
    required this.done,
    required this.palette,
  });

  final String timeLabel;
  final bool done;
  final _LabelPalette palette;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 26,
      constraints: const BoxConstraints(minWidth: 58),
      padding: const EdgeInsets.symmetric(horizontal: 6),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(FaroRadii.full),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: done
              ? <Color>[
                  FaroColors.paper,
                  palette.soft.withValues(alpha: 0.85),
                ]
              : <Color>[
                  FaroColors.paper.withValues(alpha: 0.92),
                  FaroColors.surfaceContainerHigh,
                ],
        ),
        border: Border.all(
          color: done
              ? palette.rail.withValues(alpha: 0.30)
              : FaroColors.hairline.withValues(alpha: 0.95),
        ),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: FaroColors.ink.withValues(alpha: 0.18),
            offset: const Offset(0, 6),
            blurRadius: 12,
            spreadRadius: -10,
          ),
        ],
      ),
      child: Center(
        child: Text(
          timeLabel,
          maxLines: 1,
          style: FaroText.labelXs.copyWith(
            fontSize: 10,
            height: 13 / 10,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.1,
            color: done ? palette.strong : FaroColors.ink,
            fontFeatures: const <FontFeature>[
              FontFeature.tabularFigures(),
            ],
          ),
        ),
      ),
    );
  }
}

class _TimelineNode extends StatefulWidget {
  const _TimelineNode({
    required this.done,
    required this.palette,
    required this.index,
  });

  final bool done;
  final _LabelPalette palette;
  final int index;

  @override
  State<_TimelineNode> createState() => _TimelineNodeState();
}

class _TimelineNodeState extends State<_TimelineNode>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _scale;
  bool? _reduceMotion;

  @override
  void initState() {
    super.initState();
    final delay = FaroMotion.stagger * widget.index;
    final total = delay + FaroMotion.state;
    _controller = AnimationController(vsync: this, duration: total);
    final totalMs = total.inMilliseconds;
    final begin = totalMs == 0 ? 0.0 : delay.inMilliseconds / totalMs;
    _scale = Tween<double>(begin: 0.4, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: Interval(begin.clamp(0.0, 1.0), 1.0, curve: FaroMotion.ease),
      ),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (_reduceMotion == reduce) return;
    _reduceMotion = reduce;
    if (reduce) {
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

  @override
  Widget build(BuildContext context) {
    final node = Stack(
      alignment: Alignment.center,
      children: <Widget>[
        Container(
          width: 30,
          height: 30,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: widget.palette.rail.withValues(alpha: 0.58),
              width: 1.5,
            ),
          ),
        ),
        Container(
          width: 18,
          height: 18,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: widget.done ? widget.palette.rail : FaroColors.paper,
            border: Border.all(
              color: widget.done
                  ? FaroColors.surface
                  : widget.palette.rail,
              width: 3,
            ),
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: FaroColors.paper.withValues(alpha: 0.95),
                spreadRadius: 2,
                blurRadius: 0,
              ),
              BoxShadow(
                color: widget.palette.ring,
                spreadRadius: 4,
                blurRadius: 0,
              ),
              BoxShadow(
                color: widget.palette.glow,
                offset: const Offset(0, 6),
                blurRadius: 12,
                spreadRadius: -6,
              ),
            ],
          ),
        ),
      ],
    );

    return AnimatedBuilder(
      animation: _scale,
      child: node,
      builder: (context, child) {
        return Transform.scale(scale: _scale.value, child: child);
      },
    );
  }
}

class _ActivityCard extends StatelessWidget {
  const _ActivityCard({
    required this.activity,
    required this.palette,
    required this.location,
    required this.reduceMotion,
  });

  final Activity activity;
  final _LabelPalette palette;
  final ActivityLocation location;
  final bool reduceMotion;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(FaroRadii.xl);
    return Container(
      constraints: const BoxConstraints(minHeight: 74),
      decoration: BoxDecoration(
        borderRadius: radius,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[
            palette.wash,
            FaroColors.paper,
            FaroColors.paper.withValues(alpha: 0.94),
          ],
          stops: const <double>[0, 0.45, 1],
        ),
        border: Border.all(
          color: FaroColors.paper.withValues(alpha: 0.94),
        ),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: FaroColors.ink.withValues(alpha: 0.32),
            offset: const Offset(0, 16),
            blurRadius: 30,
            spreadRadius: -24,
          ),
          BoxShadow(
            color: palette.glow,
            offset: const Offset(0, 12),
            blurRadius: 22,
            spreadRadius: -18,
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: Stack(
          children: <Widget>[
            Positioned(
              right: -16,
              top: -20,
              width: 130,
              height: 110,
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: <Color>[
                        palette.rail.withValues(alpha: 0.22),
                        palette.rail.withValues(alpha: 0),
                      ],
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
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: <Color>[palette.rail, palette.glow],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(17, 13, 12, 13),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: <Color>[
                          FaroColors.paper.withValues(alpha: 0.72),
                          palette.soft.withValues(alpha: 0.95),
                        ],
                      ),
                      border: Border.all(
                        color: FaroColors.paper.withValues(alpha: 0.92),
                      ),
                      boxShadow: <BoxShadow>[
                        BoxShadow(
                          color: FaroColors.paper.withValues(alpha: 0.90),
                          offset: const Offset(0, 1),
                          blurRadius: 0,
                        ),
                        BoxShadow(
                          color: palette.glow,
                          offset: const Offset(0, 8),
                          blurRadius: 16,
                          spreadRadius: -12,
                        ),
                      ],
                    ),
                    child: Icon(
                      _iconForActivity(activity.icon),
                      size: 21,
                      color: palette.strong,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Row(
                          children: <Widget>[
                            Expanded(
                              child: Text(
                                activity.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: FaroText.bodyMd.copyWith(
                                  fontSize: 14,
                                  height: 18 / 14,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.21,
                                  color: activity.isCompleted
                                      ? FaroColors.muted
                                      : FaroColors.ink,
                                  decoration: activity.isCompleted
                                      ? TextDecoration.lineThrough
                                      : null,
                                  decorationColor: FaroColors.muted,
                                ),
                              ),
                            ),
                            if (hasAlarms(activity.alarmsJson)) ...<Widget>[
                              const SizedBox(width: 6),
                              const Icon(
                                MingCuteIcons.mgc_alarm_2_line,
                                size: 14,
                                color: FaroColors.muted,
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 5),
                        const _DottedDivider(),
                        if (location.isNotEmpty ||
                            activity.isCompleted) ...<Widget>[
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 6,
                            runSpacing: 5,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: <Widget>[
                              if (location.isNotEmpty)
                                _LocationChip(
                                  location: location,
                                  palette: palette,
                                ),
                              if (activity.isCompleted)
                                _CompletedChip(
                                  palette: palette,
                                  reduceMotion: reduceMotion,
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
          ],
        ),
      ),
    );
  }
}

class _DottedDivider extends StatelessWidget {
  const _DottedDivider();

  @override
  Widget build(BuildContext context) {
    return const SizedBox(
      height: 1.5,
      width: double.infinity,
      child: CustomPaint(painter: _DottedLinePainter()),
    );
  }
}

class _LocationChip extends StatelessWidget {
  const _LocationChip({required this.location, required this.palette});

  final ActivityLocation location;
  final _LabelPalette palette;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 22,
      padding: const EdgeInsets.fromLTRB(5, 0, 8, 0),
      decoration: BoxDecoration(
        color: FaroColors.paper.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(FaroRadii.full),
        border: Border.all(
          color: FaroColors.hairline.withValues(alpha: 0.95),
        ),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: FaroColors.paper.withValues(alpha: 0.95),
            offset: const Offset(0, 1),
            blurRadius: 0,
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(
            location.hasCoordinates
                ? MingCuteIcons.mgc_map_pin_fill
                : MingCuteIcons.mgc_location_line,
            size: 12,
            color: palette.strong,
          ),
          const SizedBox(width: 4),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 176),
            child: Text(
              'Lugar: ${location.displayText}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: FaroText.bodySm.copyWith(
                fontSize: 10,
                height: 12 / 10,
                fontWeight: FontWeight.w700,
                color: FaroColors.muted,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CompletedChip extends StatelessWidget {
  const _CompletedChip({required this.palette, required this.reduceMotion});

  final _LabelPalette palette;
  final bool reduceMotion;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 22,
      padding: const EdgeInsets.fromLTRB(4, 0, 8, 0),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(FaroRadii.full),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: <Color>[
            FaroColors.paper.withValues(alpha: 0.38),
            FaroColors.mint,
          ],
        ),
        border: Border.all(
          color: FaroColors.paper.withValues(alpha: 0.85),
        ),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: FaroColors.paper.withValues(alpha: 0.80),
            offset: const Offset(0, 1),
            blurRadius: 0,
          ),
          BoxShadow(
            color: FaroColors.mintDeep.withValues(alpha: 0.28),
            offset: const Offset(0, 6),
            blurRadius: 10,
            spreadRadius: -8,
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Container(
            width: 15,
            height: 15,
            decoration: BoxDecoration(
              color: FaroColors.paper,
              shape: BoxShape.circle,
              boxShadow: <BoxShadow>[
                BoxShadow(
                  color: FaroColors.mintDeep.withValues(alpha: 0.28),
                  offset: const Offset(0, 3),
                  blurRadius: 6,
                  spreadRadius: -4,
                ),
              ],
            ),
            child: Center(
              child: _BounceIn(
                kind: _BounceKind.pop,
                reduceMotion: reduceMotion,
                child: const Icon(
                  MingCuteIcons.mgc_check_line,
                  size: 9,
                  color: FaroColors.mintDeep,
                ),
              ),
            ),
          ),
          const SizedBox(width: 4),
          Text(
            'Completada',
            style: FaroText.labelXs.copyWith(
              fontSize: 9.5,
              height: 12 / 9.5,
              fontWeight: FontWeight.w800,
              color: FaroColors.mintInk,
            ),
          ),
        ],
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// Empty, loading and error states
// -----------------------------------------------------------------------------

class _EmptyState extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final padding = MediaQuery.paddingOf(context);
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(16, 18, 16, padding.bottom + 32),
      child: FaroReveal(
        index: 1,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(FaroRadii.card),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: <Color>[
                FaroColors.lavender.withValues(alpha: 0.34),
                FaroColors.paper.withValues(alpha: 0.86),
                FaroColors.surfaceContainerHigh.withValues(alpha: 0.62),
              ],
              stops: const <double>[0, 0.55, 1],
            ),
            border: Border.all(
              color: FaroColors.ink.withValues(alpha: 0.14),
              width: 1.5,
            ),
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: FaroColors.ink.withValues(alpha: 0.18),
                offset: const Offset(0, 16),
                blurRadius: 30,
                spreadRadius: -24,
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(FaroRadii.card),
            child: Stack(
              children: <Widget>[
                Positioned(
                  right: -8,
                  bottom: -12,
                  width: 132,
                  height: 86,
                  child: IgnorePointer(
                    child: ExcludeSemantics(
                      child: Opacity(
                        opacity: 0.50,
                        child: CustomPaint(painter: _EmptyDoodlePainter()),
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(15, 12, 15, 19),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Container(
                            height: 26,
                            padding: const EdgeInsets.fromLTRB(5, 0, 9, 0),
                            decoration: BoxDecoration(
                              color: FaroColors.paper.withValues(alpha: 0.72),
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
                                  width: 17,
                                  height: 17,
                                  decoration: BoxDecoration(
                                    color: FaroColors.lavender,
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: const Icon(
                                    MingCuteIcons.mgc_information_line,
                                    size: 10,
                                    color: FaroColors.purpleInk,
                                  ),
                                ),
                                const SizedBox(width: 5),
                                Text(
                                  'ESTADO VACÍO',
                                  style: FaroText.labelXs.copyWith(
                                    fontSize: 9.5,
                                    height: 12 / 9.5,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 1.33,
                                    color: FaroColors.purpleInk,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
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
                        ],
                      ),
                      const SizedBox(height: 13),
                      Column(
                        children: <Widget>[
                          Container(
                            width: 58,
                            height: 58,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: RadialGradient(
                                colors: <Color>[
                                  FaroColors.paper,
                                  FaroColors.paper,
                                  FaroColors.mint,
                                ],
                                stops: const <double>[0, 0.28, 0.88],
                              ),
                              border: Border.all(
                                color: FaroColors.paper.withValues(alpha: 0.94),
                                width: 2,
                              ),
                              boxShadow: <BoxShadow>[
                                BoxShadow(
                                  color:
                                      FaroColors.mintDeep.withValues(alpha: 0.14),
                                  spreadRadius: 3,
                                  blurRadius: 0,
                                ),
                                BoxShadow(
                                  color:
                                      FaroColors.mintDeep.withValues(alpha: 0.30),
                                  offset: const Offset(0, 12),
                                  blurRadius: 20,
                                  spreadRadius: -14,
                                ),
                              ],
                            ),
                            child: const Icon(
                              MingCuteIcons.mgc_sailboat_fill,
                              size: 30,
                              color: FaroColors.mintInk,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Semantics(
                            header: true,
                            child: Text(
                              'Sin actividades este día',
                              textAlign: TextAlign.center,
                              style: FaroText.titleSection.copyWith(
                                fontSize: 15.5,
                                height: 19 / 15.5,
                                fontWeight: FontWeight.w900,
                                letterSpacing: -0.31,
                                color: FaroColors.ink,
                              ),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Navegá hacia un nuevo rumbo\n'
                            'agregando una actividad.',
                            textAlign: TextAlign.center,
                            style: FaroText.bodyMd.copyWith(
                              fontSize: 11.5,
                              height: 16.3 / 11.5,
                              fontWeight: FontWeight.w700,
                              color: FaroColors.muted,
                            ),
                          ),
                        ],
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

class _ErrorShake extends StatelessWidget {
  const _ErrorShake({required this.reduceMotion, required this.child});

  final bool reduceMotion;
  final Widget child;

  double _dx(double t) {
    const keyframes = <double>[0, -8, 8, -6.5, 6.5, -4, 4, -1.5, 0];
    if (t >= 1) return 0;
    if (t <= 0) return keyframes.first;
    final scaled = t * (keyframes.length - 1);
    final index = scaled.floor();
    final local = scaled - index;
    return keyframes[index] +
        (keyframes[index + 1] - keyframes[index]) * local;
  }

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: reduceMotion ? Duration.zero : FaroMotion.bounce,
      curve: FaroMotion.ease,
      builder: (context, t, child) {
        return Transform.translate(offset: Offset(_dx(t), 0), child: child);
      },
      child: child,
    );
  }
}

// -----------------------------------------------------------------------------
// Detail sheet
// -----------------------------------------------------------------------------

class _SheetMotion extends StatelessWidget {
  const _SheetMotion({required this.controller, required this.child});

  final AnimationController controller;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      child: child,
      builder: (context, child) {
        final t = FaroMotion.sheetCurve
            .transform(controller.value.clamp(0.0, 1.0));
        return Opacity(
          opacity: 0.92 + 0.08 * t,
          child: Transform.scale(scale: 0.94 + 0.06 * t, child: child),
        );
      },
    );
  }
}

class _DetailHero extends StatelessWidget {
  const _DetailHero({
    required this.activity,
    required this.palette,
    required this.reduceMotion,
  });

  final Activity activity;
  final _LabelPalette palette;
  final bool reduceMotion;

  @override
  Widget build(BuildContext context) {
    final timeLabel = _formatActivityTime(activity.activityTime);
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[
            FaroColors.mint.withValues(alpha: 0.96),
            FaroColors.mint.withValues(alpha: 0.62),
            FaroColors.butter.withValues(alpha: 0.74),
          ],
          stops: const <double>[0, 0.44, 1],
        ),
        border: Border(
          bottom: BorderSide(
            color: FaroColors.mintDeep.withValues(alpha: 0.18),
          ),
        ),
      ),
      child: ClipRect(
        child: Stack(
          children: <Widget>[
            Positioned(
              right: 10,
              bottom: 12,
              width: 96,
              height: 96,
              child: IgnorePointer(
                child: ExcludeSemantics(
                  child: Opacity(
                    opacity: 0.34,
                    child: CustomPaint(painter: _DetailDoodlePainter()),
                  ),
                ),
              ),
            ),
            Positioned.fill(
              child: IgnorePointer(
                child: _SheenSweep(reduceMotion: reduceMotion),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Container(
                    width: 64,
                    height: 64,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(22),
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: <Color>[
                          FaroColors.paper.withValues(alpha: 0.98),
                          FaroColors.mint.withValues(alpha: 0.86),
                        ],
                      ),
                      border: Border.all(
                        color: FaroColors.paper.withValues(alpha: 0.90),
                      ),
                      boxShadow: <BoxShadow>[
                        BoxShadow(
                          color: FaroColors.mintDeep.withValues(alpha: 0.32),
                          offset: const Offset(0, 18),
                          blurRadius: 30,
                          spreadRadius: -16,
                        ),
                        BoxShadow(
                          color: FaroColors.paper.withValues(alpha: 0.28),
                          spreadRadius: 5,
                          blurRadius: 0,
                        ),
                      ],
                    ),
                    child: Icon(
                      _iconForActivity(activity.icon),
                      size: 32,
                      color: palette.strong,
                    ),
                  ),
                  const SizedBox(height: 13),
                  Text(
                    activity.title,
                    style: FaroText.headlineCard.copyWith(
                      fontSize: 26,
                      height: 28 / 26,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -0.78,
                      color: FaroColors.ink,
                    ),
                  ),
                  const SizedBox(height: 9),
                  Wrap(
                    spacing: 7,
                    runSpacing: 7,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: <Widget>[
                      _StatusChip(done: activity.isCompleted),
                      Container(
                        height: 28,
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        decoration: BoxDecoration(
                          color: FaroColors.paper.withValues(alpha: 0.72),
                          borderRadius: BorderRadius.circular(FaroRadii.full),
                          border: Border.all(
                            color: FaroColors.paper.withValues(alpha: 0.90),
                          ),
                          boxShadow: <BoxShadow>[
                            BoxShadow(
                              color: FaroColors.paper.withValues(alpha: 0.95),
                              offset: const Offset(0, 1),
                              blurRadius: 0,
                            ),
                            BoxShadow(
                              color: FaroColors.ink.withValues(alpha: 0.20),
                              offset: const Offset(0, 8),
                              blurRadius: 14,
                              spreadRadius: -12,
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            const Icon(
                              MingCuteIcons.mgc_time_line,
                              size: 14,
                              color: FaroColors.ink,
                            ),
                            const SizedBox(width: 5),
                            Text(
                              timeLabel,
                              style: FaroText.bodySm.copyWith(
                                fontSize: 11,
                                height: 14 / 11,
                                fontWeight: FontWeight.w800,
                                color: FaroColors.ink,
                              ),
                            ),
                          ],
                        ),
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
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.done});

  final bool done;

  @override
  Widget build(BuildContext context) {
    final foreground = done ? FaroColors.mintInk : FaroColors.ink;
    return Container(
      height: 28,
      padding: const EdgeInsets.fromLTRB(6, 0, 10, 0),
      decoration: BoxDecoration(
        color: done
            ? FaroColors.mint
            : FaroColors.paper.withValues(alpha: 0.78),
        borderRadius: BorderRadius.circular(FaroRadii.full),
        border: Border.all(
          color: done
              ? FaroColors.mintDeep.withValues(alpha: 0.28)
              : FaroColors.ink.withValues(alpha: 0.12),
        ),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: FaroColors.paper.withValues(alpha: 0.95),
            offset: const Offset(0, 1),
            blurRadius: 0,
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Container(
            width: 18,
            height: 18,
            decoration: BoxDecoration(
              color: done
                  ? FaroColors.paper.withValues(alpha: 0.82)
                  : FaroColors.surfaceContainer,
              borderRadius: BorderRadius.circular(7),
            ),
            child: Icon(
              done
                  ? MingCuteIcons.mgc_check_circle_line
                  : MingCuteIcons.mgc_time_line,
              size: 12,
              color: done ? FaroColors.mintInk : FaroColors.muted,
            ),
          ),
          const SizedBox(width: 5),
          Text(
            done ? 'Completada' : 'Pendiente',
            style: FaroText.labelXs.copyWith(
              fontSize: 10.5,
              height: 13 / 10.5,
              fontWeight: FontWeight.w800,
              color: foreground,
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.palette,
    this.trailing,
  });

  final IconData icon;
  final String label;
  final String value;
  final _LabelPalette palette;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 10, 12, 10),
      decoration: BoxDecoration(
        color: FaroColors.paper,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: FaroColors.ink.withValues(alpha: 0.08),
        ),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: FaroColors.paper.withValues(alpha: 0.95),
            offset: const Offset(0, 1),
            blurRadius: 0,
          ),
          BoxShadow(
            color: FaroColors.ink.withValues(alpha: 0.18),
            offset: const Offset(0, 12),
            blurRadius: 22,
            spreadRadius: -20,
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: <Widget>[
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: FaroColors.surfaceContainer,
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(icon, size: 18, color: palette.rail),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  label,
                  style: FaroText.microLabel.copyWith(
                    fontSize: 9.5,
                    height: 12 / 9.5,
                    letterSpacing: 1.52,
                    color: FaroColors.ink.withValues(alpha: 0.62),
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  value,
                  style: FaroText.bodyMd.copyWith(
                    fontSize: 12.5,
                    height: 17 / 12.5,
                    fontWeight: FontWeight.w800,
                    color: FaroColors.ink,
                  ),
                ),
              ],
            ),
          ),
          if (trailing != null) ...<Widget>[
            const SizedBox(width: 8),
            trailing!,
          ],
        ],
      ),
    );
  }
}

class _OutlineActionButton extends StatelessWidget {
  const _OutlineActionButton({
    required this.label,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return FaroPressable(
      semanticLabel: label,
      scale: 0.985,
      onTap: onTap,
      child: ExcludeSemantics(
        child: Container(
          height: 44,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            color: FaroColors.paper,
            borderRadius: BorderRadius.circular(FaroRadii.full),
            border: Border.all(
              color: FaroColors.ink.withValues(alpha: 0.14),
            ),
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: FaroColors.ink.withValues(alpha: 0.10),
                offset: const Offset(0, 6),
                blurRadius: 12,
                spreadRadius: -10,
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(icon, size: 14, color: FaroColors.ink),
              const SizedBox(width: 5),
              Text(
                label,
                maxLines: 1,
                style: FaroText.bodySm.copyWith(
                  fontSize: 11,
                  height: 14 / 11,
                  fontWeight: FontWeight.w800,
                  color: FaroColors.ink,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// Elegir día modal
// -----------------------------------------------------------------------------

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
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;

    return SizedBox(
      height: MediaQuery.sizeOf(context).height * 0.60,
      child: Column(
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 0),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(26),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: <Color>[
                    FaroColors.lavender.withValues(alpha: 0.55),
                    FaroColors.paper.withValues(alpha: 0.90),
                    FaroColors.paper,
                  ],
                  stops: const <double>[0, 0.62, 1],
                ),
                border: Border.all(
                  color: FaroColors.lavenderDeep.withValues(alpha: 0.18),
                ),
                boxShadow: <BoxShadow>[
                  BoxShadow(
                    color: FaroColors.paper.withValues(alpha: 0.95),
                    offset: const Offset(0, 1),
                    blurRadius: 0,
                  ),
                  BoxShadow(
                    color: FaroColors.ink.withValues(alpha: 0.18),
                    offset: const Offset(0, 14),
                    blurRadius: 26,
                    spreadRadius: -22,
                  ),
                ],
              ),
              child: Row(
                children: <Widget>[
                  _CalendarNavButton(
                    icon: MingCuteIcons.mgc_arrow_left_line,
                    semanticLabel: 'Mes anterior',
                    onTap: _prevMonth,
                  ),
                  Expanded(
                    child: Text(
                      '${_kMonthFull[_month.month - 1]} ${_month.year}',
                      textAlign: TextAlign.center,
                      style: FaroText.titleScreen.copyWith(
                        fontSize: 19,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.57,
                        color: FaroColors.ink,
                      ),
                    ),
                  ),
                  _CalendarNavButton(
                    icon: MingCuteIcons.mgc_arrow_right_line,
                    semanticLabel: 'Mes siguiente',
                    onTap: _nextMonth,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 11),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Row(
              children: const <String>[
                'Lun',
                'Mar',
                'Mié',
                'Jue',
                'Vie',
                'Sáb',
                'Dom',
              ].map((String d) {
                return Expanded(
                  child: Center(
                    child: Text(
                      d,
                      style: TextStyle(
                        fontFamily: 'Plus Jakarta Sans',
                        fontSize: 10,
                        height: 14 / 10,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.6,
                        color: FaroColors.muted,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 9),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 14),
              child: GridView.builder(
                padding: EdgeInsets.zero,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 7,
                  mainAxisSpacing: 7,
                  crossAxisSpacing: 6,
                  childAspectRatio: 0.68,
                ),
                itemCount: cells.length,
                itemBuilder: (_, int i) {
                  final day = cells[i];
                  if (day == null) return const SizedBox.shrink();
                  return FaroReveal(
                    index: i,
                    child: _buildCell(day, today, reduceMotion),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCell(DateTime day, DateTime today, bool reduceMotion) {
    final stripped = _strip(day);
    final acts = widget.byDay[stripped] ?? const <Activity>[];
    final hasActs = acts.isNotEmpty;
    final isSelected = stripped == _selected;
    final isToday = stripped == today;
    final multiDay = acts.length > 1;
    final palette = hasActs ? _paletteForActivity(acts.first) : null;

    final semanticLabel =
        '${stripped.day} de ${_kMonthFull[stripped.month - 1].toLowerCase()} '
        'de ${stripped.year}'
        '${hasActs ? ', ${acts.length} ${acts.length == 1 ? 'actividad' : 'actividades'}' : ''}';

    final cell = AnimatedContainer(
      duration: reduceMotion ? Duration.zero : FaroMotion.state,
      curve: FaroMotion.ease,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(isSelected ? 22 : 18),
        gradient: isSelected
            ? LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: <Color>[
                  FaroColors.lavenderDeep,
                  FaroColors.purple,
                  FaroColors.purpleDeep,
                ],
                stops: const <double>[0, 0.62, 1],
              )
            : hasActs
                ? LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: <Color>[
                      FaroColors.lavender.withValues(alpha: 0.34),
                      FaroColors.paper.withValues(alpha: 0.90),
                    ],
                  )
                : null,
        border: Border.all(
          color: isSelected
              ? FaroColors.paper.withValues(alpha: 0)
              : hasActs
                  ? FaroColors.lavenderDeep.withValues(alpha: 0.16)
                  : isToday
                      ? FaroColors.lavenderDeep.withValues(alpha: 0.65)
                      : FaroColors.paper.withValues(alpha: 0),
          width: 1.5,
        ),
        boxShadow: isSelected
            ? <BoxShadow>[
                BoxShadow(
                  color: FaroColors.purpleDeep.withValues(alpha: 0.50),
                  offset: const Offset(0, 10),
                  blurRadius: 18,
                  spreadRadius: -8,
                ),
                BoxShadow(
                  color: FaroColors.lavenderDeep.withValues(alpha: 0.22),
                  spreadRadius: 3,
                  blurRadius: 0,
                ),
              ]
            : isToday
                ? <BoxShadow>[
                    BoxShadow(
                      color: FaroColors.lavenderDeep.withValues(alpha: 0.22),
                      spreadRadius: 2,
                      blurRadius: 0,
                    ),
                  ]
                : null,
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (hasActs)
            Container(
              width: 26,
              height: 26,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isSelected
                    ? FaroColors.paper.withValues(alpha: 0.22)
                    : palette!.soft.withValues(alpha: 0.72),
                border: Border.all(
                  color: isSelected
                      ? FaroColors.paper.withValues(alpha: 0.40)
                      : palette!.rail.withValues(alpha: 0.32),
                ),
                boxShadow: <BoxShadow>[
                  BoxShadow(
                    color: FaroColors.paper.withValues(alpha: 0.90),
                    offset: const Offset(0, 1),
                    blurRadius: 0,
                  ),
                ],
              ),
              child: Icon(
                _iconForActivity(acts.first.icon),
                size: 14,
                color: isSelected ? FaroColors.paper : palette!.strong,
              ),
            )
          else
            const SizedBox(height: 26),
          const SizedBox(height: 4),
          Text(
            '${day.day}',
            style: FaroText.bodyMd.copyWith(
              fontSize: 12.5,
              height: 15 / 12.5,
              fontWeight:
                  (isSelected || hasActs) ? FontWeight.w800 : FontWeight.w700,
              color: isSelected ? FaroColors.paper : FaroColors.ink,
            ),
          ),
          const SizedBox(height: 4),
          if (hasActs)
            multiDay
                ? Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(FaroRadii.full),
                      color: isSelected
                          ? FaroColors.paper.withValues(alpha: 0.28)
                          : palette!.rail,
                      boxShadow: isSelected
                          ? null
                          : <BoxShadow>[
                              BoxShadow(
                                color: palette!.rail.withValues(alpha: 0.35),
                                offset: const Offset(0, 6),
                                blurRadius: 10,
                                spreadRadius: -6,
                              ),
                            ],
                    ),
                    child: Text(
                      '+${acts.length}',
                      style: FaroText.labelXs.copyWith(
                        fontSize: 8.5,
                        height: 10 / 8.5,
                        fontWeight: FontWeight.w800,
                        color: FaroColors.paper,
                      ),
                    ),
                  )
                : Container(
                    width: 6,
                    height: 6,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color:
                          isSelected ? FaroColors.paper : palette!.rail,
                      boxShadow: <BoxShadow>[
                        BoxShadow(
                          color: isSelected
                              ? FaroColors.paper.withValues(alpha: 0.25)
                              : FaroColors.lavenderDeep.withValues(alpha: 0.22),
                          spreadRadius: 3,
                          blurRadius: 0,
                        ),
                      ],
                    ),
                  )
          else
            const SizedBox(height: 10),
        ],
      ),
    );

    return FaroPressable(
      semanticLabel: semanticLabel,
      selected: isSelected,
      scale: 0.985,
      onTap: () {
        setState(() => _selected = stripped);
        widget.onDaySelected(stripped);
      },
      child: ExcludeSemantics(child: cell),
    );
  }
}

class _CalendarNavButton extends StatelessWidget {
  const _CalendarNavButton({
    required this.icon,
    required this.semanticLabel,
    required this.onTap,
  });

  final IconData icon;
  final String semanticLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return FaroPressable(
      semanticLabel: semanticLabel,
      scale: 0.96,
      onTap: onTap,
      child: ExcludeSemantics(
        child: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: FaroColors.paper,
            border: Border.all(
              color: FaroColors.lavenderDeep.withValues(alpha: 0.22),
            ),
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: FaroColors.paper.withValues(alpha: 0.95),
                offset: const Offset(0, 1),
                blurRadius: 0,
              ),
              BoxShadow(
                color: FaroColors.ink.withValues(alpha: 0.20),
                offset: const Offset(0, 10),
                blurRadius: 18,
                spreadRadius: -14,
              ),
            ],
          ),
          child: Center(
            child: Icon(icon, size: 18, color: FaroColors.purpleInk),
          ),
        ),
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// Painters
// -----------------------------------------------------------------------------

class _ProgressRingPainter extends CustomPainter {
  const _ProgressRingPainter({required this.progress});

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    const stroke = 3.2;
    final radius = (size.shortestSide - stroke) / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);

    final track = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..color = FaroColors.surfaceContainerHighest.withValues(alpha: 0.95);
    canvas.drawCircle(center, radius, track);

    if (progress <= 0) return;
    final arc = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..color = FaroColors.lavenderDeep;
    canvas.drawArc(
      rect,
      -math.pi / 2,
      2 * math.pi * progress.clamp(0.0, 1.0),
      false,
      arc,
    );
  }

  @override
  bool shouldRepaint(covariant _ProgressRingPainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}

class _DottedLinePainter extends CustomPainter {
  const _DottedLinePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = FaroColors.ink.withValues(alpha: 0.18)
      ..strokeWidth = 1.2
      ..strokeCap = StrokeCap.round;
    for (double x = 0; x < size.width; x += 4.5) {
      canvas.drawLine(
        Offset(x, size.height / 2),
        Offset(math.min(x + 1.4, size.width), size.height / 2),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _DottedLinePainter oldDelegate) => false;
}

class _HeaderDoodlePainter extends CustomPainter {
  const _HeaderDoodlePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / 170;
    final sy = size.height / 120;

    final wave1 = Path()
      ..moveTo(8 * sx, 86 * sy)
      ..cubicTo(
        24 * sx,
        77 * sy,
        40 * sx,
        77 * sy,
        56 * sx,
        86 * sy,
      )
      ..cubicTo(
        72 * sx,
        95 * sy,
        88 * sx,
        95 * sy,
        104 * sx,
        86 * sy,
      )
      ..cubicTo(
        120 * sx,
        77 * sy,
        136 * sx,
        77 * sy,
        152 * sx,
        86 * sy,
      );
    canvas.drawPath(
      wave1,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6
        ..strokeCap = StrokeCap.round
        ..color = FaroColors.purpleDeep.withValues(alpha: 0.38),
    );

    final wave2 = Path()
      ..moveTo(18 * sx, 101 * sy)
      ..cubicTo(32 * sx, 94 * sy, 46 * sx, 94 * sy, 60 * sx, 101 * sy)
      ..cubicTo(74 * sx, 108 * sy, 88 * sx, 108 * sy, 102 * sx, 101 * sy)
      ..cubicTo(116 * sx, 94 * sy, 130 * sx, 94 * sy, 144 * sx, 101 * sy);
    canvas.drawPath(
      wave2,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round
        ..color = FaroColors.mintDeep.withValues(alpha: 0.34),
    );

    final hull = Path()
      ..moveTo(112 * sx, 74 * sy)
      ..lineTo(146 * sx, 74 * sy)
      ..lineTo(140 * sx, 84 * sy)
      ..lineTo(118 * sx, 84 * sy)
      ..close();
    canvas.drawPath(
      hull,
      Paint()..color = FaroColors.paper.withValues(alpha: 0.72),
    );

    final mast = Path()
      ..moveTo(128 * sx, 40 * sy)
      ..lineTo(128 * sx, 79 * sy)
      ..moveTo(128 * sx, 44 * sy)
      ..lineTo(112 * sx, 72 * sy)
      ..lineTo(128 * sx, 72 * sy)
      ..moveTo(129 * sx, 50 * sy)
      ..lineTo(141 * sx, 72 * sy)
      ..lineTo(129 * sx, 72 * sy);
    canvas.drawPath(
      mast,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = FaroColors.purpleInk.withValues(alpha: 0.50),
    );

    final spark = Path()
      ..moveTo(147 * sx, 22 * sy)
      ..cubicTo(
        147.8 * sx,
        27.2 * sy,
        149.6 * sx,
        29 * sy,
        154.8 * sx,
        29.8 * sy,
      )
      ..cubicTo(
        149.6 * sx,
        30.6 * sy,
        147.8 * sx,
        32.4 * sy,
        147 * sx,
        37.6 * sy,
      )
      ..cubicTo(
        146.2 * sx,
        32.4 * sy,
        144.4 * sx,
        30.6 * sy,
        139.2 * sx,
        29.8 * sy,
      )
      ..cubicTo(
        144.4 * sx,
        29 * sy,
        146.2 * sx,
        27.2 * sy,
        147 * sx,
        22 * sy,
      )
      ..close();
    canvas.drawPath(
      spark,
      Paint()..color = FaroColors.spark.withValues(alpha: 0.90),
    );

    canvas.drawCircle(
      Offset(40 * sx, 50 * sy),
      4 * math.max(sx, sy),
      Paint()..color = FaroColors.pink.withValues(alpha: 0.38),
    );
    canvas.drawCircle(
      Offset(84 * sx, 30 * sy),
      6 * math.max(sx, sy),
      Paint()..color = FaroColors.mint.withValues(alpha: 0.55),
    );
  }

  @override
  bool shouldRepaint(covariant _HeaderDoodlePainter oldDelegate) => false;
}

class _EmptyDoodlePainter extends CustomPainter {
  const _EmptyDoodlePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / 140;
    final sy = size.height / 90;

    final wave1 = Path()
      ..moveTo(8 * sx, 62 * sy)
      ..cubicTo(22 * sx, 52 * sy, 36 * sx, 52 * sy, 50 * sx, 62 * sy)
      ..cubicTo(64 * sx, 72 * sy, 78 * sx, 72 * sy, 92 * sx, 62 * sy)
      ..cubicTo(106 * sx, 52 * sy, 120 * sx, 52 * sy, 134 * sx, 62 * sy);
    canvas.drawPath(
      wave1,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round
        ..color = FaroColors.purpleInk.withValues(alpha: 0.45),
    );

    final wave2 = Path()
      ..moveTo(18 * sx, 76 * sy)
      ..cubicTo(30 * sx, 68 * sy, 42 * sx, 68 * sy, 54 * sx, 76 * sy)
      ..cubicTo(66 * sx, 84 * sy, 78 * sx, 84 * sy, 90 * sx, 76 * sy)
      ..cubicTo(102 * sx, 68 * sy, 114 * sx, 68 * sy, 126 * sx, 76 * sy);
    canvas.drawPath(
      wave2,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..strokeCap = StrokeCap.round
        ..color = FaroColors.mintDeep.withValues(alpha: 0.42),
    );

    final spark = Path()
      ..moveTo(104 * sx, 18 * sy)
      ..cubicTo(
        104.7 * sx,
        22.6 * sy,
        106.3 * sx,
        24.2 * sy,
        110.9 * sx,
        24.9 * sy,
      )
      ..cubicTo(
        106.3 * sx,
        25.6 * sy,
        104.7 * sx,
        27.2 * sy,
        104 * sx,
        31.8 * sy,
      )
      ..cubicTo(
        103.3 * sx,
        27.2 * sy,
        101.7 * sx,
        25.6 * sy,
        97.1 * sx,
        24.9 * sy,
      )
      ..cubicTo(
        101.7 * sx,
        24.2 * sy,
        103.3 * sx,
        22.6 * sy,
        104 * sx,
        18 * sy,
      )
      ..close();
    canvas.drawPath(
      spark,
      Paint()..color = FaroColors.spark.withValues(alpha: 0.85),
    );

    canvas.drawCircle(
      Offset(92 * sx, 52 * sy),
      4 * math.max(sx, sy),
      Paint()..color = FaroColors.pink.withValues(alpha: 0.38),
    );
    canvas.drawCircle(
      Offset(124 * sx, 40 * sy),
      6 * math.max(sx, sy),
      Paint()..color = FaroColors.mint.withValues(alpha: 0.50),
    );
  }

  @override
  bool shouldRepaint(covariant _EmptyDoodlePainter oldDelegate) => false;
}

class _DetailDoodlePainter extends CustomPainter {
  const _DetailDoodlePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / 96;
    final sy = size.height / 96;

    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = FaroColors.mintDeep.withValues(alpha: 0.70);

    final tower = Path()
      ..moveTo(60 * sx, 42 * sy)
      ..lineTo(73 * sx, 42 * sy)
      ..lineTo(71 * sx, 20 * sy)
      ..lineTo(62 * sx, 20 * sy)
      ..close()
      ..moveTo(60 * sx, 20 * sy)
      ..lineTo(66.5 * sx, 13 * sy)
      ..lineTo(73 * sx, 20 * sy)
      ..moveTo(58 * sx, 20 * sy)
      ..lineTo(75 * sx, 20 * sy)
      ..moveTo(62 * sx, 28 * sy)
      ..lineTo(71 * sx, 28 * sy)
      ..moveTo(62 * sx, 35 * sy)
      ..lineTo(71 * sx, 35 * sy);
    canvas.drawPath(tower, stroke);

    final waves1 = Path()
      ..moveTo(22 * sx, 70 * sy)
      ..cubicTo(30 * sx, 64 * sy, 38 * sx, 64 * sy, 46 * sx, 70 * sy)
      ..cubicTo(54 * sx, 76 * sy, 62 * sx, 76 * sy, 70 * sx, 70 * sy)
      ..cubicTo(78 * sx, 64 * sy, 86 * sx, 64 * sy, 94 * sx, 70 * sy);
    canvas.drawPath(waves1, stroke);

    final waves2 = Path()
      ..moveTo(14 * sx, 80 * sy)
      ..cubicTo(22 * sx, 74 * sy, 30 * sx, 74 * sy, 38 * sx, 80 * sy)
      ..cubicTo(46 * sx, 86 * sy, 54 * sx, 86 * sy, 62 * sx, 80 * sy)
      ..cubicTo(70 * sx, 74 * sy, 78 * sx, 74 * sy, 86 * sx, 80 * sy);
    canvas.drawPath(waves2, stroke);

    final sparkStroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round
      ..color = FaroColors.spark;
    final beam = Path()
      ..moveTo(66 * sx, 9 * sy)
      ..lineTo(66 * sx, 4 * sy)
      ..moveTo(66 * sx, 14 * sy)
      ..lineTo(66 * sx, 15 * sy)
      ..moveTo(58 * sx, 9 * sy)
      ..lineTo(61 * sx, 9 * sy)
      ..moveTo(71 * sx, 9 * sy)
      ..lineTo(74 * sx, 9 * sy);
    canvas.drawPath(beam, sparkStroke);

    final sail = Path()
      ..moveTo(66 * sx, 16 * sy)
      ..lineTo(46 * sx, 10 * sy)
      ..lineTo(46 * sx, 22 * sy)
      ..close();
    canvas.drawPath(
      sail,
      Paint()..color = FaroColors.spark.withValues(alpha: 0.70),
    );
  }

  @override
  bool shouldRepaint(covariant _DetailDoodlePainter oldDelegate) => false;
}
