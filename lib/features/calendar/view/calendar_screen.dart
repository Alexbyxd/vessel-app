import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show SystemUiOverlayStyle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:ming_cute_icons/ming_cute_icons.dart';
import 'package:vessel_app/database/database.dart';
import 'package:vessel_app/features/calendar/widgets/faro_agenda_primitives.dart';
import 'package:vessel_app/shared/avatar/avatar_catalog.dart';
import 'package:vessel_app/shared/avatar/avatar_composer.dart';
import 'package:vessel_app/shared/avatar/avatar_providers.dart';
import 'package:vessel_app/shared/avatar/faro_avatar.dart';
import 'package:vessel_app/shared/ui/app_alert.dart';
import 'package:vessel_app/shared/ui/app_snack_bar.dart';
import 'package:vessel_app/shared/ui/app_system_ui.dart';
import 'package:vessel_app/shared/ui/faro_tokens.dart';
import 'package:vessel_app/shared/ui/glass_surface.dart';
import 'package:vessel_app/shared/ui/shimmer_skeleton.dart';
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
      MaterialPageRoute<void>(builder: (_) => const ActivityTimelineScreen()),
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
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final result = await showGeneralDialog<bool>(
      context: context,
      barrierDismissible: true,
      barrierLabel: '¿Eliminar actividad?',
      barrierColor: FaroColors.ink.withValues(alpha: 0.35),
      transitionDuration: reduceMotion ? Duration.zero : FaroMotion.sheet,
      pageBuilder: (dialogContext, _, __) {
        return SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: _DeleteActivityDialog(
                  reduceMotion: reduceMotion,
                  onCancel: () => Navigator.of(dialogContext).pop(false),
                  onConfirm: () => Navigator.of(dialogContext).pop(true),
                ),
              ),
            ),
          ),
        );
      },
      transitionBuilder: (context, animation, _, child) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: FaroMotion.sheetCurve,
        );
        return FadeTransition(
          opacity: animation,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.94, end: 1).animate(curved),
            child: child,
          ),
        );
      },
    );
    return result ?? false;
  }

  Future<void> _deleteActivity(Activity activity) async {
    final ok = await ref
        .read(calendarVmProvider.notifier)
        .deleteActivity(activity.id);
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
        backgroundColor: FaroColors.surface,
        extendBody: true,
        body: Stack(
          children: <Widget>[
            const Positioned.fill(child: FaroAgendaBackdrop()),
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
    final dayActivities =
        state.activities
            .where((activity) => _sameDay(activity.activityTime, selectedDay))
            .toList()
          ..sort((a, b) => a.activityTime.compareTo(b.activityTime));
    final total = dayActivities.length;
    final completed = dayActivities.where((a) => a.isCompleted).length;
    final percent = total == 0 ? 0 : ((completed / total) * 100).round();
    final userName = (state.userProfile?.fullName.trim().isNotEmpty ?? false)
        ? state.userProfile!.fullName.trim()
        : 'Capitán';
    final outfit =
        ref.watch(avatarOutfitProvider).value ?? defaultOutfit('body_fem');
    final firstPendingIndex = dayActivities.indexWhere(
      (activity) => !activity.isCompleted,
    );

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
          FaroAgendaReveal(
            index: 0,
            child: _Masthead(
              userName: userName,
              onSettings: _openSettings,
              onPickDate: () => _pickDate(selectedDay),
              outfit: outfit,
            ),
          ),
          const SizedBox(height: 10),
          FaroAgendaReveal(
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
          FaroAgendaReveal(
            index: 2,
            child: _ProgressCard(
              completed: completed,
              total: total,
              percent: percent,
            ),
          ),
          const SizedBox(height: 10),
          FaroAgendaReveal(
            index: 3,
            child: _ActivitiesHeader(count: total, onTimeline: _openTimeline),
          ),
          const SizedBox(height: 8),
          if (dayActivities.isEmpty)
            FaroAgendaReveal(
              index: 4,
              child: _EmptyAgenda(onAdd: () => _openActivityForm()),
            )
          else
            for (
              int index = 0;
              index < dayActivities.length;
              index++
            ) ...<Widget>[
              FaroAgendaReveal(
                index: 4 + index,
                child: _ActivityRow(
                  activity: dayActivities[index],
                  stamp: dayActivities[index].isCompleted
                      ? null
                      : (index == firstPendingIndex ? 'Próxima' : 'Más tarde'),
                  stampIsNext: index == firstPendingIndex,
                  onTap: () =>
                      _showActivityDetail(context, dayActivities[index]),
                  onLongPress: () => _confirmAndDelete(dayActivities[index]),
                  onToggle: () => _toggleActivity(dayActivities[index]),
                  confirmDismiss: () async {
                    final confirmed = await _confirmDelete(
                      dayActivities[index],
                    );
                    if (!confirmed || !mounted) return false;
                    await _deleteActivity(dayActivities[index]);
                    return false;
                  },
                ),
              ),
              if (index != dayActivities.length - 1) const SizedBox(height: 7),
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
            height: 134,
            radius: FaroRadii.card,
            semanticLabel: 'Cargando encabezado de agenda',
          ),
          const SizedBox(height: 10),
          ShimmerSkeleton.box(
            height: 118,
            radius: FaroRadii.card,
            semanticLabel: 'Cargando semana',
          ),
          const SizedBox(height: 10),
          ShimmerSkeleton.box(
            height: 152,
            radius: FaroRadii.hero,
            semanticLabel: 'Cargando progreso de hoy',
          ),
          const SizedBox(height: 10),
          ShimmerSkeleton.box(
            height: 58,
            radius: FaroRadii.squircle,
            semanticLabel: 'Cargando actividades',
          ),
          const SizedBox(height: 7),
          ShimmerSkeleton.box(
            height: 58,
            radius: FaroRadii.squircle,
            semanticLabel: 'Cargando actividades',
          ),
        ],
      ),
    );
  }

  Widget _buildError(BuildContext context, Object error) {
    final padding = MediaQuery.paddingOf(context);
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final baseTheme = Theme.of(context);
    final alertTheme = baseTheme.copyWith(
      colorScheme: baseTheme.colorScheme.copyWith(
        errorContainer: FaroColors.pinkSoft,
        onErrorContainer: FaroColors.pinkInk,
      ),
    );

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
          FaroAgendaErrorShake(
            reduceMotion: reduceMotion,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Theme(
                  data: alertTheme,
                  child: AppAlert(
                    tone: AppAlertTone.error,
                    message: 'Error al cargar la agenda: $error',
                  ),
                ),
                const SizedBox(height: 16),
                Align(
                  alignment: Alignment.centerLeft,
                  child: FaroAgendaButton(
                    label: 'Reintentar',
                    icon: MingCuteIcons.mgc_compass_line,
                    background: FaroColors.lavender,
                    foreground: FaroColors.purpleInk,
                    expand: false,
                    semanticLabel: 'Reintentar',
                    onPressed: () =>
                        ref.read(calendarVmProvider.notifier).refresh(),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFab() {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(FaroRadii.full),
        boxShadow: FaroShadows.dock,
      ),
      child: FaroAgendaPressable(
        semanticLabel: 'Nueva actividad',
        onTap: () => _openActivityForm(),
        scale: 0.96,
        child: GlassSurface(
          borderRadius: FaroRadii.full,
          height: 56,
          blur: FaroGlass.blurMedium,
          tintTop: FaroColors.lavender.withValues(alpha: 0.78),
          tintBottom: FaroColors.lavenderDeep.withValues(alpha: 0.78),
          borderColor: FaroColors.paper.withValues(alpha: 0.28),
          padding: const EdgeInsets.fromLTRB(4, 4, 16, 4),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: FaroColors.paper.withValues(alpha: 0.22),
                  shape: BoxShape.circle,
                ),
                child: const Center(
                  child: Icon(
                    MingCuteIcons.mgc_add_line,
                    size: 22,
                    color: FaroColors.paper,
                  ),
                ),
              ),
              const SizedBox(width: 9),
              Text(
                'Nueva actividad',
                style: FaroText.bodyMd.copyWith(
                  fontSize: 12.5,
                  height: 16 / 12.5,
                  fontWeight: FontWeight.w800,
                  color: FaroColors.paper,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showActivityDetail(
    BuildContext context,
    Activity activity,
  ) async {
    final tag = faroAgendaTagFor(activity.color, seed: activity.id);
    final location = ActivityLocation.parse(activity.location);
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: FaroColors.paper.withValues(alpha: 0),
      elevation: 0,
      barrierColor: FaroColors.ink.withValues(alpha: 0.32),
      sheetAnimationStyle: AnimationStyle(
        duration: reduceMotion ? Duration.zero : FaroMotion.sheet,
        reverseDuration: reduceMotion ? Duration.zero : FaroMotion.sheetClose,
      ),
      builder: (sheetContext) {
        return Semantics(
          container: true,
          explicitChildNodes: true,
          scopesRoute: true,
          namesRoute: true,
          label: activity.title,
          child: Container(
            decoration: BoxDecoration(
              color: FaroColors.paper,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(FaroRadii.card),
              ),
              boxShadow: FaroShadows.card,
            ),
            child: ClipRRect(
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(FaroRadii.card),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  const SizedBox(height: 10),
                  Container(
                    width: 42,
                    height: 5,
                    decoration: BoxDecoration(
                      color: FaroColors.ink.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(FaroRadii.full),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
                    child: Row(
                      children: <Widget>[
                        Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color: tag.soft,
                            borderRadius: BorderRadius.circular(
                              FaroRadii.squircle,
                            ),
                          ),
                          child: Icon(
                            _activityIconFor(activity.icon),
                            size: 22,
                            color: tag.ink,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            activity.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: FaroText.titleSection.copyWith(
                              fontSize: 18,
                              height: 22 / 18,
                              fontWeight: FontWeight.w900,
                              color: FaroColors.ink,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Flexible(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          Row(
                            children: <Widget>[
                              Container(
                                width: 48,
                                height: 48,
                                decoration: BoxDecoration(
                                  color: tag.soft,
                                  borderRadius: BorderRadius.circular(
                                    FaroRadii.squircle,
                                  ),
                                ),
                                child: Icon(
                                  _activityIconFor(activity.icon),
                                  color: tag.ink,
                                  size: 24,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: <Widget>[
                                    Text(
                                      _formatActivityTime(
                                        activity.activityTime,
                                      ),
                                      style: FaroText.bodyMd.copyWith(
                                        fontSize: 13,
                                        height: 17 / 13,
                                        fontWeight: FontWeight.w800,
                                        color: FaroColors.ink,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      activity.isCompleted
                                          ? 'Completada'
                                          : 'Pendiente',
                                      style: FaroText.bodyMd.copyWith(
                                        fontSize: 11.5,
                                        height: 15 / 11.5,
                                        fontWeight: FontWeight.w700,
                                        color: activity.isCompleted
                                            ? FaroColors.mintInk
                                            : FaroColors.muted,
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
                            tag: tag,
                          ),
                          if (location.isNotEmpty) ...<Widget>[
                            const SizedBox(height: 14),
                            _DetailRow(
                              icon: location.hasCoordinates
                                  ? MingCuteIcons.mgc_map_pin_fill
                                  : MingCuteIcons.mgc_location_line,
                              label: 'Ubicación',
                              value: location.displayText,
                              tag: tag,
                              trailing: location.hasCoordinates
                                  ? FaroAgendaButton(
                                      label: 'Ver en mapa',
                                      icon: MingCuteIcons.mgc_map_pin_line,
                                      background: FaroColors.paper,
                                      foreground: FaroColors.ink,
                                      borderColor: FaroColors.hairline,
                                      expand: false,
                                      height: 44,
                                      onPressed: () =>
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
                            const SizedBox(height: 14),
                            _DetailRow(
                              icon: MingCuteIcons.mgc_align_left_line,
                              label: 'Descripción',
                              value: activity.description!,
                              tag: tag,
                            ),
                          ],
                          if (hasAlarms(activity.alarmsJson)) ...<Widget>[
                            const SizedBox(height: 14),
                            _DetailRow(
                              icon: MingCuteIcons.mgc_alarm_2_line,
                              label: 'Recordatorios',
                              value: _formatAlarms(activity.alarmsJson!),
                              tag: tag,
                            ),
                          ],
                          const SizedBox(height: 20),
                          Row(
                            children: <Widget>[
                              Expanded(
                                child: FaroAgendaButton(
                                  label: 'Editar',
                                  icon: MingCuteIcons.mgc_edit_line,
                                  background: FaroColors.paper,
                                  foreground: FaroColors.ink,
                                  borderColor: FaroColors.hairline,
                                  onPressed: () {
                                    Navigator.of(sheetContext).pop();
                                    _openActivityForm(activity: activity);
                                  },
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: FaroAgendaButton(
                                  label: 'Cerrar',
                                  background: FaroColors.ink,
                                  foreground: FaroColors.paper,
                                  onPressed: () =>
                                      Navigator.of(sheetContext).pop(),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          FaroAgendaButton(
                            label: 'Eliminar actividad',
                            icon: MingCuteIcons.mgc_delete_2_line,
                            background: FaroColors.pinkSoft,
                            foreground: FaroColors.pinkInk,
                            onPressed: () {
                              Navigator.of(sheetContext).pop();
                              _confirmAndDelete(activity);
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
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
    required this.outfit,
  });

  final String userName;
  final VoidCallback onSettings;
  final VoidCallback onPickDate;
  final AvatarOutfit outfit;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final eyebrow = _formatDateEyebrow(now);
    final greeting = '${_greetingFor(now.hour)}, $userName';

    return Semantics(
      header: true,
      container: true,
      explicitChildNodes: true,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(FaroRadii.card),
          gradient: const LinearGradient(
            begin: Alignment(-0.6, -1),
            end: Alignment(0.6, 1),
            colors: <Color>[
              FaroColors.lavender,
              FaroColors.paper,
              FaroColors.mint,
            ],
            stops: <double>[0, 0.52, 1],
          ),
          border: Border.all(color: FaroColors.paper.withValues(alpha: 0.9)),
          boxShadow: FaroShadows.card,
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(FaroRadii.card),
          child: Stack(
            children: <Widget>[
              Positioned(
                right: -28,
                top: -34,
                child: Container(
                  width: 128,
                  height: 128,
                  decoration: BoxDecoration(
                    color: FaroColors.spark.withValues(alpha: 0.42),
                    shape: BoxShape.circle,
                  ),
                ),
              ),
              Positioned(
                right: -30,
                bottom: -38,
                child: Container(
                  width: 190,
                  height: 110,
                  decoration: BoxDecoration(
                    color: FaroColors.mint.withValues(alpha: 0.45),
                    shape: BoxShape.circle,
                  ),
                ),
              ),
              const Positioned.fill(child: FaroAgendaSheen(angle: 14)),
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 13),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    _AvatarBadge(outfit: outfit),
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
                            style: FaroText.microLabel.copyWith(
                              fontSize: 9.5,
                              height: 12 / 9.5,
                              letterSpacing: 1.4,
                              color: FaroColors.purpleInk,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Agenda',
                            style: FaroText.headlineXl.copyWith(
                              fontSize: 30,
                              height: 1,
                              fontWeight: FontWeight.w900,
                              letterSpacing: -1.05,
                              color: FaroColors.ink,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            greeting,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: FaroText.bodyMd.copyWith(
                              fontSize: 12.5,
                              height: 15 / 12.5,
                              fontWeight: FontWeight.w800,
                              color: FaroColors.ink,
                            ),
                          ),
                          const SizedBox(height: 1),
                          Text(
                            'Organizá tu día de manera consciente.',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: FaroText.bodyMd.copyWith(
                              fontSize: 11.5,
                              height: 15 / 11.5,
                              fontWeight: FontWeight.w700,
                              color: FaroColors.ink.withValues(alpha: 0.66),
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
  const _AvatarBadge({required this.outfit});

  final AvatarOutfit outfit;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 52,
      height: 52,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[
            FaroColors.paper,
            FaroColors.lavender,
            FaroColors.mint,
          ],
          stops: <double>[0, 0.58, 1],
        ),
        border: Border.all(
          color: FaroColors.paper.withValues(alpha: 0.96),
          width: 2,
        ),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: FaroColors.apricot.withValues(alpha: 0.75),
            blurRadius: 14,
            spreadRadius: 2,
          ),
          BoxShadow(
            color: FaroColors.lavenderDeep.withValues(alpha: 0.55),
            offset: const Offset(0, 10),
            blurRadius: 18,
            spreadRadius: -12,
          ),
        ],
      ),
      child: Center(
        child: FittedBox(
          fit: BoxFit.contain,
          child: FaroAvatar(outfit: outfit, size: 52),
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
    return FaroAgendaPressable(
      semanticLabel: label,
      onTap: onTap,
      scale: 0.96,
      child: FaroAgendaGlass(
        width: 44,
        height: 44,
        borderRadius: BorderRadius.circular(FaroRadii.full),
        tint: FaroGlass.lightTint,
        borderColor: FaroGlass.borderLight,
        blur: FaroGlass.blurMedium,
        child: Center(child: Icon(icon, size: 20, color: FaroColors.ink)),
      ),
    );
  }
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
    final monthLabel =
        '${_kMonthsFull[focusedMonth.month - 1]} '
        '${focusedMonth.year}';

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 11, 12, 12),
      decoration: BoxDecoration(
        color: FaroColors.paper,
        borderRadius: BorderRadius.circular(FaroRadii.card),
        border: Border.all(color: FaroColors.paper.withValues(alpha: 0.92)),
        boxShadow: FaroShadows.card,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(FaroRadii.sm),
                  gradient: const LinearGradient(
                    colors: <Color>[FaroColors.paper, FaroColors.lavender],
                  ),
                  border: Border.all(
                    color: FaroColors.paper.withValues(alpha: 0.95),
                  ),
                ),
                child: const Center(
                  child: Icon(
                    MingCuteIcons.mgc_calendar_line,
                    size: 15,
                    color: FaroColors.purpleInk,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  monthLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: FaroText.titleSection.copyWith(
                    fontSize: 16.5,
                    height: 20 / 16.5,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.41,
                    color: FaroColors.ink,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Container(
                height: 26,
                padding: const EdgeInsets.symmetric(horizontal: 9),
                decoration: BoxDecoration(
                  color: FaroColors.lavender.withValues(alpha: 0.34),
                  borderRadius: BorderRadius.circular(FaroRadii.full),
                  border: Border.all(
                    color: FaroColors.lavenderDeep.withValues(alpha: 0.28),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Container(
                      width: 5,
                      height: 5,
                      decoration: const BoxDecoration(
                        color: FaroColors.lavenderDeep,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 5),
                    Text(
                      'SEMANA $weekNumber',
                      style: FaroText.microLabel.copyWith(
                        fontSize: 9,
                        height: 12 / 9,
                        letterSpacing: 0.9,
                        color: FaroColors.purpleInk,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 4),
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
          const SizedBox(height: 8),
          Row(
            children: <Widget>[
              for (final day in weekDays)
                Expanded(
                  child: _WeekDayButton(
                    day: day,
                    isSelected: _sameDay(day, selectedDay),
                    isToday: _sameDay(day, today),
                    dayActivities: activities
                        .where(
                          (activity) => _sameDay(activity.activityTime, day),
                        )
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
    return FaroAgendaPressable(
      semanticLabel: label,
      onTap: onTap,
      scale: 0.96,
      child: FaroAgendaGlass(
        width: 44,
        height: 44,
        borderRadius: BorderRadius.circular(FaroRadii.full),
        tint: FaroGlass.lightTint,
        borderColor: FaroGlass.borderLight,
        blur: FaroGlass.blurSmall,
        child: Center(child: Icon(icon, size: 17, color: FaroColors.ink)),
      ),
    );
  }
}

class _WeekDayButton extends StatefulWidget {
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
  State<_WeekDayButton> createState() => _WeekDayButtonState();
}

class _WeekDayButtonState extends State<_WeekDayButton> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (_pressed == value || !mounted) return;
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final day = widget.day;
    final isSelected = widget.isSelected;
    final isToday = widget.isToday;
    final dayActivities = widget.dayActivities;
    final hasActivities = dayActivities.isNotEmpty;
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final label =
        '${_kWeekdaysFull[day.weekday - 1]} ${day.day} de '
        '${_kMonthsFull[day.month - 1].toLowerCase()}'
        '${isToday ? ', hoy' : ''}'
        '${hasActivities ? ', ${dayActivities.length} '
                  '${dayActivities.length == 1 ? 'actividad' : 'actividades'}' : ''}';
    final completedCount = dayActivities
        .where((activity) => activity.isCompleted)
        .length;
    final progress = hasActivities
        ? completedCount / dayActivities.length
        : 0.0;

    final dots = <Widget>[];
    for (final activity in dayActivities.take(4)) {
      final tag = faroAgendaTagFor(activity.color, seed: activity.id);
      dots.add(
        Container(
          width: 4,
          height: 4,
          margin: const EdgeInsets.symmetric(horizontal: 1),
          decoration: BoxDecoration(
            color: isSelected ? FaroColors.paper : tag.accent,
            shape: BoxShape.circle,
          ),
        ),
      );
    }

    final box = Container(
      key: ValueKey('week_day_box_${day.year}_${day.month}_${day.day}'),
      height: 64,
      margin: const EdgeInsets.symmetric(horizontal: 1),
      decoration: BoxDecoration(
        color: isSelected ? FaroColors.purple : FaroColors.paper,
        borderRadius: BorderRadius.circular(FaroRadii.squircle),
        border: Border.all(
          color: isSelected
              ? FaroColors.paper.withValues(alpha: 0.5)
              : FaroColors.hairline.withValues(alpha: 0.8),
        ),
        boxShadow: isSelected
            ? <BoxShadow>[
                BoxShadow(
                  color: FaroColors.purpleDeep.withValues(alpha: 0.5),
                  offset: const Offset(0, 10),
                  blurRadius: 18,
                  spreadRadius: -10,
                ),
              ]
            : null,
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: <Widget>[
          Text(
            _kWeekdaysShort[day.weekday - 1],
            style: FaroText.microLabel.copyWith(
              fontSize: 9,
              height: 11 / 9,
              letterSpacing: 0.54,
              fontWeight: FontWeight.w800,
              color: isSelected
                  ? FaroColors.paper.withValues(alpha: 0.9)
                  : FaroColors.muted,
            ),
          ),
          const SizedBox(height: 1),
          Text(
            '${day.day}',
            style: FaroText.bodyMd.copyWith(
              fontSize: 14.5,
              height: 16 / 14.5,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.29,
              color: isSelected ? FaroColors.paper : FaroColors.ink,
            ),
          ),
          const SizedBox(height: 2),
          SizedBox(
            height: 5,
            child: Row(mainAxisSize: MainAxisSize.min, children: dots),
          ),
          const SizedBox(height: 2),
          Container(
            width: 26,
            height: 3,
            decoration: BoxDecoration(
              color: isSelected
                  ? FaroColors.paper.withValues(alpha: 0.28)
                  : FaroColors.ink.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(FaroRadii.full),
            ),
            clipBehavior: Clip.antiAlias,
            child: Align(
              alignment: Alignment.centerLeft,
              child: reduceMotion
                  ? FractionallySizedBox(
                      widthFactor: progress.clamp(0.0, 1.0),
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: isSelected
                                ? <Color>[FaroColors.butter, FaroColors.spark]
                                : <Color>[
                                    FaroColors.orangeDeep,
                                    FaroColors.lavenderDeep,
                                  ],
                          ),
                        ),
                        child: const SizedBox.expand(),
                      ),
                    )
                  : TweenAnimationBuilder<double>(
                      tween: Tween<double>(begin: 0, end: progress),
                      duration: FaroMotion.bars,
                      curve: FaroMotion.barsCurve,
                      builder: (context, value, _) {
                        return FractionallySizedBox(
                          widthFactor: value.clamp(0.0, 1.0),
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: isSelected
                                    ? <Color>[
                                        FaroColors.butter,
                                        FaroColors.spark,
                                      ]
                                    : <Color>[
                                        FaroColors.orangeDeep,
                                        FaroColors.lavenderDeep,
                                      ],
                              ),
                            ),
                            child: const SizedBox.expand(),
                          ),
                        );
                      },
                    ),
            ),
          ),
        ],
      ),
    );

    return Semantics(
      key: ValueKey('week_day_${day.year}_${day.month}_${day.day}'),
      label: label,
      button: true,
      selected: isSelected,
      excludeSemantics: true,
      child: Listener(
        behavior: HitTestBehavior.opaque,
        onPointerDown: (_) => _setPressed(true),
        onPointerUp: (_) => _setPressed(false),
        onPointerCancel: (_) => _setPressed(false),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            _setPressed(false);
            widget.onTap();
          },
          onTapCancel: () => _setPressed(false),
          child: AnimatedScale(
            scale: (!reduceMotion && _pressed) ? 0.985 : 1.0,
            duration: reduceMotion ? Duration.zero : FaroMotion.press,
            curve: FaroMotion.ease,
            child: box,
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

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(FaroRadii.hero),
        gradient: const LinearGradient(
          begin: Alignment(-0.7, -1),
          end: Alignment(0.7, 1),
          colors: <Color>[
            FaroColors.purple,
            FaroColors.purpleDeep,
            FaroColors.purpleDeepest,
          ],
          stops: <double>[0, 0.56, 1],
        ),
        border: Border.all(color: FaroColors.paper.withValues(alpha: 0.28)),
        boxShadow: FaroShadows.hero,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(FaroRadii.hero),
        child: Stack(
          children: <Widget>[
            Positioned(
              right: -24,
              top: -30,
              child: Container(
                width: 140,
                height: 140,
                decoration: BoxDecoration(
                  color: FaroColors.spark.withValues(alpha: 0.3),
                  shape: BoxShape.circle,
                ),
              ),
            ),
            const Positioned.fill(child: FaroAgendaSheen(angle: 14)),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Container(
                        width: 22,
                        height: 22,
                        decoration: BoxDecoration(
                          color: FaroColors.paper.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: FaroColors.paper.withValues(alpha: 0.3),
                          ),
                        ),
                        child: const Center(
                          child: Icon(
                            MingCuteIcons.mgc_compass_line,
                            size: 12,
                            color: FaroColors.paper,
                          ),
                        ),
                      ),
                      const SizedBox(width: 7),
                      Expanded(
                        child: Text(
                          'Progreso de Hoy',
                          style: FaroText.microLabel.copyWith(
                            fontSize: 10,
                            height: 13 / 10,
                            letterSpacing: 1.4,
                            color: FaroColors.paper.withValues(alpha: 0.88),
                          ),
                        ),
                      ),
                      Container(
                        height: 28,
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        decoration: BoxDecoration(
                          color: FaroColors.paper,
                          borderRadius: BorderRadius.circular(FaroRadii.full),
                          boxShadow: <BoxShadow>[
                            BoxShadow(
                              color: FaroColors.ink.withValues(alpha: 0.25),
                              offset: const Offset(0, 8),
                              blurRadius: 16,
                              spreadRadius: -10,
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            const Icon(
                              MingCuteIcons.mgc_check_line,
                              size: 12,
                              color: FaroColors.orangeDeep,
                            ),
                            const SizedBox(width: 5),
                            Text(
                              '$completed de $total logradas',
                              style: FaroText.labelXs.copyWith(
                                fontSize: 10,
                                height: 13 / 10,
                                fontWeight: FontWeight.w800,
                                color: FaroColors.purpleInk,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: <Widget>[
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              '$percent%',
                              key: const ValueKey('progress_percent'),
                              style: FaroText.displayScore.copyWith(
                                fontSize: 56,
                                height: 0.92,
                                fontWeight: FontWeight.w900,
                                letterSpacing: -3.08,
                                color: FaroColors.paper,
                                fontFeatures: const <FontFeature>[
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                            const SizedBox(height: 5),
                            Container(
                              height: 24,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                              ),
                              decoration: BoxDecoration(
                                color: FaroColors.paper.withValues(alpha: 0.16),
                                borderRadius: BorderRadius.circular(
                                  FaroRadii.full,
                                ),
                                border: Border.all(
                                  color: FaroColors.paper.withValues(
                                    alpha: 0.3,
                                  ),
                                ),
                              ),
                              child: Center(
                                widthFactor: 1,
                                child: Text(
                                  'completado',
                                  style: FaroText.labelXs.copyWith(
                                    fontSize: 10.5,
                                    height: 13 / 10.5,
                                    fontWeight: FontWeight.w800,
                                    color: FaroColors.paper,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      FaroAgendaProgressRing(
                        percent: percent,
                        center: const Icon(
                          MingCuteIcons.mgc_lighthouse_line,
                          size: 24,
                          color: FaroColors.paper,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  _ProgressBar(value: percent / 100, percent: percent),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 7,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: <Widget>[
                      _HeroStatPill(
                        sheen: true,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            Container(
                              width: 19,
                              height: 19,
                              decoration: BoxDecoration(
                                color: FaroColors.mint,
                                borderRadius: BorderRadius.circular(7),
                              ),
                              child: const Center(
                                child: Icon(
                                  MingCuteIcons.mgc_compass_line,
                                  size: 11,
                                  color: FaroColors.mintInk,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            const FaroAgendaLiveDot(color: FaroColors.pink),
                            const SizedBox(width: 5),
                            Text(
                              'Paz Mental · 78%',
                              style: FaroText.labelXs.copyWith(
                                fontSize: 9.5,
                                height: 12 / 9.5,
                                fontWeight: FontWeight.w800,
                                color: FaroColors.paper,
                              ),
                            ),
                          ],
                        ),
                      ),
                      _HeroStatPill(
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            Container(
                              width: 19,
                              height: 19,
                              decoration: BoxDecoration(
                                color: FaroColors.butter,
                                borderRadius: BorderRadius.circular(7),
                              ),
                              child: const Center(
                                child: Icon(
                                  MingCuteIcons.mgc_time_line,
                                  size: 11,
                                  color: FaroColors.faceInk,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              '$pending pendientes · $total hoy',
                              style: FaroText.labelXs.copyWith(
                                fontSize: 9.5,
                                height: 12 / 9.5,
                                fontWeight: FontWeight.w800,
                                color: FaroColors.paper,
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

class _HeroStatPill extends StatelessWidget {
  const _HeroStatPill({required this.child, this.sheen = false});

  final Widget child;
  final bool sheen;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 28,
      child: FaroAgendaGlass(
        borderRadius: BorderRadius.circular(FaroRadii.full),
        tint: FaroGlass.heroChipTint,
        borderColor: FaroColors.paper.withValues(alpha: 0.30),
        blur: 10,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(FaroRadii.full),
          child: Stack(
            children: <Widget>[
              if (sheen) const Positioned.fill(child: FaroAgendaSheen()),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: Center(widthFactor: 1, child: child),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProgressBar extends StatefulWidget {
  const _ProgressBar({required this.value, required this.percent});

  final double value;
  final int percent;

  @override
  State<_ProgressBar> createState() => _ProgressBarState();
}

class _ProgressBarState extends State<_ProgressBar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: FaroMotion.bars);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final changed = _reduceMotion != reduce;
    _reduceMotion = reduce;
    if (reduce) {
      _controller.value = 1;
    } else if (changed || !_controller.isAnimating) {
      _controller.forward(from: 0);
    }
  }

  @override
  void didUpdateWidget(covariant _ProgressBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value == widget.value) return;
    if (_reduceMotion) {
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
    final track = ClipRRect(
      borderRadius: BorderRadius.circular(FaroRadii.full),
      child: LinearProgressIndicator(
        key: const ValueKey('agenda_progress_bar'),
        value: widget.value.clamp(0.0, 1.0),
        minHeight: 8,
        color: FaroColors.orangeDeep,
        backgroundColor: FaroColors.surfaceContainerHighest,
      ),
    );

    return Semantics(
      label: 'Progreso de Hoy: ${widget.percent} por ciento completado',
      container: true,
      excludeSemantics: true,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          final t = _reduceMotion
              ? 1.0
              : FaroMotion.barsCurve
                    .transform(_controller.value)
                    .clamp(0.0, 1.0);
          return Transform.scale(
            scaleX: 0.72 + 0.28 * t,
            alignment: Alignment.centerLeft,
            child: child,
          );
        },
        child: track,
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
      crossAxisAlignment: CrossAxisAlignment.center,
      children: <Widget>[
        Expanded(
          child: Wrap(
            spacing: 8,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(FaroRadii.sm),
                  gradient: const LinearGradient(
                    colors: <Color>[FaroColors.lavender, FaroColors.mint],
                  ),
                  border: Border.all(
                    color: FaroColors.paper.withValues(alpha: 0.92),
                  ),
                ),
                child: const Center(
                  child: Icon(
                    MingCuteIcons.mgc_calendar_time_add_line,
                    size: 16,
                    color: FaroColors.purpleInk,
                  ),
                ),
              ),
              Text(
                'Actividades de Hoy',
                style: FaroText.titleSection.copyWith(
                  fontSize: 18,
                  height: 22 / 18,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.45,
                  color: FaroColors.ink,
                ),
              ),
              Container(
                height: 26,
                padding: const EdgeInsets.symmetric(horizontal: 9),
                decoration: BoxDecoration(
                  color: FaroColors.lavender.withValues(alpha: 0.32),
                  borderRadius: BorderRadius.circular(FaroRadii.full),
                  border: Border.all(
                    color: FaroColors.lavenderDeep.withValues(alpha: 0.22),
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
                      child: const Center(
                        child: Icon(
                          MingCuteIcons.mgc_check_circle_line,
                          size: 10,
                          color: FaroColors.purpleInk,
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      countLabel,
                      style: FaroText.microLabel.copyWith(
                        fontSize: 9.5,
                        height: 12 / 9.5,
                        letterSpacing: 0.76,
                        color: FaroColors.purpleInk,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        FaroAgendaPressable(
          key: const ValueKey('agenda_timeline_button'),
          semanticLabel: 'Ver agenda diaria',
          onTap: onTimeline,
          scale: 0.96,
          child: FaroAgendaGlass(
            height: 44,
            borderRadius: BorderRadius.circular(FaroRadii.full),
            tint: FaroGlass.lightTint,
            borderColor: FaroGlass.borderLight,
            blur: FaroGlass.blurSmall,
            padding: const EdgeInsets.fromLTRB(7, 0, 11, 0),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Container(
                  width: 26,
                  height: 26,
                  decoration: BoxDecoration(
                    color: FaroColors.surfaceContainer,
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: const Center(
                    child: Icon(
                      MingCuteIcons.mgc_calendar_time_add_line,
                      size: 14,
                      color: FaroColors.purpleInk,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  'Ver agenda diaria',
                  style: FaroText.bodyMd.copyWith(
                    fontSize: 10.5,
                    height: 14 / 10.5,
                    fontWeight: FontWeight.w800,
                    color: FaroColors.ink,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _ActivityRow extends StatefulWidget {
  const _ActivityRow({
    required this.activity,
    required this.stamp,
    required this.stampIsNext,
    required this.onTap,
    required this.onLongPress,
    required this.onToggle,
    required this.confirmDismiss,
  });

  final Activity activity;
  final String? stamp;
  final bool stampIsNext;
  final VoidCallback onTap;
  final VoidCallback onLongPress;
  final VoidCallback onToggle;
  final Future<bool> Function() confirmDismiss;

  @override
  State<_ActivityRow> createState() => _ActivityRowState();
}

class _ActivityRowState extends State<_ActivityRow> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (_pressed == value || !mounted) return;
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final activity = widget.activity;
    final tag = faroAgendaTagFor(activity.color, seed: activity.id);
    final location = ActivityLocation.parse(activity.location);
    final hour = _formatHour24(activity.activityTime);
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;

    final row = Container(
      key: ValueKey('activity_row_${activity.id}'),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(FaroRadii.squircle),
        gradient: LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: <Color>[
            tag.wash,
            FaroColors.paper.withValues(alpha: 0.82),
            FaroColors.paper,
          ],
          stops: const <double>[0, 0.44, 1],
        ),
        border: Border.all(color: FaroColors.paper.withValues(alpha: 0.95)),
        boxShadow: <BoxShadow>[
          ...FaroShadows.card,
          BoxShadow(
            color: tag.accent.withValues(alpha: 0.28),
            offset: const Offset(0, 10),
            blurRadius: 18,
            spreadRadius: -18,
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(FaroRadii.squircle),
        child: Stack(
          children: <Widget>[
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
                    colors: <Color>[tag.accent, tag.soft],
                  ),
                  boxShadow: <BoxShadow>[
                    BoxShadow(
                      color: tag.accent.withValues(alpha: 0.5),
                      offset: const Offset(2, 0),
                      blurRadius: 10,
                      spreadRadius: -3,
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 11, 10, 11),
              child: Row(
                children: <Widget>[
                  Container(
                    constraints: const BoxConstraints(minWidth: 52),
                    height: 30,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    decoration: BoxDecoration(
                      color: FaroColors.paper,
                      borderRadius: BorderRadius.circular(FaroRadii.full),
                      border: Border.all(
                        color: tag.accent.withValues(alpha: 0.22),
                      ),
                    ),
                    child: Center(
                      widthFactor: 1,
                      child: Text(
                        hour,
                        style: FaroText.labelXs.copyWith(
                          fontSize: 11,
                          height: 14 / 11,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.11,
                          color: tag.ink,
                          fontFeatures: const <FontFeature>[
                            FontFeature.tabularFigures(),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 9),
                  Container(
                    key: ValueKey('activity_icon_${activity.id}'),
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: tag.soft,
                      borderRadius: BorderRadius.circular(FaroRadii.sm),
                      border: Border.all(
                        color: FaroColors.paper.withValues(alpha: 0.95),
                      ),
                      boxShadow: <BoxShadow>[
                        BoxShadow(
                          color: tag.accent.withValues(alpha: 0.3),
                          offset: const Offset(0, 8),
                          blurRadius: 14,
                          spreadRadius: -10,
                        ),
                      ],
                    ),
                    child: Icon(
                      _activityIconFor(activity.icon),
                      size: 19,
                      color: tag.ink,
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
                          style: FaroText.bodyMd.copyWith(
                            fontSize: 12.5,
                            height: 15 / 12.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.125,
                            color: activity.isCompleted
                                ? FaroColors.muted
                                : FaroColors.ink,
                            decoration: activity.isCompleted
                                ? TextDecoration.lineThrough
                                : null,
                            decorationColor: FaroColors.muted,
                            decorationThickness: 1.5,
                          ),
                        ),
                        if (location.isNotEmpty || widget.stamp != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Row(
                              children: <Widget>[
                                if (location.isNotEmpty)
                                  Flexible(
                                    child: Container(
                                      height: 20,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                      ),
                                      decoration: BoxDecoration(
                                        color: FaroColors.surfaceContainer
                                            .withValues(alpha: 0.86),
                                        borderRadius: BorderRadius.circular(
                                          FaroRadii.full,
                                        ),
                                        border: Border.all(
                                          color: FaroColors.hairline.withValues(
                                            alpha: 0.7,
                                          ),
                                        ),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: <Widget>[
                                          Icon(
                                            location.hasCoordinates
                                                ? MingCuteIcons.mgc_map_pin_fill
                                                : MingCuteIcons
                                                      .mgc_location_line,
                                            size: 11,
                                            color: tag.ink,
                                          ),
                                          const SizedBox(width: 3),
                                          Flexible(
                                            child: Text(
                                              'Lugar: ${location.displayText}',
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: FaroText.bodySm.copyWith(
                                                fontSize: 9.5,
                                                height: 12 / 9.5,
                                                fontWeight: FontWeight.w700,
                                                color: FaroColors.muted,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                if (location.isNotEmpty && widget.stamp != null)
                                  const SizedBox(width: 6),
                                if (widget.stamp != null)
                                  FaroAgendaStampChip(
                                    label: widget.stamp!,
                                    icon: widget.stampIsNext
                                        ? MingCuteIcons.mgc_star_fill
                                        : MingCuteIcons.mgc_time_line,
                                    tag: tag,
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
                    onTap: widget.onToggle,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );

    return Dismissible(
      key: ValueKey('activity_dismissible_${activity.id}'),
      direction: DismissDirection.endToStart,
      confirmDismiss: (_) => widget.confirmDismiss(),
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        decoration: BoxDecoration(
          color: FaroColors.pinkSoft,
          borderRadius: BorderRadius.circular(FaroRadii.squircle),
        ),
        child: const Icon(
          MingCuteIcons.mgc_delete_2_line,
          color: FaroColors.pinkInk,
        ),
      ),
      child: Listener(
        behavior: HitTestBehavior.opaque,
        onPointerDown: (_) => _setPressed(true),
        onPointerUp: (_) => _setPressed(false),
        onPointerCancel: (_) => _setPressed(false),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            _setPressed(false);
            widget.onTap();
          },
          onLongPress: () {
            _setPressed(false);
            widget.onLongPress();
          },
          onTapCancel: () => _setPressed(false),
          child: AnimatedScale(
            scale: (!reduceMotion && _pressed) ? 0.985 : 1.0,
            duration: reduceMotion ? Duration.zero : FaroMotion.press,
            curve: FaroMotion.ease,
            child: row,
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
    _controller = AnimationController(vsync: this, duration: FaroMotion.bounce);
    _bounce = TweenSequence<double>(<TweenSequenceItem<double>>[
      TweenSequenceItem<double>(
        tween: Tween<double>(
          begin: 1,
          end: 1.18,
        ).chain(CurveTween(curve: FaroMotion.ease)),
        weight: 30,
      ),
      TweenSequenceItem<double>(
        tween: Tween<double>(
          begin: 1.18,
          end: 0.94,
        ).chain(CurveTween(curve: FaroMotion.ease)),
        weight: 30,
      ),
      TweenSequenceItem<double>(
        tween: Tween<double>(
          begin: 0.94,
          end: 1,
        ).chain(CurveTween(curve: FaroMotion.ease)),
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
              ? FaroColors.mintDeep
              : FaroColors.paper.withValues(alpha: 0),
          border: Border.all(
            color: widget.completed
                ? FaroColors.paper.withValues(alpha: 0.88)
                : FaroColors.ink.withValues(alpha: 0.14),
            width: 2,
          ),
          boxShadow: widget.completed
              ? <BoxShadow>[
                  BoxShadow(
                    color: FaroColors.mintDeep.withValues(alpha: 0.45),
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
              ? FaroColors.paper
              : FaroColors.purple.withValues(alpha: 0),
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
        child: SizedBox(width: 44, height: 44, child: Center(child: tick)),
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
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(FaroRadii.card),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[
            FaroColors.lavender,
            FaroColors.paper,
            FaroColors.mint,
          ],
          stops: <double>[0, 0.58, 1],
        ),
        border: Border.all(color: FaroColors.paper.withValues(alpha: 0.9)),
        boxShadow: FaroShadows.card,
      ),
      child: Column(
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(FaroRadii.squircle),
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: <Color>[
                      FaroColors.paper,
                      FaroColors.lavender,
                      FaroColors.mint,
                    ],
                  ),
                  border: Border.all(
                    color: FaroColors.paper.withValues(alpha: 0.92),
                  ),
                ),
                child: const Center(
                  child: Icon(
                    MingCuteIcons.mgc_sailboat_fill,
                    size: 32,
                    color: FaroColors.purpleInk,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'No hay actividades para mostrar.',
                  style: FaroText.bodyMd.copyWith(
                    fontSize: 12.5,
                    height: 17 / 12.5,
                    fontWeight: FontWeight.w700,
                    color: FaroColors.ink.withValues(alpha: 0.78),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          FaroAgendaButton(
            label: 'Agregar actividad',
            icon: MingCuteIcons.mgc_add_line,
            background: FaroColors.paper.withValues(alpha: 0.82),
            foreground: FaroColors.purpleInk,
            borderColor: FaroColors.paper.withValues(alpha: 0.92),
            height: 48,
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
    required this.tag,
    this.trailing,
  });

  final IconData icon;
  final String label;
  final String value;
  final FaroAgendaTag tag;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: tag.soft,
            borderRadius: BorderRadius.circular(FaroRadii.sm),
          ),
          child: Icon(icon, size: 16, color: tag.ink),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                label,
                style: FaroText.microLabel.copyWith(
                  fontSize: 10,
                  height: 13 / 10,
                  letterSpacing: 1.2,
                  color: FaroColors.muted,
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
        if (trailing != null) ...<Widget>[const SizedBox(width: 8), trailing!],
      ],
    );
  }
}

class _DeleteActivityDialog extends StatelessWidget {
  const _DeleteActivityDialog({
    required this.reduceMotion,
    required this.onCancel,
    required this.onConfirm,
  });

  final bool reduceMotion;
  final VoidCallback onCancel;
  final VoidCallback onConfirm;

  @override
  Widget build(BuildContext context) {
    final confirm = FaroAgendaButton(
      label: 'Eliminar',
      background: FaroColors.rose,
      foreground: FaroColors.paper,
      onPressed: onConfirm,
    );
    final confirmButton = reduceMotion
        ? confirm
        : TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: 0.9, end: 1),
            duration: FaroMotion.spring,
            curve: FaroMotion.springCurve,
            builder: (context, scale, child) =>
                Transform.scale(scale: scale, child: child),
            child: confirm,
          );

    return Semantics(
      container: true,
      explicitChildNodes: true,
      scopesRoute: true,
      namesRoute: true,
      label: '¿Eliminar actividad?',
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: FaroColors.paper,
          borderRadius: BorderRadius.circular(FaroRadii.card),
          border: Border.all(color: FaroColors.hairline.withValues(alpha: 0.7)),
          boxShadow: FaroShadows.card,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text(
              '¿Eliminar actividad?',
              style: FaroText.titleScreen.copyWith(
                fontSize: 19,
                fontWeight: FontWeight.w900,
                color: FaroColors.ink,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              '¿Estás seguro de que querés eliminar esta actividad?',
              style: FaroText.bodyMd.copyWith(
                fontSize: 12.5,
                height: 17 / 12.5,
                fontWeight: FontWeight.w700,
                color: FaroColors.muted,
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: <Widget>[
                Expanded(
                  child: FaroAgendaButton(
                    label: 'Cancelar',
                    background: FaroColors.paper,
                    foreground: FaroColors.ink,
                    borderColor: FaroColors.hairline,
                    onPressed: onCancel,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(child: confirmButton),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
