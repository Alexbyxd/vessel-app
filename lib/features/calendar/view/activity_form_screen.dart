import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui' show FontFeature, ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ming_cute_icons/ming_cute_icons.dart';
import 'package:vessel_app/core/calendar_permissions.dart';
import 'package:vessel_app/database/database.dart';
import 'package:vessel_app/shared/ui/app_alert.dart';
import 'package:vessel_app/shared/ui/app_snack_bar.dart';
import 'package:vessel_app/shared/ui/app_system_ui.dart';
import 'package:vessel_app/shared/ui/faro_tokens.dart';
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

const List<Color> _kFaroBaseColors = <Color>[
  FaroColors.purple,
  FaroColors.lavender,
  FaroColors.pink,
  FaroColors.orange,
  FaroColors.mint,
  FaroColors.butter,
  FaroColors.peach,
  FaroColors.apricot,
  FaroColors.rose,
  FaroColors.green,
];

const List<String> _kFaroBaseNames = <String>[
  'purple',
  'lavender',
  'pink',
  'orange',
  'mint',
  'butter',
  'peach',
  'apricot',
  'rose',
  'green',
];

Color _inkOn(Color background) {
  return background.computeLuminance() > 0.55
      ? FaroColors.ink
      : FaroColors.paper;
}

List<Color> _tonosFor(Color base) {
  return <Color>[
    Color.alphaBlend(FaroColors.paper.withValues(alpha: 0.62), base),
    Color.alphaBlend(FaroColors.paper.withValues(alpha: 0.32), base),
    base,
    Color.alphaBlend(FaroColors.ink.withValues(alpha: 0.18), base),
    Color.alphaBlend(FaroColors.ink.withValues(alpha: 0.38), base),
  ];
}

List<Color> _tonalidadesFor(Color base) {
  if (base == FaroColors.purple) {
    return const <Color>[
      FaroColors.purpleTint,
      FaroColors.lavender,
      FaroColors.purpleSoft,
      FaroColors.purple,
      FaroColors.purpleInk,
    ];
  }
  if (base == FaroColors.lavender) {
    return const <Color>[
      FaroColors.purpleTint,
      FaroColors.lavender,
      FaroColors.lavenderStream,
      FaroColors.lavenderStreamDeep,
      FaroColors.purpleInk,
    ];
  }
  if (base == FaroColors.pink) {
    return const <Color>[
      FaroColors.pinkSoft,
      FaroColors.pink,
      FaroColors.rose,
      FaroColors.pinkInk,
      FaroColors.purpleInk,
    ];
  }
  if (base == FaroColors.orange) {
    return const <Color>[
      FaroColors.peach,
      FaroColors.orange,
      FaroColors.orangeHot,
      FaroColors.orangeDeep,
      FaroColors.faceInk,
    ];
  }
  if (base == FaroColors.mint) {
    return const <Color>[
      FaroColors.mint,
      FaroColors.mintDeep,
      FaroColors.green,
      FaroColors.mintInk,
      FaroColors.purpleInk,
    ];
  }
  if (base == FaroColors.butter) {
    return const <Color>[
      FaroColors.butterSoft,
      FaroColors.butter,
      FaroColors.spark,
      FaroColors.orange,
      FaroColors.faceInk,
    ];
  }
  if (base == FaroColors.peach) {
    return const <Color>[
      FaroColors.butter,
      FaroColors.peach,
      FaroColors.apricot,
      FaroColors.orange,
      FaroColors.faceInk,
    ];
  }
  if (base == FaroColors.apricot) {
    return const <Color>[
      FaroColors.butter,
      FaroColors.apricot,
      FaroColors.apricotDeep,
      FaroColors.orange,
      FaroColors.faceInk,
    ];
  }
  if (base == FaroColors.rose) {
    return const <Color>[
      FaroColors.pinkSoft,
      FaroColors.rose,
      FaroColors.pink,
      FaroColors.pinkInk,
      FaroColors.purpleInk,
    ];
  }
  return const <Color>[
    FaroColors.mint,
    FaroColors.mintDeep,
    FaroColors.green,
    FaroColors.mintInk,
    FaroColors.purpleInk,
  ];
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
  late Color _colorBase;
  late String _selectedIconKey;
  String _iconSearchQuery = '';
  late ActivityLocation _activityLocation;

  final List<_AlarmEntry> _alarms = <_AlarmEntry>[];
  bool _isSaving = false;
  bool _titleError = false;
  int _titleShakeToken = 0;

  static const _slotWidth = 100.0;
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
    _selectedColor = Color(act?.color ?? FaroColors.purple.toARGB32());
    _colorBase = _nearestBaseColor(_selectedColor);
    _selectedIconKey = act?.icon ?? 'mgc_sailboat_fill';

    _titleCtrl.addListener(_handleTitleChanged);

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
    _titleCtrl.removeListener(_handleTitleChanged);
    _titleCtrl.dispose();
    _descCtrl.dispose();
    _locCtrl.dispose();
    _iconSearchCtrl.dispose();
    _timeScrollCtrl.dispose();
    super.dispose();
  }

  void _handleTitleChanged() {
    if (!mounted) return;
    if (_titleError && _titleCtrl.text.trim().isNotEmpty) {
      setState(() => _titleError = false);
    }
  }

  Color _nearestBaseColor(Color color) {
    final value = color.toARGB32();
    final r = (value >> 16) & 0xFF;
    final g = (value >> 8) & 0xFF;
    final b = value & 0xFF;
    var best = _kFaroBaseColors.first;
    var bestDistance = double.infinity;
    for (final base in _kFaroBaseColors) {
      final baseValue = base.toARGB32();
      final dr = r - ((baseValue >> 16) & 0xFF);
      final dg = g - ((baseValue >> 8) & 0xFF);
      final db = b - (baseValue & 0xFF);
      final distance = (dr * dr + dg * dg + db * db).toDouble();
      if (distance < bestDistance) {
        bestDistance = distance;
        best = base;
      }
    }
    return best;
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
      duration: reduceMotion ? Duration.zero : FaroMotion.page,
      curve: FaroMotion.ease,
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
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final picked = await showDialog<DateTime>(
      context: context,
      barrierColor: FaroColors.ink.withValues(alpha: 0.32),
      animationStyle: AnimationStyle(
        duration: reduceMotion ? Duration.zero : FaroMotion.sheet,
        reverseDuration:
            reduceMotion ? Duration.zero : FaroMotion.sheetClose,
      ),
      builder: (ctx) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: Theme.of(ctx).colorScheme.copyWith(
            primary: FaroColors.lavenderDeep,
            onPrimary: FaroColors.paper,
            surface: FaroColors.paper,
            onSurface: FaroColors.ink,
          ),
        ),
        child: DatePickerDialog(
          initialDate: _selectedDate,
          firstDate: DateTime(2020),
          lastDate: DateTime(2100),
        ),
      ),
    );
    if (picked != null) setState(() => _selectedDate = picked);
  }

  Future<void> _pickTimeNative() async {
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final picked = await showDialog<TimeOfDay>(
      context: context,
      barrierColor: FaroColors.ink.withValues(alpha: 0.32),
      animationStyle: AnimationStyle(
        duration: reduceMotion ? Duration.zero : FaroMotion.sheet,
        reverseDuration:
            reduceMotion ? Duration.zero : FaroMotion.sheetClose,
      ),
      builder: (ctx) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: Theme.of(ctx).colorScheme.copyWith(
            primary: FaroColors.lavenderDeep,
            onPrimary: FaroColors.paper,
            surface: FaroColors.paper,
            onSurface: FaroColors.ink,
          ),
        ),
        child: TimePickerDialog(
          initialTime: TimeOfDay(hour: _selectedHour, minute: _selectedMinute),
        ),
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
      setState(() {
        _titleError = true;
        _titleShakeToken++;
      });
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
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppSystemUi.of(brightness),
      child: Scaffold(
        backgroundColor: FaroColors.surface,
        extendBody: true,
        body: Stack(
          children: <Widget>[
            const Positioned.fill(child: _FormBackdrop()),
            SafeArea(
              bottom: false,
              child: Column(
                children: <Widget>[
                  _buildHeader(isEdit),
                  Expanded(
                    child: SingleChildScrollView(
                      padding: EdgeInsets.fromLTRB(
                        16,
                        14,
                        16,
                        padding.bottom + 140,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          _RevealUp(
                            index: 0,
                            child: _buildInputsSection(),
                          ),
                          const SizedBox(height: 12),
                          _RevealUp(
                            index: 1,
                            child: const _DottedDivider(),
                          ),
                          const SizedBox(height: 2),
                          _RevealUp(
                            index: 2,
                            child: _buildTimeSection(reduceMotion),
                          ),
                          const SizedBox(height: 2),
                          _RevealUp(
                            index: 3,
                            child: const _DottedDivider(),
                          ),
                          const SizedBox(height: 2),
                          _RevealUp(
                            index: 4,
                            child: _buildDateSection(),
                          ),
                          const SizedBox(height: 2),
                          _RevealUp(
                            index: 5,
                            child: const _DottedDivider(),
                          ),
                          const SizedBox(height: 2),
                          _RevealUp(
                            index: 6,
                            child: _buildAlarmSection(reduceMotion),
                          ),
                          const SizedBox(height: 2),
                          _RevealUp(
                            index: 7,
                            child: const _DottedDivider(),
                          ),
                          const SizedBox(height: 2),
                          _RevealUp(
                            index: 8,
                            child: _buildColorSection(reduceMotion),
                          ),
                          const SizedBox(height: 2),
                          _RevealUp(
                            index: 9,
                            child: const _DottedDivider(),
                          ),
                          const SizedBox(height: 2),
                          _RevealUp(
                            index: 10,
                            child: _buildIconSection(reduceMotion),
                          ),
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
              child: _RevealUp(
                index: 6,
                child: _buildSaveBar(isEdit, padding.bottom),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(bool isEdit) {
    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(
          sigmaX: FaroGlass.blurSmall,
          sigmaY: FaroGlass.blurSmall,
        ),
        child: Container(
          constraints: const BoxConstraints(minHeight: 64),
          padding: const EdgeInsets.fromLTRB(8, 10, 12, 10),
          decoration: BoxDecoration(
            color: FaroGlass.lightTint,
            border: Border(
              bottom: BorderSide(color: FaroGlass.borderLight),
            ),
          ),
          child: Stack(
            children: <Widget>[
              Positioned(
                left: 0,
                right: 0,
                top: -10,
                child: Container(
                  height: 1,
                  color: FaroGlass.specularLight,
                ),
              ),
              Row(
                children: <Widget>[
                  _Pressable(
                    semanticLabel: 'Cerrar',
                    onTap: () => Navigator.of(context).pop(),
                    scale: 0.96,
                    child: Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: FaroColors.paper.withValues(alpha: 0.78),
                        borderRadius: BorderRadius.circular(FaroRadii.squircle),
                        border: Border.all(
                          color: FaroColors.ink.withValues(alpha: 0.10),
                        ),
                        boxShadow: <BoxShadow>[
                          BoxShadow(
                            color: FaroColors.ink.withValues(alpha: 0.10),
                            blurRadius: 14,
                            spreadRadius: -10,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: const Center(
                        child: Icon(
                          MingCuteIcons.mgc_close_line,
                          size: 21,
                          color: FaroColors.ink,
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      isEdit ? 'Editar Actividad' : 'Nueva Actividad',
                      textAlign: TextAlign.center,
                      style: FaroText.titleScreen.copyWith(
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.54,
                        color: FaroColors.ink,
                      ),
                    ),
                  ),
                  _Pressable(
                    semanticLabel: 'Guardar',
                    onTap: _isSaving ? null : _save,
                    scale: 0.96,
                    child: Container(
                      constraints: const BoxConstraints(minHeight: 44),
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: FaroColors.purpleDeep.withValues(alpha: 0),
                        borderRadius: BorderRadius.circular(FaroRadii.full),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          const Icon(
                            MingCuteIcons.mgc_check_line,
                            size: 15,
                            color: FaroColors.purpleInk,
                          ),
                          const SizedBox(width: 5),
                          Text(
                            'Guardar',
                            style: FaroText.bodyMd.copyWith(
                              fontSize: 13.5,
                              height: 16 / 13.5,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.135,
                              color: FaroColors.purpleInk,
                            ),
                          ),
                        ],
                      ),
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

  Widget _fieldLabel({
    required IconData icon,
    required String label,
    required Color background,
    required Color foreground,
  }) {
    return Row(
      children: <Widget>[
        _Squircle(
          size: 28,
          radius: 10,
          background: Color.alphaBlend(
            FaroColors.paper.withValues(alpha: 0.62),
            background,
          ),
          foreground: foreground,
          icon: icon,
          iconSize: 15,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            label,
            style: FaroText.microLabel.copyWith(
              color: FaroColors.ink.withValues(alpha: 0.72),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildInputsSection() {
    return _FaroCard(
      radius: 32,
      padding: const EdgeInsets.fromLTRB(15, 16, 15, 16),
      washes: true,
      boxShadow: <BoxShadow>[
        ...FaroShadows.card,
        BoxShadow(
          color: FaroColors.lavender.withValues(alpha: 0.26),
          blurRadius: 0,
          spreadRadius: 5,
        ),
        BoxShadow(
          color: FaroColors.lavenderDeep.withValues(alpha: 0.42),
          blurRadius: 26,
          spreadRadius: -8,
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          _ErrorShake(
            key: ValueKey<int>(_titleShakeToken),
            reduceMotion:
                MediaQuery.maybeOf(context)?.disableAnimations ?? false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                _fieldLabel(
                  icon: MingCuteIcons.mgc_edit_line,
                  label: 'Nombre de la actividad',
                  background: FaroColors.lavender.withValues(alpha: 0.90),
                  foreground: FaroColors.purpleInk,
                ),
                const SizedBox(height: 9),
                _FaroTextField(
                  controller: _titleCtrl,
                  hint: 'ej. Carrera matutina, Reunión...',
                  icon: MingCuteIcons.mgc_edit_line,
                  iconBackground: FaroColors.lavender.withValues(alpha: 0.90),
                  iconForeground: FaroColors.purpleInk,
                  error: _titleError,
                ),
                if (_titleError)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Semantics(
                        liveRegion: true,
                        child: Container(
                          padding: const EdgeInsets.fromLTRB(8, 5, 10, 5),
                          decoration: BoxDecoration(
                            color: FaroColors.pinkSoft.withValues(alpha: 0.55),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: FaroColors.pinkInk.withValues(alpha: 0.22),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              const Icon(
                                MingCuteIcons.mgc_information_line,
                                size: 14,
                                color: FaroColors.pinkInk,
                              ),
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  'El nombre de la actividad es obligatorio.',
                                  style: FaroText.bodySm.copyWith(
                                    fontSize: 11.5,
                                    height: 15 / 11.5,
                                    fontWeight: FontWeight.w800,
                                    color: FaroColors.pinkInk,
                                  ),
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
          ),
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                const _DottedDivider(),
                const SizedBox(height: 12),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: _fieldLabel(
                        icon: MingCuteIcons.mgc_location_line,
                        label: 'Ubicación',
                        background: FaroColors.mint.withValues(alpha: 0.90),
                        foreground: FaroColors.mintInk,
                      ),
                    ),
                    const SizedBox(width: 8),
                    _Pressable(
                      semanticLabel: 'Fijar en mapa',
                      onTap: _openLocationPicker,
                      scale: 0.96,
                      child: Container(
                        constraints: const BoxConstraints(minHeight: 44),
                        padding: const EdgeInsets.fromLTRB(5, 5, 14, 5),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(FaroRadii.full),
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: <Color>[
                              FaroColors.paper.withValues(alpha: 0.88),
                              FaroColors.lavender.withValues(alpha: 0.82),
                              FaroColors.purpleTint.withValues(alpha: 0.74),
                            ],
                          ),
                          border: Border.all(
                            color: FaroColors.paper.withValues(alpha: 0.95),
                            width: 1.5,
                          ),
                          boxShadow: <BoxShadow>[
                            BoxShadow(
                              color: FaroColors.lavenderDeep
                                  .withValues(alpha: 0.35),
                              blurRadius: 18,
                              spreadRadius: -10,
                              offset: const Offset(0, 10),
                            ),
                            BoxShadow(
                              color: FaroColors.lavender.withValues(alpha: 0.30),
                              blurRadius: 0,
                              spreadRadius: 3,
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            _Squircle(
                              size: 32,
                              radius: 11,
                              background: FaroColors.purple,
                              gradientEnd: FaroColors.purpleDeep,
                              foreground: FaroColors.onPurple,
                              icon: _activityLocation.hasCoordinates
                                  ? MingCuteIcons.mgc_map_pin_fill
                                  : MingCuteIcons.mgc_map_pin_line,
                              iconSize: 17,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'Fijar en mapa',
                              style: FaroText.bodySm.copyWith(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.055,
                                color: FaroColors.purpleInk,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 9),
                _FaroTextField(
                  controller: _locCtrl,
                  hint: 'Añadir ubicación o fijar en mapa...',
                  icon: MingCuteIcons.mgc_location_line,
                  iconBackground: FaroColors.mint.withValues(alpha: 0.90),
                  iconForeground: FaroColors.mintInk,
                ),
                if (_activityLocation.hasCoordinates) ...<Widget>[
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: <Widget>[
                      Container(
                        constraints: const BoxConstraints(minHeight: 34),
                        padding: const EdgeInsets.fromLTRB(5, 5, 12, 5),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(12),
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: <Color>[
                              FaroColors.paper.withValues(alpha: 0.86),
                              FaroColors.purpleTint.withValues(alpha: 0.80),
                            ],
                          ),
                          border: Border.all(
                            color: FaroColors.lavenderDeep
                                .withValues(alpha: 0.24),
                          ),
                          boxShadow: <BoxShadow>[
                            BoxShadow(
                              color: FaroColors.ink.withValues(alpha: 0.16),
                              blurRadius: 12,
                              spreadRadius: -10,
                              offset: const Offset(0, 6),
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            _Squircle(
                              size: 24,
                              radius: 8,
                              background: FaroColors.purple,
                              gradientEnd: FaroColors.purpleDeep,
                              foreground: FaroColors.onPurple,
                              icon: MingCuteIcons.mgc_map_pin_fill,
                              iconSize: 14,
                            ),
                            const SizedBox(width: 7),
                            Text(
                              'Lat: ${_activityLocation.latitude!.toStringAsFixed(4)}, '
                              'Lng: ${_activityLocation.longitude!.toStringAsFixed(4)}',
                              style: FaroText.bodySm.copyWith(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                color: FaroColors.purpleInk,
                                fontFeatures: const <FontFeature>[
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      _Pressable(
                        semanticLabel: 'Quitar coordenadas',
                        onTap: () {
                          setState(() {
                            _activityLocation = _activityLocation.copyWith(
                              clearCoordinates: true,
                            );
                          });
                        },
                        scale: 0.96,
                        child: Container(
                          constraints: const BoxConstraints(minHeight: 44),
                          padding: const EdgeInsets.fromLTRB(8, 0, 11, 0),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            borderRadius:
                                BorderRadius.circular(FaroRadii.full),
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: <Color>[
                                FaroColors.paper.withValues(alpha: 0.82),
                                FaroColors.paper.withValues(alpha: 0.48),
                              ],
                            ),
                            border: Border.all(
                              color: FaroColors.ink.withValues(alpha: 0.10),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              const Icon(
                                MingCuteIcons.mgc_close_circle_line,
                                size: 16,
                                color: FaroColors.pinkInk,
                              ),
                              const SizedBox(width: 5),
                              Text(
                                'Quitar coordenadas',
                                style: FaroText.bodySm.copyWith(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  color: FaroColors.ink.withValues(alpha: 0.72),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                const _DottedDivider(),
                const SizedBox(height: 12),
                _fieldLabel(
                  icon: MingCuteIcons.mgc_align_left_line,
                  label: 'Notas',
                  background: FaroColors.butter.withValues(alpha: 0.92),
                  foreground: FaroColors.faceInk,
                ),
                const SizedBox(height: 9),
                _FaroTextField(
                  controller: _descCtrl,
                  hint: 'Añadir notas o detalles...',
                  icon: MingCuteIcons.mgc_align_left_line,
                  iconBackground: FaroColors.butter.withValues(alpha: 0.92),
                  iconForeground: FaroColors.faceInk,
                  maxLines: 2,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionTitle({
    required String title,
    required IconData icon,
    required Color background,
    required Color foreground,
  }) {
    return Semantics(
      header: true,
      child: Row(
        children: <Widget>[
          _Squircle(
            size: 32,
            radius: 12,
            background: Color.alphaBlend(
              FaroColors.paper.withValues(alpha: 0.62),
              background,
            ),
            foreground: foreground,
            icon: icon,
            iconSize: 17,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              title,
              style: FaroText.titleSection.copyWith(
                fontWeight: FontWeight.w800,
                letterSpacing: -0.225,
                color: FaroColors.ink,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTimeSection(bool reduceMotion) {
    final selectedSlot = _timeSlots[_selectedSlotIndex];
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: _sectionTitle(
                  title: 'Seleccionar Hora',
                  icon: MingCuteIcons.mgc_time_line,
                  background: FaroColors.lavender.withValues(alpha: 0.90),
                  foreground: FaroColors.purpleInk,
                ),
              ),
              const SizedBox(width: 8),
              _Pressable(
                semanticLabel: 'Otro horario',
                onTap: _pickTimeNative,
                scale: 0.96,
                child: Container(
                  constraints: const BoxConstraints(minHeight: 44),
                  padding: const EdgeInsets.symmetric(horizontal: 13),
                  decoration: BoxDecoration(
                    color: FaroGlass.lightTint,
                    borderRadius: BorderRadius.circular(FaroRadii.full),
                    border: Border.all(
                      color: FaroColors.paper.withValues(alpha: 0.90),
                    ),
                    boxShadow: <BoxShadow>[
                      BoxShadow(
                        color: FaroColors.ink.withValues(alpha: 0.18),
                        blurRadius: 16,
                        spreadRadius: -14,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      const Icon(
                        MingCuteIcons.mgc_alarm_2_line,
                        size: 14,
                        color: FaroColors.purpleInk,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'Otro horario',
                        style: FaroText.bodySm.copyWith(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.0575,
                          color: FaroColors.purpleInk,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          _FaroCard(
            radius: 28,
            padding: const EdgeInsets.fromLTRB(11, 12, 11, 13),
            washes: true,
            boxShadow: <BoxShadow>[
              ...FaroShadows.card,
              BoxShadow(
                color: FaroColors.lavender.withValues(alpha: 0.20),
                blurRadius: 0,
                spreadRadius: 4,
              ),
              BoxShadow(
                color: FaroColors.lavenderDeep.withValues(alpha: 0.35),
                blurRadius: 22,
                spreadRadius: -10,
              ),
            ],
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Container(
                  constraints: const BoxConstraints(minHeight: 32),
                  padding: const EdgeInsets.fromLTRB(5, 4, 12, 4),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(FaroRadii.full),
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: <Color>[
                        FaroColors.purpleTint.withValues(alpha: 0.90),
                        FaroColors.paper.withValues(alpha: 0.86),
                      ],
                    ),
                    border: Border.all(
                      color: FaroColors.paper.withValues(alpha: 0.95),
                    ),
                    boxShadow: <BoxShadow>[
                      BoxShadow(
                        color: FaroColors.ink.withValues(alpha: 0.16),
                        blurRadius: 14,
                        spreadRadius: -12,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      _Squircle(
                        size: 24,
                        radius: 9,
                        background: FaroColors.purple,
                        gradientEnd: FaroColors.purpleDeep,
                        foreground: FaroColors.onPurple,
                        icon: MingCuteIcons.mgc_time_line,
                        iconSize: 14,
                      ),
                      const SizedBox(width: 7),
                      Text(
                        _fmtSlot(selectedSlot),
                        style: FaroText.bodySm.copyWith(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -0.115,
                          color: FaroColors.purpleInk,
                          fontFeatures: const <FontFeature>[
                            FontFeature.tabularFigures(),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  height: 68,
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final sidePadding =
                          ((constraints.maxWidth - _slotWidth) / 2)
                              .clamp(0.0, 500.0);
                      return ListView.builder(
                        controller: _timeScrollCtrl,
                        scrollDirection: Axis.horizontal,
                        padding: EdgeInsets.symmetric(horizontal: sidePadding),
                        itemCount: _timeSlots.length,
                        itemExtent: _slotWidth,
                        itemBuilder: (_, i) {
                          final slot = _timeSlots[i];
                          final isSelected = i == _selectedSlotIndex;
                          final label = _fmtSlot(slot);
                          return Center(
                            child: _Pressable(
                              semanticLabel: label,
                              toggled: isSelected,
                              scale: 0.96,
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
                                    : FaroMotion.state,
                                curve: FaroMotion.ease,
                                height: isSelected ? 60 : 52,
                                margin: EdgeInsets.symmetric(
                                  horizontal: 3,
                                  vertical: isSelected ? 4 : 8,
                                ),
                                padding: EdgeInsets.symmetric(
                                  horizontal: isSelected ? 6 : 2,
                                ),
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: isSelected
                                      ? null
                                      : FaroColors.paper.withValues(alpha: 0.55),
                                  gradient: isSelected
                                      ? const LinearGradient(
                                          begin: Alignment.topLeft,
                                          end: Alignment.bottomRight,
                                          colors: <Color>[
                                            FaroColors.purple,
                                            FaroColors.lavenderDeep,
                                          ],
                                        )
                                      : null,
                                  borderRadius: BorderRadius.circular(
                                    isSelected ? 20 : 16,
                                  ),
                                  border: Border.all(
                                    color: isSelected
                                        ? FaroColors.paper
                                            .withValues(alpha: 0.75)
                                        : FaroColors.paper
                                            .withValues(alpha: 0.90),
                                    width: 1.5,
                                  ),
                                  boxShadow: isSelected
                                      ? <BoxShadow>[
                                          BoxShadow(
                                            color: FaroColors.lavender
                                                .withValues(alpha: 0.55),
                                            blurRadius: 0,
                                            spreadRadius: 3,
                                          ),
                                          BoxShadow(
                                            color: FaroColors.lavenderDeep
                                                .withValues(alpha: 0.95),
                                            blurRadius: 24,
                                            spreadRadius: -12,
                                            offset: const Offset(0, 14),
                                          ),
                                          BoxShadow(
                                            color: FaroColors.lavenderDeep
                                                .withValues(alpha: 0.55),
                                            blurRadius: 22,
                                          ),
                                        ]
                                      : <BoxShadow>[
                                          BoxShadow(
                                            color: FaroColors.ink
                                                .withValues(alpha: 0.20),
                                            blurRadius: 12,
                                            spreadRadius: -12,
                                            offset: const Offset(0, 6),
                                          ),
                                        ],
                                ),
                                child: isSelected
                                    ? Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: <Widget>[
                                          Container(
                                            width: 22,
                                            height: 22,
                                            decoration: BoxDecoration(
                                              color: FaroColors.paper
                                                  .withValues(alpha: 0.92),
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                            ),
                                            child: const Center(
                                              child: Icon(
                                                MingCuteIcons.mgc_time_line,
                                                size: 13,
                                                color: FaroColors.purpleInk,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 4),
                                          Flexible(
                                            child: FittedBox(
                                              fit: BoxFit.scaleDown,
                                              child: Text(
                                                label,
                                                maxLines: 1,
                                                style: FaroText.bodySm.copyWith(
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.w900,
                                                  letterSpacing: -0.12,
                                                  color: FaroColors.paper,
                                                  fontFeatures:
                                                      const <FontFeature>[
                                                    FontFeature.tabularFigures(),
                                                  ],
                                                ),
                                              ),
                                            ),
                                          ),
                                        ],
                                      )
                                    : Text(
                                        label,
                                        maxLines: 1,
                                        style: FaroText.bodySm.copyWith(
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.w800,
                                          letterSpacing: -0.105,
                                          color: FaroColors.muted,
                                          fontFeatures:
                                              const <FontFeature>[
                                            FontFeature.tabularFigures(),
                                          ],
                                        ),
                                      ),
                              ),
                            ),
                          );
                        },
                      );
                    },
                  ),
                ),
                const SizedBox(height: 10),
                _buildTimeRuler(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTimeRuler() {
    return SizedBox(
      height: 18,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          final usable = (width - 4).clamp(0.0, double.infinity);
          return Stack(
            clipBehavior: Clip.none,
            children: <Widget>[
              for (int i = 0; i < _timeSlots.length; i++)
                Positioned(
                  left: usable * (i / (_timeSlots.length - 1)),
                  top: i == _selectedSlotIndex ? 0 : 3,
                  child: Container(
                    width: i == _selectedSlotIndex ? 4 : 3,
                    height: i == _selectedSlotIndex ? 18 : 12,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(FaroRadii.full),
                      gradient: i == _selectedSlotIndex
                          ? const LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: <Color>[
                                FaroColors.purple,
                                FaroColors.lavenderDeep,
                              ],
                            )
                          : LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: <Color>[
                                FaroColors.lavenderDeep,
                                FaroColors.lavenderDeep.withValues(alpha: 0.55),
                              ],
                            ),
                      boxShadow: i == _selectedSlotIndex
                          ? <BoxShadow>[
                              BoxShadow(
                                color: FaroColors.lavender
                                    .withValues(alpha: 0.75),
                                blurRadius: 0,
                                spreadRadius: 3,
                              ),
                              BoxShadow(
                                color: FaroColors.lavenderDeep
                                    .withValues(alpha: 0.75),
                                blurRadius: 12,
                              ),
                            ]
                          : <BoxShadow>[
                              BoxShadow(
                                color: FaroColors.lavender
                                    .withValues(alpha: 0.45),
                                blurRadius: 0,
                                spreadRadius: 1,
                              ),
                            ],
                    ),
                  ),
                ),
            ],
          );
        },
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

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          _sectionTitle(
            title: 'Fecha',
            icon: MingCuteIcons.mgc_calendar_line,
            background: FaroColors.lavender.withValues(alpha: 0.90),
            foreground: FaroColors.purpleInk,
          ),
          const SizedBox(height: 10),
          _Pressable(
            semanticLabel: 'Elegir fecha',
            onTap: _pickDate,
            scale: 0.985,
            child: Container(
              constraints: const BoxConstraints(minHeight: 64),
              padding: const EdgeInsets.fromLTRB(10, 9, 14, 9),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: <Color>[
                    FaroColors.paper.withValues(alpha: 0.98),
                    FaroColors.paper,
                  ],
                ),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: FaroColors.hairline.withValues(alpha: 0.9),
                  width: 1.5,
                ),
                boxShadow: FaroShadows.card,
              ),
              child: Row(
                children: <Widget>[
                  _Squircle(
                    size: 36,
                    radius: 13,
                    background: FaroColors.purpleTint.withValues(alpha: 0.85),
                    foreground: FaroColors.purpleInk,
                    icon: MingCuteIcons.mgc_calendar_line,
                    iconSize: 18,
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Text(
                          'Elegir fecha',
                          style: FaroText.microLabel.copyWith(
                            fontSize: 9.5,
                            height: 12 / 9.5,
                            letterSpacing: 1.425,
                            color: FaroColors.ink.withValues(alpha: 0.62),
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '$dayName, ${_selectedDate.day} de '
                          '${months[_selectedDate.month - 1]} '
                          '${_selectedDate.year}',
                          style: FaroText.bodyMd.copyWith(
                            fontSize: 13.5,
                            height: 17 / 13.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.135,
                            color: FaroColors.ink,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Icon(
                    MingCuteIcons.mgc_right_line,
                    size: 16,
                    color: FaroColors.muted,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAlarmSection(bool reduceMotion) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: _sectionTitle(
                  title: 'Alarmas y Recordatorios',
                  icon: MingCuteIcons.mgc_alarm_2_line,
                  background: FaroColors.butter.withValues(alpha: 0.92),
                  foreground: FaroColors.faceInk,
                ),
              ),
              const SizedBox(width: 8),
              _Pressable(
                semanticLabel: 'Agregar alarma',
                onTap: _addAlarm,
                scale: 0.96,
                child: Container(
                  constraints: const BoxConstraints(minHeight: 44),
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(FaroRadii.full),
                    color: FaroColors.lavenderDeep.withValues(alpha: 0.10),
                    border: Border.all(
                      color: FaroColors.lavenderDeep.withValues(alpha: 0.26),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      const Icon(
                        MingCuteIcons.mgc_add_line,
                        size: 14,
                        color: FaroColors.purpleInk,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        'Agregar',
                        style: FaroText.bodySm.copyWith(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.0575,
                          color: FaroColors.purpleInk,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          if (_alarms.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Container(
                padding: const EdgeInsets.fromLTRB(12, 12, 13, 12),
                decoration: BoxDecoration(
                  color: FaroColors.paper.withValues(alpha: 0.72),
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(
                    color: FaroColors.hairline.withValues(alpha: 0.85),
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    _Squircle(
                      size: 32,
                      radius: 12,
                      background: FaroColors.butter,
                      foreground: FaroColors.faceInk,
                      icon: MingCuteIcons.mgc_alarm_2_line,
                      iconSize: 17,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text(
                          'Sin alarmas programadas. Tocá "Agregar" para recibir notificaciones.',
                          style: FaroText.bodyMd.copyWith(
                            fontSize: 12,
                            height: 17.4 / 12,
                            fontWeight: FontWeight.w700,
                            color: FaroColors.muted,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          if (_alarms.isNotEmpty) const SizedBox(height: 2),
          ..._alarms.asMap().entries.map(
            (e) => _buildAlarmRow(e.key, e.value, reduceMotion),
          ),
        ],
      ),
    );
  }

  Widget _buildAlarmRow(int index, _AlarmEntry entry, bool reduceMotion) {
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: _FaroCard(
        radius: 28,
        padding: const EdgeInsets.all(12),
        borderColor: FaroColors.hairline.withValues(alpha: 0.9),
        gradientColors: <Color>[
          Color.alphaBlend(
            FaroColors.butter.withValues(alpha: 0.34),
            FaroColors.paper,
          ),
          FaroColors.paper,
        ],
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            _Squircle(
              size: 44,
              radius: 16,
              background: FaroColors.butter,
              foreground: FaroColors.faceInk,
              icon: MingCuteIcons.mgc_alarm_2_line,
              iconSize: 22,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      _AlarmSelectButton<int>(
                        valueLabel: '${entry.value}',
                        selectedValue: entry.value,
                        semanticLabel: 'Valor de la alarma',
                        items: _buildValueItems(entry.unit),
                        reduceMotion: reduceMotion,
                        onSelected: (v) => setState(() => entry.value = v),
                      ),
                      const SizedBox(width: 6),
                      _AlarmSelectButton<_AlarmUnit>(
                        valueLabel: entry.unit.label,
                        selectedValue: entry.unit,
                        semanticLabel: 'Unidad de la alarma',
                        items: _AlarmUnit.values
                            .map(
                              (u) => (value: u, label: u.label),
                            )
                            .toList(),
                        reduceMotion: reduceMotion,
                        onSelected: (u) {
                          setState(() {
                            entry.unit = u;
                            entry.value = _defaultValue(u);
                          });
                        },
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'antes',
                        style: FaroText.bodySm.copyWith(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                          color: FaroColors.muted,
                        ),
                      ),
                      const Spacer(),
                      _Pressable(
                        semanticLabel: 'Quitar alarma',
                        onTap: () => _removeAlarm(index),
                        scale: 0.96,
                        child: Container(
                          width: 44,
                          height: 44,
                          alignment: Alignment.center,
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            MingCuteIcons.mgc_close_circle_line,
                            size: 21,
                            color: FaroColors.muted,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 9),
                  Container(
                    padding: const EdgeInsets.fromLTRB(10, 6, 11, 6),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(FaroRadii.full),
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: <Color>[
                          FaroColors.butter,
                          FaroColors.spark.withValues(alpha: 0.72),
                        ],
                      ),
                      border: Border.all(
                        color: FaroColors.orangeDeep.withValues(alpha: 0.32),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        const Icon(
                          MingCuteIcons.mgc_alarm_2_line,
                          size: 14,
                          color: FaroColors.orangeDeep,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          entry.label,
                          style: FaroText.bodySm.copyWith(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.0575,
                            color: FaroColors.faceInk,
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
    );
  }

  List<({int value, String label})> _buildValueItems(_AlarmUnit unit) {
    final values = switch (unit) {
      _AlarmUnit.minutes => <int>[5, 10, 15, 20, 30, 45],
      _AlarmUnit.hours => <int>[1, 2, 3, 4, 5, 6, 12, 24],
      _AlarmUnit.days => <int>[1, 2, 3, 5, 7],
      _AlarmUnit.weeks => <int>[1, 2, 3, 4],
      _AlarmUnit.months => <int>[1, 2, 3, 6, 12],
    };
    return values.map((v) => (value: v, label: '$v')).toList();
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

  Widget _buildColorSection(bool reduceMotion) {
    final baseIndex = _kFaroBaseColors.indexOf(_colorBase);
    final baseName =
        baseIndex >= 0 ? _kFaroBaseNames[baseIndex] : 'purple';
    final tonos = _tonosFor(_colorBase);
    final tonalidades = _tonalidadesFor(_colorBase);
    final isEdit = widget.activity != null;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          _sectionTitle(
            title: 'Color de etiqueta',
            icon: MingCuteIcons.mgc_palette_line,
            background: FaroColors.lavender.withValues(alpha: 0.90),
            foreground: FaroColors.purpleInk,
          ),
          const SizedBox(height: 10),
          _FaroCard(
            radius: 28,
            padding: const EdgeInsets.all(13),
            borderColor: FaroColors.hairline.withValues(alpha: 0.9),
            gradientColors: <Color>[
              FaroColors.paper.withValues(alpha: 0.96),
              FaroColors.paper.withValues(alpha: 0.58),
              FaroColors.paper,
            ],
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                _buildColorPreview(isEdit),
                Padding(
                  padding: const EdgeInsets.only(top: 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      Text(
                        'Color base',
                        style: FaroText.microLabel.copyWith(
                          fontSize: 9.5,
                          height: 12 / 9.5,
                          letterSpacing: 1.52,
                          color: FaroColors.ink.withValues(alpha: 0.62),
                        ),
                      ),
                      const SizedBox(height: 9),
                      GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        padding: EdgeInsets.zero,
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 5,
                          crossAxisSpacing: 6,
                          mainAxisSpacing: 6,
                          mainAxisExtent: 54,
                        ),
                        itemCount: _kFaroBaseColors.length,
                        itemBuilder: (_, i) {
                          final base = _kFaroBaseColors[i];
                          return Center(
                            child: _FaroSwatch(
                              color: base,
                              selected: _selectedColor.toARGB32() ==
                                  base.toARGB32(),
                              semanticLabel: 'Color base ${_kFaroBaseNames[i]}',
                              reduceMotion: reduceMotion,
                              onTap: () {
                                HapticFeedback.selectionClick();
                                setState(() {
                                  _colorBase = base;
                                  _selectedColor = base;
                                });
                              },
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(top: 13),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      Container(
                        height: 1,
                        color: FaroColors.hairline.withValues(alpha: 0.85),
                      ),
                      const SizedBox(height: 12),
                      _buildSwatchRow(
                        label: 'Tonos',
                        semanticPrefix: 'Tono $baseName',
                        colors: tonos,
                        reduceMotion: reduceMotion,
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(top: 13),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      Container(
                        height: 1,
                        color: FaroColors.hairline.withValues(alpha: 0.85),
                      ),
                      const SizedBox(height: 12),
                      _buildSwatchRow(
                        label: 'Tonalidades',
                        semanticPrefix: 'Tonalidad $baseName',
                        colors: tonalidades,
                        reduceMotion: reduceMotion,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildColorPreview(bool isEdit) {
    final ink = _inkOn(_selectedColor);
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[
            Color.alphaBlend(
              _selectedColor.withValues(alpha: 0.16),
              FaroColors.paper,
            ),
            FaroColors.paper,
          ],
        ),
        border: Border.all(color: FaroColors.ink.withValues(alpha: 0.08)),
        boxShadow: FaroShadows.card,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Stack(
          children: <Widget>[
            Positioned(
              right: -28,
              top: -46,
              child: IgnorePointer(
                child: Container(
                  width: 120,
                  height: 120,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: <Color>[
                        FaroColors.paper.withValues(alpha: 0.62),
                        FaroColors.paper.withValues(alpha: 0),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 11, 12, 11),
              child: Row(
                children: <Widget>[
                  Container(
                    width: 7,
                    height: 52,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(FaroRadii.full),
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: <Color>[
                          Color.alphaBlend(
                            FaroColors.paper.withValues(alpha: 0.38),
                            _selectedColor,
                          ),
                          _selectedColor,
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(18),
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: <Color>[
                          Color.alphaBlend(
                            FaroColors.paper.withValues(alpha: 0.40),
                            _selectedColor,
                          ),
                          _selectedColor,
                        ],
                      ),
                      border: Border.all(
                        color: FaroColors.paper.withValues(alpha: 0.55),
                      ),
                      boxShadow: <BoxShadow>[
                        BoxShadow(
                          color: FaroColors.ink.withValues(alpha: 0.70),
                          blurRadius: 18,
                          spreadRadius: -14,
                          offset: const Offset(0, 12),
                        ),
                      ],
                    ),
                    child: Center(
                      child: Icon(
                        mingCuteIconsMap[_selectedIconKey] ??
                            MingCuteIcons.mgc_sailboat_fill,
                        size: 26,
                        color: ink,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Text(
                          'Color de etiqueta',
                          style: FaroText.microLabel.copyWith(
                            fontSize: 9.5,
                            height: 12 / 9.5,
                            letterSpacing: 1.425,
                            color: FaroColors.ink.withValues(alpha: 0.62),
                          ),
                        ),
                        const SizedBox(height: 4),
                        ValueListenableBuilder<TextEditingValue>(
                          valueListenable: _titleCtrl,
                          builder: (_, value, __) {
                            final trimmed = value.text.trim();
                            final previewTitle = trimmed.isEmpty
                                ? (isEdit
                                    ? 'Editar Actividad'
                                    : 'Nueva Actividad')
                                : trimmed;
                            return Text(
                              previewTitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: FaroText.bodyMd.copyWith(
                                fontSize: 13.5,
                                height: 16.2 / 13.5,
                                fontWeight: FontWeight.w900,
                                letterSpacing: -0.2025,
                                color: FaroColors.ink,
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: FaroColors.paper,
                      border: Border.all(
                        color: FaroColors.ink.withValues(alpha: 0.08),
                      ),
                      boxShadow: <BoxShadow>[
                        BoxShadow(
                          color: FaroColors.ink.withValues(alpha: 0.55),
                          blurRadius: 12,
                          spreadRadius: -10,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Center(
                      child: Icon(
                        MingCuteIcons.mgc_check_line,
                        size: 15,
                        color: _selectedColor,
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

  Widget _buildSwatchRow({
    required String label,
    required String semanticPrefix,
    required List<Color> colors,
    required bool reduceMotion,
  }) {
    return Row(
      children: <Widget>[
        SizedBox(
          width: 86,
          child: Text(
            label,
            style: FaroText.microLabel.copyWith(
              fontSize: 9.5,
              height: 12 / 9.5,
              letterSpacing: 1.52,
              color: FaroColors.ink.withValues(alpha: 0.62),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              for (int i = 0; i < colors.length; i++)
                _FaroSwatch(
                  color: colors[i],
                  selected:
                      _selectedColor.toARGB32() == colors[i].toARGB32(),
                  semanticLabel: '$semanticPrefix ${i + 1}',
                  reduceMotion: reduceMotion,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    setState(() => _selectedColor = colors[i]);
                  },
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildIconSection(bool reduceMotion) {
    final filtered = mingCuteIconsMap.keys
        .where(
          (k) =>
              _iconSearchQuery.isEmpty || k.contains(_iconSearchQuery),
        )
        .toList();
    final selectedIcon = mingCuteIconsMap[_selectedIconKey];
    final selectedInk = _inkOn(_selectedColor);
    final iconName = _selectedIconKey
        .replaceAll('mgc_', '')
        .replaceAll('_', ' ');

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          _sectionTitle(
            title: 'Ícono de la actividad',
            icon: MingCuteIcons.mgc_star_fill,
            background: FaroColors.mint.withValues(alpha: 0.90),
            foreground: FaroColors.mintInk,
          ),
          const SizedBox(height: 10),
          _FaroTextField(
            controller: _iconSearchCtrl,
            hint: 'Buscar ícono...',
            semanticLabel: 'Buscar ícono',
            icon: MingCuteIcons.mgc_search_line,
            iconBackground: FaroColors.lavenderDeep.withValues(alpha: 0.10),
            iconForeground: FaroColors.purpleInk,
          ),
          if (selectedIcon != null) ...<Widget>[
            const SizedBox(height: 12),
            Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(24),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: <Color>[
                    Color.alphaBlend(
                      _selectedColor.withValues(alpha: 0.16),
                      FaroColors.paper,
                    ),
                    FaroColors.paper,
                  ],
                ),
                border: Border.all(
                  color: FaroColors.ink.withValues(alpha: 0.08),
                ),
                boxShadow: FaroShadows.card,
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(24),
                child: Stack(
                  children: <Widget>[
                    Positioned(
                      right: -28,
                      top: -46,
                      child: IgnorePointer(
                        child: Container(
                          width: 120,
                          height: 120,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: RadialGradient(
                              colors: <Color>[
                                FaroColors.paper.withValues(alpha: 0.62),
                                FaroColors.paper.withValues(alpha: 0),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(12, 11, 12, 11),
                      child: Row(
                        children: <Widget>[
                          Container(
                            width: 62,
                            height: 62,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(
                                FaroRadii.squircle,
                              ),
                              gradient: LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: <Color>[
                                  Color.alphaBlend(
                                    FaroColors.paper.withValues(alpha: 0.40),
                                    _selectedColor,
                                  ),
                                  _selectedColor,
                                ],
                              ),
                              border: Border.all(
                                color:
                                    FaroColors.paper.withValues(alpha: 0.55),
                              ),
                              boxShadow: <BoxShadow>[
                                BoxShadow(
                                  color: FaroColors.ink.withValues(alpha: 0.70),
                                  blurRadius: 20,
                                  spreadRadius: -14,
                                  offset: const Offset(0, 14),
                                ),
                              ],
                            ),
                            child: Center(
                              child: _BounceOnChange(
                                trigger: _selectedIconKey,
                                reduceMotion: reduceMotion,
                                child: Icon(
                                  selectedIcon,
                                  size: 32,
                                  color: selectedInk,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: <Widget>[
                                Text(
                                  iconName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: FaroText.bodyMd.copyWith(
                                    fontSize: 14.5,
                                    height: 1.15,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: -0.29,
                                    color: FaroColors.ink,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Ícono de la actividad',
                                  style: FaroText.microLabel.copyWith(
                                    fontSize: 9.5,
                                    height: 12 / 9.5,
                                    letterSpacing: 1.425,
                                    color: FaroColors.ink
                                        .withValues(alpha: 0.62),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          Container(
                            width: 30,
                            height: 30,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: FaroColors.paper,
                              border: Border.all(
                                color: FaroColors.ink.withValues(alpha: 0.08),
                              ),
                            ),
                            child: Center(
                              child: Icon(
                                MingCuteIcons.mgc_check_line,
                                size: 15,
                                color: _selectedColor,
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
          ],
          const SizedBox(height: 12),
          _FaroCard(
            radius: 26,
            padding: const EdgeInsets.all(10),
            borderColor: FaroColors.hairline.withValues(alpha: 0.9),
            gradientColors: <Color>[
              FaroColors.paper.withValues(alpha: 0.96),
              FaroColors.paper,
            ],
            child: SizedBox(
              height: 180,
              child: _IconGridEntrance(
                itemCount: filtered.length,
                itemBuilder: (context, i) {
                  final key = filtered[i];
                  final isSelected = _selectedIconKey == key;
                  final pastel = _iconTint(i);
                  final name = key
                      .replaceAll('mgc_', '')
                      .replaceAll('_', ' ');
                  return _IconCell(
                    icon: mingCuteIconsMap[key] ?? MingCuteIcons.mgc_star_line,
                    selected: isSelected,
                    tintBackground: pastel.$1,
                    tintInk: pastel.$2,
                    selectedColor: _selectedColor,
                    reduceMotion: reduceMotion,
                    semanticLabel: 'Elegir ícono $name',
                    onTap: () {
                      HapticFeedback.selectionClick();
                      setState(() => _selectedIconKey = key);
                    },
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  (Color, Color) _iconTint(int index) {
    switch (index % 6) {
      case 0:
        return (
          Color.alphaBlend(
            FaroColors.lavender.withValues(alpha: 0.58),
            FaroColors.paper,
          ),
          FaroColors.purpleInk,
        );
      case 1:
        return (
          Color.alphaBlend(
            FaroColors.butter.withValues(alpha: 0.58),
            FaroColors.paper,
          ),
          FaroColors.faceInk,
        );
      case 2:
        return (
          Color.alphaBlend(
            FaroColors.mint.withValues(alpha: 0.58),
            FaroColors.paper,
          ),
          FaroColors.mintInk,
        );
      case 3:
        return (
          Color.alphaBlend(
            FaroColors.pinkSoft.withValues(alpha: 0.58),
            FaroColors.paper,
          ),
          FaroColors.pinkInk,
        );
      case 4:
        return (
          Color.alphaBlend(
            FaroColors.peach.withValues(alpha: 0.58),
            FaroColors.paper,
          ),
          FaroColors.faceInk,
        );
      default:
        return (
          Color.alphaBlend(
            FaroColors.purpleTint.withValues(alpha: 0.72),
            FaroColors.paper,
          ),
          FaroColors.purpleInk,
        );
    }
  }

  Widget _buildSaveBar(bool isEdit, double bottomPadding) {
    final label = _isSaving
        ? 'Guardando…'
        : (isEdit ? 'Actualizar Actividad' : 'Guardar Actividad');
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: <Color>[
            FaroColors.surface.withValues(alpha: 0),
            FaroColors.surface.withValues(alpha: 0.88),
            FaroColors.surface,
          ],
          stops: const <double>[0, 0.42, 0.66],
        ),
      ),
      padding: EdgeInsets.fromLTRB(16, 36, 16, bottomPadding + 16),
      child: _Pressable(
        semanticLabel: label,
        onTap: _isSaving ? null : _save,
        scale: 0.96,
        child: Container(
          constraints: const BoxConstraints(minHeight: 56),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: _isSaving
                ? FaroColors.ink.withValues(alpha: 0.70)
                : FaroColors.ink,
            borderRadius: BorderRadius.circular(FaroRadii.full),
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: FaroColors.paper.withValues(alpha: 0.18),
                offset: const Offset(0, 1),
              ),
              BoxShadow(
                color: FaroColors.ink.withValues(alpha: 0.90),
                blurRadius: 26,
                spreadRadius: -16,
                offset: const Offset(0, 16),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              const Icon(
                MingCuteIcons.mgc_check_circle_line,
                size: 19,
                color: FaroColors.paper,
              ),
              const SizedBox(width: 9),
              Text(
                label,
                style: FaroText.bodyMd.copyWith(
                  fontSize: 14,
                  height: 17 / 14,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.14,
                  color: FaroColors.paper,
                ),
              ),
              if (_isSaving) ...<Widget>[
                const SizedBox(width: 8),
                _SavingDots(reduceMotion: reduceMotion),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// Faro primitives (self-contained to this screen)
// -----------------------------------------------------------------------------

class _RevealUp extends StatefulWidget {
  const _RevealUp({required this.index, required this.child});

  final int index;
  final Widget child;

  @override
  State<_RevealUp> createState() => _RevealUpState();
}

class _RevealUpState extends State<_RevealUp>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _curve;
  bool _started = false;

  @override
  void initState() {
    super.initState();
    final delay = FaroMotion.stagger * widget.index;
    final total = delay + FaroMotion.page;
    _controller = AnimationController(vsync: this, duration: total);
    final totalMs = total.inMilliseconds;
    final begin = totalMs == 0 ? 0.0 : delay.inMilliseconds / totalMs;
    _curve = CurvedAnimation(
      parent: _controller,
      curve: Interval(begin.clamp(0.0, 1.0), 1.0, curve: FaroMotion.ease),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (reduce) {
      _controller.value = 1;
    } else if (!_started) {
      _started = true;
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
    return AnimatedBuilder(
      animation: _curve,
      builder: (context, child) {
        final t = _curve.value;
        return Opacity(
          opacity: t,
          child: Transform.translate(
            offset: Offset(0, 8 * (1 - t)),
            child: child,
          ),
        );
      },
      child: widget.child,
    );
  }
}

class _Pressable extends StatefulWidget {
  const _Pressable({
    required this.child,
    required this.onTap,
    this.scale = 0.985,
    this.semanticLabel,
    this.toggled,
  });

  final Widget child;
  final VoidCallback? onTap;
  final double scale;
  final String? semanticLabel;
  final bool? toggled;

  @override
  State<_Pressable> createState() => _PressableState();
}

class _PressableState extends State<_Pressable> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (_pressed == value || !mounted) return;
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final enabled = widget.onTap != null;
    final scale = (!reduce && _pressed && enabled) ? widget.scale : 1.0;
    final body = Listener(
      behavior: HitTestBehavior.opaque,
      onPointerDown: enabled ? (_) => _setPressed(true) : null,
      onPointerUp: (_) => _setPressed(false),
      onPointerCancel: (_) => _setPressed(false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        excludeFromSemantics: true,
        onTap: widget.onTap,
        onTapCancel: () => _setPressed(false),
        child: AnimatedScale(
          scale: scale,
          duration: reduce ? Duration.zero : FaroMotion.press,
          curve: FaroMotion.ease,
          child: widget.child,
        ),
      ),
    );
    if (widget.semanticLabel == null) return body;
    return Semantics(
      container: true,
      button: true,
      enabled: enabled,
      label: widget.semanticLabel,
      toggled: widget.toggled,
      onTap: widget.onTap,
      child: ExcludeSemantics(child: body),
    );
  }
}

class _ErrorShake extends StatelessWidget {
  const _ErrorShake({
    super.key,
    required this.reduceMotion,
    required this.child,
  });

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

class _SavingDots extends StatefulWidget {
  const _SavingDots({required this.reduceMotion});

  final bool reduceMotion;

  @override
  State<_SavingDots> createState() => _SavingDotsState();
}

class _SavingDotsState extends State<_SavingDots>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (reduce) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            for (int i = 0; i < 3; i++) ...<Widget>[
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: FaroColors.paper.withValues(
                    alpha: widget.reduceMotion ? 0.8 : _dotAlpha(i),
                  ),
                ),
              ),
              if (i != 2) const SizedBox(width: 4),
            ],
          ],
        );
      },
    );
  }

  double _dotAlpha(int index) {
    final phase = (_controller.value + index * 0.21) % 1.0;
    final wave = 0.5 - 0.5 * math.cos(phase * 2 * math.pi);
    return 0.35 + 0.65 * wave;
  }
}

class _BounceOnChange extends StatefulWidget {
  const _BounceOnChange({
    required this.trigger,
    required this.reduceMotion,
    required this.child,
  });

  final Object? trigger;
  final bool reduceMotion;
  final Widget child;

  @override
  State<_BounceOnChange> createState() => _BounceOnChangeState();
}

class _BounceOnChangeState extends State<_BounceOnChange>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: FaroMotion.bounce,
      value: 1,
    );
  }

  @override
  void didUpdateWidget(covariant _BounceOnChange oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.trigger != widget.trigger) {
      if (widget.reduceMotion) {
        _controller.value = 1;
      } else {
        _controller.forward(from: 0);
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final t = _controller.value;
        final scale = 1 + 0.16 * math.sin(math.pi * t);
        return Transform.scale(scale: scale, child: child);
      },
      child: widget.child,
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
    this.gradientEnd,
  });

  final double size;
  final double radius;
  final Color background;
  final Color? gradientEnd;
  final Color foreground;
  final IconData icon;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        color: gradientEnd == null ? background : null,
        gradient: gradientEnd == null
            ? null
            : LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: <Color>[background, gradientEnd!],
              ),
        border: Border.all(
          color: FaroColors.paper.withValues(alpha: 0.55),
        ),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: FaroColors.ink.withValues(alpha: 0.10),
            blurRadius: 8,
            spreadRadius: -6,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Center(
        child: Icon(icon, size: iconSize, color: foreground),
      ),
    );
  }
}

class _FaroCard extends StatelessWidget {
  const _FaroCard({
    required this.child,
    this.padding = const EdgeInsets.all(14),
    this.radius = FaroRadii.card,
    this.washes = false,
    this.gradientColors,
    this.borderColor,
    this.boxShadow,
  });

  final Widget child;
  final EdgeInsets padding;
  final double radius;
  final bool washes;
  final List<Color>? gradientColors;
  final Color? borderColor;
  final List<BoxShadow>? boxShadow;

  @override
  Widget build(BuildContext context) {
    final colors = gradientColors ??
        <Color>[
          FaroColors.paper.withValues(alpha: 0.98),
          FaroColors.paper,
        ];
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(
          color: borderColor ?? FaroColors.paper.withValues(alpha: 0.95),
          width: 1.5,
        ),
        boxShadow: boxShadow ?? FaroShadows.card,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius - 1),
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: colors,
            ),
          ),
          child: Stack(
            children: <Widget>[
              if (washes) ...<Widget>[
                Positioned(
                  right: -50,
                  top: -60,
                  child: IgnorePointer(
                    child: Container(
                      width: 230,
                      height: 180,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: <Color>[
                            FaroColors.peach.withValues(alpha: 0.40),
                            FaroColors.peach.withValues(alpha: 0),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  left: -50,
                  bottom: -70,
                  child: IgnorePointer(
                    child: Container(
                      width: 240,
                      height: 200,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: <Color>[
                            FaroColors.lavender.withValues(alpha: 0.46),
                            FaroColors.lavender.withValues(alpha: 0),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
              Padding(padding: padding, child: child),
            ],
          ),
        ),
      ),
    );
  }
}

class _DottedDivider extends StatelessWidget {
  const _DottedDivider();

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: const Size(double.infinity, 3),
      painter: _DottedDividerPainter(),
    );
  }
}

class _DottedDividerPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = FaroColors.ink.withValues(alpha: 0.18)
      ..style = PaintingStyle.fill;
    final radius = (size.height / 2).clamp(0.8, 1.2);
    for (double x = radius; x < size.width; x += 4) {
      canvas.drawCircle(Offset(x, size.height / 2), radius, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _DottedDividerPainter oldDelegate) => false;
}

class _FaroTextField extends StatefulWidget {
  const _FaroTextField({
    required this.controller,
    required this.hint,
    required this.icon,
    required this.iconBackground,
    required this.iconForeground,
    this.semanticLabel,
    this.maxLines = 1,
    this.error = false,
  });

  final TextEditingController controller;
  final String hint;
  final IconData icon;
  final Color iconBackground;
  final Color iconForeground;
  final String? semanticLabel;
  final int maxLines;
  final bool error;

  @override
  State<_FaroTextField> createState() => _FaroTextFieldState();
}

class _FaroTextFieldState extends State<_FaroTextField> {
  late final FocusNode _focusNode;
  bool _focused = false;

  @override
  void initState() {
    super.initState();
    _focusNode = FocusNode()..addListener(_handleFocus);
    _focused = _focusNode.hasFocus;
  }

  void _handleFocus() {
    if (!mounted) return;
    final focused = _focusNode.hasFocus;
    if (focused != _focused) setState(() => _focused = focused);
  }

  @override
  void dispose() {
    _focusNode.removeListener(_handleFocus);
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final isMultiline = widget.maxLines > 1;
    final borderColor = widget.error
        ? FaroColors.pinkInk
        : (_focused ? FaroColors.lavenderDeep : FaroColors.hairline);
    final leading = _Squircle(
      size: 34,
      radius: 12,
      background: widget.error
          ? FaroColors.pinkSoft.withValues(alpha: 0.75)
          : widget.iconBackground,
      foreground: widget.error ? FaroColors.pinkInk : widget.iconForeground,
      icon: widget.icon,
      iconSize: 17,
    );

    Widget field = TextField(
      controller: widget.controller,
      focusNode: _focusNode,
      maxLines: widget.maxLines,
      style: FaroText.bodyMd.copyWith(
        fontSize: 13.5,
        height: 1.5,
        fontWeight: FontWeight.w700,
        color: FaroColors.ink,
      ),
      cursorColor: FaroColors.lavenderDeep,
      decoration: InputDecoration(
        isCollapsed: true,
        border: InputBorder.none,
        hintText: widget.hint,
        hintStyle: FaroText.bodyMd.copyWith(
          fontSize: 13.5,
          height: 1.45,
          fontWeight: FontWeight.w600,
          color: FaroColors.ink.withValues(alpha: 0.62),
        ),
      ),
    );
    if (widget.semanticLabel != null) {
      field = Semantics(label: widget.semanticLabel, child: field);
    }

    final container = AnimatedContainer(
      duration: reduce ? Duration.zero : FaroMotion.state,
      curve: FaroMotion.ease,
      constraints: BoxConstraints(minHeight: isMultiline ? 118 : 54),
      padding: isMultiline
          ? const EdgeInsets.fromLTRB(8, 12, 12, 12)
          : const EdgeInsets.fromLTRB(8, 0, 12, 0),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: widget.error
              ? <Color>[
                  FaroColors.pinkSoft.withValues(alpha: 0.32),
                  FaroColors.pinkSoft.withValues(alpha: 0.32),
                ]
              : (widget.semanticLabel != null
                  ? <Color>[
                      FaroColors.paper.withValues(alpha: 0.95),
                      FaroColors.paper,
                    ]
                  : <Color>[
                      FaroColors.surfaceContainer,
                      FaroColors.paper,
                    ]),
          stops: const <double>[0, 0.46],
        ),
        borderRadius: BorderRadius.circular(FaroRadii.squircle),
        border: Border.all(color: borderColor, width: 1.5),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: FaroColors.ink.withValues(alpha: 0.07),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
          if (_focused && !widget.error)
            BoxShadow(
              color: FaroColors.lavenderDeep.withValues(alpha: 0.32),
              blurRadius: 0,
              spreadRadius: 3,
            ),
        ],
      ),
      child: Row(
        crossAxisAlignment:
            isMultiline ? CrossAxisAlignment.start : CrossAxisAlignment.center,
        children: <Widget>[
          Padding(
            padding: EdgeInsets.only(top: isMultiline ? 1 : 0),
            child: leading,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: isMultiline ? 0 : 12),
              child: field,
            ),
          ),
          if (widget.error) ...<Widget>[
            const SizedBox(width: 8),
            Container(
              width: 26,
              height: 26,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: FaroColors.pinkSoft,
              ),
              child: const Center(
                child: Icon(
                  MingCuteIcons.mgc_information_line,
                  size: 15,
                  color: FaroColors.pinkInk,
                ),
              ),
            ),
          ],
        ],
      ),
    );

    return container;
  }
}

class _FaroSwatch extends StatefulWidget {
  const _FaroSwatch({
    required this.color,
    required this.selected,
    required this.semanticLabel,
    required this.reduceMotion,
    required this.onTap,
  });

  final Color color;
  final bool selected;
  final String semanticLabel;
  final bool reduceMotion;
  final VoidCallback onTap;

  @override
  State<_FaroSwatch> createState() => _FaroSwatchState();
}

class _FaroSwatchState extends State<_FaroSwatch>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: FaroMotion.spring,
      value: 1,
    );
  }

  @override
  void didUpdateWidget(covariant _FaroSwatch oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.selected && !oldWidget.selected) {
      if (widget.reduceMotion) {
        _controller.value = 1;
      } else {
        _controller.forward(from: 0);
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduce =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    return _Pressable(
      semanticLabel: widget.semanticLabel,
      toggled: widget.selected,
      scale: 0.96,
      onTap: () {
        if (widget.selected && !reduce) {
          _controller.forward(from: 0);
        }
        widget.onTap();
      },
      child: SizedBox(
        width: 48,
        height: 48,
        child: Center(
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, child) {
              final t = _controller.value;
              final scale = t >= 1
                  ? 1.0
                  : (t < 0.4
                      ? 1 - 0.06 * (t / 0.4)
                      : 0.94 + 0.06 * ((t - 0.4) / 0.6));
              return Transform.scale(scale: scale, child: child);
            },
            child: AnimatedContainer(
              duration: reduce ? Duration.zero : FaroMotion.state,
              curve: FaroMotion.ease,
              width: 48,
              height: 48,
              padding: const EdgeInsets.all(5),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: FaroColors.paper,
                border: Border.all(
                  color: widget.selected
                      ? FaroColors.ink
                      : FaroColors.paper.withValues(alpha: 0),
                  width: 2,
                ),
              ),
              child: Container(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: <Color>[
                      Color.alphaBlend(
                        FaroColors.paper.withValues(alpha: 0.55),
                        widget.color,
                      ),
                      widget.color,
                    ],
                    stops: const <double>[0, 0.52],
                  ),
                  border: Border.all(
                    color: FaroColors.paper.withValues(alpha: 0.75),
                    width: 1.5,
                  ),
                  boxShadow: <BoxShadow>[
                    BoxShadow(
                      color: FaroColors.ink.withValues(alpha: 0.12),
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    ),
                    BoxShadow(
                      color: FaroColors.ink.withValues(alpha: 0.55),
                      blurRadius: 12,
                      spreadRadius: -8,
                      offset: const Offset(0, 7),
                    ),
                  ],
                ),
                child: widget.selected
                    ? Center(
                        child: Container(
                          width: 19,
                          height: 19,
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            color: FaroColors.paper,
                          ),
                          child: const Center(
                            child: Icon(
                              MingCuteIcons.mgc_check_line,
                              size: 11,
                              color: FaroColors.ink,
                            ),
                          ),
                        ),
                      )
                    : null,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _IconGridEntrance extends StatefulWidget {
  const _IconGridEntrance({
    required this.itemCount,
    required this.itemBuilder,
  });

  final int itemCount;
  final Widget Function(BuildContext context, int index) itemBuilder;

  @override
  State<_IconGridEntrance> createState() => _IconGridEntranceState();
}

class _IconGridEntranceState extends State<_IconGridEntrance>
    with SingleTickerProviderStateMixin {
  static const int _staggerCells = 11;
  late final AnimationController _controller;
  late final int _totalMs;
  bool _started = false;

  @override
  void initState() {
    super.initState();
    _totalMs =
        FaroMotion.page.inMilliseconds +
        FaroMotion.stagger.inMilliseconds * _staggerCells;
    _controller = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: _totalMs),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (reduce) {
      _controller.value = 1;
    } else if (!_started) {
      _started = true;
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
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final elapsed = _controller.value * _totalMs;
        return GridView.builder(
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 6,
            crossAxisSpacing: 8,
            mainAxisSpacing: 8,
          ),
          itemCount: widget.itemCount,
          itemBuilder: (ctx, i) {
            final delay =
                i.clamp(0, _staggerCells) *
                FaroMotion.stagger.inMilliseconds;
            final local =
                ((elapsed - delay) / FaroMotion.page.inMilliseconds)
                    .clamp(0.0, 1.0);
            final t = FaroMotion.ease.transform(local);
            return Opacity(
              opacity: t,
              child: Transform.translate(
                offset: Offset(0, 8 * (1 - t)),
                child: widget.itemBuilder(ctx, i),
              ),
            );
          },
        );
      },
    );
  }
}

class _IconCell extends StatefulWidget {
  const _IconCell({
    required this.icon,
    required this.selected,
    required this.tintBackground,
    required this.tintInk,
    required this.selectedColor,
    required this.reduceMotion,
    required this.semanticLabel,
    required this.onTap,
  });

  final IconData icon;
  final bool selected;
  final Color tintBackground;
  final Color tintInk;
  final Color selectedColor;
  final bool reduceMotion;
  final String semanticLabel;
  final VoidCallback onTap;

  @override
  State<_IconCell> createState() => _IconCellState();
}

class _IconCellState extends State<_IconCell>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: FaroMotion.bounce,
      value: 1,
    );
  }

  @override
  void didUpdateWidget(covariant _IconCell oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.selected && !oldWidget.selected) {
      if (widget.reduceMotion) {
        _controller.value = 1;
      } else {
        _controller.forward(from: 0);
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduce =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final selectedInk = _inkOn(widget.selectedColor);
    return _Pressable(
      semanticLabel: widget.semanticLabel,
      toggled: widget.selected,
      scale: 0.96,
      onTap: widget.onTap,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          final t = _controller.value;
          final scale = 1 + 0.16 * math.sin(math.pi * t);
          return Transform.scale(scale: scale, child: child);
        },
        child: AnimatedContainer(
          duration: reduce ? Duration.zero : FaroMotion.state,
          curve: FaroMotion.ease,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            gradient: widget.selected
                ? LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: <Color>[
                      Color.alphaBlend(
                        FaroColors.paper.withValues(alpha: 0.38),
                        widget.selectedColor,
                      ),
                      widget.selectedColor,
                    ],
                    stops: const <double>[0, 0.55],
                  )
                : LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: <Color>[
                      Color.alphaBlend(
                        FaroColors.paper.withValues(alpha: 0.42),
                        widget.tintBackground,
                      ),
                      widget.tintBackground,
                    ],
                    stops: const <double>[0, 0.55],
                  ),
            border: Border.all(
              color: widget.selected
                  ? widget.selectedColor
                  : FaroColors.paper.withValues(alpha: 0.72),
            ),
            boxShadow: widget.selected
                ? <BoxShadow>[
                    BoxShadow(
                      color: widget.selectedColor,
                      blurRadius: 0,
                      spreadRadius: 4,
                    ),
                    BoxShadow(
                      color: FaroColors.paper,
                      blurRadius: 0,
                      spreadRadius: 2,
                    ),
                    BoxShadow(
                      color: FaroColors.ink.withValues(alpha: 0.60),
                      blurRadius: 16,
                      spreadRadius: -12,
                      offset: const Offset(0, 10),
                    ),
                  ]
                : <BoxShadow>[
                    BoxShadow(
                      color: FaroColors.ink.withValues(alpha: 0.42),
                      blurRadius: 14,
                      spreadRadius: -12,
                      offset: const Offset(0, 8),
                    ),
                  ],
          ),
          child: Center(
            child: Icon(
              widget.icon,
              size: 21,
              color: widget.selected ? selectedInk : widget.tintInk,
            ),
          ),
        ),
      ),
    );
  }
}

class _AlarmSelectButton<T> extends StatefulWidget {
  const _AlarmSelectButton({
    required this.valueLabel,
    required this.selectedValue,
    required this.items,
    required this.semanticLabel,
    required this.reduceMotion,
    required this.onSelected,
  });

  final String valueLabel;
  final T selectedValue;
  final List<({T value, String label})> items;
  final String semanticLabel;
  final bool reduceMotion;
  final ValueChanged<T> onSelected;

  @override
  State<_AlarmSelectButton<T>> createState() => _AlarmSelectButtonState<T>();
}

class _AlarmSelectButtonState<T> extends State<_AlarmSelectButton<T>> {
  final GlobalKey _anchorKey = GlobalKey();

  Future<void> _open() async {
    final anchorContext = _anchorKey.currentContext;
    if (anchorContext == null) return;
    final box = anchorContext.findRenderObject() as RenderBox?;
    final overlay = Overlay.maybeOf(anchorContext);
    final overlayBox = overlay?.context.findRenderObject() as RenderBox?;
    if (box == null || overlayBox == null) return;
    final topLeft = box.localToGlobal(
      Offset(0, box.size.height + 4),
      ancestor: overlayBox,
    );
    final bottomRight = box.localToGlobal(
      Offset(box.size.width, box.size.height + 4),
      ancestor: overlayBox,
    );
    final position = RelativeRect.fromRect(
      Rect.fromPoints(topLeft, bottomRight),
      Offset.zero & overlayBox.size,
    );
    final picked = await showMenu<T>(
      context: anchorContext,
      position: position,
      color: FaroColors.paper,
      surfaceTintColor: FaroColors.paper.withValues(alpha: 0),
      elevation: 8,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(FaroRadii.squircle),
        side: BorderSide(color: FaroColors.hairline),
      ),
      popUpAnimationStyle: AnimationStyle(
        duration: widget.reduceMotion ? Duration.zero : FaroMotion.sheet,
        reverseDuration:
            widget.reduceMotion ? Duration.zero : FaroMotion.sheetClose,
      ),
      items: widget.items.map((item) {
        final selected = item.value == widget.selectedValue;
        return PopupMenuItem<T>(
          value: item.value,
          height: 46,
          padding: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
            child: Container(
              height: 44,
              padding: const EdgeInsets.symmetric(horizontal: 10),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(13),
                color: selected
                    ? FaroColors.lavender.withValues(alpha: 0.42)
                    : FaroColors.paper.withValues(alpha: 0),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  Text(
                    item.label,
                    style: FaroText.bodySm.copyWith(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                      color: selected
                          ? FaroColors.purpleInk
                          : FaroColors.muted,
                    ),
                  ),
                  if (selected)
                    const Icon(
                      MingCuteIcons.mgc_check_line,
                      size: 15,
                      color: FaroColors.purpleInk,
                    ),
                ],
              ),
            ),
          ),
        );
      }).toList(),
    );
    if (picked != null) widget.onSelected(picked);
  }

  @override
  Widget build(BuildContext context) {
    return _Pressable(
      semanticLabel: widget.semanticLabel,
      scale: 0.96,
      onTap: _open,
      child: Container(
        key: _anchorKey,
        constraints: const BoxConstraints(minHeight: 44),
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: <Color>[
              FaroColors.paper.withValues(alpha: 0.88),
              FaroColors.surfaceContainer,
            ],
          ),
          border: Border.all(
            color: FaroColors.hairline.withValues(alpha: 0.95),
            width: 1.5,
          ),
          boxShadow: <BoxShadow>[
            BoxShadow(
              color: FaroColors.ink.withValues(alpha: 0.45),
              blurRadius: 10,
              spreadRadius: -10,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            AnimatedSwitcher(
              duration: widget.reduceMotion
                  ? Duration.zero
                  : FaroMotion.state,
              switchInCurve: FaroMotion.ease,
              switchOutCurve: FaroMotion.ease,
              child: Text(
                widget.valueLabel,
                key: ValueKey<String>(widget.valueLabel),
                style: FaroText.bodyMd.copyWith(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: FaroColors.ink,
                ),
              ),
            ),
            const SizedBox(width: 6),
            const Icon(
              MingCuteIcons.mgc_down_line,
              size: 14,
              color: FaroColors.muted,
            ),
          ],
        ),
      ),
    );
  }
}

class _FormBackdrop extends StatelessWidget {
  const _FormBackdrop();

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: DecoratedBox(
        decoration: const BoxDecoration(color: FaroColors.surface),
        child: Stack(
          children: <Widget>[
            Positioned(
              left: -80,
              bottom: -60,
              child: _Wash(
                size: 300,
                color: FaroColors.mint,
                alpha: 0.85,
              ),
            ),
            Positioned(
              right: -90,
              top: -70,
              child: _Wash(
                size: 300,
                color: FaroColors.peach,
                alpha: 0.72,
              ),
            ),
            Positioned(
              right: -70,
              bottom: -80,
              child: _Wash(
                size: 260,
                color: FaroColors.pinkSoft,
                alpha: 0.48,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Wash extends StatelessWidget {
  const _Wash({
    required this.size,
    required this.color,
    required this.alpha,
  });

  final double size;
  final Color color;
  final double alpha;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size * 0.87,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: <Color>[
            color.withValues(alpha: alpha),
            color.withValues(alpha: 0),
          ],
        ),
      ),
    );
  }
}
