import 'package:flutter/material.dart'
    hide AlertDialog, Card, TextField, showDialog;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:ming_cute_icons/ming_cute_icons.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart'
    show
        Alert,
        AlertDialog,
        Button,
        Card,
        InputFeature,
        TextField,
        ToastLocation,
        showDialog,
        showToast;
import 'package:vessel_app/database/database.dart';
import 'dart:math' as math;
import 'dart:convert';
import 'activity_form_screen.dart';
import 'activity_timeline_screen.dart';
import '../models/activity_location.dart';
import '../widgets/location_picker_dialog.dart';
import '../viewmodel/calendar_vm.dart';

// ─── Nautical Palette ────────────────────────────────────────────────────────
const _kBurgundy = Color(0xFF7E2742);
const _kTealMedium = Color(0xFF1A5C5F);
const _kTealLight = Color(0xFFE6F3F3);
const _kParchmentBg = Color(0xFFFAF6F2);
const _kParchmentCard = Color(0xFFFCFBF7);
const _kBorder = Color(0xFFF0E9D3);
const _kTextPrimary = Color(0xFF1C1B1B);
const _kTextSecondary = Color(0xFF544245);
const _kTextMuted = Color(0xFF877275);

class CalendarScreen extends ConsumerStatefulWidget {
  const CalendarScreen({super.key});

  @override
  ConsumerState<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends ConsumerState<CalendarScreen>
    with TickerProviderStateMixin {
  late AnimationController _waveController;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  String _activeFilter = 'Today';

  @override
  void initState() {
    super.initState();
    _waveController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat();
    _searchController.addListener(() {
      setState(() {
        _searchQuery = _searchController.text;
      });
    });
    Future.microtask(() {
      ref.read(calendarVmProvider.notifier).refresh();
      // Re-program pending alarms lost to a reboot or a killed process.
      ref.read(calendarVmProvider.notifier).rescheduleOnStartup();
    });
  }

  @override
  void dispose() {
    _waveController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _openActivityForm(
    BuildContext context, {
    Activity? activity,
  }) async {
    final result = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => ActivityFormScreen(activity: activity),
        fullscreenDialog: true,
      ),
    );
    if (result == true && mounted) {
      ref.read(calendarVmProvider.notifier).refresh();
    }
  }

  void _showActivityDetailDialog(BuildContext context, Activity activity) {
    final color = Color(activity.color ?? _kBurgundy.toARGB32());

    showDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'DetailDialog',
      barrierColor: Colors.black.withValues(alpha: 0.35),
      builder: (dialogContext) {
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
                    // Top header block with the category color and icon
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
                              _getActivityIcon(activity.icon),
                              color: Colors.white,
                              size: 26,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            activity.title,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: _kTextPrimary,
                              fontFamily: 'serif',
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Detailed Information List
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
                      child: Column(
                        children: [
                          // Time & Date Row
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
                                              dialogContext,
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

                          // Description Row (only if present)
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

                          // Status indicator Row
                          _buildDetailRow(
                            icon: activity.isCompleted
                                ? MingCuteIcons.mgc_check_circle_line
                                : MingCuteIcons.mgc_time_line,
                            label: 'Estado de Tarea',
                            value: activity.isCompleted
                                ? 'Completada'
                                : 'Pendiente',
                            accentColor: activity.isCompleted
                                ? _kTealMedium
                                : Colors.orange,
                          ),

                          // Alarms Row (only if present)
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

                    // Actions row (Edit + Close buttons)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                      child: Row(
                        children: [
                          Expanded(
                            child: Button.outline(
                              onPressed: () {
                                Navigator.pop(dialogContext);
                                _openActivityForm(context, activity: activity);
                              },
                              leading: const Icon(
                                MingCuteIcons.mgc_edit_line,
                                size: 16,
                              ),
                              child: const Text('Editar'),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Button.primary(
                              onPressed: () => Navigator.pop(dialogContext),
                              child: const Text(
                                'Cerrar',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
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

  void showActivityEditorDialog(BuildContext context, {Activity? activity}) {
    final titleController = TextEditingController(text: activity?.title ?? '');
    final descController = TextEditingController(
      text: activity?.description ?? '',
    );
    final locController = TextEditingController(text: activity?.location ?? '');
    DateTime selectedDateTime =
        activity?.activityTime ??
        ref.read(calendarVmProvider).value?.selectedDay ??
        DateTime.now();
    int selectedColor = activity?.color ?? _kBurgundy.toARGB32();
    String selectedIcon = activity?.icon ?? 'sailboat';

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return AlertDialog(
              title: Text(
                activity == null ? 'Nueva Actividad' : 'Editar Actividad',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontFamily: 'serif',
                  color: _kBurgundy,
                ),
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextField(
                      controller: titleController,
                      placeholder: const Text('Título de la actividad'),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: descController,
                      placeholder: const Text('Descripción o notas (Opcional)'),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: locController,
                      placeholder: const Text('Ubicación (Opcional)'),
                      features: const [
                        InputFeature.leading(
                          Icon(
                            MingCuteIcons.mgc_location_line,
                            color: _kTealMedium,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),

                    // Date & Time pickers
                    Row(
                      children: [
                        Expanded(
                          child: InkWell(
                            onTap: () async {
                              final date = await showDatePicker(
                                context: context,
                                initialDate: selectedDateTime,
                                firstDate: DateTime(2000),
                                lastDate: DateTime(2100),
                              );
                              if (date != null) {
                                setModalState(() {
                                  selectedDateTime = DateTime(
                                    date.year,
                                    date.month,
                                    date.day,
                                    selectedDateTime.hour,
                                    selectedDateTime.minute,
                                  );
                                });
                              }
                            },
                            borderRadius: BorderRadius.circular(12),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 12,
                              ),
                              decoration: BoxDecoration(
                                color: _kParchmentBg,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: _kBorder),
                              ),
                              child: Row(
                                children: [
                                  const Icon(
                                    MingCuteIcons.mgc_calendar_line,
                                    size: 16,
                                    color: _kTealMedium,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    '${selectedDateTime.day.toString().padLeft(2, '0')}/${selectedDateTime.month.toString().padLeft(2, '0')}/${selectedDateTime.year}',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: InkWell(
                            onTap: () async {
                              final time = await showTimePicker(
                                context: context,
                                initialTime: TimeOfDay.fromDateTime(
                                  selectedDateTime,
                                ),
                              );
                              if (time != null) {
                                setModalState(() {
                                  selectedDateTime = DateTime(
                                    selectedDateTime.year,
                                    selectedDateTime.month,
                                    selectedDateTime.day,
                                    time.hour,
                                    time.minute,
                                  );
                                });
                              }
                            },
                            borderRadius: BorderRadius.circular(12),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 12,
                              ),
                              decoration: BoxDecoration(
                                color: _kParchmentBg,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: _kBorder),
                              ),
                              child: Row(
                                children: [
                                  const Icon(
                                    MingCuteIcons.mgc_time_line,
                                    size: 16,
                                    color: _kTealMedium,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    '${selectedDateTime.hour.toString().padLeft(2, '0')}:${selectedDateTime.minute.toString().padLeft(2, '0')}',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),

                    // Color Choice
                    const Text(
                      'Color de Etiqueta',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                        color: _kTealMedium,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        0xFF7E2742,
                        0xFF9C3F59,
                        0xFF1A5C5F,
                        0xFF095050,
                        0xFFD94E34,
                        0xFFF2A154,
                      ].map((colorHex) {
                        final isSelected = selectedColor == colorHex;
                        return InkWell(
                          onTap: () =>
                              setModalState(() => selectedColor = colorHex),
                          borderRadius: BorderRadius.circular(16),
                          child: Container(
                            width: 32,
                            height: 32,
                            decoration: BoxDecoration(
                              color: Color(colorHex),
                              shape: BoxShape.circle,
                              border: isSelected
                                  ? Border.all(
                                      color: _kTextPrimary,
                                      width: 2.5,
                                    )
                                  : null,
                            ),
                            child: isSelected
                                ? const Icon(
                                    MingCuteIcons.mgc_check_line,
                                    color: Colors.white,
                                    size: 16,
                                  )
                                : null,
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 14),
                    // Icon Choice
                    const Text(
                      'Ícono',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                        color: _kTealMedium,
                      ),
                    ),
                    const SizedBox(height: 8),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          'sailboat',
                          'compass',
                          'lighthouse',
                          'anchor',
                          'study',
                          'social',
                          'health',
                          'travel',
                        ].map((iconName) {
                          final isSelected = selectedIcon == iconName;
                          return Padding(
                            padding: const EdgeInsets.only(right: 8.0),
                            child: InkWell(
                              onTap: () => setModalState(
                                () => selectedIcon = iconName,
                              ),
                              borderRadius: BorderRadius.circular(8),
                              child: Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: isSelected
                                      ? _kTealMedium.withValues(alpha: 0.15)
                                      : _kParchmentBg,
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: isSelected ? _kTealMedium : _kBorder,
                                  ),
                                ),
                                child: Icon(
                                  _getActivityIcon(iconName),
                                  color: isSelected
                                      ? _kTealMedium
                                      : _kTextSecondary,
                                  size: 20,
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                Button.ghost(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('Cancelar'),
                ),
                Button.primary(
                  onPressed: () async {
                    final title = titleController.text.trim();
                    if (title.isEmpty) {
                      showToast(
                        context: context,
                        location: ToastLocation.topCenter,
                        showDuration: const Duration(milliseconds: 3000),
                        builder: (context, overlay) => const Alert.destructive(
                          title: Text('El título es obligatorio'),
                        ),
                      );
                      return;
                    }

                    bool success;
                    if (activity == null) {
                      success = await ref
                          .read(calendarVmProvider.notifier)
                          .addActivity(
                            title: title,
                            time: selectedDateTime,
                            description: descController.text.trim().isEmpty
                                ? null
                                : descController.text.trim(),
                            location: locController.text.trim().isEmpty
                                ? null
                                : locController.text.trim(),
                            color: selectedColor,
                            icon: selectedIcon,
                          );
                    } else {
                      success = await ref
                          .read(calendarVmProvider.notifier)
                          .updateActivity(
                            id: activity.id,
                            title: title,
                            time: selectedDateTime,
                            description: descController.text.trim().isEmpty
                                ? null
                                : descController.text.trim(),
                            location: locController.text.trim().isEmpty
                                ? null
                                : locController.text.trim(),
                            color: selectedColor,
                            icon: selectedIcon,
                            isCompleted: activity.isCompleted,
                          );
                    }

                    if (!context.mounted) return;
                    if (success) {
                      Navigator.pop(dialogContext);
                      showToast(
                        context: context,
                        location: ToastLocation.topCenter,
                        showDuration: const Duration(milliseconds: 3000),
                        builder: (context, overlay) => Alert(
                          title: Text(
                            activity == null
                                ? '¡Actividad creada!'
                                : '¡Actividad actualizada!',
                          ),
                        ),
                      );
                    } else {
                      final vmError = ref
                          .read(calendarVmProvider)
                          .value
                          ?.errorMessage;
                      showToast(
                        context: context,
                        location: ToastLocation.topCenter,
                        showDuration: const Duration(milliseconds: 3000),
                        builder: (context, overlay) => Alert.destructive(
                          title: Text(
                            vmError ?? 'Ocurrió un error al guardar.',
                          ),
                        ),
                      );
                    }
                  },
                  child: const Text('Guardar'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final stateAsync = ref.watch(calendarVmProvider);

    return Scaffold(
      backgroundColor: _kParchmentBg,
      body: stateAsync.when(
        data: (state) => _buildContent(context, state),
        loading: () => const Center(
          child: CircularProgressIndicator(color: _kTealMedium),
        ),
        error: (err, stack) => Center(child: Text('Error: $err')),
      ),
    );
  }

  String _getGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Buen día,';
    if (hour < 18) return 'Buenas tardes,';
    return 'Buenas noches,';
  }

  Widget _buildContent(BuildContext context, CalendarState state) {
    final vm = ref.read(calendarVmProvider.notifier);
    final user = state.userProfile;
    final userName = user?.fullName ?? 'Sam';
    final wavePhase = _waveController.value * 2 * math.pi;

    // Filter activities by _activeFilter and search query
    final filteredActivities = state.activities.where((act) {
      if (_searchQuery.isNotEmpty) {
        final titleMatches = act.title.toLowerCase().contains(
          _searchQuery.toLowerCase(),
        );
        final descMatches =
            act.description?.toLowerCase().contains(
              _searchQuery.toLowerCase(),
            ) ??
            false;
        if (!titleMatches && !descMatches) return false;
      }

      final selectedDay = state.selectedDay;
      final isSelectedDay =
          act.activityTime.year == selectedDay.year &&
          act.activityTime.month == selectedDay.month &&
          act.activityTime.day == selectedDay.day;

      if (_activeFilter == 'Today') {
        return isSelectedDay;
      } else if (_activeFilter == 'Scheduled') {
        final startOfSelected = DateTime(
          selectedDay.year,
          selectedDay.month,
          selectedDay.day,
        );
        final isOnOrAfterSelected =
            act.activityTime.isAfter(startOfSelected) || isSelectedDay;
        return isOnOrAfterSelected && !act.isCompleted;
      } else if (_activeFilter == 'Pending') {
        return !act.isCompleted;
      } else if (_activeFilter == 'Completed') {
        return act.isCompleted;
      }
      return true;
    }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Waves Header
        Container(
          decoration: const BoxDecoration(
            color: _kParchmentCard,
            border: Border(
              bottom: BorderSide(color: _kBorder, width: 1),
            ),
          ),
          child: Stack(
            children: [
              Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                height: 35,
                child: AnimatedBuilder(
                  animation: _waveController,
                  builder: (context, child) => CustomPaint(
                    painter: HeaderWavePainter(
                      wavePhase: _waveController.value * 2 * math.pi,
                      waveColor1: const Color(
                        0xFFD9C693,
                      ).withValues(alpha: 0.12),
                      waveColor2: _kTealMedium.withValues(alpha: 0.06),
                    ),
                  ),
                ),
              ),
              SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // User profile row
                      Row(
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: _kTealLight,
                              shape: BoxShape.circle,
                              border: Border.all(color: _kBorder),
                            ),
                            child: const Icon(
                              MingCuteIcons.mgc_sailboat_fill,
                              color: _kTealMedium,
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _getGreeting(),
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: _kTextMuted,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              Text(
                                userName,
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold,
                                  color: _kTextPrimary,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      // Serif slogan text
                      const Text(
                        'Organiza tu día\nde manera consciente.',
                        style: TextStyle(
                          fontSize: 28,
                          height: 1.2,
                          fontWeight: FontWeight.bold,
                          color: _kBurgundy,
                          fontFamily: 'serif',
                          letterSpacing: -0.5,
                        ),
                      ),
                      const SizedBox(height: 18),
                      // Search and buttons row
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _searchController,
                              style: const TextStyle(fontSize: 14),
                              placeholder: const Text(
                                "Planeemos algo...",
                                style: TextStyle(color: _kTextMuted),
                              ),
                              features: const [
                                InputFeature.leading(
                                  Icon(
                                    MingCuteIcons.mgc_search_line,
                                    color: _kTextMuted,
                                    size: 18,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 10),
                          // Calendar selection button
                          GestureDetector(
                            onTap: () async {
                              final pickedDate = await showDatePicker(
                                context: context,
                                initialDate: state.selectedDay,
                                firstDate: DateTime(2000),
                                lastDate: DateTime(2100),
                              );
                              if (pickedDate != null) {
                                vm.selectDay(pickedDate);
                                setState(() {
                                  _activeFilter = 'Today';
                                });
                              }
                            },
                            child: Container(
                              width: 44,
                              height: 44,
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
                              child: const Icon(
                                MingCuteIcons.mgc_calendar_line,
                                color: _kTealMedium,
                                size: 19,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          // Add button
                          GestureDetector(
                            onTap: () => _openActivityForm(context),
                            child: Container(
                              width: 44,
                              height: 44,
                              decoration: const BoxDecoration(
                                color: _kBurgundy,
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color: Color(0x337E2742),
                                    blurRadius: 8,
                                    offset: Offset(0, 3),
                                  ),
                                ],
                              ),
                              child: const Icon(
                                MingCuteIcons.mgc_add_line,
                                color: Colors.white,
                                size: 22,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),

        // Filters horizontal list + Timeline button
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 14),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                _buildFilterButton('Today', 'Hoy'),
                const SizedBox(width: 8),
                _buildFilterButton('Scheduled', 'Programado'),
                const SizedBox(width: 8),
                _buildFilterButton('Pending', 'Pendientes'),
                const SizedBox(width: 8),
                _buildFilterButton('Completed', 'Completadas'),
                const SizedBox(width: 12),
                // Separator
                Container(width: 1, height: 26, color: _kBorder),
                const SizedBox(width: 12),
                // Agenda Diaria → Timeline screen
                GestureDetector(
                  onTap: () => Navigator.of(context, rootNavigator: true).push(
                    PageRouteBuilder(
                      pageBuilder: (ctx, animation, secondaryAnimation) =>
                          const ActivityTimelineScreen(),
                      transitionsBuilder: (ctx, animation, secondaryAnimation, child) {
                        return SlideTransition(
                          position:
                              Tween<Offset>(
                                begin: const Offset(1, 0),
                                end: Offset.zero,
                              ).animate(
                                CurvedAnimation(
                                  parent: animation,
                                  curve: Curves.easeOutCubic,
                                ),
                              ),
                          child: child,
                        );
                      },
                      transitionDuration: const Duration(milliseconds: 300),
                    ),
                  ),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 9,
                    ),
                    decoration: BoxDecoration(
                      color: _kTealLight,
                      borderRadius: BorderRadius.circular(100),
                      border: Border.all(
                        color: _kTealMedium.withValues(alpha: 0.25),
                      ),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          MingCuteIcons.mgc_calendar_time_add_line,
                          size: 15,
                          color: _kTealMedium,
                        ),
                        SizedBox(width: 6),
                        Text(
                          'Agenda Diaria',
                          style: TextStyle(
                            color: _kTealMedium,
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),

        // Activities List or Empty state
        Expanded(
          child: filteredActivities.isEmpty
              ? SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 36.0),
                    child: EmptyNauticalState(
                      wavePhase: wavePhase,
                      onAddPressed: () => _openActivityForm(context),
                    ),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 100),
                  itemCount: filteredActivities.length,
                  itemBuilder: (context, idx) {
                    final act = filteredActivities[idx];
                    final color = Color(act.color ?? _kBurgundy.toARGB32());

                    return Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: Card(
                        padding: EdgeInsets.zero,
                        child: InkWell(
                          onTap: () => _showActivityDetailDialog(context, act),
                          borderRadius: BorderRadius.circular(20),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(20),
                            child: Container(
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(color: _kBorder),
                              ),
                              child: Stack(
                                children: [
                                  // Left Accent Bar
                                  Positioned(
                                    left: 0,
                                    top: 0,
                                    bottom: 0,
                                    width: 5,
                                    child: Container(color: color),
                                  ),
                                  // Content Row
                                  Padding(
                                    padding: const EdgeInsets.all(16),
                                    child: Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        const SizedBox(width: 6),
                                        // Icon circle
                                        Container(
                                          width: 44,
                                          height: 44,
                                          decoration: BoxDecoration(
                                            color: color.withValues(alpha: 0.12),
                                            shape: BoxShape.circle,
                                          ),
                                          child: Icon(
                                            _getActivityIcon(act.icon),
                                            color: color,
                                            size: 20,
                                          ),
                                        ),
                                        const SizedBox(width: 14),
                                        // Details column
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                act.title,
                                                style: TextStyle(
                                                  fontWeight: FontWeight.bold,
                                                  fontSize: 15,
                                                  color: _kTextPrimary,
                                                  decoration: act.isCompleted
                                                      ? TextDecoration
                                                            .lineThrough
                                                      : null,
                                                ),
                                              ),
                                              const SizedBox(height: 4),

                                              // Time & Location horizontal wrap
                                              Wrap(
                                                spacing: 14,
                                                runSpacing: 4,
                                                children: [
                                                  FittedBox(
                                                    fit: BoxFit.scaleDown,
                                                    alignment:
                                                        Alignment.centerLeft,
                                                    child: Row(
                                                      mainAxisSize:
                                                          MainAxisSize.min,
                                                      children: [
                                                        const Icon(
                                                          MingCuteIcons
                                                              .mgc_time_line,
                                                          size: 13,
                                                          color: _kTextMuted,
                                                        ),
                                                        const SizedBox(width: 4),
                                                        Text(
                                                          _formatActivityTime(
                                                            act.activityTime,
                                                          ),
                                                          style: const TextStyle(
                                                            fontSize: 12,
                                                            color: _kTextSecondary,
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                  ),
                                                  if (act.location != null &&
                                                      act.location!.isNotEmpty) ...[
                                                    () {
                                                      final loc =
                                                          ActivityLocation.parse(
                                                        act.location,
                                                      );
                                                      if (loc.isEmpty) {
                                                        return const SizedBox
                                                            .shrink();
                                                      }
                                                      return FittedBox(
                                                        fit: BoxFit.scaleDown,
                                                        alignment:
                                                            Alignment.centerLeft,
                                                        child: Row(
                                                          mainAxisSize:
                                                              MainAxisSize.min,
                                                          children: [
                                                            Icon(
                                                              loc.hasCoordinates
                                                                  ? MingCuteIcons
                                                                      .mgc_map_pin_fill
                                                                  : MingCuteIcons
                                                                      .mgc_location_line,
                                                              size: 13,
                                                              color:
                                                                  _kTextMuted,
                                                            ),
                                                            const SizedBox(
                                                              width: 4,
                                                            ),
                                                            Text(
                                                              loc.displayText,
                                                              style:
                                                                  const TextStyle(
                                                                fontSize: 12,
                                                                color:
                                                                    _kTextSecondary,
                                                              ),
                                                            ),
                                                          ],
                                                        ),
                                                      );
                                                    }(),
                                                  ],
                                                  if (hasAlarms(act.alarmsJson))
                                                    FittedBox(
                                                      fit: BoxFit.scaleDown,
                                                      alignment:
                                                          Alignment.centerLeft,
                                                      child: Row(
                                                        mainAxisSize:
                                                            MainAxisSize.min,
                                                        children: [
                                                          Icon(
                                                            MingCuteIcons
                                                                .mgc_alarm_2_line,
                                                            size: 13,
                                                            color: color
                                                                .withValues(
                                                                  alpha: 0.8,
                                                                ),
                                                          ),
                                                          const SizedBox(width: 4),
                                                          const Text(
                                                            'Alarma',
                                                            style: TextStyle(
                                                              fontSize: 12,
                                                              color: _kTextSecondary,
                                                            ),
                                                          ),
                                                        ],
                                                      ),
                                                    ),
                                                ],
                                              ),

                                              // Description Row
                                              if (act.description != null &&
                                                  act.description!.isNotEmpty) ...[
                                                const SizedBox(height: 6),
                                                Row(
                                                  children: [
                                                    const Icon(
                                                      MingCuteIcons
                                                          .mgc_align_left_line,
                                                      size: 13,
                                                      color: _kTextMuted,
                                                    ),
                                                    const SizedBox(width: 4),
                                                    Expanded(
                                                      child: Text(
                                                        act.description!,
                                                        style: const TextStyle(
                                                          fontSize: 12,
                                                          color: _kTextSecondary,
                                                        ),
                                                        maxLines: 2,
                                                        overflow: TextOverflow
                                                            .ellipsis,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ],

                                              const SizedBox(height: 10),
                                              // Separator line
                                              Container(
                                                height: 1,
                                                color: _kBorder.withValues(alpha: 0.5),
                                              ),
                                              const SizedBox(height: 8),

                                              // Status and button row
                                              Row(
                                                mainAxisAlignment:
                                                    MainAxisAlignment
                                                        .spaceBetween,
                                                children: [
                                                  Expanded(
                                                    child: Wrap(
                                                      spacing: 10,
                                                      runSpacing: 4,
                                                      crossAxisAlignment:
                                                          WrapCrossAlignment
                                                              .center,
                                                      children: [
                                                        // Estado Label
                                                        FittedBox(
                                                          fit: BoxFit.scaleDown,
                                                          alignment: Alignment
                                                              .centerLeft,
                                                          child: Row(
                                                            mainAxisSize:
                                                                MainAxisSize
                                                                    .min,
                                                            children: [
                                                              Icon(
                                                                act.isCompleted
                                                                    ? MingCuteIcons
                                                                          .mgc_check_circle_line
                                                                    : MingCuteIcons
                                                                          .mgc_time_line,
                                                                size: 13,
                                                                color:
                                                                    act.isCompleted
                                                                    ? _kTealMedium
                                                                    : Colors
                                                                          .orange,
                                                              ),
                                                              const SizedBox(
                                                                width: 4,
                                                              ),
                                                              Text(
                                                                act.isCompleted
                                                                    ? 'Completado'
                                                                    : 'Pendiente',
                                                                style: TextStyle(
                                                                  fontSize: 12,
                                                                  fontWeight:
                                                                      FontWeight
                                                                          .bold,
                                                                  color:
                                                                      act.isCompleted
                                                                      ? _kTealMedium
                                                                      : Colors
                                                                            .orange,
                                                                ),
                                                              ),
                                                            ],
                                                          ),
                                                        ),
                                                        // Countdown timer
                                                        if (!act.isCompleted)
                                                          _buildCountdownRow(
                                                            act.activityTime,
                                                          ),
                                                      ],
                                                    ),
                                                  ),
                                                  const SizedBox(width: 8),
                                                  // Mark completion button
                                                  Flexible(
                                                    child: FittedBox(
                                                      fit: BoxFit.scaleDown,
                                                      alignment:
                                                          Alignment.centerRight,
                                                      child: InkWell(
                                                        onTap: () async {
                                                          final ok = await vm
                                                              .toggleActivityCompletion(
                                                                act.id,
                                                                act.isCompleted,
                                                              );
                                                          if (!ok &&
                                                              context.mounted) {
                                                            final vmError = ref
                                                                .read(
                                                                  calendarVmProvider,
                                                                )
                                                                .value
                                                                ?.errorMessage;
                                                            showToast(
                                                              context: context,
                                                              location:
                                                                  ToastLocation
                                                                      .topCenter,
                                                              showDuration:
                                                                  const Duration(
                                                                    milliseconds:
                                                                        3000,
                                                                  ),
                                                              builder:
                                                                  (
                                                                    context,
                                                                    overlay,
                                                                  ) => Alert.destructive(
                                                                    title: Text(
                                                                      vmError ??
                                                                          'Ocurrió un error al actualizar.',
                                                                    ),
                                                                  ),
                                                            );
                                                          }
                                                        },
                                                        borderRadius:
                                                            BorderRadius.circular(
                                                              100,
                                                            ),
                                                        child: Container(
                                                          padding:
                                                              const EdgeInsets.symmetric(
                                                                horizontal: 12,
                                                                vertical: 6,
                                                              ),
                                                          decoration: BoxDecoration(
                                                            color:
                                                                act.isCompleted
                                                                ? _kTealMedium.withValues(
                                                                    alpha: 0.1,
                                                                  )
                                                                : _kTealMedium,
                                                            borderRadius:
                                                                BorderRadius.circular(
                                                                  100,
                                                                ),
                                                          ),
                                                          child: Row(
                                                            mainAxisSize:
                                                                MainAxisSize
                                                                    .min,
                                                            children: [
                                                              Icon(
                                                                act.isCompleted
                                                                    ? MingCuteIcons
                                                                          .mgc_check_line
                                                                    : MingCuteIcons
                                                                          .mgc_check_circle_line,
                                                                size: 13,
                                                                color:
                                                                    act.isCompleted
                                                                    ? _kTealMedium
                                                                    : Colors
                                                                          .white,
                                                              ),
                                                              const SizedBox(
                                                                width: 4,
                                                              ),
                                                              Text(
                                                                act.isCompleted
                                                                    ? 'Completado'
                                                                    : 'Completar',
                                                                style: TextStyle(
                                                                  fontSize: 11,
                                                                  fontWeight:
                                                                      FontWeight
                                                                          .bold,
                                                                  color:
                                                                      act.isCompleted
                                                                      ? _kTealMedium
                                                                      : Colors
                                                                            .white,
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
                                            ],
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        // Actions column
                                        Column(
                                          mainAxisAlignment:
                                              MainAxisAlignment.start,
                                          children: [
                                            Button.ghost(
                                              onPressed: () =>
                                                  _openActivityForm(
                                                    context,
                                                    activity: act,
                                                  ),
                                              child: const Icon(
                                                MingCuteIcons.mgc_edit_line,
                                                size: 17,
                                                color: _kTextMuted,
                                              ),
                                            ),
                                            const SizedBox(height: 6),
                                            Button.ghost(
                                              onPressed: () {
                                                showDialog(
                                                  context: context,
                                                  builder: (dialogContext) {
                                                    return AlertDialog(
                                                      title: const Row(
                                                        children: [
                                                          Icon(
                                                            MingCuteIcons
                                                                .mgc_warning_line,
                                                            color: _kBurgundy,
                                                          ),
                                                          SizedBox(width: 8),
                                                          Text(
                                                            '¿Eliminar Actividad?',
                                                            style: TextStyle(
                                                              fontWeight:
                                                                  FontWeight.bold,
                                                              color: _kBurgundy,
                                                            ),
                                                          ),
                                                        ],
                                                      ),
                                                      content: const Text(
                                                        '¿Estás seguro de que querés eliminar esta actividad?',
                                                      ),
                                                      actions: [
                                                        Button.ghost(
                                                          onPressed: () =>
                                                              Navigator.pop(
                                                                dialogContext,
                                                              ),
                                                          child: const Text(
                                                            'Cancelar',
                                                          ),
                                                        ),
                                                        Button.destructive(
                                                          onPressed: () async {
                                                            Navigator.pop(
                                                              dialogContext,
                                                            );
                                                            final success = await vm
                                                                .deleteActivity(
                                                                  act.id,
                                                                );
                                                            if (!context.mounted) {
                                                              return;
                                                            }
                                                            if (success) {
                                                              showToast(
                                                                context:
                                                                    context,
                                                                location:
                                                                    ToastLocation
                                                                        .topCenter,
                                                                showDuration:
                                                                    const Duration(
                                                                      milliseconds:
                                                                          3000,
                                                                    ),
                                                                builder:
                                                                    (
                                                                      context,
                                                                      overlay,
                                                                    ) => const Alert(
                                                                      title: Text(
                                                                        'Actividad eliminada.',
                                                                      ),
                                                                    ),
                                                              );
                                                            } else {
                                                              final vmError = ref
                                                                  .read(
                                                                    calendarVmProvider,
                                                                  )
                                                                  .value
                                                                  ?.errorMessage;
                                                              showToast(
                                                                context:
                                                                    context,
                                                                location:
                                                                    ToastLocation
                                                                        .topCenter,
                                                                showDuration:
                                                                    const Duration(
                                                                      milliseconds:
                                                                          3000,
                                                                    ),
                                                                builder:
                                                                    (
                                                                      context,
                                                                      overlay,
                                                                    ) => Alert.destructive(
                                                                      title: Text(
                                                                        vmError ??
                                                                            'Ocurrió un error al eliminar.',
                                                                      ),
                                                                    ),
                                                              );
                                                            }
                                                          },
                                                          child: const Text(
                                                            'Eliminar',
                                                          ),
                                                        ),
                                                      ],
                                                    );
                                                  },
                                                );
                                              },
                                              child: const Icon(
                                                MingCuteIcons.mgc_delete_2_line,
                                                size: 17,
                                                color: _kTextMuted,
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
                      ),
                    ).animate().fade(duration: 200.ms).slideY(begin: 0.04);
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildFilterButton(String filter, String label) {
    final isActive = _activeFilter == filter;
    return GestureDetector(
      onTap: () {
        setState(() {
          _activeFilter = filter;
        });
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
        decoration: BoxDecoration(
          color: isActive ? _kTealMedium : Colors.white,
          borderRadius: BorderRadius.circular(100),
          border: Border.all(
            color: isActive ? _kTealMedium : _kBorder,
          ),
          boxShadow: isActive
              ? [
                  BoxShadow(
                    color: _kTealMedium.withValues(alpha: 0.25),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ]
              : [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.02),
                    blurRadius: 3,
                    offset: const Offset(0, 1),
                  ),
                ],
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isActive ? Colors.white : _kTextSecondary,
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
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

  IconData _getActivityIcon(String? iconName) {
    switch (iconName) {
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
        return MingCuteIcons.mgc_sailboat_fill;
    }
  }

  Widget _buildCountdownRow(DateTime targetTime) {
    final now = DateTime.now();
    final diff = targetTime.difference(now);

    if (diff.isNegative) {
      final ago = diff.abs();
      String timeStr = ago.inHours > 0
          ? '${ago.inHours}h ${ago.inMinutes.remainder(60)}m'
          : '${ago.inMinutes}m';

      return FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              MingCuteIcons.mgc_alert_line,
              size: 13,
              color: Color(0xFFD94E34),
            ),
            const SizedBox(width: 4),
            Text(
              'Vencido hace $timeStr',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: Color(0xFFD94E34),
              ),
            ),
          ],
        ),
      );
    }

    final days = diff.inDays;
    final hours = diff.inHours.remainder(24);
    final minutes = diff.inMinutes.remainder(60);
    final seconds = diff.inSeconds.remainder(60);

    String timeStr = '';
    if (days > 0) {
      timeStr += '${days}d ';
    }
    timeStr +=
        '${hours.toString().padLeft(2, '0')}h ${minutes.toString().padLeft(2, '0')}m ${seconds.toString().padLeft(2, '0')}s';

    Color textColor;
    bool isUrgent = false;

    if (diff.inHours < 1) {
      textColor = const Color(0xFFD94E34); // Urgent red
      isUrgent = true;
    } else if (diff.inHours < 4) {
      textColor = const Color(0xFFF2A154); // Soon amber
    } else {
      textColor = _kTealMedium; // Calm teal
    }

    // Breathing pulse animation driven by wave controller value
    final pulseOpacity =
        math.sin(_waveController.value * 2 * math.pi) * 0.4 + 0.6;

    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(MingCuteIcons.mgc_time_line, size: 13, color: textColor),
          const SizedBox(width: 4),
          Text(
            timeStr,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: textColor,
            ),
          ),
          if (isUrgent) ...[
            const SizedBox(width: 6),
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                color: const Color(0xFFD94E34).withValues(alpha: pulseOpacity),
                shape: BoxShape.circle,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class HeaderWavePainter extends CustomPainter {
  final double wavePhase;
  final Color waveColor1;
  final Color waveColor2;

  HeaderWavePainter({
    required this.wavePhase,
    required this.waveColor1,
    required this.waveColor2,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final path1 = Path();
    path1.moveTo(0, h);

    final path2 = Path();
    path2.moveTo(0, h);

    final yBase = h * 0.5;
    const a1 = 4.0;
    const a2 = 2.5;
    final k1 = 2 * math.pi / w;
    final k2 = 3 * math.pi / w;

    for (double x = 0; x <= w; x++) {
      final y1 = yBase + a1 * math.sin(x * k1 + wavePhase);
      path1.lineTo(x, y1);

      final y2 = yBase + a2 * math.cos(x * k2 - wavePhase);
      path2.lineTo(x, y2);
    }

    path1.lineTo(w, h);
    path1.close();

    path2.lineTo(w, h);
    path2.close();

    canvas.drawPath(
      path1,
      Paint()
        ..color = waveColor1
        ..style = PaintingStyle.fill,
    );
    canvas.drawPath(
      path2,
      Paint()
        ..color = waveColor2
        ..style = PaintingStyle.fill,
    );
  }

  @override
  bool shouldRepaint(covariant HeaderWavePainter oldDelegate) {
    return oldDelegate.wavePhase != wavePhase;
  }
}

class EmptyNauticalState extends StatelessWidget {
  final double wavePhase;
  final VoidCallback onAddPressed;

  const EmptyNauticalState({
    super.key,
    required this.wavePhase,
    required this.onAddPressed,
  });

  @override
  Widget build(BuildContext context) {
    const canvasWidth = 200.0;
    const canvasHeight = 100.0;

    const xBoat = canvasWidth / 2;
    const yBase = canvasHeight * 0.55;
    const a2 = 5.0;
    const k2 = 3 * math.pi / canvasWidth;
    final yBoat = yBase + a2 * math.cos(xBoat * k2 - wavePhase);
    final slope = -a2 * k2 * math.sin(xBoat * k2 - wavePhase);
    final angle = math.atan(slope);

    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const SizedBox(height: 20),
        Stack(
          alignment: Alignment.center,
          clipBehavior: Clip.none,
          children: [
            Container(
              width: canvasWidth,
              height: canvasHeight,
              decoration: BoxDecoration(
                color: _kTealMedium.withValues(alpha: 0.05),
                borderRadius: BorderRadius.circular(24),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(24),
                child: CustomPaint(
                  painter: NauticalWavePainter(
                    wavePhase: wavePhase,
                    waveColor1: _kTealMedium.withValues(alpha: 0.15),
                    waveColor2: _kTealMedium.withValues(alpha: 0.35),
                  ),
                ),
              ),
            ),
            Positioned(
              left: xBoat - 20,
              top: yBoat - 35,
              child: Transform.rotate(
                angle: angle,
                child: const Icon(
                  MingCuteIcons.mgc_sailboat_fill,
                  size: 40,
                  color: _kTealMedium,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        const Text(
          'Organiza tu día de manera consciente.',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: _kTealMedium,
            fontFamily: 'serif',
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          'No hay actividades para mostrar.',
          style: TextStyle(fontSize: 13, color: _kTextMuted),
        ),
        const SizedBox(height: 16),
        Button.primary(
          onPressed: onAddPressed,
          leading: const Icon(MingCuteIcons.mgc_add_line, size: 18),
          child: const Text(
            'Agregar Actividad',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
          ),
        ),
      ],
    );
  }
}

class NauticalWavePainter extends CustomPainter {
  final double wavePhase;
  final Color waveColor1;
  final Color waveColor2;

  NauticalWavePainter({
    required this.wavePhase,
    required this.waveColor1,
    required this.waveColor2,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final path1 = Path();
    path1.moveTo(0, h);

    final path2 = Path();
    path2.moveTo(0, h);

    final yBase = h * 0.6;
    const a1 = 6.0;
    const a2 = 4.0;
    final k1 = 2 * math.pi / w;
    final k2 = 3 * math.pi / w;

    for (double x = 0; x <= w; x++) {
      final y1 = yBase + a1 * math.sin(x * k1 + wavePhase);
      path1.lineTo(x, y1);

      final y2 = yBase + a2 * math.cos(x * k2 - wavePhase);
      path2.lineTo(x, y2);
    }

    path1.lineTo(w, h);
    path1.close();

    path2.lineTo(w, h);
    path2.close();

    canvas.drawPath(
      path1,
      Paint()
        ..color = waveColor1
        ..style = PaintingStyle.fill,
    );
    canvas.drawPath(
      path2,
      Paint()
        ..color = waveColor2
        ..style = PaintingStyle.fill,
    );
  }

  @override
  bool shouldRepaint(covariant NauticalWavePainter oldDelegate) {
    return oldDelegate.wavePhase != wavePhase;
  }
}
