import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show SystemUiOverlayStyle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:ming_cute_icons/ming_cute_icons.dart';
import 'package:vessel_app/database/database.dart';
import 'package:vessel_app/features/dashboard/view/widgets/faro_ui.dart';
import 'package:vessel_app/shared/avatar/avatar_catalog.dart';
import 'package:vessel_app/shared/avatar/avatar_composer.dart';
import 'package:vessel_app/shared/avatar/avatar_providers.dart';
import 'package:vessel_app/shared/avatar/faro_avatar.dart';
import 'package:vessel_app/shared/ui/app_system_ui.dart';
import 'package:vessel_app/shared/ui/faro_tokens.dart';
import 'package:vessel_app/shared/ui/press_scale.dart';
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

class _DiaryScreenState extends ConsumerState<DiaryScreen>
    with SingleTickerProviderStateMixin {
  int _tabIndex = 0;
  late final AnimationController _tabFadeController;
  late final Animation<double> _tabFade;

  @override
  void initState() {
    super.initState();
    _tabFadeController = AnimationController(
      vsync: this,
      duration: FaroMotion.state,
      value: 1,
    );
    _tabFade = CurvedAnimation(
      parent: _tabFadeController,
      curve: FaroMotion.ease,
    );
    Future.microtask(() {
      if (mounted) {
        ref.read(diaryVmProvider.notifier).refresh();
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (reduceMotion) {
      _tabFadeController.value = 1;
    }
  }

  @override
  void dispose() {
    _tabFadeController.dispose();
    super.dispose();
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

  void _selectTab(int index) {
    if (index == _tabIndex) return;
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    setState(() => _tabIndex = index);
    if (reduceMotion) {
      _tabFadeController.value = 1;
    } else {
      _tabFadeController.forward(from: 0);
    }
  }

  void _showEntryEditorDialog(BuildContext hostContext, {DiaryEntry? entry}) {
    final reduceMotion =
        MediaQuery.maybeOf(hostContext)?.disableAnimations ?? false;
    showDialog<void>(
      context: hostContext,
      useRootNavigator: true,
      barrierDismissible: false,
      barrierColor: FaroColors.ink.withValues(alpha: 0.32),
      animationStyle: AnimationStyle(
        duration: reduceMotion ? Duration.zero : FaroMotion.sheet,
        reverseDuration:
            reduceMotion ? Duration.zero : FaroMotion.sheetClose,
      ),
      builder: (dialogContext) {
        return _DiaryEntryEditorDialog(
          entry: entry,
          onSaved: (message) {
            if (!mounted) return;
            _DiarySnack.show(
              context,
              message,
              tone: entry == null
                  ? _DiarySnackTone.saved
                  : _DiarySnackTone.updated,
            );
          },
        );
      },
    );
  }

  void _showDeleteConfirmationDialog(BuildContext hostContext, DiaryEntry entry) {
    final reduceMotion =
        MediaQuery.maybeOf(hostContext)?.disableAnimations ?? false;
    showDialog<void>(
      context: hostContext,
      useRootNavigator: true,
      barrierColor: FaroColors.ink.withValues(alpha: 0.32),
      animationStyle: AnimationStyle(
        duration: reduceMotion ? Duration.zero : FaroMotion.sheet,
        reverseDuration:
            reduceMotion ? Duration.zero : FaroMotion.sheetClose,
      ),
      builder: (dialogContext) {
        return _DiaryDeleteDialog(
          onCancel: () => Navigator.of(dialogContext).pop(),
          onDelete: () async {
            Navigator.of(dialogContext).pop();
            final success = await ref
                .read(diaryVmProvider.notifier)
                .deleteEntry(entry.id);
            if (!mounted) return;
            if (success) {
              _DiarySnack.show(
                context,
                'Entrada eliminada.',
                tone: _DiarySnackTone.deleted,
              );
            } else {
              final vmError = ref.read(diaryVmProvider).value?.errorMessage;
              _DiarySnack.show(
                context,
                vmError ?? 'Ocurrió un error al eliminar.',
                tone: _DiarySnackTone.error,
              );
            }
          },
        );
      },
    );
  }

  void _showEntryDetailBottomSheet(BuildContext hostContext, DiaryEntry entry) {
    final reduceMotion =
        MediaQuery.maybeOf(hostContext)?.disableAnimations ?? false;
    showDialog<void>(
      context: hostContext,
      useRootNavigator: true,
      barrierDismissible: true,
      barrierLabel: 'DiaryDetailDialog',
      barrierColor: FaroColors.ink.withValues(alpha: 0.32),
      animationStyle: AnimationStyle(
        duration: reduceMotion ? Duration.zero : FaroMotion.sheet,
        reverseDuration:
            reduceMotion ? Duration.zero : FaroMotion.sheetClose,
      ),
      builder: (dialogContext) {
        return _DiaryEntryDetailSheet(
          entry: entry,
          onEdit: () {
            _showEntryEditorDialog(hostContext, entry: entry);
          },
          onDelete: () {
            _showDeleteConfirmationDialog(hostContext, entry);
          },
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
    final outfit =
        ref.watch(avatarOutfitProvider).value ?? defaultOutfit('body_fem');

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppSystemUi.of(brightness),
      child: Scaffold(
        backgroundColor: FaroColors.surface,
        extendBody: true,
        body: Stack(
          children: <Widget>[
            const Positioned.fill(child: FaroBackdrop()),
            Positioned.fill(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Padding(
                    padding: EdgeInsets.fromLTRB(
                      16,
                      padding.top + 14,
                      16,
                      0,
                    ),
                    child: _DiaryReveal(
                      index: 0,
                      child: _DiaryMasthead(
                        userName: userName,
                        eyebrow: 'MAREA DE DIARIO',
                        dateLabel: _formatDateEyebrow(now),
                        greeting: _greetingFor(now.hour),
                        onSettings: _openSettings,
                        outfit: outfit,
                      ),
                    ),
                  ),
                  const SizedBox(height: 9),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 18),
                    child: _DiaryReveal(index: 1, child: _DiaryBadges()),
                  ),
                  const SizedBox(height: 9),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: _DiaryReveal(
                      index: 2,
                      child: _DiaryTabBar(
                        currentIndex: _tabIndex,
                        onChanged: _selectTab,
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Expanded(
                    child: FadeTransition(
                      opacity: _tabFade,
                      child: IndexedStack(
                        index: _tabIndex,
                        children: <Widget>[
                          DiaryDashboardView(
                            onWrite: () => _showEntryEditorDialog(context),
                            onOpenEntry: (entry) =>
                                _showEntryDetailBottomSheet(context, entry),
                          ),
                          DiaryTimelineView(
                            onOpenDetail: (entry) =>
                                _showEntryDetailBottomSheet(context, entry),
                          ),
                          Padding(
                            padding: const EdgeInsets.only(bottom: 78),
                            child: DiaryCalendarView(
                              onOpenDetail: (entry) =>
                                  _showEntryDetailBottomSheet(context, entry),
                              onAddEntry: () =>
                                  _showEntryEditorDialog(context),
                            ),
                          ),
                        ],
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

// -----------------------------------------------------------------------------
// Staggered entrance
// -----------------------------------------------------------------------------

class _DiaryReveal extends StatefulWidget {
  const _DiaryReveal({required this.index, required this.child});

  final int index;
  final Widget child;

  @override
  State<_DiaryReveal> createState() => _DiaryRevealState();
}

class _DiaryRevealState extends State<_DiaryReveal>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _opacity;
  late final Animation<Offset> _slide;
  bool? _reduceMotion;

  @override
  void initState() {
    super.initState();
    final delay = FaroMotion.stagger * widget.index;
    final duration = delay + FaroMotion.page;
    _controller = AnimationController(vsync: this, duration: duration);
    final totalMs = duration.inMilliseconds;
    final begin = totalMs == 0 ? 0.0 : delay.inMilliseconds / totalMs;
    final curve = CurvedAnimation(
      parent: _controller,
      curve: Interval(begin.clamp(0.0, 1.0), 1.0, curve: FaroMotion.ease),
    );
    _opacity = Tween<double>(begin: 0, end: 1).animate(curve);
    _slide = Tween<Offset>(
      begin: const Offset(0, 0.04),
      end: Offset.zero,
    ).animate(curve);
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
    return FadeTransition(
      opacity: _opacity,
      child: SlideTransition(position: _slide, child: widget.child),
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
    required this.dateLabel,
    required this.greeting,
    required this.onSettings,
    required this.outfit,
  });

  final String userName;
  final String eyebrow;
  final String dateLabel;
  final String greeting;
  final VoidCallback onSettings;
  final AvatarOutfit outfit;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      header: true,
      container: true,
      explicitChildNodes: true,
      child: Container(
        constraints: const BoxConstraints(minHeight: 132),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(FaroRadii.card),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: <Color>[
              FaroColors.lavender,
              FaroColors.lavender.withValues(alpha: 0.64),
              FaroColors.mint,
            ],
            stops: const <double>[0, 0.36, 1],
          ),
          border: Border.all(
            color: FaroColors.paper.withValues(alpha: 0.9),
          ),
          boxShadow: <BoxShadow>[
            BoxShadow(
              color: FaroColors.purpleDeep.withValues(alpha: 0.78),
              offset: const Offset(0, 20),
              blurRadius: 34,
              spreadRadius: -22,
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(FaroRadii.card),
          child: Stack(
            children: <Widget>[
              Positioned.fill(
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: RadialGradient(
                        center: const Alignment(0.76, -0.76),
                        radius: 0.9,
                        colors: <Color>[
                          FaroColors.spark.withValues(alpha: 0.55),
                          FaroColors.spark.withValues(alpha: 0),
                        ],
                        stops: const <double>[0, 0.72],
                      ),
                    ),
                  ),
                ),
              ),
              const Positioned(
                right: -12,
                bottom: -24,
                width: 156,
                height: 132,
                child: IgnorePointer(
                  child: ExcludeSemantics(
                    child: CustomPaint(painter: _DiaryInkMarkPainter()),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(15, 16, 14, 16),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    _DiaryAvatar(outfit: outfit),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Row(
                            children: <Widget>[
                              Container(
                                width: 26,
                                height: 26,
                                decoration: BoxDecoration(
                                  color: FaroColors.paper
                                      .withValues(alpha: 0.6),
                                  borderRadius: BorderRadius.circular(9),
                                  border: Border.all(
                                    color: FaroColors.paper
                                        .withValues(alpha: 0.92),
                                  ),
                                ),
                                child: const Icon(
                                  MingCuteIcons.mgc_compass_line,
                                  size: 13,
                                  color: FaroColors.purpleInk,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  eyebrow,
                                  key: const ValueKey('diary_eyebrow'),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: FaroText.microLabel.copyWith(
                                    fontSize: 10,
                                    height: 13 / 10,
                                    letterSpacing: 1.8,
                                    color: FaroColors.purpleInk,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Semantics(
                            header: true,
                            child: Text(
                              'Diario',
                              style: FaroText.headlineXl.copyWith(
                                fontSize: 30,
                                height: 1.0,
                                fontWeight: FontWeight.w900,
                                letterSpacing: -1.2,
                                color: FaroColors.ink,
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            '$greeting, $userName',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: FaroText.bodyMd.copyWith(
                              fontSize: 12.5,
                              height: 15 / 12.5,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.125,
                              color: FaroColors.ink,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Tu bitácora de viaje interior.',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: FaroText.bodyMd.copyWith(
                              fontSize: 11.5,
                              height: 15 / 11.5,
                              fontWeight: FontWeight.w700,
                              color: FaroColors.ink.withValues(alpha: 0.68),
                            ),
                          ),
                          const SizedBox(height: 5),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: FaroColors.paper.withValues(alpha: 0.62),
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                color: FaroColors.paper.withValues(alpha: 0.92),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: <Widget>[
                                const Icon(
                                  MingCuteIcons.mgc_calendar_line,
                                  size: 11,
                                  color: FaroColors.purpleInk,
                                ),
                                const SizedBox(width: 4),
                                Flexible(
                                  child: Text(
                                    dateLabel,
                                    key: const ValueKey(
                                      'diary_date_eyebrow',
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: FaroText.labelXs.copyWith(
                                      fontSize: 9.5,
                                      height: 12 / 9.5,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 0.9,
                                      color: FaroColors.purpleInk,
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
                    _MastheadSettingsButton(onTap: onSettings),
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
  const _DiaryAvatar({required this.outfit});

  final AvatarOutfit outfit;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Avatar del diario',
      image: true,
      child: Stack(
        clipBehavior: Clip.none,
        children: <Widget>[
          Container(
            width: 52,
            height: 52,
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
                stops: <double>[0, 0.58, 1],
              ),
              border: Border.all(
                color: FaroColors.paper.withValues(alpha: 0.94),
                width: 2,
              ),
              boxShadow: <BoxShadow>[
                BoxShadow(
                  color: FaroColors.apricotDeep.withValues(alpha: 0.9),
                  spreadRadius: 3,
                ),
                BoxShadow(
                  color: FaroColors.purpleDeep.withValues(alpha: 0.9),
                  offset: const Offset(0, 12),
                  blurRadius: 20,
                  spreadRadius: -14,
                ),
              ],
            ),
            child: Center(
              child: FittedBox(
                fit: BoxFit.contain,
                child: FaroAvatar(outfit: outfit, size: 52),
              ),
            ),
          ),
          Positioned(
            right: 1,
            top: 1,
            child: Container(
              width: 11,
              height: 11,
              decoration: BoxDecoration(
                color: FaroColors.spark,
                shape: BoxShape.circle,
                border: Border.all(color: FaroColors.paper, width: 2),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MastheadSettingsButton extends StatelessWidget {
  const _MastheadSettingsButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return PressScale(
      onTap: onTap,
      scale: 0.96,
      semanticLabel: 'Ajustes',
      child: ExcludeSemantics(
        child: faroBackdropBlur(
          sigma: FaroGlass.blurSmall,
          borderRadius: BorderRadius.circular(FaroRadii.full),
          child: Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: FaroGlass.lightTint,
              border: Border.all(color: FaroGlass.borderLight),
              boxShadow: <BoxShadow>[
                BoxShadow(
                  color: FaroColors.ink.withValues(alpha: 0.45),
                  offset: const Offset(0, 8),
                  blurRadius: 16,
                  spreadRadius: -12,
                ),
              ],
            ),
            child: const Icon(
              MingCuteIcons.mgc_settings_3_line,
              size: 19,
              color: FaroColors.ink,
            ),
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
          height: 30,
          padding: const EdgeInsets.fromLTRB(6, 0, 11, 0),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: <Color>[
                FaroColors.paper,
                FaroColors.lavender.withValues(alpha: 0.88),
              ],
            ),
            borderRadius: BorderRadius.circular(FaroRadii.full),
            border: Border.all(
              color: FaroColors.lavenderDeep.withValues(alpha: 0.28),
            ),
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: FaroColors.lavenderDeep.withValues(alpha: 0.85),
                offset: const Offset(0, 8),
                blurRadius: 14,
                spreadRadius: -12,
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Container(
                width: 20,
                height: 20,
                decoration: BoxDecoration(
                  color: FaroColors.paper,
                  borderRadius: BorderRadius.circular(7),
                  border: Border.all(
                    color: FaroColors.lavenderDeep.withValues(alpha: 0.2),
                  ),
                ),
                child: const Icon(
                  MingCuteIcons.mgc_compass_line,
                  size: 12,
                  color: FaroColors.purpleInk,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                'Faro de Paz Mental',
                style: FaroText.bodySm.copyWith(
                  fontSize: 11,
                  height: 14 / 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.055,
                  color: FaroColors.purpleInk,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        faroBackdropBlur(
          sigma: FaroGlass.blurSmall,
          borderRadius: BorderRadius.circular(FaroRadii.full),
          child: Container(
            height: 30,
            padding: const EdgeInsets.fromLTRB(6, 0, 11, 0),
            decoration: BoxDecoration(
              color: FaroColors.paper.withValues(alpha: 0.58),
              borderRadius: BorderRadius.circular(FaroRadii.full),
              border: Border.all(color: FaroGlass.borderLight),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Container(
                  width: 18,
                  height: 18,
                  decoration: BoxDecoration(
                    color: FaroColors.mint,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Center(child: _DiaryLiveDot()),
                ),
                const SizedBox(width: 6),
                Text(
                  'EN TIEMPO REAL',
                  style: FaroText.bodySm.copyWith(
                    fontSize: 10,
                    height: 13 / 10,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.4,
                    color: FaroColors.muted,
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

class _DiaryLiveDot extends StatefulWidget {
  const _DiaryLiveDot();

  @override
  State<_DiaryLiveDot> createState() => _DiaryLiveDotState();
}

class _DiaryLiveDotState extends State<_DiaryLiveDot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  bool _started = false;
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 1),
      value: 1,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (_reduceMotion) {
      _controller.stop();
      _controller.value = 1;
    } else if (!_started) {
      _started = true;
      _controller.repeat(reverse: true);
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
        final t = _reduceMotion ? 1.0 : _controller.value;
        return Opacity(
          opacity: _reduceMotion ? 1 : 0.55 + 0.45 * t,
          child: Transform.scale(
            scale: _reduceMotion ? 1 : 0.85 + 0.25 * t,
            child: child,
          ),
        );
      },
      child: Container(
        width: 6,
        height: 6,
        decoration: BoxDecoration(
          color: FaroColors.mintDeep,
          shape: BoxShape.circle,
          boxShadow: <BoxShadow>[
            BoxShadow(
              color: FaroColors.mintDeep.withValues(alpha: 0.18),
              spreadRadius: 2,
            ),
          ],
        ),
      ),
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

  static const List<IconData> _icons = <IconData>[
    MingCuteIcons.mgc_list_check_line,
    MingCuteIcons.mgc_time_line,
    MingCuteIcons.mgc_calendar_line,
  ];

  @override
  Widget build(BuildContext context) {
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;

    return Container(
      height: 52,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: FaroColors.paper,
        borderRadius: BorderRadius.circular(FaroRadii.full),
        border: Border.all(
          color: FaroColors.paper.withValues(alpha: 0.9),
        ),
        boxShadow: FaroShadows.card,
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final itemWidth = (constraints.maxWidth - 8) / _labels.length;
          return Stack(
            children: <Widget>[
              AnimatedPositioned(
                duration: reduceMotion ? Duration.zero : FaroMotion.container,
                curve: FaroMotion.ease,
                left: 4 + currentIndex * itemWidth,
                top: 4,
                bottom: 4,
                width: itemWidth,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: FaroColors.ink,
                    borderRadius: BorderRadius.circular(FaroRadii.full),
                    boxShadow: <BoxShadow>[
                      BoxShadow(
                        color: FaroColors.lavender.withValues(alpha: 0.6),
                        spreadRadius: 3,
                      ),
                      BoxShadow(
                        color: FaroColors.ink.withValues(alpha: 0.85),
                        offset: const Offset(0, 8),
                        blurRadius: 16,
                        spreadRadius: -12,
                      ),
                    ],
                  ),
                ),
              ),
              Row(
                children: <Widget>[
                  for (int index = 0; index < _labels.length; index++)
                    Expanded(
                      child: _DiaryTabButton(
                        label: _labels[index],
                        icon: _icons[index],
                        selected: currentIndex == index,
                        reduceMotion: reduceMotion,
                        onTap: () => onChanged(index),
                      ),
                    ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}

class _DiaryTabButton extends StatelessWidget {
  const _DiaryTabButton({
    required this.label,
    required this.icon,
    required this.selected,
    required this.reduceMotion,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final bool reduceMotion;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? FaroColors.paper : FaroColors.muted;
    final duration = reduceMotion ? Duration.zero : FaroMotion.state;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      onTap: onTap,
      excludeSemantics: true,
      child: PressScale(
        onTap: onTap,
        scale: 0.96,
        child: SizedBox(
          height: 44,
          child: Center(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                TweenAnimationBuilder<Color?>(
                  tween: ColorTween(end: color),
                  duration: duration,
                  curve: FaroMotion.ease,
                  builder: (context, animatedColor, child) {
                    return Icon(
                      icon,
                      size: 14,
                      color: animatedColor ?? color,
                    );
                  },
                ),
                const SizedBox(width: 4),
                Flexible(
                  child: AnimatedDefaultTextStyle(
                    duration: duration,
                    curve: FaroMotion.ease,
                    style: FaroText.bodyMd.copyWith(
                      fontSize: 10.5,
                      height: 14 / 10.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.05,
                      color: color,
                    ),
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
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
  String? _titleError;
  String? _contentError;
  int _titleShakeToken = 0;
  int _contentShakeToken = 0;
  bool _saving = false;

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
              primary: FaroColors.purpleDeep,
              onPrimary: FaroColors.paper,
              surface: FaroColors.surface,
              onSurface: FaroColors.ink,
            ),
            datePickerTheme: DatePickerThemeData(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(FaroRadii.xl),
                side: const BorderSide(color: FaroColors.hairline),
              ),
              backgroundColor: FaroColors.surface,
              headerBackgroundColor: FaroColors.purpleDeep,
              headerForegroundColor: FaroColors.paper,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null && mounted) {
      setState(() => _selectedDate = picked);
    }
  }

  Future<void> _save() async {
    if (_saving) return;
    final title = _titleController.text.trim();
    final content = _contentController.text.trim();

    if (title.isEmpty || content.isEmpty) {
      setState(() {
        if (title.isEmpty) {
          _titleError = 'El título es obligatorio';
          _titleShakeToken++;
        }
        if (content.isEmpty) {
          _contentError = 'El contenido es obligatorio';
          _contentShakeToken++;
        }
      });
      return;
    }

    setState(() => _saving = true);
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
      setState(() => _saving = false);
      final vmError = ref.read(diaryVmProvider).value?.errorMessage;
      _DiarySnack.show(
        context,
        vmError ?? 'Ocurrió un error al guardar.',
        tone: _DiarySnackTone.error,
      );
    }
  }

  Widget _fieldCard({required Color accent, required Widget child}) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 11, 12, 12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(FaroRadii.xl),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[
            accent.withValues(alpha: 0.10),
            FaroColors.paper,
          ],
          stops: const <double>[0, 0.9],
        ),
        border: Border.all(
          color: FaroColors.ink.withValues(alpha: 0.08),
        ),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: FaroColors.ink.withValues(alpha: 0.5),
            offset: const Offset(0, 14),
            blurRadius: 26,
            spreadRadius: -24,
          ),
        ],
      ),
      child: child,
    );
  }

  Widget _fieldLabel({required IconData icon, required String label}) {
    return Row(
      children: <Widget>[
        Icon(icon, size: 14, color: FaroColors.orangeDeep),
        const SizedBox(width: 6),
        Text(
          label,
          style: FaroText.microLabel.copyWith(
            fontSize: 11.5,
            height: 15 / 11.5,
            letterSpacing: 1.6,
            fontWeight: FontWeight.w800,
            color: FaroColors.ink.withValues(alpha: 0.86),
          ),
        ),
      ],
    );
  }

  Widget _errorRow(String message) {
    return Semantics(
      liveRegion: true,
      child: Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Row(
          children: <Widget>[
            const Icon(
              MingCuteIcons.mgc_warning_line,
              size: 14,
              color: FaroColors.pinkInk,
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                message,
                style: FaroText.bodyMd.copyWith(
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
    );
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final details = getMoodDetails(_selectedMood);
    final style = _moodChipStyle(_selectedMood);
    final wordCount = _countWords(_contentController.text);
    final isEditing = widget.entry != null;

    return Dialog(
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: 430,
            maxHeight: MediaQuery.sizeOf(context).height * 0.88,
          ),
          child: _DiarySheetEntrance(
            reduceMotion: reduceMotion,
            child: Semantics(
              scopesRoute: true,
              namesRoute: true,
              explicitChildNodes: true,
              label: isEditing ? 'Editar bitácora' : 'Nueva bitácora',
              child: Container(
                decoration: BoxDecoration(
                  color: FaroColors.paper,
                  borderRadius: BorderRadius.circular(FaroRadii.card),
                  boxShadow: <BoxShadow>[
                    ...FaroShadows.card,
                    BoxShadow(
                      color: FaroColors.ink.withValues(alpha: 0.45),
                      offset: const Offset(0, 30),
                      blurRadius: 60,
                      spreadRadius: -30,
                    ),
                  ],
                ),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    AnimatedContainer(
                      duration:
                          reduceMotion ? Duration.zero : FaroMotion.state,
                      curve: FaroMotion.ease,
                      padding: const EdgeInsets.fromLTRB(16, 15, 14, 15),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: getGradientColors(_selectedMood),
                        ),
                        border: Border(
                          bottom: BorderSide(
                            color: FaroColors.ink.withValues(alpha: 0.10),
                          ),
                        ),
                      ),
                      child: Row(
                        children: <Widget>[
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: FaroColors.paper.withValues(alpha: 0.72),
                              borderRadius: BorderRadius.circular(15),
                              border: Border.all(
                                color:
                                    FaroColors.paper.withValues(alpha: 0.92),
                              ),
                            ),
                            child: Icon(
                              details.icon,
                              size: 23,
                              color: FaroColors.ink,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: <Widget>[
                                Text(
                                  isEditing
                                      ? 'Editar bitácora'
                                      : 'Nueva bitácora',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: FaroText.titleScreen.copyWith(
                                    fontSize: 21,
                                    height: 1.08,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: -0.735,
                                    color: FaroColors.ink,
                                  ),
                                ),
                                const SizedBox(height: 5),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: FaroColors.paper
                                        .withValues(alpha: 0.62),
                                    borderRadius:
                                        BorderRadius.circular(FaroRadii.full),
                                    border: Border.all(
                                      color: FaroColors.paper
                                          .withValues(alpha: 0.86),
                                    ),
                                  ),
                                  child: Text(
                                    isEditing
                                        ? 'Modificá tu apunte de viaje'
                                        : 'Registrá tu navegación interior',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: FaroText.bodyMd.copyWith(
                                      fontSize: 11.5,
                                      height: 14 / 11.5,
                                      fontWeight: FontWeight.w700,
                                      color: FaroColors.ink,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          PressScale(
                            onTap: () => Navigator.of(context).pop(),
                            scale: 0.96,
                            semanticLabel: 'Cerrar',
                            child: ExcludeSemantics(
                              child: Container(
                                constraints:
                                    const BoxConstraints(minWidth: 44),
                                height: 44,
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 11),
                                decoration: BoxDecoration(
                                  color: FaroColors.paper
                                      .withValues(alpha: 0.78),
                                  borderRadius:
                                      BorderRadius.circular(FaroRadii.full),
                                  border: Border.all(
                                    color: FaroColors.ink
                                        .withValues(alpha: 0.14),
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: <Widget>[
                                    const Icon(
                                      MingCuteIcons.mgc_close_line,
                                      size: 14,
                                      color: FaroColors.ink,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      'Cerrar',
                                      style: FaroText.bodyMd.copyWith(
                                        fontSize: 11.5,
                                        height: 14 / 11.5,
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
                    Flexible(
                      child: SingleChildScrollView(
                        physics: const BouncingScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(18, 14, 18, 10),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: <Widget>[
                            _fieldCard(
                              accent: style.iconColor,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: <Widget>[
                                  _fieldLabel(
                                    icon: MingCuteIcons.mgc_quill_pen_line,
                                    label: 'Título',
                                  ),
                                  const SizedBox(height: 7),
                                  _DiaryErrorShake(
                                    key: ValueKey(
                                      'diary_title_shake_$_titleShakeToken',
                                    ),
                                    reduceMotion: reduceMotion,
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.stretch,
                                      children: <Widget>[
                                        Container(
                                          decoration: BoxDecoration(
                                            color: FaroColors.paper,
                                            borderRadius:
                                                BorderRadius.circular(20),
                                            border: Border.all(
                                              color: _titleError != null
                                                  ? FaroColors.pinkInk
                                                  : FaroColors.ink.withValues(
                                                      alpha: 0.12,
                                                    ),
                                              width: 1.5,
                                            ),
                                          ),
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 9,
                                          ),
                                          child: Row(
                                            children: <Widget>[
                                              Container(
                                                width: 32,
                                                height: 32,
                                                decoration: BoxDecoration(
                                                  color: FaroColors.paper,
                                                  borderRadius:
                                                      BorderRadius.circular(12),
                                                  border: Border.all(
                                                    color: FaroColors.ink
                                                        .withValues(
                                                          alpha: 0.06,
                                                        ),
                                                  ),
                                                ),
                                                child: Icon(
                                                  MingCuteIcons
                                                      .mgc_quill_pen_line,
                                                  size: 16,
                                                  color: style.iconColor,
                                                ),
                                              ),
                                              const SizedBox(width: 10),
                                              Expanded(
                                                child: TextField(
                                                  key: const ValueKey(
                                                    'diary_editor_title_field',
                                                  ),
                                                  controller: _titleController,
                                                  textInputAction:
                                                      TextInputAction.next,
                                                  style: FaroText.bodyMd.copyWith(
                                                    fontSize: 13.5,
                                                    height: 1.45,
                                                    fontWeight: FontWeight.w700,
                                                    color: FaroColors.ink,
                                                  ),
                                                  decoration: InputDecoration(
                                                    hintText:
                                                        'Título del registro',
                                                    hintStyle: FaroText.bodyMd
                                                        .copyWith(
                                                      fontSize: 13.5,
                                                      height: 1.45,
                                                      fontWeight:
                                                          FontWeight.w600,
                                                      color: FaroColors.ink
                                                          .withValues(
                                                            alpha: 0.62,
                                                          ),
                                                    ),
                                                    border: InputBorder.none,
                                                    isDense: true,
                                                    contentPadding:
                                                        const EdgeInsets
                                                            .symmetric(
                                                      vertical: 14,
                                                    ),
                                                  ),
                                                  onChanged: (value) {
                                                    if (_titleError != null &&
                                                        value.trim().isNotEmpty) {
                                                      setState(
                                                        () => _titleError =
                                                            null,
                                                      );
                                                    }
                                                  },
                                                ),
                                              ),
                                              if (_titleError != null)
                                                Container(
                                                  width: 24,
                                                  height: 24,
                                                  decoration: const BoxDecoration(
                                                    color: FaroColors.pinkSoft,
                                                    shape: BoxShape.circle,
                                                  ),
                                                  child: const Icon(
                                                    MingCuteIcons
                                                        .mgc_warning_line,
                                                    size: 13,
                                                    color: FaroColors.pinkInk,
                                                  ),
                                                ),
                                            ],
                                          ),
                                        ),
                                        if (_titleError != null)
                                          _errorRow(_titleError!),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 11),
                            _fieldCard(
                              accent: style.iconColor,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: <Widget>[
                                  Row(
                                    children: <Widget>[
                                      Expanded(
                                        child: _fieldLabel(
                                          icon: MingCuteIcons.mgc_book_5_line,
                                          label: 'Contenido',
                                        ),
                                      ),
                                      Semantics(
                                        liveRegion: true,
                                        label: '$wordCount palabras',
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 9,
                                            vertical: 3,
                                          ),
                                          decoration: BoxDecoration(
                                            color: FaroColors.paper
                                                .withValues(alpha: 0.86),
                                            borderRadius: BorderRadius.circular(
                                              FaroRadii.full,
                                            ),
                                            border: Border.all(
                                              color: FaroColors.ink.withValues(
                                                alpha: 0.10,
                                              ),
                                            ),
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: <Widget>[
                                              const Icon(
                                                MingCuteIcons
                                                    .mgc_quill_pen_line,
                                                size: 12,
                                                color: FaroColors.orangeDeep,
                                              ),
                                              const SizedBox(width: 5),
                                              Text(
                                                '$wordCount palabras',
                                                style: FaroText.bodyMd.copyWith(
                                                  fontSize: 11.5,
                                                  height: 14 / 11.5,
                                                  fontWeight: FontWeight.w800,
                                                  color: FaroColors.ink,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 7),
                                  _DiaryErrorShake(
                                    key: ValueKey(
                                      'diary_content_shake_$_contentShakeToken',
                                    ),
                                    reduceMotion: reduceMotion,
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.stretch,
                                      children: <Widget>[
                                        Container(
                                          decoration: BoxDecoration(
                                            color: FaroColors.paper,
                                            borderRadius:
                                                BorderRadius.circular(20),
                                            border: Border.all(
                                              color: _contentError != null
                                                  ? FaroColors.pinkInk
                                                  : FaroColors.ink.withValues(
                                                      alpha: 0.12,
                                                    ),
                                              width: 1.5,
                                            ),
                                          ),
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 9,
                                            vertical: 8,
                                          ),
                                          child: Row(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: <Widget>[
                                              Container(
                                                width: 32,
                                                height: 32,
                                                margin: const EdgeInsets.only(
                                                  top: 2,
                                                ),
                                                decoration: BoxDecoration(
                                                  color: FaroColors.paper,
                                                  borderRadius:
                                                      BorderRadius.circular(12),
                                                  border: Border.all(
                                                    color: FaroColors.ink
                                                        .withValues(
                                                          alpha: 0.06,
                                                        ),
                                                  ),
                                                ),
                                                child: Icon(
                                                  MingCuteIcons
                                                      .mgc_book_5_line,
                                                  size: 16,
                                                  color: style.iconColor,
                                                ),
                                              ),
                                              const SizedBox(width: 10),
                                              Expanded(
                                                child: TextField(
                                                  key: const ValueKey(
                                                    'diary_editor_content_field',
                                                  ),
                                                  controller:
                                                      _contentController,
                                                  maxLines: 4,
                                                  minLines: 3,
                                                  style: FaroText.bodyMd.copyWith(
                                                    fontSize: 13.5,
                                                    height: 1.5,
                                                    fontWeight: FontWeight.w700,
                                                    color: FaroColors.ink,
                                                  ),
                                                  decoration: InputDecoration(
                                                    hintText:
                                                        '¿Cómo sopló el viento hoy? Escribe tus reflexiones...',
                                                    hintStyle: FaroText.bodyMd
                                                        .copyWith(
                                                      fontSize: 13.5,
                                                      height: 1.5,
                                                      fontWeight:
                                                          FontWeight.w600,
                                                      color: FaroColors.ink
                                                          .withValues(
                                                            alpha: 0.62,
                                                          ),
                                                    ),
                                                    border: InputBorder.none,
                                                    isDense: true,
                                                    contentPadding:
                                                        const EdgeInsets
                                                            .symmetric(
                                                      vertical: 8,
                                                    ),
                                                  ),
                                                  onChanged: (value) {
                                                    setState(() {
                                                      if (_contentError !=
                                                              null &&
                                                          value
                                                              .trim()
                                                              .isNotEmpty) {
                                                        _contentError = null;
                                                      }
                                                    });
                                                  },
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        if (_contentError != null)
                                          _errorRow(_contentError!),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 11),
                            PressScale(
                              onTap: _pickDate,
                              scale: 0.985,
                              semanticLabel:
                                  'Fecha: ${formatDiaryDate(_selectedDate)}',
                              child: ExcludeSemantics(
                                child: Container(
                                  constraints:
                                      const BoxConstraints(minHeight: 60),
                                  padding: const EdgeInsets.fromLTRB(
                                    10,
                                    9,
                                    14,
                                    9,
                                  ),
                                  decoration: BoxDecoration(
                                    borderRadius:
                                        BorderRadius.circular(FaroRadii.xl),
                                    gradient: LinearGradient(
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                      colors: <Color>[
                                        style.iconColor.withValues(alpha: 0.10),
                                        FaroColors.paper,
                                      ],
                                      stops: const <double>[0, 0.9],
                                    ),
                                    border: Border.all(
                                      color:
                                          FaroColors.ink.withValues(alpha: 0.10),
                                      width: 1.5,
                                    ),
                                    boxShadow: <BoxShadow>[
                                      BoxShadow(
                                        color:
                                            FaroColors.ink.withValues(alpha: 0.5),
                                        offset: const Offset(0, 14),
                                        blurRadius: 26,
                                        spreadRadius: -24,
                                      ),
                                    ],
                                  ),
                                  child: Row(
                                    children: <Widget>[
                                      Container(
                                        width: 34,
                                        height: 34,
                                        decoration: BoxDecoration(
                                          color: FaroColors.paper,
                                          borderRadius:
                                              BorderRadius.circular(12),
                                          border: Border.all(
                                            color: FaroColors.ink
                                                .withValues(alpha: 0.06),
                                          ),
                                        ),
                                        child: Icon(
                                          MingCuteIcons.mgc_calendar_line,
                                          size: 17,
                                          color: style.iconColor,
                                        ),
                                      ),
                                      const SizedBox(width: 11),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          mainAxisSize: MainAxisSize.min,
                                          children: <Widget>[
                                            Text(
                                              'Fecha',
                                              style: FaroText.microLabel
                                                  .copyWith(
                                                fontSize: 11.5,
                                                height: 14 / 11.5,
                                                letterSpacing: 1.6,
                                                fontWeight: FontWeight.w800,
                                                color: FaroColors.ink
                                                    .withValues(alpha: 0.78),
                                              ),
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              formatDiaryDate(_selectedDate),
                                              style: FaroText.bodyMd.copyWith(
                                                fontSize: 14,
                                                height: 18 / 14,
                                                fontWeight: FontWeight.w800,
                                                color: FaroColors.ink,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      Icon(
                                        MingCuteIcons.mgc_down_line,
                                        size: 16,
                                        color:
                                            FaroColors.ink.withValues(alpha: 0.62),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 14),
                            _fieldLabel(
                              icon: MingCuteIcons.mgc_compass_2_line,
                              label: 'Clima Emocional',
                            ),
                            const SizedBox(height: 8),
                            LayoutBuilder(
                              builder: (context, constraints) {
                                final chipWidth =
                                    (constraints.maxWidth - 14) / 3;
                                return Wrap(
                                  spacing: 7,
                                  runSpacing: 7,
                                  children: <Widget>[
                                    for (final mood in kDiaryMoodKeys)
                                      SizedBox(
                                        width: chipWidth,
                                        height: 50,
                                        child: _EditorMoodChip(
                                          mood: mood,
                                          selected: _selectedMood == mood,
                                          onTap: () {
                                            setState(
                                              () => _selectedMood = mood,
                                            );
                                          },
                                        ),
                                      ),
                                  ],
                                );
                              },
                            ),
                            const SizedBox(height: 14),
                            Semantics(
                              container: true,
                              label: 'Consejo del Capitán',
                              child: Container(
                                padding: const EdgeInsets.fromLTRB(
                                  13,
                                  13,
                                  14,
                                  13,
                                ),
                                decoration: BoxDecoration(
                                  borderRadius:
                                      BorderRadius.circular(FaroRadii.xl),
                                  gradient: LinearGradient(
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                    colors: <Color>[
                                      FaroColors.butter.withValues(alpha: 0.42),
                                      FaroColors.spark.withValues(alpha: 0.24),
                                      FaroColors.paper,
                                    ],
                                    stops: const <double>[0, 0.58, 1],
                                  ),
                                  border: Border.all(
                                    color: FaroColors.orangeDeep
                                        .withValues(alpha: 0.24),
                                  ),
                                  boxShadow: <BoxShadow>[
                                    BoxShadow(
                                      color: FaroColors.ink.withValues(
                                        alpha: 0.5,
                                      ),
                                      offset: const Offset(0, 14),
                                      blurRadius: 26,
                                      spreadRadius: -24,
                                    ),
                                  ],
                                ),
                                child: Stack(
                                  children: <Widget>[
                                    Positioned(
                                      right: 2,
                                      top: -6,
                                      child: IgnorePointer(
                                        child: ExcludeSemantics(
                                          child: Text(
                                            '“',
                                            style: FaroText.headlineXl.copyWith(
                                              fontSize: 34,
                                              height: 1,
                                              fontWeight: FontWeight.w900,
                                              color: FaroColors.orangeDeep
                                                  .withValues(alpha: 0.32),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                    Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: <Widget>[
                                        Container(
                                          width: 34,
                                          height: 34,
                                          decoration: BoxDecoration(
                                            color: FaroColors.paper,
                                            borderRadius:
                                                BorderRadius.circular(12),
                                            boxShadow: <BoxShadow>[
                                              BoxShadow(
                                                color: FaroColors.ink
                                                    .withValues(alpha: 0.5),
                                                offset: const Offset(0, 8),
                                                blurRadius: 14,
                                                spreadRadius: -12,
                                              ),
                                            ],
                                          ),
                                          child: const Icon(
                                            MingCuteIcons.mgc_star_line,
                                            size: 18,
                                            color: FaroColors.faceInk,
                                          ),
                                        ),
                                        const SizedBox(width: 11),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: <Widget>[
                                              Text(
                                                'Consejo del Capitán',
                                                style: FaroText.bodyMd.copyWith(
                                                  fontSize: 12.5,
                                                  height: 16 / 12.5,
                                                  fontWeight: FontWeight.w800,
                                                  letterSpacing: -0.125,
                                                  color: FaroColors.ink,
                                                ),
                                              ),
                                              const SizedBox(height: 4),
                                              Text(
                                                getCaptainsTip(
                                                  _selectedMood,
                                                  _selectedDate,
                                                ),
                                                style: FaroText.bodyMd.copyWith(
                                                  fontSize: 12,
                                                  height: 1.5,
                                                  fontWeight: FontWeight.w600,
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
                            ),
                          ],
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(18, 2, 18, 16),
                      child: Row(
                        children: <Widget>[
                          Expanded(
                            child: _DiaryButton(
                              label: 'Cancelar',
                              icon: MingCuteIcons.mgc_close_line,
                              background: FaroColors.paperPill,
                              foreground: FaroColors.ink,
                              border: FaroColors.ink.withValues(alpha: 0.08),
                              minHeight: 50,
                              onPressed: () => Navigator.of(context).pop(),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _DiaryButton(
                              label: 'Guardar',
                              icon: MingCuteIcons.mgc_check_line,
                              background: FaroColors.ink,
                              foreground: FaroColors.paper,
                              minHeight: 50,
                              onPressed: _saving ? null : _save,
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
      ),
    );
  }
}

class _EditorMoodChip extends StatefulWidget {
  const _EditorMoodChip({
    required this.mood,
    required this.selected,
    required this.onTap,
  });

  final String mood;
  final bool selected;
  final VoidCallback onTap;

  @override
  State<_EditorMoodChip> createState() => _EditorMoodChipState();
}

class _EditorMoodChipState extends State<_EditorMoodChip>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _scale;
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: FaroMotion.spring,
      value: 1,
    );
    _scale = Tween<double>(begin: 0.92, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: FaroMotion.springCurve),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (_reduceMotion) {
      _controller.value = 1;
    }
  }

  @override
  void didUpdateWidget(covariant _EditorMoodChip oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.selected && !oldWidget.selected) {
      if (_reduceMotion) {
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
    final details = getMoodDetails(widget.mood);
    final style = _moodChipStyle(widget.mood);
    final selected = widget.selected;
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;

    return Semantics(
      button: true,
      selected: selected,
      label: 'Elegir ánimo ${details.baseEmotion}',
      onTap: widget.onTap,
      excludeSemantics: true,
      child: PressScale(
        onTap: widget.onTap,
        scale: 0.96,
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, child) {
            final scale = reduceMotion ? 1.0 : _scale.value;
            return Transform.scale(scale: scale, child: child);
          },
          child: AnimatedContainer(
            duration: reduceMotion ? Duration.zero : FaroMotion.state,
            curve: FaroMotion.ease,
            padding: const EdgeInsets.symmetric(horizontal: 6),
            decoration: BoxDecoration(
              color: selected ? style.background : style.softBackground,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: selected ? style.border : style.softBorder,
                width: 1.5,
              ),
              boxShadow: selected
                  ? <BoxShadow>[
                      BoxShadow(
                        color: style.border.withValues(alpha: 0.20),
                        spreadRadius: 2,
                      ),
                      BoxShadow(
                        color: FaroColors.ink.withValues(alpha: 0.5),
                        offset: const Offset(0, 8),
                        blurRadius: 16,
                        spreadRadius: -14,
                      ),
                    ]
                  : null,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    color: FaroColors.paper.withValues(
                      alpha: selected ? 0.86 : 0.78,
                    ),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Center(
                    child: _DiaryBounce(
                      active: selected,
                      reduceMotion: reduceMotion,
                      child: Icon(
                        details.icon,
                        size: 18,
                        color: style.iconColor,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    details.baseEmotion,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: FaroText.bodyMd.copyWith(
                      fontSize: 11.5,
                      height: 14 / 11.5,
                      fontWeight:
                          selected ? FontWeight.w800 : FontWeight.w700,
                      color: selected ? style.ink : FaroColors.ink,
                    ),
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

// -----------------------------------------------------------------------------
// Entry detail dialog
// -----------------------------------------------------------------------------

class _DiaryEntryDetailSheet extends StatelessWidget {
  const _DiaryEntryDetailSheet({
    required this.entry,
    required this.onEdit,
    required this.onDelete,
  });

  final DiaryEntry entry;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final details = getMoodDetails(entry.mood);
    final style = _moodChipStyle(entry.mood);
    final formattedDate = formatDiaryDate(entry.date);
    final wordCount = _countWords(entry.content);
    final readingTimeSec = math.max(1, (wordCount / 3).round());
    final paragraphs = entry.content
        .trim()
        .split(RegExp(r'\n\s*\n'))
        .where((paragraph) => paragraph.trim().isNotEmpty)
        .toList();

    return Dialog(
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: 430,
            maxHeight: MediaQuery.sizeOf(context).height * 0.88,
          ),
          child: _DiarySheetEntrance(
            reduceMotion: reduceMotion,
            child: Semantics(
              scopesRoute: true,
              namesRoute: true,
              explicitChildNodes: true,
              label: entry.title,
              child: Container(
                decoration: BoxDecoration(
                  color: FaroColors.paper,
                  borderRadius: BorderRadius.circular(FaroRadii.card),
                  boxShadow: <BoxShadow>[
                    ...FaroShadows.card,
                    BoxShadow(
                      color: FaroColors.ink.withValues(alpha: 0.45),
                      offset: const Offset(0, 30),
                      blurRadius: 60,
                      spreadRadius: -30,
                    ),
                  ],
                ),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Container(
                      padding: const EdgeInsets.fromLTRB(16, 18, 16, 20),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: getGradientColors(entry.mood),
                        ),
                        border: Border(
                          bottom: BorderSide(
                            color: FaroColors.ink.withValues(alpha: 0.10),
                          ),
                        ),
                      ),
                      child: Stack(
                        children: <Widget>[
                          Positioned(
                            right: 0,
                            bottom: -6,
                            child: IgnorePointer(
                              child: ExcludeSemantics(
                                child: Icon(
                                  details.icon,
                                  size: 30,
                                  color: style.ink.withValues(alpha: 0.32),
                                ),
                              ),
                            ),
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                alignment: WrapAlignment.spaceBetween,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: <Widget>[
                                  Container(
                                    constraints:
                                        const BoxConstraints(minHeight: 34),
                                    padding: const EdgeInsets.fromLTRB(
                                      5,
                                      0,
                                      10,
                                      0,
                                    ),
                                    decoration: BoxDecoration(
                                      color: FaroColors.paper
                                          .withValues(alpha: 0.76),
                                      borderRadius:
                                          BorderRadius.circular(FaroRadii.full),
                                      border: Border.all(
                                        color: FaroColors.paper
                                            .withValues(alpha: 0.94),
                                      ),
                                      boxShadow: <BoxShadow>[
                                        BoxShadow(
                                          color: FaroColors.ink.withValues(
                                            alpha: 0.5,
                                          ),
                                          offset: const Offset(0, 8),
                                          blurRadius: 14,
                                          spreadRadius: -12,
                                        ),
                                      ],
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: <Widget>[
                                        Container(
                                          width: 23,
                                          height: 23,
                                          decoration: BoxDecoration(
                                            color: style.background
                                                .withValues(alpha: 0.75),
                                            borderRadius:
                                                BorderRadius.circular(8),
                                          ),
                                          child: Center(
                                            child: _DiaryBounce(
                                              active: true,
                                              animateOnMount: true,
                                              reduceMotion: reduceMotion,
                                              child: Icon(
                                                details.icon,
                                                size: 15,
                                                color: style.iconColor,
                                              ),
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 5),
                                        Text(
                                          details.label,
                                          style: FaroText.bodyMd.copyWith(
                                            fontSize: 11.5,
                                            height: 14 / 11.5,
                                            fontWeight: FontWeight.w800,
                                            color: FaroColors.ink,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 5,
                                    ),
                                    decoration: BoxDecoration(
                                      color: FaroColors.paper
                                          .withValues(alpha: 0.62),
                                      borderRadius:
                                          BorderRadius.circular(FaroRadii.full),
                                      border: Border.all(
                                        color: FaroColors.paper
                                            .withValues(alpha: 0.88),
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: <Widget>[
                                        Icon(
                                          MingCuteIcons.mgc_calendar_line,
                                          size: 14,
                                          color: style.iconColor,
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          formattedDate,
                                          style: FaroText.bodyMd.copyWith(
                                            fontSize: 11.5,
                                            height: 14 / 11.5,
                                            fontWeight: FontWeight.w800,
                                            color: FaroColors.ink,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 14),
                              Text(
                                entry.title,
                                style: FaroText.titleTile.copyWith(
                                  fontSize: 23,
                                  height: 1.14,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: -0.805,
                                  color: FaroColors.ink,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    Flexible(
                      child: SingleChildScrollView(
                        physics: const BouncingScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(18, 14, 18, 10),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: <Widget>[
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                borderRadius:
                                    BorderRadius.circular(FaroRadii.xl),
                                gradient: LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: <Color>[
                                    details.color.withValues(alpha: 0.14),
                                    details.background.withValues(alpha: 0.18),
                                    FaroColors.paper,
                                  ],
                                  stops: const <double>[0, 0.52, 1],
                                ),
                                border: Border.all(
                                  color: FaroColors.ink.withValues(alpha: 0.08),
                                ),
                                boxShadow: <BoxShadow>[
                                  BoxShadow(
                                    color: FaroColors.ink.withValues(
                                      alpha: 0.5,
                                    ),
                                    offset: const Offset(0, 16),
                                    blurRadius: 30,
                                    spreadRadius: -24,
                                  ),
                                ],
                              ),
                              child: ConstrainedBox(
                                constraints:
                                    const BoxConstraints(maxHeight: 322),
                                child: SingleChildScrollView(
                                  physics: const BouncingScrollPhysics(),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: <Widget>[
                                      for (int index = 0;
                                          index < paragraphs.length;
                                          index++)
                                        if (index == 0)
                                          _highlightedParagraph(
                                            paragraphs[index],
                                            details.color,
                                          )
                                        else
                                          Padding(
                                            padding: const EdgeInsets.only(
                                              top: 11,
                                            ),
                                            child: Text(
                                              paragraphs[index].trim(),
                                              style: FaroText.bodyMd.copyWith(
                                                fontSize: 13,
                                                height: 1.6,
                                                fontWeight: FontWeight.w600,
                                                color: FaroColors.ink,
                                              ),
                                            ),
                                          ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                            Wrap(
                              spacing: 7,
                              runSpacing: 7,
                              children: <Widget>[
                                _DetailChip(
                                  icon: MingCuteIcons.mgc_quill_pen_line,
                                  text: '$wordCount palabras',
                                  background: details.color
                                      .withValues(alpha: 0.16),
                                  border: details.color
                                      .withValues(alpha: 0.28),
                                  iconColor: style.iconColor,
                                ),
                                _DetailChip(
                                  icon: MingCuteIcons.mgc_time_line,
                                  text: 'Lectura de $readingTimeSec seg',
                                  background:
                                      FaroColors.butter.withValues(alpha: 0.34),
                                  border: FaroColors.orangeDeep
                                      .withValues(alpha: 0.22),
                                  iconColor: FaroColors.faceInk,
                                ),
                                _DetailChip(
                                  icon: MingCuteIcons.mgc_compass_line,
                                  text: details.baseEmotion,
                                  background:
                                      FaroColors.mint.withValues(alpha: 0.42),
                                  border: FaroColors.mintDeep
                                      .withValues(alpha: 0.22),
                                  iconColor: FaroColors.mintInk,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(18, 12, 18, 18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          _DiaryButton(
                            label: 'Editar bitácora',
                            icon: MingCuteIcons.mgc_quill_pen_line,
                            background: FaroColors.ink,
                            foreground: FaroColors.paper,
                            minHeight: 52,
                            iconTile: true,
                            iconBackground:
                                FaroColors.paper.withValues(alpha: 0.16),
                            iconForeground: FaroColors.paper,
                            onPressed: () {
                              Navigator.of(context).pop();
                              onEdit();
                            },
                          ),
                          const SizedBox(height: 8),
                          _DiaryButton(
                            label: 'Eliminar registro',
                            icon: MingCuteIcons.mgc_delete_2_line,
                            background:
                                FaroColors.pinkSoft.withValues(alpha: 0.82),
                            foreground: FaroColors.pinkInk,
                            border:
                                FaroColors.pinkInk.withValues(alpha: 0.22),
                            minHeight: 52,
                            iconTile: true,
                            iconBackground:
                                FaroColors.paper.withValues(alpha: 0.86),
                            iconForeground: FaroColors.pinkInk,
                            onPressed: () {
                              Navigator.of(context).pop();
                              onDelete();
                            },
                          ),
                          const SizedBox(height: 8),
                          _DiaryButton(
                            label: 'Cerrar',
                            icon: MingCuteIcons.mgc_close_line,
                            background: Colors.transparent,
                            foreground: FaroColors.ink,
                            minHeight: 48,
                            iconTile: true,
                            iconBackground:
                                FaroColors.ink.withValues(alpha: 0.06),
                            iconForeground: FaroColors.muted,
                            onPressed: () => Navigator.of(context).pop(),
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
      ),
    );
  }

  Widget _highlightedParagraph(String text, Color accent) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Container(width: 4, color: accent),
            Expanded(
              child: Container(
                padding: const EdgeInsets.fromLTRB(12, 11, 12, 11),
                decoration: BoxDecoration(
                  color: FaroColors.paper.withValues(alpha: 0.78),
                  border: Border.all(
                    color: FaroColors.paper.withValues(alpha: 0.92),
                  ),
                ),
                child: Text(
                  text.trim(),
                  style: FaroText.bodyMd.copyWith(
                    fontSize: 13.5,
                    height: 1.55,
                    fontWeight: FontWeight.w700,
                    color: FaroColors.ink,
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

class _DetailChip extends StatelessWidget {
  const _DetailChip({
    required this.icon,
    required this.text,
    required this.background,
    required this.border,
    required this.iconColor,
  });

  final IconData icon;
  final String text;
  final Color background;
  final Color border;
  final Color iconColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 36,
      padding: const EdgeInsets.fromLTRB(5, 0, 11, 0),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(FaroRadii.full),
        border: Border.all(color: border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Container(
            width: 26,
            height: 26,
            decoration: BoxDecoration(
              color: FaroColors.paper.withValues(alpha: 0.82),
              borderRadius: BorderRadius.circular(9),
            ),
            child: Icon(icon, size: 15, color: iconColor),
          ),
          const SizedBox(width: 6),
          Text(
            text,
            style: FaroText.bodyMd.copyWith(
              fontSize: 11.5,
              height: 14 / 11.5,
              fontWeight: FontWeight.w800,
              color: FaroColors.ink,
            ),
          ),
        ],
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// Delete confirmation dialog
// -----------------------------------------------------------------------------

class _DiaryDeleteDialog extends StatelessWidget {
  const _DiaryDeleteDialog({
    required this.onCancel,
    required this.onDelete,
  });

  final VoidCallback onCancel;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    return Dialog(
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(horizontal: 30, vertical: 24),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 382),
          child: _DiarySheetEntrance(
            reduceMotion: reduceMotion,
            child: Semantics(
              scopesRoute: true,
              namesRoute: true,
              explicitChildNodes: true,
              label: '¿Eliminar bitácora?',
              child: Container(
                padding: const EdgeInsets.fromLTRB(22, 24, 22, 22),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(FaroRadii.card),
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: <Color>[
                      FaroColors.pinkSoft.withValues(alpha: 0.42),
                      FaroColors.paper,
                    ],
                    stops: const <double>[0, 0.46],
                  ),
                  border: Border.all(
                    color: FaroColors.pinkInk.withValues(alpha: 0.16),
                  ),
                  boxShadow: <BoxShadow>[
                    ...FaroShadows.card,
                    BoxShadow(
                      color: FaroColors.ink.withValues(alpha: 0.5),
                      offset: const Offset(0, 34),
                      blurRadius: 64,
                      spreadRadius: -32,
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Center(
                      child: Container(
                        width: 60,
                        height: 60,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(20),
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: <Color>[
                              FaroColors.pinkSoft,
                              FaroColors.pinkSoft.withValues(alpha: 0.72),
                            ],
                          ),
                          border: Border.all(
                            color: FaroColors.paper.withValues(alpha: 0.9),
                          ),
                          boxShadow: <BoxShadow>[
                            BoxShadow(
                              color:
                                  FaroColors.pinkInk.withValues(alpha: 0.55),
                              offset: const Offset(0, 16),
                              blurRadius: 26,
                              spreadRadius: -18,
                            ),
                          ],
                        ),
                        child: const Icon(
                          MingCuteIcons.mgc_warning_line,
                          size: 30,
                          color: FaroColors.pinkInk,
                        ),
                      ),
                    ),
                    const SizedBox(height: 13),
                    Text(
                      '¿Eliminar bitácora?',
                      textAlign: TextAlign.center,
                      style: FaroText.titleScreen.copyWith(
                        fontSize: 21,
                        height: 1.14,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.735,
                        color: FaroColors.ink,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 280),
                        child: Text(
                          '¿Estás seguro de que quieres eliminar esta entrada de la bitácora?',
                          textAlign: TextAlign.center,
                          style: FaroText.bodyMd.copyWith(
                            fontSize: 12.5,
                            height: 1.5,
                            fontWeight: FontWeight.w600,
                            color: FaroColors.ink.withValues(alpha: 0.82),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: _DiaryButton(
                            label: 'Cancelar',
                            icon: MingCuteIcons.mgc_close_line,
                            background: FaroColors.paperPill,
                            foreground: FaroColors.ink,
                            border: FaroColors.ink.withValues(alpha: 0.08),
                            minHeight: 52,
                            iconTile: true,
                            iconBackground:
                                FaroColors.paper.withValues(alpha: 0.82),
                            iconForeground: FaroColors.ink,
                            onPressed: onCancel,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _DiarySpringPop(
                            reduceMotion: reduceMotion,
                            child: _DiaryButton(
                              label: 'Eliminar',
                              icon: MingCuteIcons.mgc_delete_2_line,
                              background: FaroColors.pinkInk,
                              foreground: FaroColors.paper,
                              minHeight: 52,
                              iconTile: true,
                              iconBackground:
                                  FaroColors.paper.withValues(alpha: 0.18),
                              iconForeground: FaroColors.paper,
                              onPressed: onDelete,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// Motion primitives
// -----------------------------------------------------------------------------

class _DiarySheetEntrance extends StatelessWidget {
  const _DiarySheetEntrance({
    required this.reduceMotion,
    required this.child,
  });

  final bool reduceMotion;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: reduceMotion ? Duration.zero : FaroMotion.sheet,
      curve: FaroMotion.sheetCurve,
      builder: (context, t, child) {
        return Opacity(
          opacity: t.clamp(0.0, 1.0),
          child: Transform.scale(
            scale: 0.94 + 0.06 * t,
            child: child,
          ),
        );
      },
      child: child,
    );
  }
}

class _DiarySpringPop extends StatelessWidget {
  const _DiarySpringPop({
    required this.reduceMotion,
    required this.child,
  });

  final bool reduceMotion;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: reduceMotion ? Duration.zero : FaroMotion.spring,
      curve: FaroMotion.springCurve,
      builder: (context, t, child) {
        return Transform.scale(scale: 0.88 + 0.12 * t, child: child);
      },
      child: child,
    );
  }
}

class _DiaryErrorShake extends StatelessWidget {
  const _DiaryErrorShake({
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

class _DiaryBounce extends StatefulWidget {
  const _DiaryBounce({
    required this.active,
    required this.reduceMotion,
    required this.child,
    this.animateOnMount = false,
  });

  final bool active;
  final bool reduceMotion;
  final bool animateOnMount;
  final Widget child;

  @override
  State<_DiaryBounce> createState() => _DiaryBounceState();
}

class _DiaryBounceState extends State<_DiaryBounce>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  bool _started = false;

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
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (widget.animateOnMount && !_started) {
      _started = true;
      if (widget.reduceMotion) {
        _controller.value = 1;
      } else {
        _controller.forward(from: 0);
      }
    }
  }

  @override
  void didUpdateWidget(covariant _DiaryBounce oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.reduceMotion) {
      _controller.value = 1;
      return;
    }
    if (widget.active && !oldWidget.active) {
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
      builder: (context, child) {
        final scale = widget.reduceMotion
            ? 1.0
            : 1 + 0.16 * math.sin(math.pi * _controller.value);
        return Transform.scale(scale: scale, child: child);
      },
      child: widget.child,
    );
  }
}

// -----------------------------------------------------------------------------
// Faro buttons and glass snack
// -----------------------------------------------------------------------------

class _DiaryButton extends StatelessWidget {
  const _DiaryButton({
    required this.label,
    required this.background,
    required this.foreground,
    required this.onPressed,
    this.icon,
    this.border,
    this.minHeight = 50,
    this.iconTile = false,
    this.iconBackground,
    this.iconForeground,
  });

  final String label;
  final IconData? icon;
  final Color background;
  final Color foreground;
  final Color? border;
  final double minHeight;
  final bool iconTile;
  final Color? iconBackground;
  final Color? iconForeground;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    return PressScale(
      semanticLabel: label,
      onTap: onPressed,
      scale: 0.96,
      child: ExcludeSemantics(
        child: Opacity(
          opacity: enabled ? 1 : 0.5,
          child: Container(
            constraints: BoxConstraints(minHeight: minHeight),
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              color: background,
              borderRadius: BorderRadius.circular(FaroRadii.full),
              border: border == null ? null : Border.all(color: border!),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                if (icon != null) ...<Widget>[
                  if (iconTile)
                    Container(
                      width: 26,
                      height: 26,
                      decoration: BoxDecoration(
                        color: iconBackground ?? Colors.transparent,
                        borderRadius: BorderRadius.circular(9),
                      ),
                      child: Icon(
                        icon,
                        size: 15,
                        color: iconForeground ?? foreground,
                      ),
                    )
                  else
                    Icon(
                      icon,
                      size: 17,
                      color: iconForeground ?? foreground,
                    ),
                  const SizedBox(width: 8),
                ],
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: FaroText.bodyMd.copyWith(
                      fontSize: 13,
                      height: 16 / 13,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -0.13,
                      color: foreground,
                    ),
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

enum _DiarySnackTone { saved, updated, deleted, error }

class _DiarySnack {
  const _DiarySnack._();

  static OverlayEntry? _current;

  static void show(
    BuildContext context,
    String message, {
    _DiarySnackTone tone = _DiarySnackTone.saved,
  }) {
    final overlay = Overlay.maybeOf(context, rootOverlay: true);
    if (overlay == null) return;

    final previous = _current;
    _current = null;
    if (previous != null && previous.mounted) {
      previous.remove();
    }

    late final OverlayEntry entry;
    entry = OverlayEntry(
      builder: (overlayContext) {
        final media = MediaQuery.of(overlayContext);
        return Positioned(
          left: 16,
          right: 16,
          bottom: media.padding.bottom + 96,
          child: IgnorePointer(
            child: Align(
              alignment: Alignment.bottomCenter,
              heightFactor: 1,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 430),
                child: _DiarySnackHost(
                  message: message,
                  tone: tone,
                  onDismiss: () {
                    if (identical(_current, entry)) {
                      _current = null;
                    }
                    if (entry.mounted) {
                      entry.remove();
                    }
                  },
                  onDisposed: () {
                    if (identical(_current, entry)) {
                      _current = null;
                    }
                  },
                ),
              ),
            ),
          ),
        );
      },
    );
    _current = entry;
    overlay.insert(entry);
  }
}

class _DiarySnackHost extends StatefulWidget {
  const _DiarySnackHost({
    required this.message,
    required this.tone,
    required this.onDismiss,
    required this.onDisposed,
  });

  final String message;
  final _DiarySnackTone tone;
  final VoidCallback onDismiss;
  final VoidCallback onDisposed;

  @override
  State<_DiarySnackHost> createState() => _DiarySnackHostState();
}

class _DiarySnackHostState extends State<_DiarySnackHost>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  Timer? _timer;
  bool _reduceMotion = false;
  bool _started = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: FaroMotion.sheet,
    );
    _timer = Timer(const Duration(seconds: 4), widget.onDismiss);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (!_started) {
      _started = true;
      if (_reduceMotion) {
        _controller.value = 1;
      } else {
        _controller.forward();
      }
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _timer = null;
    _controller.dispose();
    widget.onDisposed();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final (Color iconBackground, Color iconForeground, IconData icon) =
        switch (widget.tone) {
      _DiarySnackTone.saved => (
          FaroColors.mint,
          FaroColors.mintInk,
          MingCuteIcons.mgc_check_line,
        ),
      _DiarySnackTone.updated => (
          FaroColors.butter,
          FaroColors.faceInk,
          MingCuteIcons.mgc_check_line,
        ),
      _DiarySnackTone.deleted => (
          FaroColors.pinkSoft,
          FaroColors.pinkInk,
          MingCuteIcons.mgc_delete_2_line,
        ),
      _DiarySnackTone.error => (
          FaroColors.pinkSoft,
          FaroColors.pinkInk,
          MingCuteIcons.mgc_warning_line,
        ),
    };

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final t = _reduceMotion ? 1.0 : _controller.value;
        return Opacity(
          opacity: t.clamp(0.0, 1.0),
          child: Transform.translate(
            offset: Offset(0, 8 * (1 - t)),
            child: child,
          ),
        );
      },
      child: Semantics(
        container: true,
        liveRegion: true,
        label: widget.message,
        child: ExcludeSemantics(
          child: faroBackdropBlur(
            sigma: FaroGlass.blurSmall,
            borderRadius: BorderRadius.circular(FaroRadii.full),
            child: Container(
              constraints: const BoxConstraints(minHeight: 44),
              padding: const EdgeInsets.fromLTRB(6, 6, 14, 6),
              decoration: BoxDecoration(
                color: FaroGlass.lightTint,
                borderRadius: BorderRadius.circular(FaroRadii.full),
                border: Border.all(color: FaroGlass.borderLight),
                boxShadow: <BoxShadow>[
                  BoxShadow(
                    color: FaroColors.ink.withValues(alpha: 0.55),
                    offset: const Offset(0, 12),
                    blurRadius: 22,
                    spreadRadius: -18,
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      color: iconBackground,
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: _DiaryBounce(
                        active: true,
                        animateOnMount: true,
                        reduceMotion: _reduceMotion,
                        child: Icon(icon, size: 16, color: iconForeground),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      widget.message,
                      style: FaroText.bodyMd.copyWith(
                        fontSize: 11.5,
                        height: 14 / 11.5,
                        fontWeight: FontWeight.w800,
                        color: FaroColors.ink,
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
  }
}

// -----------------------------------------------------------------------------
// Helpers and painters
// -----------------------------------------------------------------------------

int _countWords(String text) {
  return text
      .trim()
      .split(RegExp(r'\s+'))
      .where((word) => word.isNotEmpty)
      .length;
}

class _MoodChipStyle {
  const _MoodChipStyle({
    required this.background,
    required this.border,
    required this.ink,
    required this.iconColor,
    required this.softBackground,
    required this.softBorder,
  });

  final Color background;
  final Color border;
  final Color ink;
  final Color iconColor;
  final Color softBackground;
  final Color softBorder;
}

_MoodChipStyle _moodChipStyle(String mood) {
  switch (mood) {
    case 'happy':
      return _MoodChipStyle(
        background: FaroColors.butter,
        border: FaroColors.orangeDeep,
        ink: FaroColors.ink,
        iconColor: FaroColors.orangeDeep,
        softBackground: FaroColors.butter.withValues(alpha: 0.40),
        softBorder: FaroColors.orangeDeep.withValues(alpha: 0.30),
      );
    case 'sad':
      return _MoodChipStyle(
        background: FaroColors.lavender,
        border: FaroColors.purpleDeep,
        ink: FaroColors.purpleInk,
        iconColor: FaroColors.purpleDeep,
        softBackground: FaroColors.lavender.withValues(alpha: 0.42),
        softBorder: FaroColors.purpleDeep.withValues(alpha: 0.28),
      );
    case 'neutral':
      return _MoodChipStyle(
        background: FaroColors.surfaceContainerHighest,
        border: FaroColors.muted,
        ink: FaroColors.ink,
        iconColor: FaroColors.ink,
        softBackground:
            FaroColors.surfaceContainerHighest.withValues(alpha: 0.50),
        softBorder: FaroColors.muted.withValues(alpha: 0.24),
      );
    case 'stressed':
      return _MoodChipStyle(
        background: FaroColors.pinkSoft,
        border: FaroColors.pink,
        ink: FaroColors.pinkInk,
        iconColor: FaroColors.pinkInk,
        softBackground: FaroColors.pinkSoft.withValues(alpha: 0.55),
        softBorder: FaroColors.pink.withValues(alpha: 0.30),
      );
    case 'anxious':
      return _MoodChipStyle(
        background: FaroColors.peach,
        border: FaroColors.apricot,
        ink: FaroColors.faceInk,
        iconColor: FaroColors.faceInk,
        softBackground: FaroColors.peach.withValues(alpha: 0.55),
        softBorder: FaroColors.faceInk.withValues(alpha: 0.22),
      );
    case 'calm':
      return _MoodChipStyle(
        background: FaroColors.mint,
        border: FaroColors.mintDeep,
        ink: FaroColors.mintInk,
        iconColor: FaroColors.mintInk,
        softBackground: FaroColors.mint.withValues(alpha: 0.55),
        softBorder: FaroColors.mintDeep.withValues(alpha: 0.26),
      );
    default:
      return _MoodChipStyle(
        background: FaroColors.surfaceContainerHighest,
        border: FaroColors.muted,
        ink: FaroColors.ink,
        iconColor: FaroColors.ink,
        softBackground:
            FaroColors.surfaceContainerHighest.withValues(alpha: 0.50),
        softBorder: FaroColors.muted.withValues(alpha: 0.24),
      );
  }
}

class _DiaryInkMarkPainter extends CustomPainter {
  const _DiaryInkMarkPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final leftBeam = Path()
      ..moveTo(w * 0.56, h * 0.29)
      ..lineTo(w * 0.22, h * 0.13)
      ..lineTo(w * 0.22, h * 0.44)
      ..close();
    canvas.drawPath(
      leftBeam,
      Paint()..color = FaroColors.spark.withValues(alpha: 0.42),
    );

    final rightBeam = Path()
      ..moveTo(w * 0.56, h * 0.29)
      ..lineTo(w * 0.90, h * 0.13)
      ..lineTo(w * 0.90, h * 0.42)
      ..close();
    canvas.drawPath(
      rightBeam,
      Paint()..color = FaroColors.spark.withValues(alpha: 0.34),
    );

    final tower = Path()
      ..moveTo(w * 0.52, h * 0.34)
      ..lineTo(w * 0.60, h * 0.34)
      ..lineTo(w * 0.66, h * 0.82)
      ..lineTo(w * 0.46, h * 0.82)
      ..close();
    canvas.drawPath(
      tower,
      Paint()..color = FaroColors.paper.withValues(alpha: 0.82),
    );

    final stripePaint = Paint()
      ..color = FaroColors.orange.withValues(alpha: 0.62);
    canvas.drawRect(
      Rect.fromLTRB(w * 0.50, h * 0.48, w * 0.62, h * 0.56),
      stripePaint,
    );
    canvas.drawRect(
      Rect.fromLTRB(w * 0.48, h * 0.64, w * 0.64, h * 0.72),
      stripePaint,
    );

    canvas.drawRect(
      Rect.fromLTRB(w * 0.51, h * 0.30, w * 0.61, h * 0.36),
      Paint()..color = FaroColors.purpleDeep,
    );
    canvas.drawCircle(
      Offset(w * 0.56, h * 0.29),
      w * 0.03,
      Paint()..color = FaroColors.spark,
    );

    final wave1 = Path()
      ..moveTo(w * 0.08, h * 0.87)
      ..cubicTo(w * 0.22, h * 0.80, w * 0.34, h * 0.94, w * 0.48, h * 0.87)
      ..cubicTo(w * 0.62, h * 0.80, w * 0.74, h * 0.94, w * 0.88, h * 0.87);
    canvas.drawPath(
      wave1,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round
        ..color = FaroColors.mintDeep.withValues(alpha: 0.5),
    );

    final wave2 = Path()
      ..moveTo(w * 0.05, h * 0.94)
      ..cubicTo(w * 0.20, h * 0.88, w * 0.35, h * 0.99, w * 0.50, h * 0.94)
      ..cubicTo(w * 0.65, h * 0.89, w * 0.80, h * 0.98, w * 0.95, h * 0.93);
    canvas.drawPath(
      wave2,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round
        ..color = FaroColors.lavenderDeep.withValues(alpha: 0.42),
    );

    final spark = Path()
      ..moveTo(w * 0.82, h * 0.36)
      ..lineTo(w * 0.84, h * 0.42)
      ..lineTo(w * 0.90, h * 0.44)
      ..lineTo(w * 0.84, h * 0.46)
      ..lineTo(w * 0.82, h * 0.52)
      ..lineTo(w * 0.80, h * 0.46)
      ..lineTo(w * 0.74, h * 0.44)
      ..lineTo(w * 0.80, h * 0.42)
      ..close();
    canvas.drawPath(
      spark,
      Paint()..color = FaroColors.spark.withValues(alpha: 0.95),
    );
  }

  @override
  bool shouldRepaint(covariant _DiaryInkMarkPainter oldDelegate) => false;
}
