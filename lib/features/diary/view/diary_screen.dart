import 'dart:math' as math;
import 'dart:ui' show PathMetric;
import 'package:flutter/material.dart'
    hide AlertDialog, Dialog, TextField, showDialog;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:ming_cute_icons/ming_cute_icons.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart'
    show
        Alert,
        AlertDialog,
        Button,
        InputFeature,
        TabItem,
        Tabs,
        TextArea,
        TextField,
        ToastLocation,
        showDialog,
        showToast;
import 'package:vessel_app/database/database.dart';
import '../viewmodel/diary_vm.dart';
import 'captains_tips.dart';
import 'views/diary_shared.dart';
import 'views/diary_dashboard_view.dart';
import 'views/diary_timeline_view.dart';
import 'views/diary_calendar_view.dart';

class DiaryScreen extends ConsumerStatefulWidget {
  const DiaryScreen({super.key});

  @override
  ConsumerState<DiaryScreen> createState() => _DiaryScreenState();
}

class _DiaryScreenState extends ConsumerState<DiaryScreen>
    with TickerProviderStateMixin {
  late final AnimationController _fabAnimationController;
  int _tabIndex = 0;
  late final AnimationController _waveController;

  @override
  void initState() {
    super.initState();
    _fabAnimationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _waveController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat();
    Future.microtask(() {
      ref.read(diaryVmProvider.notifier).refresh();
    });
  }

  @override
  void dispose() {
    _waveController.dispose();
    _fabAnimationController.dispose();
    super.dispose();
  }

  String _getGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Buen día,';
    if (hour < 18) return 'Buenas tardes,';
    return 'Buenas noches,';
  }

  void _showEntryEditorDialog(BuildContext context, {DiaryEntry? entry}) {
    final titleController = TextEditingController(text: entry?.title ?? '');
    final contentController = TextEditingController(text: entry?.content ?? '');
    String selectedMood = entry?.mood ?? 'happy';
    DateTime selectedDate = entry?.date ?? DateTime.now();

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.of(context).size.height * 0.88,
                  maxWidth: 540,
                ),
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 20),
                  decoration: BoxDecoration(
                    color: NauticalColors.background,
                    borderRadius: BorderRadius.circular(28),
                    border: Border.all(
                      color: NauticalColors.borderGold,
                      width: 1.5,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: NauticalColors.burgundy.withValues(alpha: 0.12),
                        blurRadius: 24,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(28),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Dynamic Gradient Header
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 300),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: getGradientColors(selectedMood),
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 20,
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 36,
                                height: 36,
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.2),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  MingCuteIcons.mgc_quill_pen_line,
                                  color: Colors.white,
                                  size: 18,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      entry == null
                                          ? 'Nueva bitácora'
                                          : 'Editar bitácora',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 18,
                                        fontFamily: 'Plus Jakarta Sans',
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      entry == null
                                          ? 'Registrá tu navegación interior'
                                          : 'Modificá tu apunte de viaje',
                                      style: TextStyle(
                                        color: Colors.white.withValues(
                                          alpha: 0.85,
                                        ),
                                        fontSize: 12,
                                        fontFamily: 'Plus Jakarta Sans',
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                onPressed: () => Navigator.pop(context),
                                icon: const Icon(
                                  MingCuteIcons.mgc_close_line,
                                  color: Colors.white,
                                  size: 20,
                                ),
                              ),
                            ],
                          ),
                        ),

                        // Scrollable form fields and content
                        Flexible(
                          child: SingleChildScrollView(
                            physics: const BouncingScrollPhysics(),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 18,
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                // Title field
                                TextField(
                                  controller: titleController,
                                  style: const TextStyle(
                                    color: NauticalColors.textDark,
                                    fontFamily: 'Plus Jakarta Sans',
                                  ),
                                  placeholder: const Text('Título del registro'),
                                  features: const [
                                    InputFeature.leading(
                                      Icon(
                                        MingCuteIcons.mgc_quill_pen_line,
                                        color: NauticalColors.rose,
                                        size: 18,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 14),

                                // Content field
                                TextArea(
                                  controller: contentController,
                                  maxLines: 4,
                                  style: const TextStyle(
                                    color: NauticalColors.textDark,
                                    fontFamily: 'Plus Jakarta Sans',
                                  ),
                                  placeholder: const Text(
                                    '¿Cómo sopló el viento hoy? Escribe tus reflexiones...',
                                  ),
                                  features: const [
                                    InputFeature.leading(
                                      Icon(
                                        MingCuteIcons.mgc_paper_line,
                                        color: NauticalColors.rose,
                                        size: 18,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 14),

                                // Date picker row
                                InkWell(
                                  onTap: () async {
                                    final picked = await showDatePicker(
                                      context: context,
                                      initialDate: selectedDate,
                                      firstDate: DateTime(2000),
                                      lastDate: DateTime.now(),
                                      builder: (context, child) {
                                        return Theme(
                                          data: Theme.of(context).copyWith(
                                            colorScheme:
                                                const ColorScheme.light(
                                                  primary: NauticalColors.burgundy,
                                                  onPrimary: Colors.white,
                                                  surface: NauticalColors.background,
                                                  onSurface: NauticalColors.textDark,
                                                ),
                                          ),
                                          child: child!,
                                        );
                                      },
                                    );
                                    if (picked != null) {
                                      setModalState(
                                        () => selectedDate = picked,
                                      );
                                    }
                                  },
                                  borderRadius: BorderRadius.circular(14),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 12,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(14),
                                      border: Border.all(
                                        color: NauticalColors.borderLight,
                                        width: 1,
                                      ),
                                    ),
                                    child: Row(
                                      children: [
                                        const Icon(
                                          MingCuteIcons.mgc_calendar_line,
                                          color: NauticalColors.rose,
                                          size: 18,
                                        ),
                                        const SizedBox(width: 10),
                                        Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            const Text(
                                              'Fecha',
                                              style: TextStyle(
                                                fontSize: 10,
                                                color: NauticalColors.textMuted,
                                                fontFamily: 'Plus Jakarta Sans',
                                              ),
                                            ),
                                            Text(
                                              '${selectedDate.day} de ${getMonthName(selectedDate.month)}, ${selectedDate.year}',
                                              style: const TextStyle(
                                                fontSize: 13,
                                                fontWeight: FontWeight.w600,
                                                color: NauticalColors.textDark,
                                                fontFamily: 'Plus Jakarta Sans',
                                              ),
                                            ),
                                          ],
                                        ),
                                        const Spacer(),
                                        const Icon(
                                          MingCuteIcons.mgc_down_line,
                                          color: NauticalColors.textMuted,
                                          size: 16,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 18),

                                // Mood selector label
                                const Text(
                                  'Clima Emocional',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13,
                                    color: NauticalColors.tealDark,
                                    fontFamily: 'Plus Jakarta Sans',
                                  ),
                                ),
                                const SizedBox(height: 10),

                                // Climate mood selector chips
                                SingleChildScrollView(
                                  scrollDirection: Axis.horizontal,
                                  physics: const BouncingScrollPhysics(),
                                  child: Row(
                                    children:
                                        [
                                          'happy',
                                          'calm',
                                          'neutral',
                                          'anxious',
                                          'stressed',
                                          'sad',
                                        ].map((mood) {
                                          final isSelected =
                                              selectedMood == mood;
                                          final details = getMoodDetails(mood);
                                          return Padding(
                                            padding: const EdgeInsets.only(
                                              right: 8.0,
                                            ),
                                            child: InkWell(
                                              onTap: () {
                                                setModalState(
                                                  () => selectedMood = mood,
                                                );
                                              },
                                              borderRadius:
                                                  BorderRadius.circular(20),
                                              child: AnimatedContainer(
                                                duration: const Duration(
                                                  milliseconds: 200,
                                                ),
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                      horizontal: 14,
                                                      vertical: 10,
                                                    ),
                                                decoration: BoxDecoration(
                                                  color: isSelected
                                                      ? details.color
                                                            .withValues(
                                                              alpha: 0.14,
                                                            )
                                                      : Colors.white,
                                                  border: Border.all(
                                                    color: isSelected
                                                        ? details.color
                                                        : NauticalColors
                                                            .borderLight,
                                                    width: isSelected
                                                        ? 1.8
                                                        : 1.0,
                                                  ),
                                                  borderRadius:
                                                      BorderRadius.circular(20),
                                                ),
                                                child: Row(
                                                  mainAxisSize:
                                                      MainAxisSize.min,
                                                  children: [
                                                    Icon(
                                                      details.icon,
                                                      color: isSelected
                                                          ? details.color
                                                          : NauticalColors
                                                              .textMuted,
                                                      size: 18,
                                                    ),
                                                    const SizedBox(width: 8),
                                                    Column(
                                                      mainAxisAlignment:
                                                          MainAxisAlignment
                                                              .center,
                                                      crossAxisAlignment:
                                                          CrossAxisAlignment
                                                              .start,
                                                      children: [
                                                        Text(
                                                          details.label,
                                                          style: TextStyle(
                                                            fontSize: 12,
                                                            fontWeight:
                                                                isSelected
                                                                ? FontWeight
                                                                      .bold
                                                                : FontWeight
                                                                      .w600,
                                                            color: isSelected
                                                                ? details.color
                                                                : NauticalColors
                                                                    .textDark,
                                                            fontFamily:
                                                                'Plus Jakarta Sans',
                                                          ),
                                                        ),
                                                        Text(
                                                          details.baseEmotion,
                                                          style: TextStyle(
                                                            fontSize: 10,
                                                            color: isSelected
                                                                ? details.color
                                                                : NauticalColors
                                                                    .textMuted,
                                                            fontFamily:
                                                                'Plus Jakarta Sans',
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ),
                                          );
                                        }).toList(),
                                  ),
                                ),

                                // Captain's Tip Reflection Card
                                const SizedBox(height: 18),
                                AnimatedContainer(
                                  duration: const Duration(milliseconds: 300),
                                  padding: const EdgeInsets.all(14),
                                  decoration: BoxDecoration(
                                    color: NauticalColors.roseLight,
                                    borderRadius: BorderRadius.circular(18),
                                    border: Border.all(
                                      color: getMoodDetails(
                                        selectedMood,
                                      ).color.withValues(alpha: 0.25),
                                      width: 1.2,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: NauticalColors.roseAccent
                                            .withValues(alpha: 0.05),
                                        blurRadius: 8,
                                        offset: const Offset(0, 2),
                                      ),
                                    ],
                                  ),
                                  child: Row(
                                    key: ValueKey(selectedMood),
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Icon(
                                        MingCuteIcons.mgc_compass_line,
                                        color: getMoodDetails(
                                          selectedMood,
                                        ).color,
                                        size: 24,
                                      ).animate().rotate(
                                        duration: 400.ms,
                                        begin: -0.1,
                                        end: 0.0,
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            const Text(
                                              'Consejo del Capitán',
                                              style: TextStyle(
                                                fontFamily: 'Plus Jakarta Sans',
                                                fontSize: 12.5,
                                                fontWeight: FontWeight.bold,
                                                color: NauticalColors.tealDark,
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              getCaptainsTip(
                                                selectedMood,
                                                selectedDate,
                                              ),
                                              style: const TextStyle(
                                                fontSize: 12,
                                                fontStyle: FontStyle.italic,
                                                color: NauticalColors.textDark,
                                                height: 1.35,
                                                fontFamily: 'Plus Jakarta Sans',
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

                        // Action Buttons Row
                        Padding(
                          padding: const EdgeInsets.fromLTRB(20, 8, 20, 18),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              Button.ghost(
                                onPressed: () => Navigator.pop(context),
                                child: const Text('Cancelar'),
                              ),
                              const SizedBox(width: 10),
                              Button.primary(
                                onPressed: () async {
                                  final title = titleController.text.trim();
                                  final content = contentController.text.trim();

                                  if (title.isEmpty) {
                                    showToast(
                                      context: context,
                                      location: ToastLocation.topCenter,
                                      showDuration: const Duration(
                                        milliseconds: 3000,
                                      ),
                                      builder: (context, overlay) =>
                                          const Alert.destructive(
                                            title: Text(
                                              'El título es obligatorio',
                                            ),
                                          ),
                                    );
                                    return;
                                  }
                                  if (content.isEmpty) {
                                    showToast(
                                      context: context,
                                      location: ToastLocation.topCenter,
                                      showDuration: const Duration(
                                        milliseconds: 3000,
                                      ),
                                      builder: (context, overlay) =>
                                          const Alert.destructive(
                                            title: Text(
                                              'El contenido es obligatorio',
                                            ),
                                          ),
                                    );
                                    return;
                                  }

                                  bool success;
                                  if (entry == null) {
                                    success = await ref
                                        .read(diaryVmProvider.notifier)
                                        .addEntry(
                                          title: title,
                                          content: content,
                                          mood: selectedMood,
                                          date: selectedDate,
                                        );
                                  } else {
                                    success = await ref
                                        .read(diaryVmProvider.notifier)
                                        .updateEntry(
                                          id: entry.id,
                                          title: title,
                                          content: content,
                                          mood: selectedMood,
                                          date: selectedDate,
                                        );
                                  }

                                  if (!context.mounted) return;

                                  if (success) {
                                    Navigator.pop(context);
                                    showToast(
                                      context: context,
                                      location: ToastLocation.topCenter,
                                      showDuration: const Duration(
                                        milliseconds: 3000,
                                      ),
                                      builder: (context, overlay) => Alert(
                                        title: Text(
                                          entry == null
                                              ? '¡Bitácora guardada con éxito!'
                                              : '¡Bitácora actualizada!',
                                        ),
                                      ),
                                    );
                                  } else {
                                    final vmError = ref
                                        .read(diaryVmProvider)
                                        .value
                                        ?.errorMessage;
                                    showToast(
                                      context: context,
                                      location: ToastLocation.topCenter,
                                      showDuration: const Duration(
                                        milliseconds: 3000,
                                      ),
                                      builder: (context, overlay) =>
                                          Alert.destructive(
                                            title: Text(
                                              vmError ??
                                                  'Ocurrió un error al guardar.',
                                            ),
                                          ),
                                    );
                                  }
                                },
                                child: const Text('Guardar'),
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
      },
    );
  }

  void _showDeleteConfirmationDialog(BuildContext context, DiaryEntry entry) {
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Row(
            children: [
              Icon(MingCuteIcons.mgc_warning_line, color: Colors.redAccent),
              SizedBox(width: 8),
              Text('¿Eliminar bitácora?'),
            ],
          ),
          content: const Text(
            '¿Estás seguro de que quieres eliminar esta entrada de la bitácora?',
          ),
          actions: [
            Button.ghost(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancelar'),
            ),
            Button.destructive(
              onPressed: () async {
                Navigator.pop(dialogContext);
                final success = await ref
                    .read(diaryVmProvider.notifier)
                    .deleteEntry(entry.id);
                if (!context.mounted) return;
                if (success) {
                  showToast(
                    context: context,
                    location: ToastLocation.topCenter,
                    showDuration: const Duration(milliseconds: 3000),
                    builder: (context, overlay) =>
                        const Alert(title: Text('Entrada eliminada.')),
                  );
                } else {
                  final vmError = ref.read(diaryVmProvider).value?.errorMessage;
                  showToast(
                    context: context,
                    location: ToastLocation.topCenter,
                    showDuration: const Duration(milliseconds: 3000),
                    builder: (context, overlay) => Alert.destructive(
                      title: Text(vmError ?? 'Ocurrió un error al eliminar.'),
                    ),
                  );
                }
              },
              child: const Text('Eliminar'),
            ),
          ],
        );
      },
    );
  }

  void _showEntryDetailBottomSheet(BuildContext context, DiaryEntry entry) {
    showDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'DiaryDetailDialog',
      barrierColor: Colors.black.withValues(alpha: 0.35),
      builder: (context) {
        return Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: SingleChildScrollView(
              child: _DiaryEntryDetailSheet(
                entry: entry,
                onEdit: () {
                  _showEntryEditorDialog(context, entry: entry);
                },
                onDelete: () {
                  _showDeleteConfirmationDialog(context, entry);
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
    final userName = stateAsync.asData?.value.userName ?? 'Sam';
    final greeting = _getGreeting();

    return Scaffold(
      backgroundColor: NauticalColors.background,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Custom header — matches nautical design system
          Container(
            decoration: const BoxDecoration(
              color: NauticalColors.parchment,
              border: Border(
                bottom: BorderSide(
                  color: NauticalColors.borderGold,
                  width: 1,
                ),
              ),
            ),
            child: Stack(
              children: [
                // Wave animation — AnimatedBuilder wraps CustomPaint
                Positioned(
                  bottom: 0,
                  left: 0,
                  right: 0,
                  height: 35,
                  child: AnimatedBuilder(
                    animation: _waveController,
                    builder: (context, child) => CustomPaint(
                      painter: _HeaderWavePainter(
                        wavePhase: _waveController.value * 2 * math.pi,
                        waveColor1: const Color(
                          0xFFD9C693,
                        ).withValues(alpha: 0.12),
                        waveColor2: NauticalColors.tealMedium.withValues(
                          alpha: 0.05,
                        ),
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
                                color: NauticalColors.roseLight,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: NauticalColors.borderGold,
                                ),
                              ),
                              child: const Icon(
                                MingCuteIcons.mgc_quill_pen_line,
                                color: NauticalColors.rose,
                                size: 20,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  greeting,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: NauticalColors.textMuted,
                                    fontWeight: FontWeight.w500,
                                    fontFamily: 'Plus Jakarta Sans',
                                  ),
                                ),
                                Text(
                                  userName,
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.bold,
                                    color: NauticalColors.textDark,
                                    fontFamily: 'Plus Jakarta Sans',
                                  ),
                                ),
                              ],
                            ),
                            const Spacer(),
                            // Add entry button
                            GestureDetector(
                              onTap: () {
                                _fabAnimationController.forward(from: 0.0);
                                _showEntryEditorDialog(context);
                              },
                              child: Container(
                                width: 44,
                                height: 44,
                                decoration: const BoxDecoration(
                                  color: NauticalColors.burgundy,
                                  shape: BoxShape.circle,
                                  boxShadow: [
                                    BoxShadow(
                                      color: Color(0x2A7E2742),
                                      blurRadius: 10,
                                      offset: Offset(0, 4),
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
                        const SizedBox(height: 20),
                        // Slogan text
                        const Text(
                          'Escribe tu bitácora\nde viaje interior.',
                          style: TextStyle(
                            fontSize: 26,
                            height: 1.2,
                            fontWeight: FontWeight.bold,
                            color: NauticalColors.textDark,
                            fontFamily: 'serif',
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Tab bar
          Container(
            height: 48,
            margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            child: Tabs(
              index: _tabIndex,
              onChanged: (i) => setState(() => _tabIndex = i),
              expand: true,
              children: const [
                TabItem(child: Text('Resumen')),
                TabItem(child: Text('Línea de Tiempo')),
                TabItem(child: Text('Calendario')),
              ],
            ),
          ),

          // Tab content
          Expanded(
            child: [
              const DiaryDashboardView(),
              DiaryTimelineView(
                onOpenDetail: (entry) =>
                    _showEntryDetailBottomSheet(context, entry),
              ),
              DiaryCalendarView(
                onOpenDetail: (entry) =>
                    _showEntryDetailBottomSheet(context, entry),
                onAddEntry: () => _showEntryEditorDialog(context),
              ),
            ][_tabIndex],
          ),
        ],
      ),
      floatingActionButton: _tabIndex != 0
          ? null
          : Padding(
              padding: const EdgeInsets.only(bottom: 76.0),
              child: FloatingActionButton(
                onPressed: () {
                  _fabAnimationController.forward(from: 0.0);
                  _showEntryEditorDialog(context);
                },
                backgroundColor: NauticalColors.burgundy,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Icon(MingCuteIcons.mgc_add_line),
              ),
            ),
    );
  }
}

class _DiaryEntryDetailSheet extends ConsumerStatefulWidget {
  final DiaryEntry entry;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _DiaryEntryDetailSheet({
    required this.entry,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  ConsumerState<_DiaryEntryDetailSheet> createState() =>
      _DiaryEntryDetailSheetState();
}

class _DiaryEntryDetailSheetState extends ConsumerState<_DiaryEntryDetailSheet>
    with SingleTickerProviderStateMixin {
  late final AnimationController _animationController;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    _animationController.forward();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final details = getMoodDetails(widget.entry.mood);
    final formattedDate =
        '${widget.entry.date.day} de ${getMonthName(widget.entry.date.month)}, ${widget.entry.date.year}';

    final words = widget.entry.content
        .trim()
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .toList();
    final wordCount = words.length;
    final readingTimeSec = math.max(1, (wordCount / 3).round());

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      decoration: BoxDecoration(
        color: NauticalColors.background,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(
          color: NauticalColors.borderGold,
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: NauticalColors.burgundy.withValues(alpha: 0.15),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Gradient Header
              Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: getGradientColors(widget.entry.mood),
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 20,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.4),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(details.icon, color: Colors.white, size: 15),
                              const SizedBox(width: 6),
                              Text(
                                details.label,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 11.5,
                                  fontFamily: 'Plus Jakarta Sans',
                                ),
                              ),
                            ],
                          ),
                        ),
                        Text(
                          formattedDate,
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.9),
                            fontSize: 12,
                            fontFamily: 'Plus Jakarta Sans',
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Text(
                      widget.entry.title,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                        fontFamily: 'Plus Jakarta Sans',
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // Parchment Card Style for Content
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20.0,
                  vertical: 6.0,
                ),
                child: CustomPaint(
                  foregroundPainter: DottedBorderPainter(
                    color: NauticalColors.textMuted.withValues(alpha: 0.3),
                    borderRadius: 20.0,
                    dashLength: 5.0,
                    gap: 4.0,
                  ),
                  child: Container(
                    decoration: BoxDecoration(
                      color: NauticalColors.parchmentCard,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    padding: const EdgeInsets.all(18.0),
                    child: Stack(
                      children: [
                        Positioned(
                          top: -8,
                          left: -8,
                          child: Icon(
                            MingCuteIcons.mgc_quote_left_line,
                            size: 64,
                            color: NauticalColors.textDark.withValues(
                              alpha: 0.05,
                            ),
                          ),
                        ),
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxHeight: 240),
                          child: SingleChildScrollView(
                            physics: const BouncingScrollPhysics(),
                            child: Text(
                              widget.entry.content,
                              style: const TextStyle(
                                fontSize: 14,
                                height: 1.55,
                                color: NauticalColors.textDark,
                                fontFamily: 'Plus Jakarta Sans',
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // Statistics Row
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20.0),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  alignment: WrapAlignment.center,
                  children: [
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
              const SizedBox(height: 20),

              // Action Buttons
              Padding(
                padding: const EdgeInsets.only(
                  left: 20.0,
                  right: 20.0,
                  bottom: 20.0,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Button.primary(
                      onPressed: () {
                        Navigator.pop(context);
                        widget.onEdit();
                      },
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            MingCuteIcons.mgc_quill_pen_line,
                            color: Colors.white,
                            size: 16,
                          ),
                          SizedBox(width: 8),
                          Text(
                            'Editar bitácora',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 13.5,
                              fontFamily: 'Plus Jakarta Sans',
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    Button.outline(
                      onPressed: () {
                        Navigator.pop(context);
                        widget.onDelete();
                      },
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            MingCuteIcons.mgc_delete_2_line,
                            color: NauticalColors.rose,
                            size: 16,
                          ),
                          SizedBox(width: 8),
                          Text(
                            'Eliminar registro',
                            style: TextStyle(
                              color: NauticalColors.rose,
                              fontWeight: FontWeight.bold,
                              fontSize: 13.5,
                              fontFamily: 'Plus Jakarta Sans',
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 6),
                    Button.ghost(
                      onPressed: () => Navigator.pop(context),
                      child: const Text(
                        'Cerrar',
                        style: TextStyle(
                          color: NauticalColors.textMuted,
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                          fontFamily: 'Plus Jakarta Sans',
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
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 5),
          Text(
            text,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.bold,
              color: color,
              fontFamily: 'Plus Jakarta Sans',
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

class _HeaderWavePainter extends CustomPainter {
  final double wavePhase;
  final Color waveColor1;
  final Color waveColor2;

  _HeaderWavePainter({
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
  bool shouldRepaint(covariant _HeaderWavePainter oldDelegate) {
    return oldDelegate.wavePhase != wavePhase;
  }
}
