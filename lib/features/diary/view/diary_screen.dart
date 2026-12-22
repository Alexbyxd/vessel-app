import 'dart:math' as math;
import 'dart:ui' show PathMetric;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show SystemUiOverlayStyle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:ming_cute_icons/ming_cute_icons.dart';
import 'package:vessel_app/database/database.dart';
import 'package:vessel_app/shared/ui/app_alert.dart';
import 'package:vessel_app/shared/ui/app_button.dart';
import 'package:vessel_app/shared/ui/app_snack_bar.dart';
import 'package:vessel_app/shared/ui/app_system_ui.dart';
import 'package:vessel_app/shared/ui/app_text_field.dart';
import 'package:vessel_app/shared/ui/press_scale.dart';
import 'package:vessel_app/shared/ui/tokens.dart';
import '../viewmodel/diary_vm.dart';
import 'captains_tips.dart';
import 'views/diary_calendar_view.dart';
import 'views/diary_dashboard_view.dart';
import 'views/diary_shared.dart';
import 'views/diary_timeline_view.dart';

class DiaryScreen extends ConsumerStatefulWidget {
  const DiaryScreen({super.key});

  @override
  ConsumerState<DiaryScreen> createState() => _DiaryScreenState();
}

class _DiaryScreenState extends ConsumerState<DiaryScreen> {
  int _tabIndex = 0;

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (mounted) {
        ref.read(diaryVmProvider.notifier).refresh();
      }
    });
  }

  String _greetingFor(int hour) {
    if (hour < 12) return 'Buen día';
    if (hour < 19) return 'Buenas tardes';
    return 'Buenas noches';
  }

  String _formatDateEyebrow(DateTime now) {
    const weekdays = <String>[
      'LUNES',
      'MARTES',
      'MIÉRCOLES',
      'JUEVES',
      'VIERNES',
      'SÁBADO',
      'DOMINGO',
    ];
    const months = <String>[
      'ENERO',
      'FEBRERO',
      'MARZO',
      'ABRIL',
      'MAYO',
      'JUNIO',
      'JULIO',
      'AGOSTO',
      'SEPTIEMBRE',
      'OCTUBRE',
      'NOVIEMBRE',
      'DICIEMBRE',
    ];
    return '${weekdays[now.weekday - 1]} · ${now.day} DE ${months[now.month - 1]}';
  }

  void _openSettings() {
    final router = GoRouter.maybeOf(context);
    router?.push('/settings');
  }

  void _showEntryEditorDialog(BuildContext hostContext, {DiaryEntry? entry}) {
    showDialog<void>(
      context: hostContext,
      barrierDismissible: false,
      builder: (dialogContext) {
        return _DiaryEntryEditorDialog(
          entry: entry,
          onSaved: (message) {
            if (!mounted) return;
            AppSnackBar.show(
              context,
              message: message,
              tone: AppAlertTone.success,
            );
          },
        );
      },
    );
  }

  void _showDeleteConfirmationDialog(BuildContext hostContext, DiaryEntry entry) {
    showDialog<void>(
      context: hostContext,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: AppColors.surfaceContainerLowest,
          surfaceTintColor: AppColors.surfaceContainerLowest,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadii.standard.xl),
          ),
          titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
          contentPadding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
          actionsPadding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
          title: Row(
            children: <Widget>[
              const Icon(
                MingCuteIcons.mgc_warning_line,
                color: AppColors.error,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '¿Eliminar bitácora?',
                  style: AppTypography.headlineSm.copyWith(
                    color: AppColors.onSurface,
                  ),
                ),
              ),
            ],
          ),
          content: Text(
            '¿Estás seguro de que quieres eliminar esta entrada de la bitácora?',
            style: AppTypography.bodyMd.copyWith(
              color: AppColors.onSurfaceVariant,
            ),
          ),
          actions: <Widget>[
            AppButton(
              label: 'Cancelar',
              variant: AppButtonVariant.text,
              expand: false,
              onPressed: () => Navigator.pop(dialogContext),
            ),
            AppButton(
              label: 'Eliminar',
              variant: AppButtonVariant.danger,
              expand: false,
              onPressed: () async {
                Navigator.pop(dialogContext);
                final success = await ref
                    .read(diaryVmProvider.notifier)
                    .deleteEntry(entry.id);
                if (!mounted) return;
                if (success) {
                  AppSnackBar.show(
                    context,
                    message: 'Entrada eliminada.',
                    tone: AppAlertTone.success,
                  );
                } else {
                  final vmError =
                      ref.read(diaryVmProvider).value?.errorMessage;
                  AppSnackBar.show(
                    context,
                    message: vmError ?? 'Ocurrió un error al eliminar.',
                    tone: AppAlertTone.error,
                  );
                }
              },
            ),
          ],
        );
      },
    );
  }

  void _showEntryDetailBottomSheet(BuildContext hostContext, DiaryEntry entry) {
    showDialog<void>(
      context: hostContext,
      barrierDismissible: true,
      barrierLabel: 'DiaryDetailDialog',
      barrierColor: AppColors.onSurface.withValues(alpha: 0.35),
      builder: (dialogContext) {
        return Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: SingleChildScrollView(
              child: _DiaryEntryDetailSheet(
                entry: entry,
                onEdit: () {
                  _showEntryEditorDialog(hostContext, entry: entry);
                },
                onDelete: () {
                  _showDeleteConfirmationDialog(hostContext, entry);
                },
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final stateAsync = ref.watch(diaryVmProvider);
    final rawUserName = stateAsync.asData?.value.userName.trim() ?? '';
    final userName = rawUserName.isEmpty ? 'Sam' : rawUserName;
    final padding = MediaQuery.paddingOf(context);
    final brightness = Theme.of(context).brightness;
    final now = DateTime.now();

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppSystemUi.of(brightness),
      child: Scaffold(
        backgroundColor: AppColors.surface,
        extendBody: true,
        body: Stack(
          children: <Widget>[
            const Positioned.fill(
              child: IgnorePointer(
                child: CustomPaint(painter: _DiaryBackdropPainter()),
              ),
            ),
            Positioned.fill(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Padding(
                    padding: EdgeInsets.fromLTRB(
                      12,
                      padding.top + 16,
                      12,
                      0,
                    ),
                    child: _DiaryMasthead(
                      userName: userName,
                      eyebrow: _formatDateEyebrow(now),
                      greeting: _greetingFor(now.hour),
                      onSettings: _openSettings,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 20),
                    child: _DiaryBadges(),
                  ),
                  const SizedBox(height: 8),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: _DiaryTabBar(
                      currentIndex: _tabIndex,
                      onChanged: (index) {
                        setState(() => _tabIndex = index);
                      },
                    ),
                  ),
                  const SizedBox(height: 4),
                  Expanded(
                    child: Stack(
                      children: <Widget>[
                        Positioned.fill(
                          child: IndexedStack(
                            index: _tabIndex,
                            children: <Widget>[
                              DiaryDashboardView(
                                onWrite: () =>
                                    _showEntryEditorDialog(context),
                                onOpenEntry: (entry) =>
                                    _showEntryDetailBottomSheet(
                                  context,
                                  entry,
                                ),
                              ),
                              DiaryTimelineView(
                                onOpenDetail: (entry) =>
                                    _showEntryDetailBottomSheet(
                                  context,
                                  entry,
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.only(bottom: 78),
                                child: DiaryCalendarView(
                                  onOpenDetail: (entry) =>
                                      _showEntryDetailBottomSheet(
                                    context,
                                    entry,
                                  ),
                                  onAddEntry: () =>
                                      _showEntryEditorDialog(context),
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
          ],
        ),
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// Masthead, badges and tabs
// -----------------------------------------------------------------------------

class _DiaryMasthead extends StatelessWidget {
  const _DiaryMasthead({
    required this.userName,
    required this.eyebrow,
    required this.greeting,
    required this.onSettings,
  });

  final String userName;
  final String eyebrow;
  final String greeting;
  final VoidCallback onSettings;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      header: true,
      container: true,
      explicitChildNodes: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppRadii.standard.card),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: <Color>[
              AppColors.secondaryContainer.withValues(alpha: 0.72),
              AppColors.primaryFixed.withValues(alpha: 0.82),
              AppColors.surfaceContainerLowest.withValues(alpha: 0.38),
            ],
            stops: const <double>[0, 0.62, 1],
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
                bottom: -34,
                width: 174,
                height: 136,
                child: IgnorePointer(
                  child: CustomPaint(painter: _DiaryInkMarkPainter()),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 13),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    const _DiaryAvatar(),
                    const SizedBox(width: 11),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            eyebrow,
                            key: const ValueKey('diary_date_eyebrow'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.microLabel.copyWith(
                              fontSize: 9.6,
                              height: 13 / 9.6,
                              letterSpacing: 0.14 * 9.6,
                              color: AppColors.onPrimaryContainer,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Semantics(
                            header: true,
                            child: Text(
                              'Diario',
                              style: TextStyle(
                                fontFamily: AppTypography.fontFamily,
                                fontSize: 31,
                                fontWeight: FontWeight.w800,
                                height: 1.0,
                                letterSpacing: -0.03 * 31,
                                color: AppColors.onSurface,
                              ),
                            ),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            '$greeting, $userName',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.labelCard.copyWith(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 1),
                          Text(
                            'Tu bitácora de viaje interior.',
                            maxLines: 1,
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
                    _MastheadActionButton(
                      label: 'Ajustes',
                      icon: MingCuteIcons.mgc_settings_3_line,
                      onTap: onSettings,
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

class _DiaryAvatar extends StatelessWidget {
  const _DiaryAvatar();

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Avatar del diario',
      image: true,
      child: Container(
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: <Color>[
              AppColors.primaryFixed,
              AppColors.primaryFixedDim,
            ],
            stops: <double>[0, 0.76],
          ),
          border: Border.all(
            color: AppColors.surfaceContainerLowest.withValues(alpha: 0.85),
          ),
          boxShadow: <BoxShadow>[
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
            MingCuteIcons.mgc_quill_pen_line,
            size: 25,
            color: AppColors.onPrimaryContainer,
          ),
        ),
      ),
    );
  }
}

class _MastheadActionButton extends StatelessWidget {
  const _MastheadActionButton({
    required this.label,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: label,
      button: true,
      excludeSemantics: true,
      onTap: onTap,
      child: PressScale(
        onTap: onTap,
        scale: 0.96,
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

class _DiaryBadges extends StatelessWidget {
  const _DiaryBadges();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Container(
          height: 28,
          padding: const EdgeInsets.symmetric(horizontal: 11),
          decoration: BoxDecoration(
            color: AppColors.primary.withValues(alpha: 0.09),
            borderRadius: BorderRadius.circular(AppRadii.standard.full),
            border: Border.all(
              color: AppColors.primary.withValues(alpha: 0.20),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              const Icon(
                MingCuteIcons.mgc_compass_2_line,
                size: 13,
                color: AppColors.onPrimaryContainer,
              ),
              const SizedBox(width: 5),
              Text(
                'Faro de Paz Mental',
                style: AppTypography.bodyMd.copyWith(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.onPrimaryContainer,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Container(
          height: 28,
          padding: const EdgeInsets.symmetric(horizontal: 11),
          decoration: BoxDecoration(
            color: AppColors.surfaceContainerLowest.withValues(alpha: 0.72),
            borderRadius: BorderRadius.circular(AppRadii.standard.full),
            border: Border.all(
              color: AppColors.surfaceContainerLowest.withValues(alpha: 0.92),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Container(
                width: 6,
                height: 6,
                decoration: const BoxDecoration(
                  color: AppColors.tertiary,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                'EN TIEMPO REAL',
                style: AppTypography.labelSm.copyWith(
                  fontSize: 9.6,
                  letterSpacing: 0.06 * 9.6,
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
}

class _DiaryTabBar extends StatelessWidget {
  const _DiaryTabBar({
    required this.currentIndex,
    required this.onChanged,
  });

  final int currentIndex;
  final ValueChanged<int> onChanged;

  static const List<String> _labels = <String>[
    'Resumen',
    'Línea de Tiempo',
    'Calendario',
  ];

  @override
  Widget build(BuildContext context) {
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;

    return Container(
      height: 44,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(AppRadii.standard.full),
        border: Border.all(
          color: AppColors.surfaceContainerLowest.withValues(alpha: 0.9),
        ),
        boxShadow: AppShadows.standard.card,
      ),
      child: Row(
        children: <Widget>[
          for (int index = 0; index < _labels.length; index++)
            Expanded(
              child: Semantics(
                button: true,
                selected: currentIndex == index,
                label: _labels[index],
                onTap: () => onChanged(index),
                excludeSemantics: true,
                child: PressScale(
                  onTap: () => onChanged(index),
                  scale: 0.96,
                  child: AnimatedContainer(
                    duration: reduceMotion
                        ? Duration.zero
                        : AppMotion.standard.state,
                    curve: AppMotion.standard.stateCurve,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: currentIndex == index
                          ? AppColors.primary
                          : AppColors.surfaceContainerLowest.withValues(
                              alpha: 0,
                            ),
                      borderRadius:
                          BorderRadius.circular(AppRadii.standard.full),
                    ),
                    child: Text(
                      _labels[index],
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.bodyMd.copyWith(
                        fontSize: 11.5,
                        fontWeight: currentIndex == index
                            ? FontWeight.w800
                            : FontWeight.w600,
                        color: currentIndex == index
                            ? AppColors.onPrimary
                            : AppColors.onSurfaceVariant,
                      ),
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

// -----------------------------------------------------------------------------
// Entry editor dialog
// -----------------------------------------------------------------------------

class _DiaryEntryEditorDialog extends ConsumerStatefulWidget {
  const _DiaryEntryEditorDialog({
    required this.entry,
    required this.onSaved,
  });

  final DiaryEntry? entry;
  final ValueChanged<String> onSaved;

  @override
  ConsumerState<_DiaryEntryEditorDialog> createState() =>
      _DiaryEntryEditorDialogState();
}

class _DiaryEntryEditorDialogState
    extends ConsumerState<_DiaryEntryEditorDialog> {
  late final TextEditingController _titleController;
  late final TextEditingController _contentController;
  late String _selectedMood;
  late DateTime _selectedDate;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.entry?.title ?? '');
    _contentController =
        TextEditingController(text: widget.entry?.content ?? '');
    _selectedMood = widget.entry?.mood ?? 'happy';
    _selectedDate = widget.entry?.date ?? DateTime.now();
  }

  @override
  void dispose() {
    _titleController.dispose();
    _contentController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final initial = _selectedDate.isAfter(now) ? now : _selectedDate;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2000),
      lastDate: now,
      builder: (pickerContext, child) {
        return Theme(
          data: Theme.of(pickerContext).copyWith(
            colorScheme: const ColorScheme.light(
              primary: AppColors.primary,
              onPrimary: AppColors.onPrimary,
              surface: AppColors.surface,
              onSurface: AppColors.onSurface,
            ),
            datePickerTheme: DatePickerThemeData(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadii.standard.xl),
                side: const BorderSide(color: AppColors.outlineVariant),
              ),
              backgroundColor: AppColors.surface,
              headerBackgroundColor: AppColors.primary,
              headerForegroundColor: AppColors.onPrimary,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() => _selectedDate = picked);
    }
  }

  Future<void> _save() async {
    final title = _titleController.text.trim();
    final content = _contentController.text.trim();

    if (title.isEmpty) {
      AppSnackBar.show(
        context,
        message: 'El título es obligatorio',
        tone: AppAlertTone.error,
      );
      return;
    }
    if (content.isEmpty) {
      AppSnackBar.show(
        context,
        message: 'El contenido es obligatorio',
        tone: AppAlertTone.error,
      );
      return;
    }

    final vm = ref.read(diaryVmProvider.notifier);
    final bool success;
    if (widget.entry == null) {
      success = await vm.addEntry(
        title: title,
        content: content,
        mood: _selectedMood,
        date: _selectedDate,
      );
    } else {
      success = await vm.updateEntry(
        id: widget.entry!.id,
        title: title,
        content: content,
        mood: _selectedMood,
        date: _selectedDate,
      );
    }

    if (!mounted) return;

    if (success) {
      final message = widget.entry == null
          ? '¡Bitácora guardada con éxito!'
          : '¡Bitácora actualizada!';
      Navigator.of(context).pop();
      widget.onSaved(message);
    } else {
      final vmError = ref.read(diaryVmProvider).value?.errorMessage;
      AppSnackBar.show(
        context,
        message: vmError ?? 'Ocurrió un error al guardar.',
        tone: AppAlertTone.error,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final moodDetails = getMoodDetails(_selectedMood);

    return Dialog(
      backgroundColor: AppColors.surfaceContainerLowest,
      surfaceTintColor: AppColors.surfaceContainerLowest,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(28),
        side: const BorderSide(color: AppColors.outlineVariant),
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.88,
          maxWidth: 540,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: getGradientColors(_selectedMood),
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
              child: Row(
                children: <Widget>[
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: AppColors.onPrimary.withValues(alpha: 0.20),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      MingCuteIcons.mgc_quill_pen_line,
                      color: AppColors.onPrimary,
                      size: 18,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          widget.entry == null
                              ? 'Nueva bitácora'
                              : 'Editar bitácora',
                          style: AppTypography.headlineSm.copyWith(
                            color: AppColors.onPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          widget.entry == null
                              ? 'Registrá tu navegación interior'
                              : 'Modificá tu apunte de viaje',
                          style: AppTypography.bodyMd.copyWith(
                            fontSize: 12,
                            color: AppColors.onPrimary.withValues(alpha: 0.85),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Semantics(
                    label: 'Cerrar',
                    button: true,
                    excludeSemantics: true,
                    onTap: () => Navigator.of(context).pop(),
                    child: PressScale(
                      onTap: () => Navigator.of(context).pop(),
                      scale: 0.94,
                      child: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: AppColors.onPrimary.withValues(alpha: 0.20),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          MingCuteIcons.mgc_close_line,
                          color: AppColors.onPrimary,
                          size: 18,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Flexible(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    AppTextField(
                      controller: _titleController,
                      label: 'Título',
                      hint: 'Título del registro',
                      semanticLabel: 'Título del registro',
                    ),
                    const SizedBox(height: 12),
                    AppTextField(
                      controller: _contentController,
                      label: 'Contenido',
                      hint:
                          '¿Cómo sopló el viento hoy? Escribe tus reflexiones...',
                      semanticLabel: 'Contenido del registro',
                      maxLines: 4,
                    ),
                    const SizedBox(height: 12),
                    Semantics(
                      label: 'Fecha',
                      button: true,
                      onTap: _pickDate,
                      excludeSemantics: false,
                      child: PressScale(
                        onTap: _pickDate,
                        scale: 0.985,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceContainerLowest,
                            borderRadius:
                                BorderRadius.circular(AppRadii.standard.lg),
                            border: Border.all(
                              color: AppColors.outlineVariant,
                            ),
                          ),
                          child: Row(
                            children: <Widget>[
                              const Icon(
                                MingCuteIcons.mgc_calendar_line,
                                color: AppColors.primary,
                                size: 18,
                              ),
                              const SizedBox(width: 10),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Text(
                                    'Fecha',
                                    style: AppTypography.bodyMd.copyWith(
                                      fontSize: 10,
                                      color: AppColors.onSurfaceVariant,
                                    ),
                                  ),
                                  Text(
                                    formatDiaryDate(_selectedDate),
                                    style: AppTypography.bodyMd.copyWith(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.onSurface,
                                    ),
                                  ),
                                ],
                              ),
                              const Spacer(),
                              const Icon(
                                MingCuteIcons.mgc_down_line,
                                color: AppColors.onSurfaceVariant,
                                size: 16,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Clima Emocional',
                      style: AppTypography.labelSm.copyWith(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: AppColors.onSurface,
                      ),
                    ),
                    const SizedBox(height: 8),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      physics: const BouncingScrollPhysics(),
                      child: Row(
                        children: <Widget>[
                          for (final mood in kDiaryMoodKeys)
                            Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: _EditorMoodChip(
                                mood: mood,
                                selected: _selectedMood == mood,
                                onTap: () {
                                  setState(() => _selectedMood = mood);
                                },
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceContainerLow,
                        borderRadius:
                            BorderRadius.circular(AppRadii.standard.xl),
                        border: Border.all(
                          color: moodDetails.color.withValues(alpha: 0.25),
                        ),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Icon(
                            MingCuteIcons.mgc_compass_line,
                            color: moodDetails.color,
                            size: 24,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Text(
                                  'Consejo del Capitán',
                                  style: AppTypography.labelCard.copyWith(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.tertiary,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  getCaptainsTip(_selectedMood, _selectedDate),
                                  style: AppTypography.bodyMd.copyWith(
                                    fontSize: 12,
                                    fontStyle: FontStyle.italic,
                                    height: 1.35,
                                    color: AppColors.onSurface,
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
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: AppButton(
                      label: 'Cancelar',
                      variant: AppButtonVariant.text,
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: AppButton(
                      label: 'Guardar',
                      onPressed: _save,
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

class _EditorMoodChip extends StatelessWidget {
  const _EditorMoodChip({
    required this.mood,
    required this.selected,
    required this.onTap,
  });

  final String mood;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final details = getMoodDetails(mood);
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    return Semantics(
      button: true,
      selected: selected,
      label: details.baseEmotion,
      onTap: onTap,
      excludeSemantics: true,
      child: PressScale(
        onTap: onTap,
        scale: 0.96,
        child: AnimatedContainer(
          duration: reduceMotion
              ? Duration.zero
              : AppMotion.standard.state,
          curve: AppMotion.standard.stateCurve,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          decoration: BoxDecoration(
            color: selected
                ? details.background
                : AppColors.surfaceContainerLowest,
            borderRadius: BorderRadius.circular(AppRadii.standard.full),
            border: Border.all(
              color: selected
                  ? details.color
                  : AppColors.outlineVariant.withValues(alpha: 0.75),
              width: selected ? 1.5 : 1.0,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(
                details.icon,
                color: selected ? details.color : AppColors.onSurfaceVariant,
                size: 16,
              ),
              const SizedBox(width: 6),
              Text(
                details.baseEmotion,
                style: AppTypography.bodyMd.copyWith(
                  fontSize: 12,
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                  color: selected ? details.color : AppColors.onSurface,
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
// Entry detail dialog
// -----------------------------------------------------------------------------

class _DiaryEntryDetailSheet extends StatelessWidget {
  final DiaryEntry entry;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _DiaryEntryDetailSheet({
    required this.entry,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final details = getMoodDetails(entry.mood);
    final formattedDate = formatDiaryDate(entry.date);

    final words = entry.content
        .trim()
        .split(RegExp(r'\s+'))
        .where((word) => word.isNotEmpty)
        .toList();
    final wordCount = words.length;
    final readingTimeSec = math.max(1, (wordCount / 3).round());

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: AppColors.outlineVariant),
        boxShadow: AppShadows.standard.dock,
      ),
      clipBehavior: Clip.antiAlias,
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Container(
              width: double.infinity,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: getGradientColors(entry.mood),
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: <Widget>[
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.onPrimary.withValues(alpha: 0.20),
                          borderRadius:
                              BorderRadius.circular(AppRadii.standard.full),
                          border: Border.all(
                            color: AppColors.onPrimary.withValues(alpha: 0.40),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            Icon(details.icon, color: AppColors.onPrimary, size: 15),
                            const SizedBox(width: 6),
                            Text(
                              details.label,
                              style: AppTypography.labelCard.copyWith(
                                color: AppColors.onPrimary,
                                fontSize: 11.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        formattedDate,
                        style: AppTypography.bodyMd.copyWith(
                          fontSize: 12,
                          color: AppColors.onPrimary.withValues(alpha: 0.9),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Text(
                    entry.title,
                    style: AppTypography.headlineMd.copyWith(
                      fontSize: 22,
                      color: AppColors.onPrimary,
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 6),
              child: Container(
                decoration: BoxDecoration(
                  color: AppColors.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(AppRadii.standard.xl),
                ),
                padding: const EdgeInsets.all(18),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 240),
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    child: Text(
                      entry.content,
                      style: AppTypography.bodyLg.copyWith(
                        fontSize: 14,
                        height: 1.55,
                        color: AppColors.onSurface,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: <Widget>[
                  _buildStatChip(
                    icon: MingCuteIcons.mgc_quill_pen_line,
                    text: '$wordCount palabras',
                    color: details.color,
                  ),
                  _buildStatChip(
                    icon: MingCuteIcons.mgc_time_line,
                    text: 'Lectura de $readingTimeSec seg',
                    color: details.color,
                  ),
                  _buildStatChip(
                    icon: MingCuteIcons.mgc_compass_line,
                    text: details.baseEmotion,
                    color: details.color,
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  AppButton(
                    label: 'Editar bitácora',
                    icon: MingCuteIcons.mgc_quill_pen_line,
                    onPressed: () {
                      Navigator.pop(context);
                      onEdit();
                    },
                  ),
                  const SizedBox(height: 10),
                  AppButton(
                    label: 'Eliminar registro',
                    icon: MingCuteIcons.mgc_delete_2_line,
                    variant: AppButtonVariant.outlined,
                    onPressed: () {
                      Navigator.pop(context);
                      onDelete();
                    },
                  ),
                  const SizedBox(height: 6),
                  AppButton(
                    label: 'Cerrar',
                    variant: AppButtonVariant.text,
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatChip({
    required IconData icon,
    required String text,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(AppRadii.standard.md),
        border: Border.all(color: color.withValues(alpha: 0.20)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 5),
          Text(
            text,
            style: AppTypography.labelCard.copyWith(
              fontSize: 11.5,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class DottedBorderPainter extends CustomPainter {
  final Color color;
  final double strokeWidth;
  final double gap;
  final double dashLength;
  final double borderRadius;

  DottedBorderPainter({
    required this.color,
    this.strokeWidth = 1.5,
    this.gap = 4.0,
    this.dashLength = 4.0,
    this.borderRadius = 24.0,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke;

    final rect = Rect.fromLTWH(
      strokeWidth / 2,
      strokeWidth / 2,
      size.width - strokeWidth,
      size.height - strokeWidth,
    );

    final rrect = RRect.fromRectAndRadius(
      rect,
      Radius.circular(borderRadius - strokeWidth / 2),
    );

    final path = Path()..addRRect(rrect);
    final dashPath = _buildDashPath(path, dashLength, gap);
    canvas.drawPath(dashPath, paint);
  }

  Path _buildDashPath(Path source, double dashLength, double gap) {
    final Path dest = Path();
    for (final PathMetric metric in source.computeMetrics()) {
      double distance = 0.0;
      bool draw = true;
      while (distance < metric.length) {
        final double len = draw ? dashLength : gap;
        if (draw) {
          dest.addPath(
            metric.extractPath(
              distance,
              math.min(distance + len, metric.length),
            ),
            Offset.zero,
          );
        }
        distance += len;
        draw = !draw;
      }
    }
    return dest;
  }

  @override
  bool shouldRepaint(covariant DottedBorderPainter oldDelegate) {
    return oldDelegate.color != color ||
        oldDelegate.strokeWidth != strokeWidth ||
        oldDelegate.gap != gap ||
        oldDelegate.dashLength != dashLength ||
        oldDelegate.borderRadius != borderRadius;
  }
}

// -----------------------------------------------------------------------------
// Backdrop and ink mark painters
// -----------------------------------------------------------------------------

class _DiaryBackdropPainter extends CustomPainter {
  const _DiaryBackdropPainter();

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
      260,
      220,
      AppColors.primaryFixed.withValues(alpha: 0.95),
    );
    blob(
      Offset(width * 0.96, height * 0.06),
      280,
      240,
      AppColors.secondaryContainer.withValues(alpha: 0.90),
    );
    blob(
      Offset(width * 0.82, height * 0.88),
      340,
      300,
      AppColors.tertiaryFixed.withValues(alpha: 0.65),
    );
    blob(
      Offset(width * 0.12, height * 0.92),
      320,
      280,
      AppColors.primaryFixedDim.withValues(alpha: 0.55),
    );
  }

  @override
  bool shouldRepaint(covariant _DiaryBackdropPainter oldDelegate) => false;
}

class _DiaryInkMarkPainter extends CustomPainter {
  const _DiaryInkMarkPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final secondaryStroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 1.6
      ..color = AppColors.secondary.withValues(alpha: 0.20);
    final secondaryStrokeSoft = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 1.4
      ..color = AppColors.secondary.withValues(alpha: 0.14);
    final primaryStroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 2
      ..color = AppColors.primary.withValues(alpha: 0.20);
    final primaryStrokeSoft = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 1.4
      ..color = AppColors.primary.withValues(alpha: 0.16);

    final wave1 = Path()
      ..moveTo(w * 0.10, h * 0.74)
      ..cubicTo(
        w * 0.22,
        h * 0.65,
        w * 0.29,
        h * 0.81,
        w * 0.41,
        h * 0.74,
      )
      ..cubicTo(
        w * 0.53,
        h * 0.67,
        w * 0.60,
        h * 0.80,
        w * 0.72,
        h * 0.73,
      )
      ..cubicTo(
        w * 0.83,
        h * 0.67,
        w * 0.90,
        h * 0.75,
        w * 0.96,
        h * 0.72,
      );
    canvas.drawPath(wave1, secondaryStroke);

    final wave2 = Path()
      ..moveTo(w * 0.16, h * 0.86)
      ..cubicTo(
        w * 0.27,
        h * 0.79,
        w * 0.34,
        h * 0.91,
        w * 0.45,
        h * 0.85,
      )
      ..cubicTo(
        w * 0.56,
        h * 0.79,
        w * 0.63,
        h * 0.90,
        w * 0.74,
        h * 0.84,
      );
    canvas.drawPath(wave2, secondaryStrokeSoft);

    final quill = Path()
      ..moveTo(w * 0.72, h * 0.16)
      ..cubicTo(
        w * 0.57,
        h * 0.19,
        w * 0.45,
        h * 0.32,
        w * 0.39,
        h * 0.56,
      );
    canvas.drawPath(quill, primaryStroke);

    final quillLine = Path()
      ..moveTo(w * 0.34, h * 0.69)
      ..cubicTo(
        w * 0.42,
        h * 0.53,
        w * 0.52,
        h * 0.42,
        w * 0.68,
        h * 0.35,
      );
    canvas.drawPath(quillLine, primaryStrokeSoft);

    canvas.drawCircle(
      Offset(w * 0.34, h * 0.69),
      3.2,
      Paint()..color = AppColors.primary.withValues(alpha: 0.20),
    );
  }

  @override
  bool shouldRepaint(covariant _DiaryInkMarkPainter oldDelegate) => false;
}
