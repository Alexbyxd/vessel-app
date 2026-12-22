import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flex_color_picker/flex_color_picker.dart';
import 'package:ming_cute_icons/ming_cute_icons.dart';
import 'package:vessel_app/core/calendar_permissions.dart';
import 'package:vessel_app/database/database.dart';
import 'package:vessel_app/shared/ui/app_alert.dart';
import 'package:vessel_app/shared/ui/app_button.dart';
import 'package:vessel_app/shared/ui/app_snack_bar.dart';
import 'package:vessel_app/shared/ui/app_system_ui.dart';
import 'package:vessel_app/shared/ui/app_text_field.dart';
import 'package:vessel_app/shared/ui/glass_surface.dart';
import 'package:vessel_app/shared/ui/press_scale.dart';
import 'package:vessel_app/shared/ui/tokens.dart';
import 'package:vessel_app/shared/utils/ming_cute_icons_map.dart';

import '../models/activity_location.dart';
import '../viewmodel/calendar_vm.dart';
import '../widgets/location_picker_dialog.dart';

enum _AlarmUnit { minutes, hours, days, weeks, months }

extension _AlarmUnitLabel on _AlarmUnit {
  String get label {
    switch (this) {
      case _AlarmUnit.minutes:
        return 'minutos';
      case _AlarmUnit.hours:
        return 'horas';
      case _AlarmUnit.days:
        return 'días';
      case _AlarmUnit.weeks:
        return 'semanas';
      case _AlarmUnit.months:
        return 'meses';
    }
  }
}

class _AlarmEntry {
  int value;
  _AlarmUnit unit;
  _AlarmEntry({required this.value, required this.unit});

  String get label => '$value ${unit.label} antes';
}

class ActivityFormScreen extends ConsumerStatefulWidget {
  final Activity? activity;
  const ActivityFormScreen({super.key, this.activity});

  @override
  ConsumerState<ActivityFormScreen> createState() => _ActivityFormScreenState();
}

class _ActivityFormScreenState extends ConsumerState<ActivityFormScreen> {
  late final TextEditingController _titleCtrl;
  late final TextEditingController _descCtrl;
  late final TextEditingController _locCtrl;
  final TextEditingController _iconSearchCtrl = TextEditingController();
  final ScrollController _timeScrollCtrl = ScrollController();

  late DateTime _selectedDate;
  late int _selectedHour;
  late int _selectedMinute;
  late Color _selectedColor;
  late String _selectedIconKey;
  String _iconSearchQuery = '';
  late ActivityLocation _activityLocation;

  final List<_AlarmEntry> _alarms = <_AlarmEntry>[];
  bool _isSaving = false;

  static const _slotWidth = 84.0;
  late final List<DateTime> _timeSlots;

  @override
  void initState() {
    super.initState();
    final act = widget.activity;
    final now = DateTime.now();

    _titleCtrl = TextEditingController(text: act?.title ?? '');
    _descCtrl = TextEditingController(text: act?.description ?? '');

    _activityLocation = ActivityLocation.parse(act?.location);
    _locCtrl = TextEditingController(
      text: _activityLocation.name ??
          (_activityLocation.hasCoordinates
              ? _activityLocation.displayText
              : ''),
    );
    _locCtrl.addListener(() {
      if (_activityLocation.name != _locCtrl.text) {
        _activityLocation = _activityLocation.copyWith(name: _locCtrl.text);
      }
    });

    _selectedDate = act?.activityTime ?? now;
    _selectedHour = act?.activityTime.hour ?? now.hour;
    _selectedMinute = (act?.activityTime.minute ?? now.minute) ~/ 30 * 30;
    _selectedColor = Color(act?.color ?? AppColors.tertiary.toARGB32());
    _selectedIconKey = act?.icon ?? 'mgc_sailboat_fill';

    if (act?.alarmsJson != null && act!.alarmsJson!.isNotEmpty) {
      try {
        final List<dynamic> decoded = jsonDecode(act.alarmsJson!);
        for (final item in decoded) {
          final map = item as Map<String, dynamic>;
          final val = map['value'] as int;
          final unitStr = map['unit'] as String;
          final unit = _AlarmUnit.values.firstWhere(
            (u) => u.name == unitStr,
            orElse: () => _AlarmUnit.minutes,
          );
          _alarms.add(_AlarmEntry(value: val, unit: unit));
        }
      } catch (_) {}
    }

    _iconSearchCtrl.addListener(() {
      setState(() => _iconSearchQuery = _iconSearchCtrl.text.toLowerCase());
    });

    _timeSlots = List<DateTime>.generate(48, (i) {
      final base = DateTime(2000, 1, 1);
      return base.add(Duration(minutes: i * 30));
    });

    WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToSelected());
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _descCtrl.dispose();
    _locCtrl.dispose();
    _iconSearchCtrl.dispose();
    _timeScrollCtrl.dispose();
    super.dispose();
  }

  int get _selectedSlotIndex {
    final totalMin = _selectedHour * 60 + _selectedMinute;
    return (totalMin ~/ 30).clamp(0, _timeSlots.length - 1);
  }

  void _scrollToSelected() {
    if (!_timeScrollCtrl.hasClients) return;
    final vw = _timeScrollCtrl.position.viewportDimension;
    final offset = _selectedSlotIndex * _slotWidth - vw / 2 + _slotWidth / 2;
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    _timeScrollCtrl.animateTo(
      offset.clamp(0.0, _timeScrollCtrl.position.maxScrollExtent),
      duration: reduceMotion
          ? Duration.zero
          : const Duration(milliseconds: 400),
      curve: Curves.easeOut,
    );
  }

  String _fmtSlot(DateTime dt) {
    final h = dt.hour == 0
        ? 12
        : dt.hour > 12
        ? dt.hour - 12
        : dt.hour;
    final ampm = dt.hour >= 12 ? 'PM' : 'AM';
    return '${h.toString().padLeft(2, '0')}:'
        '${dt.minute.toString().padLeft(2, '0')} $ampm';
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: Theme.of(ctx).colorScheme.copyWith(
            primary: AppColors.primary,
            onPrimary: AppColors.onPrimary,
            surface: AppColors.surfaceContainerLowest,
            onSurface: AppColors.onSurface,
          ),
        ),
        child: child!,
      ),
    );
    if (picked != null) setState(() => _selectedDate = picked);
  }

  Future<void> _pickTimeNative() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: _selectedHour, minute: _selectedMinute),
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: Theme.of(ctx).colorScheme.copyWith(
            primary: AppColors.primary,
            onPrimary: AppColors.onPrimary,
            surface: AppColors.surfaceContainerLowest,
            onSurface: AppColors.onSurface,
          ),
        ),
        child: child!,
      ),
    );
    if (picked != null) {
      setState(() {
        _selectedHour = picked.hour;
        _selectedMinute = picked.minute;
      });
      _scrollToSelected();
    }
  }

  void _addAlarm() {
    setState(
      () => _alarms.add(_AlarmEntry(value: 10, unit: _AlarmUnit.minutes)),
    );
  }

  void _removeAlarm(int i) {
    setState(() => _alarms.removeAt(i));
  }

  Future<void> _openLocationPicker() async {
    final picked = await LocationPickerDialog.show(
      context,
      initialLocation: _activityLocation.copyWith(name: _locCtrl.text.trim()),
      mode: LocationPickerMode.picker,
    );
    if (picked != null) {
      setState(() {
        _activityLocation = picked;
        _locCtrl.text = picked.name ??
            (picked.hasCoordinates ? picked.displayText : '');
      });
    }
  }

  Future<void> _save() async {
    final title = _titleCtrl.text.trim();
    if (title.isEmpty) {
      AppSnackBar.show(
        context,
        message: 'El nombre de la actividad es obligatorio.',
        tone: AppAlertTone.error,
      );
      return;
    }
    setState(() => _isSaving = true);
    HapticFeedback.mediumImpact();

    final activityTime = DateTime(
      _selectedDate.year,
      _selectedDate.month,
      _selectedDate.day,
      _selectedHour,
      _selectedMinute,
    );

    final vm = ref.read(calendarVmProvider.notifier);
    bool success;

    final serializedAlarms = _alarms
        .map((e) => <String, dynamic>{'value': e.value, 'unit': e.unit.name})
        .toList();
    final alarmsJson = jsonEncode(serializedAlarms);

    var permissionOutcome = AlarmPermissionOutcome.granted;
    if (_alarms.isNotEmpty) {
      permissionOutcome = await ensureCalendarAlarmPermissions();
    }

    final currentLoc = _activityLocation.copyWith(name: _locCtrl.text.trim());
    final locationSerialized =
        currentLoc.isEmpty ? null : currentLoc.serialize();
    final locationToSave =
        (locationSerialized != null && locationSerialized.isNotEmpty)
        ? locationSerialized
        : null;

    if (widget.activity == null) {
      success = await vm.addActivity(
        title: title,
        time: activityTime,
        description: _descCtrl.text.trim().isEmpty
            ? null
            : _descCtrl.text.trim(),
        location: locationToSave,
        color: _selectedColor.toARGB32(),
        icon: _selectedIconKey,
        alarmsJson: alarmsJson,
      );
    } else {
      success = await vm.updateActivity(
        id: widget.activity!.id,
        title: title,
        time: activityTime,
        description: _descCtrl.text.trim().isEmpty
            ? null
            : _descCtrl.text.trim(),
        location: locationToSave,
        color: _selectedColor.toARGB32(),
        icon: _selectedIconKey,
        isCompleted: widget.activity!.isCompleted,
        alarmsJson: alarmsJson,
      );
    }

    if (!mounted) return;
    setState(() => _isSaving = false);

    if (success) {
      final planned = _alarms.isEmpty
          ? const <PlannedAlarm>[]
          : planCalendarAlarms(
              activityId: 0,
              title: title,
              activityTime: activityTime,
              alarmsJson: alarmsJson,
              now: DateTime.now(),
            );
      if (permissionOutcome == AlarmPermissionOutcome.deniedButSaved) {
        AppSnackBar.show(
          context,
          message:
              'Actividad guardada, pero sin permiso de notificaciones la alarma puede no sonar. Activalo en Ajustes.',
          tone: AppAlertTone.warning,
        );
      } else if (_alarms.isNotEmpty && planned.isEmpty) {
        AppSnackBar.show(
          context,
          message:
              'Actividad guardada, pero todas las alarmas ya quedaron en el pasado y no se programó ningún aviso.',
          tone: AppAlertTone.warning,
        );
      } else {
        AppSnackBar.show(
          context,
          message: widget.activity == null
              ? 'Actividad creada exitosamente.'
              : 'Actividad actualizada.',
          tone: AppAlertTone.success,
        );
      }
      Navigator.of(context).pop(true);
    } else {
      final vmError = ref.read(calendarVmProvider).value?.errorMessage;
      AppSnackBar.show(
        context,
        message: vmError ?? 'Ocurrió un error al guardar.',
        tone: AppAlertTone.error,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.activity != null;
    final padding = MediaQuery.paddingOf(context);
    final brightness = Theme.of(context).brightness;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppSystemUi.of(brightness),
      child: Scaffold(
        backgroundColor: AppColors.surface,
        extendBody: true,
        body: Stack(
          children: <Widget>[
            SafeArea(
              bottom: false,
              child: Column(
                children: <Widget>[
                  _buildHeader(isEdit),
                  Expanded(
                    child: SingleChildScrollView(
                      padding: EdgeInsets.fromLTRB(
                        16,
                        16,
                        16,
                        padding.bottom + 140,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          _buildInputsSection(),
                          const SizedBox(height: 12),
                          _buildSectionDivider(),
                          _buildTimeSection(),
                          _buildSectionDivider(),
                          const SizedBox(height: 16),
                          _buildDateSection(),
                          const SizedBox(height: 20),
                          _buildSectionDivider(),
                          _buildAlarmSection(),
                          _buildSectionDivider(),
                          const SizedBox(height: 16),
                          _buildColorSection(),
                          const SizedBox(height: 20),
                          _buildSectionDivider(),
                          const SizedBox(height: 16),
                          _buildIconSection(),
                          const SizedBox(height: 24),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: _buildSaveBar(isEdit, padding.bottom),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(bool isEdit) {
    return GlassSurface(
      borderRadius: 0,
      padding: const EdgeInsets.fromLTRB(8, 10, 12, 10),
      child: Row(
        children: <Widget>[
          PressScale(
            semanticLabel: 'Cerrar',
            onTap: () => Navigator.of(context).pop(),
            scale: 0.96,
            child: ExcludeSemantics(
              child: Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppColors.surfaceContainerLowest.withValues(
                    alpha: 0.72,
                  ),
                  borderRadius: BorderRadius.circular(AppRadii.standard.lg),
                ),
                child: const Center(
                  child: Icon(
                    MingCuteIcons.mgc_close_line,
                    size: 22,
                    color: AppColors.onSurface,
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: Text(
              isEdit ? 'Editar Actividad' : 'Nueva Actividad',
              textAlign: TextAlign.center,
              style: AppTypography.headlineSm.copyWith(
                fontSize: 20,
                color: AppColors.onSurface,
              ),
            ),
          ),
          PressScale(
            semanticLabel: 'Guardar',
            onTap: _isSaving ? null : _save,
            scale: 0.96,
            child: ExcludeSemantics(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 12,
                ),
                child: Text(
                  'Guardar',
                  style: AppTypography.labelSm.copyWith(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primary,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInputsSection() {
    return Container(
      padding: const EdgeInsets.all(16),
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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          AppTextField(
            controller: _titleCtrl,
            label: 'Nombre de la actividad',
            hint: 'ej. Carrera matutina, Reunión...',
          ),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: <Widget>[
              Expanded(
                child: AppTextField(
                  controller: _locCtrl,
                  label: 'Ubicación',
                  hint: 'Añadir ubicación o fijar en mapa...',
                ),
              ),
              const SizedBox(width: 8),
              PressScale(
                semanticLabel: 'Fijar en mapa',
                onTap: _openLocationPicker,
                scale: 0.96,
                child: ExcludeSemantics(
                  child: Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: AppColors.surfaceContainerLow,
                      borderRadius: BorderRadius.circular(AppRadii.standard.lg),
                      border: Border.all(
                        color: AppColors.outlineVariant.withValues(alpha: 0.6),
                      ),
                    ),
                    child: Center(
                      child: Icon(
                        _activityLocation.hasCoordinates
                            ? MingCuteIcons.mgc_map_pin_fill
                            : MingCuteIcons.mgc_map_pin_line,
                        size: 20,
                        color: _activityLocation.hasCoordinates
                            ? AppColors.primary
                            : AppColors.tertiary,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          if (_activityLocation.hasCoordinates) ...<Widget>[
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: <Widget>[
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primaryFixed,
                    borderRadius: BorderRadius.circular(AppRadii.standard.sm),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      const Icon(
                        MingCuteIcons.mgc_map_pin_fill,
                        size: 13,
                        color: AppColors.onPrimaryContainer,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'Lat: ${_activityLocation.latitude!.toStringAsFixed(4)}, '
                        'Lng: ${_activityLocation.longitude!.toStringAsFixed(4)}',
                        style: AppTypography.labelSm.copyWith(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppColors.onPrimaryContainer,
                        ),
                      ),
                    ],
                  ),
                ),
                PressScale(
                  semanticLabel: 'Quitar coordenadas',
                  onTap: () {
                    setState(() {
                      _activityLocation = _activityLocation.copyWith(
                        clearCoordinates: true,
                      );
                    });
                  },
                  child: ExcludeSemantics(
                    child: Text(
                      'Quitar coordenadas',
                      style: AppTypography.bodyMd.copyWith(
                        fontSize: 11,
                        color: AppColors.onSurfaceVariant,
                        decoration: TextDecoration.underline,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 14),
          AppTextField(
            controller: _descCtrl,
            label: 'Notas',
            hint: 'Añadir notas o detalles...',
            maxLines: 2,
          ),
        ],
      ),
    );
  }

  Widget _sectionTitle(String title) {
    return Text(
      title,
      style: AppTypography.headlineSm.copyWith(
        fontSize: 16,
        color: AppColors.onSurface,
      ),
    );
  }

  Widget _buildTimeSection() {
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              _sectionTitle('Seleccionar Hora'),
              PressScale(
                semanticLabel: 'Otro horario',
                onTap: _pickTimeNative,
                child: ExcludeSemantics(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(
                        AppRadii.standard.full,
                      ),
                      border: Border.all(
                        color: AppColors.primary.withValues(alpha: 0.25),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        const Icon(
                          MingCuteIcons.mgc_alarm_2_line,
                          size: 14,
                          color: AppColors.primary,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'Otro horario',
                          style: AppTypography.labelSm.copyWith(
                            fontSize: 12,
                            color: AppColors.primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (context, constraints) {
              final sidePadding =
                  ((constraints.maxWidth - _slotWidth) / 2).clamp(0.0, 500.0);
              return Container(
                height: 76,
                decoration: BoxDecoration(
                  color: AppColors.surfaceContainerLowest,
                  borderRadius: BorderRadius.circular(AppRadii.standard.xl),
                  border: Border.all(
                    color: AppColors.outlineVariant.withValues(alpha: 0.5),
                  ),
                  boxShadow: AppShadows.standard.card,
                ),
                child: ListView.builder(
                  controller: _timeScrollCtrl,
                  scrollDirection: Axis.horizontal,
                  padding: EdgeInsets.symmetric(horizontal: sidePadding),
                  itemCount: _timeSlots.length,
                  itemExtent: _slotWidth,
                  itemBuilder: (_, i) {
                    final slot = _timeSlots[i];
                    final isSelected = i == _selectedSlotIndex;
                    return GestureDetector(
                      onTap: () {
                        setState(() {
                          _selectedHour = slot.hour;
                          _selectedMinute = slot.minute;
                        });
                        _scrollToSelected();
                      },
                      child: AnimatedContainer(
                        duration: reduceMotion
                            ? Duration.zero
                            : AppMotion.standard.state,
                        margin: const EdgeInsets.symmetric(
                          horizontal: 4,
                          vertical: 8,
                        ),
                        padding: const EdgeInsets.symmetric(
                          vertical: 6,
                          horizontal: 4,
                        ),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? AppColors.primaryFixed
                              : AppColors.surfaceContainerLowest.withValues(
                                  alpha: 0,
                                ),
                          border: Border.all(
                            color: isSelected
                                ? AppColors.primary
                                : AppColors.surfaceContainerLowest.withValues(
                                    alpha: 0,
                                  ),
                            width: 1.5,
                          ),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Center(
                          child: Text(
                            _fmtSlot(slot),
                            style: AppTypography.labelSm.copyWith(
                              fontSize: isSelected ? 15 : 13,
                              fontWeight: isSelected
                                  ? FontWeight.w800
                                  : FontWeight.w500,
                              color: isSelected
                                  ? AppColors.onPrimaryContainer
                                  : AppColors.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildDateSection() {
    final months = <String>[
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
    final weekdays = <String>[
      'Lun',
      'Mar',
      'Mié',
      'Jue',
      'Vie',
      'Sáb',
      'Dom',
    ];
    final dayName = weekdays[(_selectedDate.weekday - 1) % 7];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        _sectionTitle('Fecha'),
        const SizedBox(height: 10),
        PressScale(
          semanticLabel: 'Elegir fecha',
          onTap: _pickDate,
          child: ExcludeSemantics(
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 14,
              ),
              decoration: BoxDecoration(
                color: AppColors.surfaceContainerLowest,
                borderRadius: BorderRadius.circular(AppRadii.standard.lg),
                border: Border.all(
                  color: AppColors.outlineVariant.withValues(alpha: 0.5),
                ),
                boxShadow: AppShadows.standard.card,
              ),
              child: Row(
                children: <Widget>[
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: const BoxDecoration(
                      color: AppColors.primaryFixed,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      MingCuteIcons.mgc_calendar_line,
                      size: 18,
                      color: AppColors.onPrimaryContainer,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      '$dayName, ${_selectedDate.day} de '
                      '${months[_selectedDate.month - 1]} '
                      '${_selectedDate.year}',
                      style: AppTypography.bodyLg.copyWith(
                        fontWeight: FontWeight.w700,
                        color: AppColors.onSurface,
                      ),
                    ),
                  ),
                  const Icon(
                    MingCuteIcons.mgc_right_line,
                    size: 16,
                    color: AppColors.onSurfaceVariant,
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildAlarmSection() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              _sectionTitle('Alarmas y Recordatorios'),
              PressScale(
                semanticLabel: 'Agregar alarma',
                onTap: _addAlarm,
                child: ExcludeSemantics(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(
                        AppRadii.standard.full,
                      ),
                      border: Border.all(
                        color: AppColors.primary.withValues(alpha: 0.25),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        const Icon(
                          MingCuteIcons.mgc_add_line,
                          size: 14,
                          color: AppColors.primary,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'Agregar',
                          style: AppTypography.labelSm.copyWith(
                            fontSize: 12,
                            color: AppColors.primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          if (_alarms.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Text(
                'Sin alarmas programadas. Tocá "Agregar" para recibir notificaciones.',
                style: AppTypography.bodyMd.copyWith(
                  fontSize: 13,
                  color: AppColors.onSurfaceVariant,
                ),
              ),
            ),
          const SizedBox(height: 6),
          ..._alarms.asMap().entries.map(
            (e) => _buildAlarmRow(e.key, e.value),
          ),
        ],
      ),
    );
  }

  Widget _buildAlarmRow(int index, _AlarmEntry entry) {
    return Container(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(AppRadii.standard.lg),
        border: Border.all(
          color: AppColors.outlineVariant.withValues(alpha: 0.5),
        ),
        boxShadow: AppShadows.standard.card,
      ),
      child: Row(
        children: <Widget>[
          const Icon(
            MingCuteIcons.mgc_alarm_2_line,
            size: 18,
            color: AppColors.primary,
          ),
          const SizedBox(width: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: AppColors.surfaceContainerLow,
              borderRadius: BorderRadius.circular(AppRadii.standard.sm),
              border: Border.all(
                color: AppColors.outlineVariant.withValues(alpha: 0.5),
              ),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<int>(
                value: entry.value,
                isDense: true,
                items: _buildValueItems(entry.unit),
                onChanged: (v) {
                  if (v != null) {
                    setState(() => entry.value = v);
                  }
                },
                style: AppTypography.labelSm.copyWith(
                  fontSize: 13,
                  color: AppColors.onSurface,
                ),
                dropdownColor: AppColors.surfaceContainerLowest,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: AppColors.surfaceContainerLow,
              borderRadius: BorderRadius.circular(AppRadii.standard.sm),
              border: Border.all(
                color: AppColors.outlineVariant.withValues(alpha: 0.5),
              ),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<_AlarmUnit>(
                value: entry.unit,
                isDense: true,
                items: _AlarmUnit.values
                    .map(
                      (u) => DropdownMenuItem<_AlarmUnit>(
                        value: u,
                        child: Text(
                          u.label,
                          style: AppTypography.labelSm.copyWith(
                            fontSize: 13,
                            color: AppColors.onSurface,
                          ),
                        ),
                      ),
                    )
                    .toList(),
                onChanged: (u) {
                  if (u != null) {
                    setState(() {
                      entry.unit = u;
                      entry.value = _defaultValue(u);
                    });
                  }
                },
                style: AppTypography.labelSm.copyWith(
                  fontSize: 13,
                  color: AppColors.onSurface,
                ),
                dropdownColor: AppColors.surfaceContainerLowest,
              ),
            ),
          ),
          const SizedBox(width: 6),
          Text(
            'antes',
            style: AppTypography.bodyMd.copyWith(
              fontSize: 12,
              color: AppColors.onSurfaceVariant,
            ),
          ),
          const Spacer(),
          PressScale(
            semanticLabel: 'Quitar alarma',
            onTap: () => _removeAlarm(index),
            scale: 0.96,
            child: const ExcludeSemantics(
              child: Icon(
                MingCuteIcons.mgc_close_circle_line,
                size: 18,
                color: AppColors.error,
              ),
            ),
          ),
        ],
      ),
    );
  }

  List<DropdownMenuItem<int>> _buildValueItems(_AlarmUnit unit) {
    final values = switch (unit) {
      _AlarmUnit.minutes => <int>[5, 10, 15, 20, 30, 45],
      _AlarmUnit.hours => <int>[1, 2, 3, 4, 5, 6, 12, 24],
      _AlarmUnit.days => <int>[1, 2, 3, 5, 7],
      _AlarmUnit.weeks => <int>[1, 2, 3, 4],
      _AlarmUnit.months => <int>[1, 2, 3, 6, 12],
    };
    return values
        .map(
          (v) => DropdownMenuItem<int>(
            value: v,
            child: Text(
              '$v',
              style: AppTypography.labelSm.copyWith(
                fontSize: 13,
                color: AppColors.onSurface,
              ),
            ),
          ),
        )
        .toList();
  }

  int _defaultValue(_AlarmUnit unit) {
    return switch (unit) {
      _AlarmUnit.minutes => 10,
      _AlarmUnit.hours => 1,
      _AlarmUnit.days => 1,
      _AlarmUnit.weeks => 1,
      _AlarmUnit.months => 1,
    };
  }

  Widget _buildColorSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        _sectionTitle('Color de etiqueta'),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.surfaceContainerLowest,
            borderRadius: BorderRadius.circular(AppRadii.standard.lg),
            border: Border.all(
              color: AppColors.outlineVariant.withValues(alpha: 0.5),
            ),
            boxShadow: AppShadows.standard.card,
          ),
          child: ColorPicker(
            color: _selectedColor,
            onColorChanged: (c) => setState(() => _selectedColor = c),
            width: 32,
            height: 32,
            borderRadius: 16,
            spacing: 8,
            runSpacing: 8,
            enableOpacity: false,
            showColorCode: false,
            enableShadesSelection: true,
            enableTonalPalette: true,
            includeIndex850: true,
            heading: Text(
              'Color base',
              style: AppTypography.labelSm.copyWith(
                fontWeight: FontWeight.w800,
                color: AppColors.onSurfaceVariant,
              ),
            ),
            subheading: Text(
              'Tonos',
              style: AppTypography.labelSm.copyWith(
                fontWeight: FontWeight.w800,
                color: AppColors.onSurfaceVariant,
              ),
            ),
            tonalSubheading: Text(
              'Tonalidades',
              style: AppTypography.labelSm.copyWith(
                fontWeight: FontWeight.w800,
                color: AppColors.onSurfaceVariant,
              ),
            ),
            pickersEnabled: const <ColorPickerType, bool>{
              ColorPickerType.primary: true,
              ColorPickerType.accent: false,
              ColorPickerType.bw: false,
              ColorPickerType.both: false,
              ColorPickerType.custom: false,
              ColorPickerType.wheel: false,
            },
          ),
        ),
      ],
    );
  }

  Widget _buildIconSection() {
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final filtered = mingCuteIconsMap.keys
        .where(
          (k) =>
              _iconSearchQuery.isEmpty || k.contains(_iconSearchQuery),
        )
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        _sectionTitle('Ícono de la actividad'),
        const SizedBox(height: 12),
        AppTextField(
          controller: _iconSearchCtrl,
          hint: 'Buscar ícono...',
          semanticLabel: 'Buscar ícono',
        ),
        const SizedBox(height: 12),
        Container(
          height: 180,
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: AppColors.surfaceContainerLowest,
            borderRadius: BorderRadius.circular(AppRadii.standard.lg),
            border: Border.all(
              color: AppColors.outlineVariant.withValues(alpha: 0.5),
            ),
            boxShadow: AppShadows.standard.card,
          ),
          child: GridView.builder(
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 6,
              crossAxisSpacing: 8,
              mainAxisSpacing: 8,
            ),
            itemCount: filtered.length,
            itemBuilder: (_, i) {
              final key = filtered[i];
              final isSelected = _selectedIconKey == key;
              return GestureDetector(
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() => _selectedIconKey = key);
                },
                child: AnimatedContainer(
                  duration: reduceMotion
                      ? Duration.zero
                      : AppMotion.standard.state,
                  curve: AppMotion.standard.stateCurve,
                  decoration: BoxDecoration(
                    color: isSelected
                        ? AppColors.primary
                        : AppColors.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(AppRadii.standard.md),
                    border: Border.all(
                      color: isSelected
                          ? AppColors.primary
                          : AppColors.outlineVariant.withValues(alpha: 0.5),
                    ),
                    boxShadow: isSelected
                        ? <BoxShadow>[
                            BoxShadow(
                              color: AppColors.primary.withValues(alpha: 0.35),
                              blurRadius: 6,
                              offset: const Offset(0, 3),
                            ),
                          ]
                        : null,
                  ),
                  child: AnimatedScale(
                    duration: reduceMotion
                        ? Duration.zero
                        : AppMotion.standard.state,
                    scale: isSelected ? 1.15 : 1.0,
                    child: Icon(
                      mingCuteIconsMap[key],
                      color: isSelected
                          ? AppColors.onPrimary
                          : AppColors.onSurfaceVariant,
                      size: 20,
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        if (mingCuteIconsMap.containsKey(_selectedIconKey))
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Row(
              children: <Widget>[
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: _selectedColor,
                    borderRadius: BorderRadius.circular(AppRadii.standard.md),
                    boxShadow: <BoxShadow>[
                      BoxShadow(
                        color: _selectedColor.withValues(alpha: 0.3),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Icon(
                    mingCuteIconsMap[_selectedIconKey],
                    color: AppColors.onPrimary,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  _selectedIconKey.replaceAll('mgc_', '').replaceAll('_', ' '),
                  style: AppTypography.bodyMd.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppColors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildSectionDivider() {
    return Container(
      height: 1,
      color: AppColors.outlineVariant.withValues(alpha: 0.4),
      margin: const EdgeInsets.symmetric(vertical: 4),
    );
  }

  Widget _buildSaveBar(bool isEdit, double bottomPadding) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: <Color>[
            AppColors.surface.withValues(alpha: 0),
            AppColors.surface,
          ],
        ),
      ),
      padding: EdgeInsets.fromLTRB(16, 16, 16, bottomPadding + 16),
      child: AppButton(
        label: _isSaving
            ? 'Guardando…'
            : (isEdit ? 'Actualizar Actividad' : 'Guardar Actividad'),
        icon: MingCuteIcons.mgc_check_circle_line,
        onPressed: _isSaving ? null : _save,
      ),
    );
  }
}
