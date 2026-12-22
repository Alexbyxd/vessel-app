import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show SystemUiOverlayStyle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ming_cute_icons/ming_cute_icons.dart';
import 'package:vessel_app/database/database.dart';
import 'package:vessel_app/shared/ui/app_alert.dart';
import 'package:vessel_app/shared/ui/app_button.dart';
import 'package:vessel_app/shared/ui/app_sheet.dart';
import 'package:vessel_app/shared/ui/app_system_ui.dart';
import 'package:vessel_app/shared/ui/glass_surface.dart';
import 'package:vessel_app/shared/ui/press_scale.dart';
import 'package:vessel_app/shared/ui/shimmer_skeleton.dart';
import 'package:vessel_app/shared/ui/tokens.dart';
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

class ActivityTimelineScreen extends ConsumerStatefulWidget {
  const ActivityTimelineScreen({super.key});

  @override
  ConsumerState<ActivityTimelineScreen> createState() =>
      _ActivityTimelineScreenState();
}

class _ActivityTimelineScreenState extends ConsumerState<ActivityTimelineScreen> {
  late DateTime _selectedDay;
  late DateTime _focusedMonth;

  Map<DateTime, List<Activity>> _byDay = <DateTime, List<Activity>>{};

  final ScrollController _stripScroll = ScrollController();
  static const double _kDayPillWidth = 54.0;

  @override
  void initState() {
    super.initState();
    _selectedDay = _stripTime(DateTime.now());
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

  DateTime _stripTime(DateTime d) => DateTime(d.year, d.month, d.day);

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
      if (!_stripScroll.hasClients) return;
      final idx = days.indexWhere((d) => d == _selectedDay);
      if (idx < 0) return;
      final target = (idx * _kDayPillWidth) -
          (_stripScroll.position.viewportDimension / 2) +
          (_kDayPillWidth / 2);
      final reduceMotion =
          MediaQuery.maybeOf(context)?.disableAnimations ?? false;
      _stripScroll.animateTo(
        target.clamp(0.0, _stripScroll.position.maxScrollExtent),
        duration: reduceMotion
            ? Duration.zero
            : const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    });
  }

  String _formattedHeader() {
    final d = _selectedDay;
    return '${_kDayShort[d.weekday % 7]}, ${d.day} de '
        '${_kMonthFull[d.month - 1]}';
  }

  String _formattedMonth(DateTime m) =>
      '${_kMonthFull[m.month - 1]} ${m.year}';

  String _formatTime(DateTime t) {
    final h = t.hour > 12 ? t.hour - 12 : (t.hour == 0 ? 12 : t.hour);
    final ampm = t.hour >= 12 ? 'PM' : 'AM';
    return '${h.toString().padLeft(2, '0')}:'
        '${t.minute.toString().padLeft(2, '0')} $ampm';
  }

  List<Activity> _activitiesFor(DateTime day) =>
      (_byDay[day] ?? <Activity>[])
        ..sort((a, b) => a.activityTime.compareTo(b.activityTime));

  Map<DateTime, List<Activity>> _buildIndex(List<Activity> all) {
    final map = <DateTime, List<Activity>>{};
    for (final a in all) {
      map.putIfAbsent(_stripTime(a.activityTime), () => <Activity>[]).add(a);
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
    await AppSheet.show<void>(
      context,
      title: 'Elegir día',
      leadingIcon: MingCuteIcons.mgc_calendar_line,
      builder: (sheetContext) => _CustomCalendarModal(
        initialMonth: _focusedMonth,
        initialSelected: _selectedDay,
        byDay: _byDay,
        onDaySelected: (day) {
          setState(() {
            _selectedDay = day;
            _focusedMonth = DateTime(day.year, day.month, 1);
          });
          Navigator.of(sheetContext).pop();
        },
      ),
    );
  }

  static IconData iconFor(String? name) {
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

  @override
  Widget build(BuildContext context) {
    final stateAsync = ref.watch(calendarVmProvider);
    final brightness = Theme.of(context).brightness;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppSystemUi.of(brightness),
      child: Scaffold(
        backgroundColor: AppColors.surface,
        extendBody: true,
        body: stateAsync.when(
          data: (state) {
            _byDay = _buildIndex(state.activities);
            final dayActs = _activitiesFor(_selectedDay);
            return Column(
              children: <Widget>[
                _buildHeader(),
                Expanded(
                  child: dayActs.isEmpty
                      ? _buildEmptyState()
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
          error: (e, _) => Column(
            children: <Widget>[
              _buildHeader(),
              Expanded(child: _buildErrorState(e)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    final monthDays = _daysInMonth();
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;

    return GlassSurface(
      borderRadius: 0,
      padding: EdgeInsets.zero,
      child: SafeArea(
        bottom: false,
        child: Column(
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Align(
                alignment: Alignment.centerLeft,
                child: PressScale(
                  semanticLabel: 'Volver',
                  onTap: () => Navigator.of(context).pop(),
                  scale: 0.96,
                  child: ExcludeSemantics(
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: AppColors.surfaceContainerLowest.withValues(
                          alpha: 0.72,
                        ),
                        borderRadius: BorderRadius.circular(
                          AppRadii.standard.lg,
                        ),
                      ),
                      child: const Center(
                        child: Icon(
                          MingCuteIcons.mgc_arrow_left_line,
                          color: AppColors.onSurface,
                          size: 18,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Agenda Diaria',
              textAlign: TextAlign.center,
              style: AppTypography.headlineMd.copyWith(
                fontSize: 22,
                color: AppColors.onSurface,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              _formattedHeader(),
              textAlign: TextAlign.center,
              style: AppTypography.bodyMd.copyWith(
                fontWeight: FontWeight.w700,
                color: AppColors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  _NavBtn(
                    icon: MingCuteIcons.mgc_arrow_left_line,
                    semanticLabel: 'Mes anterior',
                    onTap: _prevMonth,
                  ),
                  PressScale(
                    semanticLabel: 'Elegir mes y día',
                    onTap: _showCustomCalendar,
                    scale: 0.96,
                    child: ExcludeSemantics(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceContainerLow,
                          borderRadius: BorderRadius.circular(
                            AppRadii.standard.full,
                          ),
                          border: Border.all(
                            color: AppColors.outlineVariant.withValues(
                              alpha: 0.5,
                            ),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            Text(
                              _formattedMonth(_focusedMonth),
                              style: AppTypography.labelSm.copyWith(
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                                color: AppColors.primary,
                              ),
                            ),
                            const SizedBox(width: 6),
                            const Icon(
                              MingCuteIcons.mgc_calendar_line,
                              size: 14,
                              color: AppColors.primary,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  _NavBtn(
                    icon: MingCuteIcons.mgc_arrow_right_line,
                    semanticLabel: 'Mes siguiente',
                    onTap: _nextMonth,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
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
                  final dayActs = _byDay[day] ?? <Activity>[];

                  return GestureDetector(
                    onTap: () {
                      setState(() {
                        _selectedDay = day;
                        _focusedMonth = DateTime(day.year, day.month, 1);
                      });
                      _scrollToDay(monthDays);
                    },
                    child: Semantics(
                      label:
                          '${_kDayFull[day.weekday - 1]} ${day.day} de '
                          '${_kMonthFull[day.month - 1].toLowerCase()}'
                          '${isToday ? ', hoy' : ''}'
                          '${dayActs.isNotEmpty ? ', ${dayActs.length} '
                              '${dayActs.length == 1 ? 'actividad' : 'actividades'}' : ''}',
                      button: true,
                      selected: isSelected,
                      excludeSemantics: true,
                      child: SizedBox(
                        width: _kDayPillWidth,
                        child: AnimatedContainer(
                          duration: reduceMotion
                              ? Duration.zero
                              : AppMotion.standard.state,
                          curve: AppMotion.standard.stateCurve,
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
                                ? AppColors.primary
                                : dayActs.isNotEmpty
                                ? Color(
                                    dayActs.first.color ??
                                        AppColors.primary.toARGB32(),
                                  ).withValues(alpha: 0.10)
                                : null,
                            borderRadius: BorderRadius.circular(
                              AppRadii.standard.full,
                            ),
                            border: isSelected
                                ? Border.all(
                                    color: AppColors.primary,
                                    width: 1.5,
                                  )
                                : isToday
                                ? Border.all(
                                    color: AppColors.primary.withValues(
                                      alpha: 0.5,
                                    ),
                                    width: 1.5,
                                  )
                                : null,
                            boxShadow: isSelected
                                ? <BoxShadow>[
                                    BoxShadow(
                                      color: AppColors.primary.withValues(
                                        alpha: 0.3,
                                      ),
                                      blurRadius: 8,
                                      offset: const Offset(0, 2),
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
                                style: AppTypography.labelSm.copyWith(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  height: 11 / 10,
                                  color: isSelected
                                      ? AppColors.onPrimary.withValues(
                                          alpha: 0.85,
                                        )
                                      : AppColors.onSurfaceVariant,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                '${day.day}',
                                style: AppTypography.labelSm.copyWith(
                                  fontSize: 14,
                                  fontWeight: (isSelected || isToday)
                                      ? FontWeight.w800
                                      : FontWeight.w700,
                                  height: 16 / 14,
                                  color: isSelected
                                      ? AppColors.onPrimary
                                      : AppColors.onSurface,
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

  Widget _buildTimeline(List<Activity> activities) {
    final padding = MediaQuery.paddingOf(context);
    return Stack(
      children: <Widget>[
        Positioned(
          left: 78,
          top: 0,
          bottom: 0,
          child: Container(
            width: 1.5,
            color: AppColors.outlineVariant.withValues(alpha: 0.5),
          ),
        ),
        ListView.builder(
          padding: EdgeInsets.fromLTRB(16, 16, 16, padding.bottom + 100),
          itemCount: activities.length,
          itemBuilder: (_, i) => _StaggeredReveal(
            index: i,
            child: _buildTimelineItem(activities[i]),
          ),
        ),
      ],
    );
  }

  Widget _buildTimelineItem(Activity act) {
    final activityColor = Color(act.color ?? AppColors.primary.toARGB32());
    final location = ActivityLocation.parse(act.location);

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SizedBox(
            width: 56,
            child: Padding(
              padding: const EdgeInsets.only(top: 16),
              child: Text(
                _formatTime(act.activityTime),
                textAlign: TextAlign.right,
                style: AppTypography.labelSm.copyWith(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  height: 14 / 11,
                  color: AppColors.onSurfaceVariant,
                  fontFeatures: const <FontFeature>[
                    FontFeature.tabularFigures(),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => _showActivityDetailDialog(context, act),
              child: Container(
                decoration: BoxDecoration(
                  color: AppColors.surfaceContainerLowest,
                  borderRadius: BorderRadius.circular(AppRadii.standard.xl),
                  border: Border.all(
                    color: AppColors.surfaceContainerLowest.withValues(
                      alpha: 0.9,
                    ),
                  ),
                  boxShadow: <BoxShadow>[
                    AppShadows.standard.specular,
                    ...AppShadows.standard.card,
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadii.standard.xl),
                  child: Stack(
                    children: <Widget>[
                      Positioned(
                        left: 0,
                        top: 0,
                        bottom: 0,
                        width: 5,
                        child: ColoredBox(color: activityColor),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 13, 14, 13),
                        child: Row(
                          children: <Widget>[
                            Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: activityColor.withValues(alpha: 0.18),
                                borderRadius: BorderRadius.circular(
                                  AppRadii.standard.md,
                                ),
                              ),
                              child: Icon(
                                iconFor(act.icon),
                                color: activityColor,
                                size: 20,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: <Widget>[
                                  Row(
                                    children: <Widget>[
                                      Expanded(
                                        child: Text(
                                          act.title,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: AppTypography.labelSm.copyWith(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w800,
                                            color: act.isCompleted
                                                ? AppColors.onSurfaceVariant
                                                : AppColors.onSurface,
                                            decoration: act.isCompleted
                                                ? TextDecoration.lineThrough
                                                : null,
                                            decorationColor:
                                                AppColors.onSurfaceVariant,
                                          ),
                                        ),
                                      ),
                                      if (hasAlarms(act.alarmsJson)) ...<Widget>[
                                        const SizedBox(width: 6),
                                        const Icon(
                                          MingCuteIcons.mgc_alarm_2_line,
                                          size: 14,
                                          color: AppColors.onSurfaceVariant,
                                        ),
                                      ],
                                    ],
                                  ),
                                  if (location.isNotEmpty)
                                    Padding(
                                      padding: const EdgeInsets.only(top: 4),
                                      child: Row(
                                        children: <Widget>[
                                          Icon(
                                            location.hasCoordinates
                                                ? MingCuteIcons
                                                    .mgc_map_pin_fill
                                                : MingCuteIcons
                                                    .mgc_location_line,
                                            size: 12,
                                            color: AppColors.onSurfaceVariant,
                                          ),
                                          const SizedBox(width: 4),
                                          Expanded(
                                            child: Text(
                                              'Lugar: ${location.displayText}',
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: AppTypography.bodyMd
                                                  .copyWith(
                                                    fontSize: 12,
                                                    color: AppColors
                                                        .onSurfaceVariant,
                                                  ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  if (act.isCompleted) ...<Widget>[
                                    const SizedBox(height: 4),
                                    Row(
                                      children: <Widget>[
                                        const Icon(
                                          MingCuteIcons
                                              .mgc_check_circle_line,
                                          size: 12,
                                          color: AppColors.tertiary,
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          'Completada',
                                          style: AppTypography.labelSm.copyWith(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w800,
                                            color: AppColors.tertiary,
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
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showActivityDetailDialog(
    BuildContext context,
    Activity activity,
  ) async {
    final activityColor = Color(activity.color ?? AppColors.primary.toARGB32());
    final location = ActivityLocation.parse(activity.location);

    await AppSheet.show<void>(
      context,
      title: activity.title,
      leadingIcon: iconFor(activity.icon),
      builder: (sheetContext) {
        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: activityColor.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(
                        AppRadii.standard.md,
                      ),
                    ),
                    child: Icon(
                      iconFor(activity.icon),
                      color: activityColor,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          _formatActivityTime(activity.activityTime),
                          style: AppTypography.labelSm.copyWith(
                            color: AppColors.onSurface,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          activity.isCompleted ? 'Completada' : 'Pendiente',
                          style: AppTypography.bodyMd.copyWith(
                            color: activity.isCompleted
                                ? AppColors.tertiary
                                : AppColors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              _buildDetailRow(
                icon: MingCuteIcons.mgc_time_line,
                label: 'Fecha y Hora',
                value: _formatActivityTime(activity.activityTime),
                accentColor: activityColor,
              ),
              if (location.isNotEmpty) ...<Widget>[
                const SizedBox(height: 14),
                _buildDetailRow(
                  icon: location.hasCoordinates
                      ? MingCuteIcons.mgc_map_pin_fill
                      : MingCuteIcons.mgc_location_line,
                  label: 'Ubicación',
                  value: location.displayText,
                  accentColor: activityColor,
                  trailing: location.hasCoordinates
                      ? AppButton(
                          label: 'Ver en mapa',
                          variant: AppButtonVariant.outlined,
                          expand: false,
                          onPressed: () => LocationPickerDialog.show(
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
                const SizedBox(height: 14),
                _buildDetailRow(
                  icon: MingCuteIcons.mgc_align_left_line,
                  label: 'Descripción',
                  value: activity.description!,
                  accentColor: activityColor,
                ),
              ],
              if (hasAlarms(activity.alarmsJson)) ...<Widget>[
                const SizedBox(height: 14),
                _buildDetailRow(
                  icon: MingCuteIcons.mgc_alarm_2_line,
                  label: 'Recordatorios',
                  value: _formatAlarms(activity.alarmsJson!),
                  accentColor: activityColor,
                ),
              ],
              const SizedBox(height: 20),
              AppButton(
                label: 'Cerrar',
                variant: AppButtonVariant.outlined,
                onPressed: () => Navigator.of(sheetContext).pop(),
              ),
            ],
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
      children: <Widget>[
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: accentColor.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(AppRadii.standard.md),
          ),
          child: Icon(icon, size: 16, color: accentColor),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                label,
                style: AppTypography.microLabel.copyWith(
                  fontSize: 10,
                  height: 13 / 10,
                  color: AppColors.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                value,
                style: AppTypography.bodyMd.copyWith(color: AppColors.onSurface),
              ),
            ],
          ),
        ),
        if (trailing != null) ...<Widget>[
          const SizedBox(width: 8),
          trailing,
        ],
      ],
    );
  }

  String _formatActivityTime(DateTime time) {
    final now = DateTime.now();
    final isToday = _stripTime(time) == _stripTime(now);
    final isTomorrow =
        _stripTime(time) == _stripTime(now.add(const Duration(days: 1)));
    final timeStr = _formatTime(time);

    if (isToday) return 'Hoy $timeStr';
    if (isTomorrow) return 'Mañana $timeStr';
    const months = <String>[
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
    return '${time.day} de ${months[time.month - 1]}, $timeStr';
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

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Container(
              width: 84,
              height: 84,
              decoration: const BoxDecoration(
                color: AppColors.primaryFixed,
                shape: BoxShape.circle,
              ),
              child: const Center(
                child: Icon(
                  MingCuteIcons.mgc_sailboat_fill,
                  size: 40,
                  color: AppColors.onPrimaryContainer,
                ),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'Sin actividades este día',
              style: AppTypography.headlineSm.copyWith(
                fontSize: 16,
                color: AppColors.onSurface,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Navegá hacia un nuevo rumbo\nagregando una actividad.',
              textAlign: TextAlign.center,
              style: AppTypography.bodyMd.copyWith(
                color: AppColors.onSurfaceVariant,
                height: 1.4,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLoadingState() {
    final padding = MediaQuery.paddingOf(context);
    return SingleChildScrollView(
      physics: const NeverScrollableScrollPhysics(),
      padding: EdgeInsets.fromLTRB(16, 16, 16, padding.bottom + 100),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          ShimmerSkeleton.box(
            height: 72,
            radius: AppRadii.standard.tile,
            semanticLabel: 'Cargando agenda',
          ),
          const SizedBox(height: 10),
          ShimmerSkeleton.box(
            height: 72,
            radius: AppRadii.standard.tile,
            semanticLabel: 'Cargando agenda',
          ),
          const SizedBox(height: 10),
          ShimmerSkeleton.box(
            height: 72,
            radius: AppRadii.standard.tile,
            semanticLabel: 'Cargando agenda',
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState(Object error) {
    final padding = MediaQuery.paddingOf(context);
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(16, 24, 16, padding.bottom + 100),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          AppAlert(
            tone: AppAlertTone.error,
            message: 'Error al cargar la agenda diaria: $error',
          ),
          const SizedBox(height: 16),
          Align(
            alignment: Alignment.centerLeft,
            child: PressScale(
              semanticLabel: 'Reintentar',
              onTap: () => ref.read(calendarVmProvider.notifier).refresh(),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(AppRadii.standard.lg),
                  boxShadow: AppShadows.standard.card,
                ),
                child: Text(
                  'Reintentar',
                  style: AppTypography.labelSm.copyWith(
                    color: AppColors.onPrimary,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DayDots extends StatelessWidget {
  final List<Activity> activities;
  final bool isSelected;

  const _DayDots({required this.activities, required this.isSelected});

  @override
  Widget build(BuildContext context) {
    if (activities.isEmpty) return const SizedBox.shrink();

    if (activities.length == 1) {
      final color = Color(
        activities.first.color ?? AppColors.primary.toARGB32(),
      );
      return Container(
        width: 12,
        height: 12,
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.onPrimary.withValues(alpha: 0.30)
              : color.withValues(alpha: 0.22),
          shape: BoxShape.circle,
        ),
        child: Icon(
          _ActivityTimelineScreenState.iconFor(activities.first.icon),
          size: 7,
          color: isSelected ? AppColors.onPrimary : color,
        ),
      );
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: activities.take(3).map((a) {
        final color = Color(a.color ?? AppColors.primary.toARGB32());
        return Container(
          width: 5,
          height: 5,
          margin: const EdgeInsets.symmetric(horizontal: 1),
          decoration: BoxDecoration(
            color: isSelected
                ? AppColors.onPrimary.withValues(alpha: 0.85)
                : color,
            shape: BoxShape.circle,
          ),
        );
      }).toList(),
    );
  }
}

class _NavBtn extends StatelessWidget {
  final IconData icon;
  final String semanticLabel;
  final VoidCallback onTap;

  const _NavBtn({
    required this.icon,
    required this.semanticLabel,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return PressScale(
      semanticLabel: semanticLabel,
      onTap: onTap,
      scale: 0.96,
      child: ExcludeSemantics(
        child: Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: AppColors.surfaceContainerLowest.withValues(alpha: 0.84),
            borderRadius: BorderRadius.circular(AppRadii.standard.md),
            border: Border.all(
              color: AppColors.outlineVariant.withValues(alpha: 0.5),
            ),
          ),
          child: Center(
            child: Icon(icon, size: 15, color: AppColors.onSurfaceVariant),
          ),
        ),
      ),
    );
  }
}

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

    return SizedBox(
      height: MediaQuery.sizeOf(context).height * 0.56,
      child: Column(
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: <Widget>[
                _NavBtn(
                  icon: MingCuteIcons.mgc_arrow_left_line,
                  semanticLabel: 'Mes anterior',
                  onTap: _prevMonth,
                ),
                Text(
                  '${_kMonthFull[_month.month - 1]} ${_month.year}',
                  style: AppTypography.headlineSm.copyWith(
                    fontSize: 17,
                    color: AppColors.onSurface,
                  ),
                ),
                _NavBtn(
                  icon: MingCuteIcons.mgc_arrow_right_line,
                  semanticLabel: 'Mes siguiente',
                  onTap: _nextMonth,
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: const <String>[
                'Lun',
                'Mar',
                'Mié',
                'Jue',
                'Vie',
                'Sáb',
                'Dom',
              ].map((d) {
                return Expanded(
                  child: Center(
                    child: Text(
                      d,
                      style: TextStyle(
                        fontFamily: AppTypography.fontFamily,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: AppColors.onSurfaceVariant,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 8),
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
          const SizedBox(height: 12),
        ],
      ),
    );
  }

  Widget _buildCell(DateTime? day, DateTime today) {
    if (day == null) return const SizedBox.shrink();

    final stripped = _strip(day);
    final acts = widget.byDay[stripped] ?? <Activity>[];
    final hasActs = acts.isNotEmpty;
    final isSelected = stripped == _selected;
    final isToday = stripped == today;
    final multiDay = acts.length > 1;

    final actColor = hasActs
        ? Color(acts.first.color ?? AppColors.primary.toARGB32())
        : AppColors.primary;

    return GestureDetector(
      onTap: () {
        setState(() => _selected = stripped);
        widget.onDaySelected(stripped);
      },
      child: AnimatedContainer(
        duration: AppMotion.standard.state,
        curve: AppMotion.standard.stateCurve,
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.primary
              : hasActs
              ? actColor.withValues(alpha: 0.13)
              : null,
          borderRadius: BorderRadius.circular(AppRadii.standard.sm),
          border: isSelected
              ? Border.all(color: AppColors.primary, width: 1.5)
              : isToday
              ? Border.all(color: AppColors.primary, width: 1.5)
              : null,
          boxShadow: isSelected
              ? <BoxShadow>[
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.30),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Stack(
          clipBehavior: Clip.none,
          children: <Widget>[
            if (hasActs)
              Positioned(
                top: 2,
                right: 2,
                child: Icon(
                  MingCuteIcons.mgc_star_fill,
                  size: 7,
                  color: isSelected
                      ? AppColors.onPrimary.withValues(alpha: 0.80)
                      : actColor,
                ),
              ),
            Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  if (hasActs)
                    Container(
                      width: 24,
                      height: 24,
                      decoration: BoxDecoration(
                        color: isSelected
                            ? AppColors.onPrimary.withValues(alpha: 0.22)
                            : actColor.withValues(alpha: 0.22),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: isSelected
                              ? AppColors.onPrimary.withValues(alpha: 0.40)
                              : actColor.withValues(alpha: 0.50),
                          width: 1,
                        ),
                      ),
                      child: Icon(
                        _ActivityTimelineScreenState.iconFor(acts.first.icon),
                        size: 13,
                        color: isSelected ? AppColors.onPrimary : actColor,
                      ),
                    )
                  else
                    const SizedBox(height: 24),
                  const SizedBox(height: 3),
                  Text(
                    '${day.day}',
                    style: AppTypography.labelSm.copyWith(
                      fontSize: 12,
                      fontWeight: (isSelected || isToday)
                          ? FontWeight.w800
                          : FontWeight.w500,
                      color: isSelected
                          ? AppColors.onPrimary
                          : AppColors.onSurface,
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
                                  ? AppColors.onPrimary.withValues(alpha: 0.28)
                                  : actColor,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              '+${acts.length}',
                              style: AppTypography.microLabel.copyWith(
                                fontSize: 8,
                                height: 10 / 8,
                                letterSpacing: 0,
                                color: AppColors.onPrimary,
                              ),
                            ),
                          )
                        : Container(
                            width: 5,
                            height: 5,
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? AppColors.onPrimary.withValues(alpha: 0.80)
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

class _StaggeredReveal extends StatefulWidget {
  const _StaggeredReveal({required this.index, required this.child});

  final int index;
  final Widget child;

  @override
  State<_StaggeredReveal> createState() => _StaggeredRevealState();
}

class _StaggeredRevealState extends State<_StaggeredReveal>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _opacity;
  late final Animation<Offset> _slide;
  bool? _reduceMotion;

  @override
  void initState() {
    super.initState();
    final motion = AppMotion.standard;
    final delay = motion.stagger * widget.index;
    final duration = delay + motion.page;
    _controller = AnimationController(vsync: this, duration: duration);
    final totalMs = duration.inMilliseconds;
    final begin = totalMs == 0 ? 0.0 : delay.inMilliseconds / totalMs;
    final curve = CurvedAnimation(
      parent: _controller,
      curve: Interval(begin.clamp(0.0, 1.0), 1.0, curve: motion.pageCurve),
    );
    _opacity = Tween<double>(begin: 0.92, end: 1.0).animate(curve);
    _slide = Tween<Offset>(
      begin: const Offset(0, 0.05),
      end: Offset.zero,
    ).animate(curve);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (_reduceMotion == reduce) {
      if (!reduce && !_controller.isAnimating && _controller.value == 0) {
        _controller.forward();
      }
      return;
    }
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
    return FadeTransition(
      opacity: _opacity,
      child: SlideTransition(position: _slide, child: widget.child),
    );
  }
}
