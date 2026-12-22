import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show SystemUiOverlayStyle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:ming_cute_icons/ming_cute_icons.dart';
import 'package:vessel_app/database/database.dart';
import 'package:vessel_app/shared/ui/app_alert.dart';
import 'package:vessel_app/shared/ui/app_button.dart';
import 'package:vessel_app/shared/ui/app_sheet.dart';
import 'package:vessel_app/shared/ui/app_snack_bar.dart';
import 'package:vessel_app/shared/ui/app_system_ui.dart';
import 'package:vessel_app/shared/ui/glass_surface.dart';
import 'package:vessel_app/shared/ui/press_scale.dart';
import 'package:vessel_app/shared/ui/shimmer_skeleton.dart';
import 'package:vessel_app/shared/ui/tokens.dart';
import 'package:vessel_app/shared/utils/ming_cute_icons_map.dart';

import '../models/activity_location.dart';
import '../viewmodel/calendar_vm.dart';
import '../widgets/location_picker_dialog.dart';
import 'activity_form_screen.dart';
import 'activity_timeline_screen.dart';

const List<String> _kWeekdaysShort = <String>[
  'Lun',
  'Mar',
  'Mié',
  'Jue',
  'Vie',
  'Sáb',
  'Dom',
];

const List<String> _kWeekdaysFull = <String>[
  'Lunes',
  'Martes',
  'Miércoles',
  'Jueves',
  'Viernes',
  'Sábado',
  'Domingo',
];

const List<String> _kMonthsFull = <String>[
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

const List<String> _kMonthsShort = <String>[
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

DateTime _dateOnly(DateTime date) => DateTime(date.year, date.month, date.day);

bool _sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

String _formatDateEyebrow(DateTime date) {
  final weekday = _kWeekdaysFull[date.weekday - 1].toUpperCase();
  final month = _kMonthsFull[date.month - 1].toUpperCase();
  return '$weekday · ${date.day} DE $month';
}

String _greetingFor(int hour) {
  if (hour < 12) return 'Buen día';
  if (hour < 18) return 'Buenas tardes';
  return 'Buenas noches';
}

int _isoWeekNumber(DateTime date) {
  final d = DateTime.utc(date.year, date.month, date.day);
  final thursday = d.add(Duration(days: 4 - d.weekday));
  final firstThursday = DateTime.utc(thursday.year, 1, 1);
  final firstThursdayAdjusted = firstThursday.add(
    Duration(days: (4 - firstThursday.weekday) % 7),
  );
  return thursday.difference(firstThursdayAdjusted).inDays ~/ 7 + 1;
}

String _formatHour24(DateTime time) =>
    '${time.hour.toString().padLeft(2, '0')}:'
    '${time.minute.toString().padLeft(2, '0')}';

IconData _activityIconFor(String? iconName) {
  if (iconName != null) {
    final mapped = mingCuteIconsMap[iconName];
    if (mapped != null) return mapped;
  }
  switch (iconName) {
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

class CalendarScreen extends ConsumerStatefulWidget {
  const CalendarScreen({super.key});

  @override
  ConsumerState<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends ConsumerState<CalendarScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (!mounted) return;
      ref.read(calendarVmProvider.notifier).refresh();
      // Re-program pending alarms lost to a reboot or a killed process.
      ref.read(calendarVmProvider.notifier).rescheduleOnStartup();
    });
  }

  Future<bool?> _pushLocalForm(Activity? activity) {
    return Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => ActivityFormScreen(activity: activity),
        fullscreenDialog: true,
      ),
    );
  }

  Future<void> _openActivityForm({Activity? activity}) async {
    bool? result;
    if (activity == null) {
      final router = GoRouter.maybeOf(context);
      if (router != null) {
        try {
          result = await router.push<bool>('/calendar/new');
        } catch (_) {
          result = await _pushLocalForm(null);
        }
      } else {
        result = await _pushLocalForm(null);
      }
    } else {
      result = await _pushLocalForm(activity);
    }
    if (result == true && mounted) {
      ref.read(calendarVmProvider.notifier).refresh();
    }
  }

  Future<void> _pickDate(DateTime current) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: current,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked == null || !mounted) return;
    final vm = ref.read(calendarVmProvider.notifier);
    vm.selectDay(picked);
    final focused = ref.read(calendarVmProvider).value?.focusedMonth;
    if (focused == null ||
        focused.year != picked.year ||
        focused.month != picked.month) {
      vm.changeMonth(DateTime(picked.year, picked.month, 1));
    }
  }

  void _openTimeline() {
    Navigator.of(context, rootNavigator: true).push(
      MaterialPageRoute<void>(
        builder: (_) => const ActivityTimelineScreen(),
      ),
    );
  }

  void _openSettings() {
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      router.push('/settings');
    }
  }

  Future<void> _toggleActivity(Activity activity) async {
    final ok = await ref
        .read(calendarVmProvider.notifier)
        .toggleActivityCompletion(activity.id, activity.isCompleted);
    if (!mounted || ok) return;
    final vmError = ref.read(calendarVmProvider).value?.errorMessage;
    AppSnackBar.show(
      context,
      message: vmError ?? 'Ocurrió un error al actualizar.',
      tone: AppAlertTone.error,
    );
  }

  Future<bool> _confirmDelete(Activity activity) async {
    final result = await showDialog<bool>(
      context: context,
      barrierColor: AppColors.onSurface.withValues(alpha: 0.35),
      builder: (dialogContext) {
        return Dialog(
          backgroundColor: AppColors.surfaceContainerLowest.withValues(
            alpha: 0,
          ),
          insetPadding: const EdgeInsets.symmetric(horizontal: 24),
          child: Container(
            constraints: const BoxConstraints(maxWidth: 420),
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppColors.surfaceContainerLowest,
              borderRadius: BorderRadius.circular(AppRadii.standard.xl),
              border: Border.all(
                color: AppColors.outlineVariant.withValues(alpha: 0.5),
              ),
              boxShadow: AppShadows.standard.card,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Text(
                  '¿Eliminar actividad?',
                  style: AppTypography.headlineSm.copyWith(
                    color: AppColors.onSurface,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '¿Estás seguro de que querés eliminar esta actividad?',
                  style: AppTypography.bodyMd.copyWith(
                    color: AppColors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: AppButton(
                        label: 'Cancelar',
                        variant: AppButtonVariant.outlined,
                        onPressed: () =>
                            Navigator.of(dialogContext).pop(false),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: AppButton(
                        label: 'Eliminar',
                        variant: AppButtonVariant.danger,
                        onPressed: () => Navigator.of(dialogContext).pop(true),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
    return result ?? false;
  }

  Future<void> _deleteActivity(Activity activity) async {
    final ok = await ref.read(calendarVmProvider.notifier).deleteActivity(
      activity.id,
    );
    if (!mounted) return;
    if (ok) {
      AppSnackBar.show(
        context,
        message: 'Actividad eliminada.',
        tone: AppAlertTone.success,
      );
    } else {
      final vmError = ref.read(calendarVmProvider).value?.errorMessage;
      AppSnackBar.show(
        context,
        message: vmError ?? 'Ocurrió un error al eliminar.',
        tone: AppAlertTone.error,
      );
    }
  }

  Future<void> _confirmAndDelete(Activity activity) async {
    final confirmed = await _confirmDelete(activity);
    if (!confirmed || !mounted) return;
    await _deleteActivity(activity);
  }

  @override
  Widget build(BuildContext context) {
    final stateAsync = ref.watch(calendarVmProvider);
    final padding = MediaQuery.paddingOf(context);
    final brightness = Theme.of(context).brightness;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppSystemUi.of(brightness),
      child: Scaffold(
        backgroundColor: AppColors.surface,
        extendBody: true,
        body: Stack(
          children: <Widget>[
            const Positioned.fill(
              child: IgnorePointer(
                child: CustomPaint(painter: _AgendaBackdropPainter()),
              ),
            ),
            Positioned.fill(
              child: stateAsync.when(
                data: (state) => _buildData(context, state),
                loading: () => _buildLoading(context),
                error: (error, stackTrace) => _buildError(context, error),
              ),
            ),
            Positioned(
              right: 16,
              bottom: padding.bottom + 16 + 74,
              child: _buildFab(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildData(BuildContext context, CalendarState state) {
    final padding = MediaQuery.paddingOf(context);
    final selectedDay = _dateOnly(state.selectedDay);
    final focusedMonth = DateTime(
      state.focusedMonth.year,
      state.focusedMonth.month,
      1,
    );
    final dayActivities = state.activities
        .where((activity) => _sameDay(activity.activityTime, selectedDay))
        .toList()
      ..sort((a, b) => a.activityTime.compareTo(b.activityTime));
    final total = dayActivities.length;
    final completed = dayActivities.where((a) => a.isCompleted).length;
    final percent = total == 0 ? 0 : ((completed / total) * 100).round();
    final userName =
        (state.userProfile?.fullName.trim().isNotEmpty ?? false)
        ? state.userProfile!.fullName.trim()
        : 'Capitán';

    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: EdgeInsets.fromLTRB(
        16,
        padding.top + 16,
        16,
        padding.bottom + 16 + 74 + 56 + 16,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          _StaggeredReveal(
            index: 0,
            child: _Masthead(
              userName: userName,
              onSettings: _openSettings,
              onPickDate: () => _pickDate(selectedDay),
            ),
          ),
          const SizedBox(height: 10),
          _StaggeredReveal(
            index: 1,
            child: _WeekCard(
              selectedDay: selectedDay,
              focusedMonth: focusedMonth,
              activities: state.activities,
              onPrevMonth: () => _changeMonth(state, -1),
              onNextMonth: () => _changeMonth(state, 1),
              onSelectDay: (day) => _selectDay(state, day),
            ),
          ),
          const SizedBox(height: 10),
          _StaggeredReveal(
            index: 2,
            child: _ProgressCard(
              completed: completed,
              total: total,
              percent: percent,
            ),
          ),
          const SizedBox(height: 10),
          _StaggeredReveal(
            index: 3,
            child: _ActivitiesHeader(
              count: total,
              onTimeline: _openTimeline,
            ),
          ),
          const SizedBox(height: 8),
          if (dayActivities.isEmpty)
            _StaggeredReveal(
              index: 4,
              child: _EmptyAgenda(
                onAdd: () => _openActivityForm(),
              ),
            )
          else
            for (int index = 0; index < dayActivities.length; index++) ...<Widget>[
              _StaggeredReveal(
                index: 4 + index,
                child: _ActivityRow(
                  activity: dayActivities[index],
                  onTap: () =>
                      _showActivityDetail(context, dayActivities[index]),
                  onLongPress: () => _confirmAndDelete(dayActivities[index]),
                  onToggle: () => _toggleActivity(dayActivities[index]),
                  confirmDismiss: () async {
                    final confirmed = await _confirmDelete(dayActivities[index]);
                    if (!confirmed || !mounted) return false;
                    await _deleteActivity(dayActivities[index]);
                    return false;
                  },
                ),
              ),
              if (index != dayActivities.length - 1)
                const SizedBox(height: 7),
            ],
        ],
      ),
    );
  }

  void _selectDay(CalendarState state, DateTime day) {
    final clean = _dateOnly(day);
    final vm = ref.read(calendarVmProvider.notifier);
    vm.selectDay(clean);
    if (clean.year != state.focusedMonth.year ||
        clean.month != state.focusedMonth.month) {
      vm.changeMonth(DateTime(clean.year, clean.month, 1));
    }
  }

  void _changeMonth(CalendarState state, int delta) {
    final focused = state.focusedMonth;
    final next = DateTime(focused.year, focused.month + delta, 1);
    final vm = ref.read(calendarVmProvider.notifier);
    vm.changeMonth(next);
    vm.selectDay(next);
  }

  Widget _buildLoading(BuildContext context) {
    final padding = MediaQuery.paddingOf(context);
    return SingleChildScrollView(
      physics: const NeverScrollableScrollPhysics(),
      padding: EdgeInsets.fromLTRB(
        16,
        padding.top + 16,
        16,
        padding.bottom + 160,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          ShimmerSkeleton.box(
            height: 128,
            radius: AppRadii.standard.card,
            semanticLabel: 'Cargando encabezado de agenda',
          ),
          const SizedBox(height: 10),
          ShimmerSkeleton.box(
            height: 118,
            radius: AppRadii.standard.tile,
            semanticLabel: 'Cargando semana',
          ),
          const SizedBox(height: 10),
          ShimmerSkeleton.box(
            height: 132,
            radius: AppRadii.standard.tile,
            semanticLabel: 'Cargando progreso de hoy',
          ),
          const SizedBox(height: 10),
          ShimmerSkeleton.box(
            height: 58,
            radius: AppRadii.standard.tile,
            semanticLabel: 'Cargando actividades',
          ),
          const SizedBox(height: 7),
          ShimmerSkeleton.box(
            height: 58,
            radius: AppRadii.standard.tile,
            semanticLabel: 'Cargando actividades',
          ),
        ],
      ),
    );
  }

  Widget _buildError(BuildContext context, Object error) {
    final padding = MediaQuery.paddingOf(context);
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        16,
        padding.top + 16,
        16,
        padding.bottom + 160,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          const SizedBox(height: 80),
          AppAlert(
            tone: AppAlertTone.error,
            message: 'Error al cargar la agenda: $error',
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

  Widget _buildFab() {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadii.standard.full),
        boxShadow: AppShadows.standard.dock,
      ),
      child: PressScale(
        semanticLabel: 'Nueva actividad',
        onTap: () => _openActivityForm(),
        scale: 0.96,
        child: ExcludeSemantics(
          child: GlassSurface(
            borderRadius: AppRadii.standard.full,
            height: 56,
            padding: const EdgeInsets.fromLTRB(4, 4, 16, 4),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    shape: BoxShape.circle,
                    boxShadow: <BoxShadow>[
                      BoxShadow(
                        color: AppColors.primary.withValues(alpha: 0.45),
                        offset: const Offset(0, 10),
                        blurRadius: 18,
                        spreadRadius: -10,
                      ),
                    ],
                  ),
                  child: const Center(
                    child: Icon(
                      MingCuteIcons.mgc_add_line,
                      size: 22,
                      color: AppColors.onPrimary,
                    ),
                  ),
                ),
                const SizedBox(width: 9),
                Text(
                  'Nueva actividad',
                  style: AppTypography.labelSm.copyWith(
                    fontSize: 13,
                    height: 16 / 13,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.01 * 13,
                    color: AppColors.onPrimaryContainer,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _showActivityDetail(
    BuildContext context,
    Activity activity,
  ) async {
    final activityColor = Color(
      activity.color ?? AppColors.primary.toARGB32(),
    );
    final location = ActivityLocation.parse(activity.location);

    await AppSheet.show<void>(
      context,
      title: activity.title,
      leadingIcon: _activityIconFor(activity.icon),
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
                      borderRadius: BorderRadius.circular(AppRadii.standard.md),
                    ),
                    child: Icon(
                      _activityIconFor(activity.icon),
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
              _DetailRow(
                icon: MingCuteIcons.mgc_time_line,
                label: 'Fecha y Hora',
                value: _formatActivityTime(activity.activityTime),
                accentColor: activityColor,
              ),
              if (location.isNotEmpty) ...<Widget>[
                const SizedBox(height: 14),
                _DetailRow(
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
                _DetailRow(
                  icon: MingCuteIcons.mgc_align_left_line,
                  label: 'Descripción',
                  value: activity.description!,
                  accentColor: activityColor,
                ),
              ],
              if (hasAlarms(activity.alarmsJson)) ...<Widget>[
                const SizedBox(height: 14),
                _DetailRow(
                  icon: MingCuteIcons.mgc_alarm_2_line,
                  label: 'Recordatorios',
                  value: _formatAlarms(activity.alarmsJson!),
                  accentColor: activityColor,
                ),
              ],
              const SizedBox(height: 20),
              Row(
                children: <Widget>[
                  Expanded(
                    child: AppButton(
                      label: 'Editar',
                      variant: AppButtonVariant.outlined,
                      icon: MingCuteIcons.mgc_edit_line,
                      onPressed: () {
                        Navigator.of(sheetContext).pop();
                        _openActivityForm(activity: activity);
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: AppButton(
                      label: 'Cerrar',
                      onPressed: () => Navigator.of(sheetContext).pop(),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              AppButton(
                label: 'Eliminar actividad',
                variant: AppButtonVariant.danger,
                icon: MingCuteIcons.mgc_delete_2_line,
                onPressed: () {
                  Navigator.of(sheetContext).pop();
                  _confirmAndDelete(activity);
                },
              ),
            ],
          ),
        );
      },
    );
  }

  String _formatActivityTime(DateTime time) {
    final now = DateTime.now();
    final isToday = _sameDay(time, now);
    final tomorrow = DateTime(now.year, now.month, now.day + 1);
    final isTomorrow = _sameDay(time, tomorrow);
    final timeStr = _formatHour24(time);
    if (isToday) return 'Hoy $timeStr';
    if (isTomorrow) return 'Mañana $timeStr';
    return '${time.day} de ${_kMonthsShort[time.month - 1]}, $timeStr';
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
}

// -----------------------------------------------------------------------------
// Masthead
// -----------------------------------------------------------------------------

class _Masthead extends StatelessWidget {
  const _Masthead({
    required this.userName,
    required this.onSettings,
    required this.onPickDate,
  });

  final String userName;
  final VoidCallback onSettings;
  final VoidCallback onPickDate;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final eyebrow = _formatDateEyebrow(now);
    final greeting = '${_greetingFor(now.hour)}, $userName';

    return Semantics(
      header: true,
      container: true,
      explicitChildNodes: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppRadii.standard.card),
          gradient: const LinearGradient(
            begin: Alignment(-0.6, -1),
            end: Alignment(0.6, 1),
            colors: <Color>[
              AppColors.primaryFixed,
              AppColors.secondaryContainer,
            ],
          ),
          border: Border.all(
            color: AppColors.surfaceContainerLowest.withValues(alpha: 0.88),
          ),
          boxShadow: <BoxShadow>[
            AppShadows.standard.specular,
            ...AppShadows.standard.card,
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(AppRadii.standard.card),
          child: Stack(
            children: <Widget>[
              const Positioned(
                right: -8,
                bottom: -18,
                width: 190,
                height: 110,
                child: IgnorePointer(
                  child: CustomPaint(painter: _WeekStripMarkPainter()),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 11, 14, 12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    const _AvatarBadge(),
                    const SizedBox(width: 11),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            eyebrow,
                            key: const ValueKey('agenda_date_eyebrow'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.microLabel.copyWith(
                              fontSize: 10,
                              height: 12.5 / 10,
                              color: AppColors.onPrimaryContainer,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Agenda',
                            style: TextStyle(
                              fontFamily: AppTypography.fontFamily,
                              fontSize: 30,
                              fontWeight: FontWeight.w800,
                              height: 1,
                              letterSpacing: -0.03 * 30,
                              color: AppColors.onSurface,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            greeting,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.labelSm.copyWith(
                              fontSize: 11.5,
                              height: 14 / 11.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 1),
                          Text(
                            'Organizá tu día de manera consciente.',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.bodyMd.copyWith(
                              fontSize: 13,
                              height: 18 / 13,
                              color: AppColors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Column(
                      children: <Widget>[
                        _MastheadAction(
                          key: const ValueKey('agenda_date_picker_button'),
                          label: 'Elegir fecha',
                          icon: MingCuteIcons.mgc_calendar_line,
                          onTap: onPickDate,
                        ),
                        const SizedBox(height: 8),
                        _MastheadAction(
                          key: const ValueKey('agenda_settings_button'),
                          label: 'Ajustes',
                          icon: MingCuteIcons.mgc_settings_3_line,
                          onTap: onSettings,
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
    );
  }
}

class _AvatarBadge extends StatelessWidget {
  const _AvatarBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[AppColors.primaryFixedDim, AppColors.primaryFixed],
          stops: <double>[0, 0.76],
        ),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.2),
            blurRadius: 1,
            spreadRadius: 3,
          ),
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.35),
            offset: const Offset(0, 10),
            blurRadius: 20,
            spreadRadius: -14,
          ),
        ],
      ),
      child: const Center(
        child: Icon(
          MingCuteIcons.mgc_calendar_line,
          size: 25,
          color: AppColors.onPrimaryFixed,
        ),
      ),
    );
  }
}

class _MastheadAction extends StatelessWidget {
  const _MastheadAction({
    super.key,
    required this.label,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return PressScale(
      semanticLabel: label,
      onTap: onTap,
      scale: 0.96,
      child: ExcludeSemantics(
        child: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: AppColors.surfaceContainerLowest,
            borderRadius: BorderRadius.circular(AppRadii.standard.lg),
            border: Border.all(
              color: AppColors.surfaceContainerLowest.withValues(alpha: 0.9),
            ),
            boxShadow: AppShadows.standard.card,
          ),
          child: Center(
            child: Icon(icon, size: 20, color: AppColors.onSurface),
          ),
        ),
      ),
    );
  }
}

class _WeekStripMarkPainter extends CustomPainter {
  const _WeekStripMarkPainter();

  @override
  void paint(Canvas canvas, Size size) {
    const cells = 7;
    final cellWidth = size.width * 0.095;
    final cellHeight = size.height * 0.25;
    final gap = (size.width - cellWidth * cells) / (cells - 1);
    final top = size.height * 0.34;

    for (int index = 0; index < cells; index++) {
      final left = index * (cellWidth + gap);
      final rect = RRect.fromRectAndRadius(
        Rect.fromLTWH(left, top, cellWidth, cellHeight),
        Radius.circular(cellWidth / 2),
      );
      final isLast = index == cells - 1;
      final fill = Paint()
        ..style = PaintingStyle.fill
        ..color = isLast
            ? AppColors.primary.withValues(alpha: 0.14)
            : AppColors.secondary.withValues(alpha: 0.10);
      final stroke = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..color = isLast
            ? AppColors.primary.withValues(alpha: 0.24)
            : AppColors.secondary.withValues(alpha: 0.18);
      canvas.drawRRect(rect, fill);
      canvas.drawRRect(rect, stroke);
      canvas.drawCircle(
        rect.center,
        isLast ? 2.6 : 2.2,
        Paint()
          ..color = isLast
              ? AppColors.primary.withValues(alpha: 0.30)
              : AppColors.outlineVariant.withValues(alpha: 0.85),
      );
    }

    final baselineY = top + cellHeight + size.height * 0.12;
    canvas.drawLine(
      Offset(0, baselineY),
      Offset(size.width, baselineY),
      Paint()
        ..color = AppColors.outlineVariant.withValues(alpha: 0.7)
        ..strokeWidth = 1.2
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant _WeekStripMarkPainter oldDelegate) => false;
}

// -----------------------------------------------------------------------------
// Week card
// -----------------------------------------------------------------------------

class _WeekCard extends StatelessWidget {
  const _WeekCard({
    required this.selectedDay,
    required this.focusedMonth,
    required this.activities,
    required this.onPrevMonth,
    required this.onNextMonth,
    required this.onSelectDay,
  });

  final DateTime selectedDay;
  final DateTime focusedMonth;
  final List<Activity> activities;
  final VoidCallback onPrevMonth;
  final VoidCallback onNextMonth;
  final ValueChanged<DateTime> onSelectDay;

  @override
  Widget build(BuildContext context) {
    final monday = selectedDay.subtract(
      Duration(days: selectedDay.weekday - 1),
    );
    final weekDays = List<DateTime>.generate(
      7,
      (index) => DateTime(monday.year, monday.month, monday.day + index),
    );
    final today = _dateOnly(DateTime.now());
    final weekNumber = _isoWeekNumber(selectedDay);
    final monthLabel = '${_kMonthsFull[focusedMonth.month - 1]} '
        '${focusedMonth.year}';

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 11, 12, 12),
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              Text(
                monthLabel,
                style: AppTypography.headlineSm.copyWith(
                  fontSize: 17,
                  height: 20 / 17,
                  color: AppColors.onSurface,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                height: 20,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(AppRadii.standard.full),
                ),
                child: Center(
                  child: Text(
                    'SEMANA $weekNumber',
                    style: AppTypography.microLabel.copyWith(
                      fontSize: 9,
                      height: 12 / 9,
                      letterSpacing: 0.1 * 9,
                      color: AppColors.onPrimaryContainer,
                    ),
                  ),
                ),
              ),
              const Spacer(),
              _MonthNavButton(
                key: const ValueKey('week_prev_month'),
                label: 'Mes anterior',
                icon: MingCuteIcons.mgc_arrow_left_line,
                onTap: onPrevMonth,
              ),
              const SizedBox(width: 4),
              _MonthNavButton(
                key: const ValueKey('week_next_month'),
                label: 'Mes siguiente',
                icon: MingCuteIcons.mgc_arrow_right_line,
                onTap: onNextMonth,
              ),
            ],
          ),
          const SizedBox(height: 7),
          Row(
            children: <Widget>[
              for (final day in weekDays)
                Expanded(
                  child: _WeekDayButton(
                    day: day,
                    isSelected: _sameDay(day, selectedDay),
                    isToday: _sameDay(day, today),
                    dayActivities: activities
                        .where((activity) =>
                            _sameDay(activity.activityTime, day))
                        .toList(),
                    onTap: () => onSelectDay(day),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MonthNavButton extends StatelessWidget {
  const _MonthNavButton({
    super.key,
    required this.label,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return PressScale(
      semanticLabel: label,
      onTap: onTap,
      scale: 0.96,
      child: ExcludeSemantics(
        child: Container(
          width: 30,
          height: 30,
          decoration: BoxDecoration(
            color: AppColors.surfaceContainerLow,
            borderRadius: BorderRadius.circular(11),
            border: Border.all(
              color: AppColors.outlineVariant.withValues(alpha: 0.6),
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

class _WeekDayButton extends StatelessWidget {
  const _WeekDayButton({
    required this.day,
    required this.isSelected,
    required this.isToday,
    required this.dayActivities,
    required this.onTap,
  });

  final DateTime day;
  final bool isSelected;
  final bool isToday;
  final List<Activity> dayActivities;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final hasActivities = dayActivities.isNotEmpty;
    final label =
        '${_kWeekdaysFull[day.weekday - 1]} ${day.day} de '
        '${_kMonthsFull[day.month - 1].toLowerCase()}'
        '${isToday ? ', hoy' : ''}'
        '${hasActivities ? ', ${dayActivities.length} '
            '${dayActivities.length == 1 ? 'actividad' : 'actividades'}' : ''}';
    final dotColor = hasActivities
        ? Color(dayActivities.first.color ?? AppColors.primary.toARGB32())
        : AppColors.primary;

    return Semantics(
      key: ValueKey('week_day_${day.year}_${day.month}_${day.day}'),
      label: label,
      button: true,
      selected: isSelected,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          key: ValueKey(
            'week_day_box_${day.year}_${day.month}_${day.day}',
          ),
          height: 52,
          margin: const EdgeInsets.symmetric(horizontal: 1.5),
          decoration: BoxDecoration(
            color: isSelected ? AppColors.primary : null,
            borderRadius: BorderRadius.circular(15),
            boxShadow: isSelected
                ? <BoxShadow>[
                    BoxShadow(
                      color: AppColors.primary.withValues(alpha: 0.45),
                      offset: const Offset(0, 12),
                      blurRadius: 20,
                      spreadRadius: -14,
                    ),
                  ]
                : null,
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              Text(
                _kWeekdaysShort[day.weekday - 1],
                style: AppTypography.microLabel.copyWith(
                  fontSize: 9,
                  height: 11 / 9,
                  letterSpacing: 0.08 * 9,
                  fontWeight: FontWeight.w800,
                  color: isSelected
                      ? AppColors.onPrimary.withValues(alpha: 0.9)
                      : AppColors.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '${day.day}',
                style: AppTypography.labelSm.copyWith(
                  fontSize: 14.5,
                  height: 16 / 14.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.02 * 14.5,
                  color: isSelected ? AppColors.onPrimary : AppColors.onSurface,
                ),
              ),
              const SizedBox(height: 2),
              SizedBox(
                height: 5,
                child: hasActivities
                    ? DecoratedBox(
                        decoration: BoxDecoration(
                          color: isSelected ? AppColors.onPrimary : dotColor,
                          shape: BoxShape.circle,
                        ),
                        child: const SizedBox(width: 4, height: 4),
                      )
                    : const SizedBox.shrink(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// Progress card
// -----------------------------------------------------------------------------

class _ProgressCard extends StatelessWidget {
  const _ProgressCard({
    required this.completed,
    required this.total,
    required this.percent,
  });

  final int completed;
  final int total;
  final int percent;

  @override
  Widget build(BuildContext context) {
    final pending = total - completed;

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadii.standard.tile),
        gradient: const LinearGradient(
          begin: Alignment(-0.7, -1),
          end: Alignment(0.7, 1),
          colors: <Color>[
            AppColors.primaryFixed,
            AppColors.primaryFixedDim,
            AppColors.secondaryContainer,
          ],
          stops: <double>[0, 0.52, 1],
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
        borderRadius: BorderRadius.circular(AppRadii.standard.tile),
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
                        AppColors.surfaceContainerLowest.withValues(alpha: 0.85),
                        AppColors.surfaceContainerLowest.withValues(alpha: 0),
                      ],
                      stops: const <double>[0, 0.72],
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 11, 16, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          'Progreso de Hoy',
                          style: AppTypography.microLabel.copyWith(
                            fontSize: 10,
                            height: 13 / 10,
                            color: AppColors.onPrimaryContainer,
                          ),
                        ),
                      ),
                      Container(
                        height: 25,
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          borderRadius: BorderRadius.circular(
                            AppRadii.standard.full,
                          ),
                          boxShadow: <BoxShadow>[
                            BoxShadow(
                              color: AppColors.primary.withValues(alpha: 0.45),
                              offset: const Offset(0, 8),
                              blurRadius: 16,
                              spreadRadius: -8,
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            const Icon(
                              MingCuteIcons.mgc_check_line,
                              size: 12,
                              color: AppColors.onPrimary,
                            ),
                            const SizedBox(width: 5),
                            Text(
                              '$completed de $total logradas',
                              style: AppTypography.labelSm.copyWith(
                                fontSize: 10,
                                height: 13 / 10,
                                fontWeight: FontWeight.w800,
                                color: AppColors.onPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: <Widget>[
                      Expanded(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.baseline,
                          textBaseline: TextBaseline.alphabetic,
                          children: <Widget>[
                            Text(
                              '$percent%',
                              key: const ValueKey('progress_percent'),
                              style: AppTypography.displayScore.copyWith(
                                fontSize: 44,
                                height: 1,
                                color: AppColors.onPrimaryFixed,
                                fontFeatures: const <FontFeature>[
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                            const SizedBox(width: 7),
                            Text(
                              'completado',
                              style: AppTypography.labelSm.copyWith(
                                fontSize: 12,
                                height: 15 / 12,
                                fontWeight: FontWeight.w800,
                                color: AppColors.onPrimaryContainer,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: <Widget>[
                          _ProgressPill(
                            icon: MingCuteIcons.mgc_compass_line,
                            label: 'Paz Mental · 78%',
                          ),
                          const SizedBox(height: 4),
                          _ProgressPill(
                            label: '$pending pendientes · $total hoy',
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 7),
                  Semantics(
                    label:
                        'Progreso de Hoy: $percent por ciento completado',
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(
                        AppRadii.standard.full,
                      ),
                      child: LinearProgressIndicator(
                        key: const ValueKey('agenda_progress_bar'),
                        value: percent / 100,
                        minHeight: 8,
                        color: AppColors.primary,
                        backgroundColor: AppColors.surfaceContainerHighest,
                      ),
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

class _ProgressPill extends StatelessWidget {
  const _ProgressPill({required this.label, this.icon});

  final String label;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 21,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(AppRadii.standard.full),
        border: Border.all(
          color: AppColors.surfaceContainerLowest.withValues(alpha: 0.9),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (icon != null) ...<Widget>[
            Icon(icon, size: 11, color: AppColors.onPrimaryContainer),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: AppTypography.labelSm.copyWith(
              fontSize: 9.5,
              height: 12 / 9.5,
              fontWeight: FontWeight.w800,
              color: AppColors.onPrimaryContainer,
            ),
          ),
        ],
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// Activities
// -----------------------------------------------------------------------------

class _ActivitiesHeader extends StatelessWidget {
  const _ActivitiesHeader({required this.count, required this.onTimeline});

  final int count;
  final VoidCallback onTimeline;

  @override
  Widget build(BuildContext context) {
    final countLabel = '$count ${count == 1 ? 'ACTIVIDAD' : 'ACTIVIDADES'}';
    return Row(
      children: <Widget>[
        Expanded(
          child: Text(
            'Actividades de Hoy',
            style: AppTypography.headlineSm.copyWith(
              fontSize: 18,
              height: 22 / 18,
              color: AppColors.onSurface,
            ),
          ),
        ),
        Container(
          height: 22,
          padding: const EdgeInsets.symmetric(horizontal: 9),
          decoration: BoxDecoration(
            color: AppColors.primary.withValues(alpha: 0.10),
            borderRadius: BorderRadius.circular(AppRadii.standard.full),
          ),
          child: Center(
            child: Text(
              countLabel,
              style: AppTypography.microLabel.copyWith(
                fontSize: 9.5,
                height: 12 / 9.5,
                letterSpacing: 0.1 * 9.5,
                color: AppColors.onPrimaryContainer,
              ),
            ),
          ),
        ),
        const SizedBox(width: 6),
        PressScale(
          key: const ValueKey('agenda_timeline_button'),
          semanticLabel: 'Ver agenda diaria',
          onTap: onTimeline,
          scale: 0.96,
          child: ExcludeSemantics(
            child: Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: AppColors.surfaceContainerLow,
                borderRadius: BorderRadius.circular(11),
                border: Border.all(
                  color: AppColors.outlineVariant.withValues(alpha: 0.5),
                ),
              ),
              child: const Center(
                child: Icon(
                  MingCuteIcons.mgc_calendar_time_add_line,
                  size: 16,
                  color: AppColors.onSurfaceVariant,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _ActivityRow extends StatelessWidget {
  const _ActivityRow({
    required this.activity,
    required this.onTap,
    required this.onLongPress,
    required this.onToggle,
    required this.confirmDismiss,
  });

  final Activity activity;
  final VoidCallback onTap;
  final VoidCallback onLongPress;
  final VoidCallback onToggle;
  final Future<bool> Function() confirmDismiss;

  @override
  Widget build(BuildContext context) {
    final activityColor = Color(
      activity.color ?? AppColors.primary.toARGB32(),
    );
    final location = ActivityLocation.parse(activity.location);
    final hour = _formatHour24(activity.activityTime);

    return Dismissible(
      key: ValueKey('activity_dismissible_${activity.id}'),
      direction: DismissDirection.endToStart,
      confirmDismiss: (_) => confirmDismiss(),
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        decoration: BoxDecoration(
          color: AppColors.errorContainer,
          borderRadius: BorderRadius.circular(20),
        ),
        child: const Icon(
          MingCuteIcons.mgc_delete_2_line,
          color: AppColors.onErrorContainer,
        ),
      ),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        onLongPress: onLongPress,
        child: Container(
          key: ValueKey('activity_row_${activity.id}'),
          decoration: BoxDecoration(
            color: AppColors.surfaceContainerLowest,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: AppColors.surfaceContainerLowest.withValues(alpha: 0.9),
            ),
            boxShadow: <BoxShadow>[
              AppShadows.standard.specular,
              ...AppShadows.standard.card,
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(20),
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
                  padding: const EdgeInsets.fromLTRB(14, 11, 10, 11),
                  child: Row(
                    children: <Widget>[
                      SizedBox(
                        width: 40,
                        child: Text(
                          hour,
                          style: AppTypography.labelSm.copyWith(
                            fontSize: 12,
                            height: 15 / 12,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.02 * 12,
                            color: AppColors.onSurface,
                            fontFeatures: const <FontFeature>[
                              FontFeature.tabularFigures(),
                            ],
                          ),
                        ),
                      ),
                      Container(
                        key: ValueKey('activity_icon_${activity.id}'),
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: activityColor.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          _activityIconFor(activity.icon),
                          size: 17,
                          color: activityColor,
                        ),
                      ),
                      const SizedBox(width: 9),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            Text(
                              activity.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.bodyMd.copyWith(
                                fontSize: 12.5,
                                height: 15 / 12.5,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.01 * 12.5,
                                color: activity.isCompleted
                                    ? AppColors.onSurfaceVariant
                                    : AppColors.onSurface,
                                decoration: activity.isCompleted
                                    ? TextDecoration.lineThrough
                                    : null,
                                decorationColor: AppColors.onSurfaceVariant,
                                decorationThickness: 1.5,
                              ),
                            ),
                            if (location.isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(top: 2),
                                child: Row(
                                  children: <Widget>[
                                    Icon(
                                      location.hasCoordinates
                                          ? MingCuteIcons.mgc_map_pin_fill
                                          : MingCuteIcons.mgc_location_line,
                                      size: 11,
                                      color: AppColors.onSurfaceVariant,
                                    ),
                                    const SizedBox(width: 3),
                                    Expanded(
                                      child: Text(
                                        'Lugar: ${location.displayText}',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: AppTypography.bodyMd.copyWith(
                                          fontSize: 10,
                                          height: 12 / 10,
                                          fontWeight: FontWeight.w600,
                                          color: AppColors.onSurfaceVariant,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      _CompletionTick(
                        id: activity.id,
                        title: activity.title,
                        completed: activity.isCompleted,
                        onTap: onToggle,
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

class _CompletionTick extends StatefulWidget {
  const _CompletionTick({
    required this.id,
    required this.title,
    required this.completed,
    required this.onTap,
  });

  final int id;
  final String title;
  final bool completed;
  final VoidCallback onTap;

  @override
  State<_CompletionTick> createState() => _CompletionTickState();
}

class _CompletionTickState extends State<_CompletionTick>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _bounce;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: AppMotion.standard.state,
    );
    _bounce = TweenSequence<double>(<TweenSequenceItem<double>>[
      TweenSequenceItem<double>(
        tween: Tween<double>(begin: 1, end: 1.18).chain(
          CurveTween(curve: AppMotion.standard.stateCurve),
        ),
        weight: 30,
      ),
      TweenSequenceItem<double>(
        tween: Tween<double>(begin: 1.18, end: 0.94).chain(
          CurveTween(curve: AppMotion.standard.stateCurve),
        ),
        weight: 30,
      ),
      TweenSequenceItem<double>(
        tween: Tween<double>(begin: 0.94, end: 1).chain(
          CurveTween(curve: AppMotion.standard.stateCurve),
        ),
        weight: 40,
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
    final label = widget.completed
        ? 'Marcar ${widget.title} como pendiente'
        : 'Marcar ${widget.title} como completada';

    final tick = AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final scale = (reduceMotion || !_controller.isAnimating)
            ? 1.0
            : _bounce.value;
        return Transform.scale(scale: scale, child: child);
      },
      child: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: widget.completed
              ? AppColors.tertiary
              : AppColors.primary.withValues(alpha: 0),
          border: Border.all(
            color: widget.completed
                ? AppColors.tertiary
                : AppColors.outlineVariant,
            width: 2,
          ),
          boxShadow: widget.completed
              ? <BoxShadow>[
                  BoxShadow(
                    color: AppColors.tertiary.withValues(alpha: 0.45),
                    offset: const Offset(0, 8),
                    blurRadius: 16,
                    spreadRadius: -10,
                  ),
                ]
              : null,
        ),
        child: Icon(
          MingCuteIcons.mgc_check_line,
          size: 16,
          color: widget.completed
              ? AppColors.onTertiary
              : AppColors.primary.withValues(alpha: 0),
        ),
      ),
    );

    return Semantics(
      key: ValueKey('activity_tick_${widget.id}'),
      label: label,
      button: true,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _handleTap,
        child: tick,
      ),
    );
  }
}

class _EmptyAgenda extends StatelessWidget {
  const _EmptyAgenda({required this.onAdd});

  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 28),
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
      child: Column(
        children: <Widget>[
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: AppColors.primaryFixed,
              shape: BoxShape.circle,
            ),
            child: const Center(
              child: Icon(
                MingCuteIcons.mgc_sailboat_fill,
                size: 32,
                color: AppColors.onPrimaryContainer,
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'No hay actividades para mostrar.',
            textAlign: TextAlign.center,
            style: AppTypography.bodyMd.copyWith(
              color: AppColors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 14),
          AppButton(
            label: 'Agregar actividad',
            variant: AppButtonVariant.tonal,
            icon: MingCuteIcons.mgc_add_line,
            expand: false,
            onPressed: onAdd,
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
    required this.accentColor,
    this.trailing,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color accentColor;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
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
                style: AppTypography.bodyMd.copyWith(
                  color: AppColors.onSurface,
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
    );
  }
}

// -----------------------------------------------------------------------------
// Motion & backdrop
// -----------------------------------------------------------------------------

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

class _AgendaBackdropPainter extends CustomPainter {
  const _AgendaBackdropPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final width = size.width;
    final height = size.height;

    void blob(Offset center, double radiusX, double radiusY, Color color) {
      final rect = Rect.fromCenter(
        center: center,
        width: radiusX * 2,
        height: radiusY * 2,
      );
      final paint = Paint()
        ..shader = RadialGradient(
          colors: <Color>[color, color.withValues(alpha: 0)],
        ).createShader(rect);
      canvas.drawOval(rect, paint);
    }

    blob(
      Offset(width * 0.06, height * 0.02),
      230,
      200,
      AppColors.primaryFixed.withValues(alpha: 0.95),
    );
    blob(
      Offset(width * 0.96, height * 0.06),
      240,
      210,
      AppColors.secondaryContainer.withValues(alpha: 0.90),
    );
    blob(
      Offset(width * 0.82, height * 0.88),
      300,
      260,
      AppColors.tertiaryFixed.withValues(alpha: 0.65),
    );
    blob(
      Offset(width * 0.12, height * 0.92),
      300,
      250,
      AppColors.primaryFixedDim.withValues(alpha: 0.55),
    );
  }

  @override
  bool shouldRepaint(covariant _AgendaBackdropPainter oldDelegate) => false;
}
