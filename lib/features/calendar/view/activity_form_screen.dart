import 'dart:convert';
import 'package:flutter/material.dart' hide TextField;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ming_cute_icons/ming_cute_icons.dart';
import 'package:flex_color_picker/flex_color_picker.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart'
    show Alert, Button, InputFeature, TextField, ToastLocation, showToast;
import 'package:vessel_app/database/database.dart';
import 'package:vessel_app/core/calendar_permissions.dart';
import 'package:vessel_app/shared/utils/ming_cute_icons_map.dart';
import '../models/activity_location.dart';
import '../widgets/location_picker_dialog.dart';
import '../viewmodel/calendar_vm.dart';

// ── Nautical Palette Constants ─────────────────
const _kBurgundy = Color(0xFF7E2742);
const _kTeal = Color(0xFF1A5C5F);
const _kParchment = Color(0xFFFAF6F2);
const _kParchmentCard = Color(0xFFFCFBF7);
const _kBorder = Color(0xFFF0E9D3);
const _kTextPrimary = Color(0xFF1C1B1B);
const _kTextSecondary = Color(0xFF544245);
const _kTextMuted = Color(0xFF877275);

// ─────────────────────────────────────────────
//  Model: a scheduled alarm entry
// ─────────────────────────────────────────────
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

// ─────────────────────────────────────────────
//  Screen
// ─────────────────────────────────────────────
class ActivityFormScreen extends ConsumerStatefulWidget {
  final Activity? activity;
  const ActivityFormScreen({super.key, this.activity});

  @override
  ConsumerState<ActivityFormScreen> createState() => _ActivityFormScreenState();
}

class _ActivityFormScreenState extends ConsumerState<ActivityFormScreen>
    with TickerProviderStateMixin {
  // Controllers
  late final TextEditingController _titleCtrl;
  late final TextEditingController _descCtrl;
  late final TextEditingController _locCtrl;
  final TextEditingController _iconSearchCtrl = TextEditingController();
  final ScrollController _timeScrollCtrl = ScrollController();

  // Form state
  late DateTime _selectedDate;
  late int _selectedHour;
  late int _selectedMinute;
  late Color _selectedColor;
  late String _selectedIconKey;
  String _iconSearchQuery = '';
  late ActivityLocation _activityLocation;

  // Alarms (multi)
  final List<_AlarmEntry> _alarms = [];

  bool _isSaving = false;

  // Time carousel: slots every 30 min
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
    _selectedColor = Color(act?.color ?? _kTeal.toARGB32());
    _selectedIconKey = act?.icon ?? 'mgc_sailboat_fill';

    if (act?.alarmsJson != null && act!.alarmsJson!.isNotEmpty) {
      try {
        final List<dynamic> decoded = jsonDecode(act.alarmsJson!);
        for (final item in decoded) {
          final val = item['value'] as int;
          final unitStr = item['unit'] as String;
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

    _timeSlots = List.generate(48, (i) {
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

  // ── Time helpers ─────────────────────────────
  int get _selectedSlotIndex {
    final totalMin = _selectedHour * 60 + _selectedMinute;
    return (totalMin ~/ 30).clamp(0, _timeSlots.length - 1);
  }

  void _scrollToSelected() {
    if (!_timeScrollCtrl.hasClients) return;
    final vw = _timeScrollCtrl.position.viewportDimension;
    final offset = _selectedSlotIndex * _slotWidth - vw / 2 + _slotWidth / 2;
    _timeScrollCtrl.animateTo(
      offset.clamp(0.0, _timeScrollCtrl.position.maxScrollExtent),
      duration: const Duration(milliseconds: 400),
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
    return '${h.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')} $ampm';
  }

  // ── Date / time pickers ──────────────────────
  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: ColorScheme.light(
            primary: _selectedColor,
            onPrimary: Colors.white,
            surface: _kParchmentCard,
            onSurface: _kTextPrimary,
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
          colorScheme: ColorScheme.light(
            primary: _selectedColor,
            onPrimary: Colors.white,
            surface: _kParchmentCard,
            onSurface: _kTextPrimary,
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

  // ── Alarm management ─────────────────────────
  void _addAlarm() {
    setState(
      () => _alarms.add(_AlarmEntry(value: 10, unit: _AlarmUnit.minutes)),
    );
  }

  void _removeAlarm(int i) {
    setState(() => _alarms.removeAt(i));
  }

  // ── Location management ──────────────────────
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

  // ── Save ─────────────────────────────────────
  Future<void> _save() async {
    final title = _titleCtrl.text.trim();
    if (title.isEmpty) {
      showToast(
        context: context,
        location: ToastLocation.topCenter,
        showDuration: const Duration(milliseconds: 3000),
        builder: (context, overlay) => const Alert.destructive(
          title: Text('El nombre de la actividad es obligatorio.'),
        ),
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

    // Serialize alarms
    final serializedAlarms = _alarms
        .map((e) => {'value': e.value, 'unit': e.unit.name})
        .toList();
    final alarmsJson = jsonEncode(serializedAlarms);

    // Runtime permissions (notifications / exact alarms). The activity is
    // always saved; a denial only changes the feedback we show.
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

    setState(() => _isSaving = false);
    if (!mounted) return;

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
        showToast(
          context: context,
          location: ToastLocation.topCenter,
          showDuration: const Duration(milliseconds: 3000),
          builder: (context, overlay) => const Alert(
            title: Text(
              'Actividad guardada, pero sin permiso de notificaciones la alarma puede no sonar. Activalo en Ajustes.',
            ),
          ),
        );
      } else if (_alarms.isNotEmpty && planned.isEmpty) {
        showToast(
          context: context,
          location: ToastLocation.topCenter,
          showDuration: const Duration(milliseconds: 3000),
          builder: (context, overlay) => const Alert(
            title: Text(
              'Actividad guardada, pero todas las alarmas ya quedaron en el pasado y no se programó ningún aviso.',
            ),
          ),
        );
      } else {
        showToast(
          context: context,
          location: ToastLocation.topCenter,
          showDuration: const Duration(milliseconds: 3000),
          builder: (context, overlay) => Alert(
            title: Text(
              widget.activity == null
                  ? 'Actividad creada exitosamente.'
                  : 'Actividad actualizada.',
            ),
          ),
        );
      }
      Navigator.of(context).pop(true);
    } else {
      final vmError = ref.read(calendarVmProvider).value?.errorMessage;
      showToast(
        context: context,
        location: ToastLocation.topCenter,
        showDuration: const Duration(milliseconds: 3000),
        builder: (context, overlay) => Alert.destructive(
          title: Text(vmError ?? 'Ocurrió un error al guardar.'),
        ),
      );
    }
  }

  // ─────────────────────────────────────────────
  //  BUILD
  // ─────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final isEdit = widget.activity != null;

    return Scaffold(
      backgroundColor: _kParchment,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(isEdit),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.only(bottom: 120),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const SizedBox(height: 16),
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
            ),
          ],
        ),
      ),
      bottomNavigationBar: _buildSaveButton(),
    );
  }

  Widget _buildHeader(bool isEdit) {
    return Container(
      padding: const EdgeInsets.fromLTRB(8, 12, 16, 12),
      decoration: const BoxDecoration(
        color: _kParchmentCard,
        border: Border(
          bottom: BorderSide(color: _kBorder, width: 1),
        ),
      ),
      child: Row(
        children: [
          Button.ghost(
            onPressed: () => Navigator.of(context).pop(),
            child: const Icon(
              MingCuteIcons.mgc_close_line,
              size: 22,
              color: _kTeal,
            ),
          ),
          Expanded(
            child: Text(
              isEdit ? 'Editar Actividad' : 'Nueva Actividad',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: 'serif',
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: _kBurgundy,
                letterSpacing: -0.3,
              ),
            ),
          ),
          Button.ghost(
            onPressed: _isSaving ? null : _save,
            child: const Text(
              'Guardar',
              style: TextStyle(
                color: _kBurgundy,
                fontWeight: FontWeight.bold,
                fontSize: 15,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Input fields ─────────────────────────────
  Widget _buildInputsSection() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: _kParchmentCard,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _kBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _field(
            controller: _titleCtrl,
            label: 'Nombre de la actividad',
            hint: 'ej. Carrera matutina, Reunión...',
            icon: MingCuteIcons.mgc_edit_line,
          ),
          const SizedBox(height: 14),
          _field(
            controller: _locCtrl,
            label: 'Ubicación',
            hint: 'Añadir ubicación o fijar en mapa...',
            icon: _activityLocation.hasCoordinates
                ? MingCuteIcons.mgc_map_pin_fill
                : MingCuteIcons.mgc_location_line,
            trailing: IconButton(
              icon: Icon(
                _activityLocation.hasCoordinates
                    ? MingCuteIcons.mgc_map_pin_fill
                    : MingCuteIcons.mgc_map_pin_line,
                size: 20,
                color: _activityLocation.hasCoordinates
                    ? _selectedColor
                    : _kTeal,
              ),
              onPressed: _openLocationPicker,
              tooltip: 'Fijar en mapa',
            ),
          ),
          if (_activityLocation.hasCoordinates) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: _selectedColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: _selectedColor.withValues(alpha: 0.25),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        MingCuteIcons.mgc_map_pin_fill,
                        size: 13,
                        color: _selectedColor,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'Lat: ${_activityLocation.latitude!.toStringAsFixed(4)}, Lng: ${_activityLocation.longitude!.toStringAsFixed(4)}',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: _selectedColor,
                        ),
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                GestureDetector(
                  onTap: () {
                    setState(() {
                      _activityLocation =
                          _activityLocation.copyWith(clearCoordinates: true);
                    });
                  },
                  child: const Text(
                    'Quitar coordenadas',
                    style: TextStyle(
                      fontSize: 11,
                      color: _kTextMuted,
                      decoration: TextDecoration.underline,
                    ),
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 14),
          _field(
            controller: _descCtrl,
            label: 'Notas',
            hint: 'Añadir notas o detalles...',
            icon: MingCuteIcons.mgc_align_left_line,
            maxLines: 2,
          ),
        ],
      ),
    );
  }

  Widget _field({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    Widget? trailing,
    int maxLines = 1,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: _kTextSecondary,
          ),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          maxLines: maxLines,
          style: const TextStyle(fontSize: 14, color: _kTextPrimary),
          placeholder: Text(hint, style: const TextStyle(color: _kTextMuted)),
          features: [
            InputFeature.leading(
              Icon(
                icon,
                size: 18,
                color: _selectedColor.withValues(alpha: 0.75),
              ),
            ),
            if (trailing != null) InputFeature.trailing(trailing),
          ],
        ),
      ],
    );
  }

  // ── Time carousel ────────────────────────────
  Widget _buildTimeSection() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Seleccionar Hora',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: _kTeal,
                ),
              ),
              GestureDetector(
                onTap: _pickTimeNative,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: _selectedColor.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(100),
                    border: Border.all(color: _selectedColor.withValues(alpha: 0.2)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        MingCuteIcons.mgc_alarm_2_line,
                        size: 14,
                        color: _selectedColor,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'Otro horario',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: _selectedColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (context, constraints) {
              final sidePadding = ((constraints.maxWidth - _slotWidth) / 2).clamp(0.0, 500.0);
              return Container(
                height: 76,
                decoration: BoxDecoration(
                  color: _kParchmentCard,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: _kBorder),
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
                        duration: const Duration(milliseconds: 200),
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
                              ? _selectedColor.withValues(alpha: 0.12)
                              : Colors.transparent,
                          border: isSelected
                              ? Border.all(
                                  color: _selectedColor,
                                  width: 1.5,
                                )
                              : Border.all(color: Colors.transparent),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Center(
                          child: Text(
                            _fmtSlot(slot),
                            style: TextStyle(
                              fontSize: isSelected ? 15 : 13,
                              fontWeight: isSelected
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              color: isSelected
                                  ? _selectedColor
                                  : _kTextMuted,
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

  // ── Date section ─────────────────────────────
  Widget _buildDateSection() {
    final months = [
      'Ene', 'Feb', 'Mar', 'Abr', 'May', 'Jun',
      'Jul', 'Ago', 'Sep', 'Oct', 'Nov', 'Dic',
    ];
    final weekdays = ['Lun', 'Mar', 'Mié', 'Jue', 'Vie', 'Sáb', 'Dom'];
    final dayName = weekdays[(_selectedDate.weekday - 1) % 7];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Fecha',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: _kTeal,
          ),
        ),
        const SizedBox(height: 10),
        GestureDetector(
          onTap: _pickDate,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: _kParchmentCard,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: _kBorder),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: _selectedColor.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    MingCuteIcons.mgc_calendar_line,
                    size: 18,
                    color: _selectedColor,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    '$dayName, ${_selectedDate.day} de ${months[_selectedDate.month - 1]} ${_selectedDate.year}',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: _kTextPrimary,
                    ),
                  ),
                ),
                const Icon(
                  MingCuteIcons.mgc_right_line,
                  size: 16,
                  color: _kTextMuted,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // ── Alarm section (multi-alarm) ───────────────
  Widget _buildAlarmSection() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Alarmas y Recordatorios',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: _kTeal,
                ),
              ),
              GestureDetector(
                onTap: _addAlarm,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: _selectedColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(100),
                    border: Border.all(color: _selectedColor.withValues(alpha: 0.25)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        MingCuteIcons.mgc_add_line,
                        size: 14,
                        color: _selectedColor,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'Agregar',
                        style: TextStyle(
                          fontSize: 12,
                          color: _selectedColor,
                          fontWeight: FontWeight.bold,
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
              child: Text(
                'Sin alarmas programadas. Tocá "Agregar" para recibir notificaciones.',
                style: const TextStyle(fontSize: 13, color: _kTextMuted),
              ),
            ),
          const SizedBox(height: 6),
          ..._alarms.asMap().entries.map((e) => _buildAlarmRow(e.key, e.value)),
        ],
      ),
    );
  }

  Widget _buildAlarmRow(int index, _AlarmEntry entry) {
    return Container(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: _kParchmentCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _kBorder),
      ),
      child: Row(
        children: [
          Icon(
            MingCuteIcons.mgc_alarm_2_line,
            size: 18,
            color: _selectedColor,
          ),
          const SizedBox(width: 10),
          // Value picker
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: _kBorder),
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
                style: const TextStyle(fontSize: 13, color: _kTextPrimary, fontWeight: FontWeight.w600),
              ),
            ),
          ),
          const SizedBox(width: 8),
          // Unit picker
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: _kBorder),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<_AlarmUnit>(
                value: entry.unit,
                isDense: true,
                items: _AlarmUnit.values
                    .map(
                      (u) => DropdownMenuItem(
                        value: u,
                        child: Text(
                          u.label,
                          style: const TextStyle(fontSize: 13),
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
                style: const TextStyle(fontSize: 13, color: _kTextPrimary, fontWeight: FontWeight.w600),
              ),
            ),
          ),
          const SizedBox(width: 6),
          const Text(
            'antes',
            style: TextStyle(fontSize: 12, color: _kTextSecondary),
          ),
          const Spacer(),
          // Remove button
          Button.ghost(
            onPressed: () => _removeAlarm(index),
            child: const Icon(
              MingCuteIcons.mgc_close_circle_line,
              size: 18,
              color: _kBurgundy,
            ),
          ),
        ],
      ),
    );
  }

  List<DropdownMenuItem<int>> _buildValueItems(_AlarmUnit unit) {
    final values = switch (unit) {
      _AlarmUnit.minutes => [5, 10, 15, 20, 30, 45],
      _AlarmUnit.hours => [1, 2, 3, 4, 5, 6, 12, 24],
      _AlarmUnit.days => [1, 2, 3, 5, 7],
      _AlarmUnit.weeks => [1, 2, 3, 4],
      _AlarmUnit.months => [1, 2, 3, 6, 12],
    };
    return values
        .map((v) => DropdownMenuItem(value: v, child: Text('$v')))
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

  // ── Color section (flex_color_picker) ─────────
  Widget _buildColorSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Color de etiqueta',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: _kTeal,
          ),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: _kParchmentCard,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: _kBorder),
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
            heading: const Text(
              'Color base',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 13,
                color: _kTextSecondary,
              ),
            ),
            subheading: const Text(
              'Tonos',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 13,
                color: _kTextSecondary,
              ),
            ),
            tonalSubheading: const Text(
              'Tonalidades',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 13,
                color: _kTextSecondary,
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

  // ── Icon section ─────────────────────────────
  Widget _buildIconSection() {
    final filtered = mingCuteIconsMap.keys
        .where((k) => _iconSearchQuery.isEmpty || k.contains(_iconSearchQuery))
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Ícono de la actividad',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: _kTeal,
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _iconSearchCtrl,
          placeholder: const Text('Buscar ícono...', style: TextStyle(color: _kTextMuted)),
          features: const [
            InputFeature.leading(
              Icon(
                MingCuteIcons.mgc_search_line,
                size: 18,
                color: _kTextMuted,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Container(
          height: 180,
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: _kParchmentCard,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: _kBorder),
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
              return InkWell(
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() => _selectedIconKey = key);
                },
                borderRadius: BorderRadius.circular(12),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  curve: Curves.easeOutCubic,
                  decoration: BoxDecoration(
                    color: isSelected ? _selectedColor : Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isSelected ? _selectedColor : _kBorder,
                    ),
                    boxShadow: isSelected
                        ? [
                            BoxShadow(
                              color: _selectedColor.withValues(alpha: 0.35),
                              blurRadius: 6,
                              offset: const Offset(0, 3),
                            ),
                          ]
                        : null,
                  ),
                  child: AnimatedScale(
                    duration: const Duration(milliseconds: 200),
                    scale: isSelected ? 1.15 : 1.0,
                    child: Icon(
                      mingCuteIconsMap[key],
                      color: isSelected ? Colors.white : _kTextSecondary,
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
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: _selectedColor,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: _selectedColor.withValues(alpha: 0.3),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Icon(
                    mingCuteIconsMap[_selectedIconKey],
                    color: Colors.white,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  _selectedIconKey.replaceAll('mgc_', '').replaceAll('_', ' '),
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: _kTextSecondary,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  // ── Divider ──────────────────────────────────
  Widget _buildSectionDivider() {
    return Container(
      height: 1,
      color: _kBorder.withValues(alpha: 0.6),
      margin: const EdgeInsets.symmetric(vertical: 4),
    );
  }

  // ── Bottom save button ────────────────────────
  Widget _buildSaveButton() {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0x00FAF6F2), Color(0xFFFAF6F2)],
        ),
      ),
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
      child: Button.primary(
        onPressed: _isSaving ? null : _save,
        child: _isSaving
            ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  color: Colors.white,
                  strokeWidth: 2,
                ),
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(MingCuteIcons.mgc_check_circle_line, size: 20),
                  const SizedBox(width: 10),
                  Text(
                    widget.activity == null
                        ? 'Guardar Actividad'
                        : 'Actualizar Actividad',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.2,
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
