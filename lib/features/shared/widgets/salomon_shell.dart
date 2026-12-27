import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart' show LogicalKeyboardKey, SystemUiOverlayStyle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:ming_cute_icons/ming_cute_icons.dart';
import 'package:vessel_app/features/rewards/models/reward_event.dart';
import 'package:vessel_app/features/rewards/rewards_providers.dart';
import 'package:vessel_app/shared/ui/app_system_ui.dart';
import 'package:vessel_app/shared/ui/credit_toast.dart';
import 'package:vessel_app/shared/ui/faro_tokens.dart';

class _ShellDestination {
  const _ShellDestination({
    required this.path,
    required this.icon,
    required this.label,
  });

  final String path;
  final IconData icon;
  final String label;
}

const List<_ShellDestination> _destinations = <_ShellDestination>[
  _ShellDestination(
    path: '/home',
    icon: MingCuteIcons.mgc_home_6_line,
    label: 'Inicio',
  ),
  _ShellDestination(
    path: '/finance',
    icon: MingCuteIcons.mgc_wallet_4_line,
    label: 'Finanzas',
  ),
  _ShellDestination(
    path: '/focus',
    icon: MingCuteIcons.mgc_compass_2_line,
    label: 'Enfoque',
  ),
  _ShellDestination(
    path: '/diary',
    icon: MingCuteIcons.mgc_quill_pen_line,
    label: 'Diario',
  ),
  _ShellDestination(
    path: '/calendar',
    icon: MingCuteIcons.mgc_calendar_line,
    label: 'Agenda',
  ),
];

class SalomonShell extends ConsumerStatefulWidget {
  const SalomonShell({
    super.key,
    required this.child,
  });

  final Widget child;

  @override
  ConsumerState<SalomonShell> createState() => _SalomonShellState();
}

class _SalomonShellState extends ConsumerState<SalomonShell> {
  bool _isVisible = true;

  int _getCurrentIndex(BuildContext context) {
    final String location = GoRouterState.of(context).uri.path;
    final int index = _destinations.indexWhere(
      (destination) => location.startsWith(destination.path),
    );
    return index < 0 ? 0 : index;
  }

  void _onDestinationSelected(int index) {
    context.go(_destinations[index].path);
  }

  bool _onScrollNotification(ScrollNotification notification) {
    if (notification is UserScrollNotification &&
        notification.metrics.axis == Axis.vertical) {
      if (notification.direction == ScrollDirection.reverse) {
        if (_isVisible) {
          setState(() => _isVisible = false);
        }
      } else if (notification.direction == ScrollDirection.forward) {
        if (!_isVisible) {
          setState(() => _isVisible = true);
        }
      }
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<RewardEvent?>(rewardFeedProvider, (prev, next) {
      if (next != null && next != prev) {
        showCreditToast(context, next);
      }
    });
    final currentIndex = _getCurrentIndex(context);
    final reduceMotion = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppSystemUi.of(Theme.of(context).brightness),
      child: Scaffold(
        extendBody: true,
        body: NotificationListener<ScrollNotification>(
          onNotification: _onScrollNotification,
          child: widget.child,
        ),
        bottomNavigationBar: AnimatedSlide(
          offset: _isVisible ? Offset.zero : const Offset(0, 1.6),
          duration: reduceMotion
              ? Duration.zero
              : const Duration(milliseconds: 320),
          curve: FaroMotion.ease,
          child: Padding(
            padding: EdgeInsets.fromLTRB(16, 0, 16, 16 + bottomInset),
            child: Semantics(
              label: 'Navegación principal',
              container: true,
              explicitChildNodes: true,
              child: _FaroGlassDock(
                currentIndex: currentIndex,
                reduceMotion: reduceMotion,
                onSelected: _onDestinationSelected,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _FaroGlassDock extends StatelessWidget {
  const _FaroGlassDock({
    required this.currentIndex,
    required this.reduceMotion,
    required this.onSelected,
  });

  final int currentIndex;
  final bool reduceMotion;
  final ValueChanged<int> onSelected;

  static const double _height = 64;
  static const double _horizontalPadding = 8;
  static const double _indicatorSize = 42;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(FaroRadii.full);

    Widget surface = DecoratedBox(
      decoration: BoxDecoration(
        color: reduceMotion ? FaroColors.ink : FaroGlass.dockTint,
        borderRadius: radius,
        border: Border.all(color: FaroGlass.borderDark, width: 1),
      ),
      child: SizedBox(
        height: _height,
        width: double.infinity,
        child: LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            final double slotWidth =
                (constraints.maxWidth - _horizontalPadding * 2) /
                    _destinations.length;
            final double indicatorLeft = _horizontalPadding +
                slotWidth * currentIndex +
                (slotWidth - _indicatorSize) / 2;

            return Stack(
              children: <Widget>[
                Positioned(
                  left: 0,
                  right: 0,
                  top: 0,
                  child: Container(
                    height: 1,
                    color: FaroGlass.specularDark,
                  ),
                ),
                AnimatedPositioned(
                  duration:
                      reduceMotion ? Duration.zero : FaroMotion.container,
                  curve: FaroMotion.ease,
                  left: indicatorLeft,
                  top: (_height - _indicatorSize) / 2,
                  width: _indicatorSize,
                  height: _indicatorSize,
                  child: const IgnorePointer(child: _DockIndicator()),
                ),
                Positioned.fill(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: _horizontalPadding,
                    ),
                    child: Row(
                      children: <Widget>[
                        for (int index = 0;
                            index < _destinations.length;
                            index++)
                          Expanded(
                            child: _FaroDockItem(
                              destination: _destinations[index],
                              isActive: currentIndex == index,
                              reduceMotion: reduceMotion,
                              onTap: () => onSelected(index),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );

    if (!reduceMotion) {
      surface = BackdropFilter(
        filter: ui.ImageFilter.compose(
          outer: ui.ColorFilter.matrix(_saturationMatrix(FaroGlass.saturation)),
          inner: ui.ImageFilter.blur(
            sigmaX: FaroGlass.blur,
            sigmaY: FaroGlass.blur,
          ),
        ),
        child: surface,
      );
    }

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: FaroShadows.dock,
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: surface,
      ),
    );
  }
}

class _DockIndicator extends StatelessWidget {
  const _DockIndicator();

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: FaroColors.lavenderDeep,
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: FaroColors.lavenderDeep.withValues(alpha: 0.9),
            blurRadius: 16,
            spreadRadius: -8,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: SizedBox.expand(
        child: DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              stops: const <double>[0, 0.55],
              colors: <Color>[
                FaroColors.onPurple.withValues(alpha: 0.28),
                FaroColors.onPurple.withValues(alpha: 0),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _FaroDockItem extends StatefulWidget {
  const _FaroDockItem({
    required this.destination,
    required this.isActive,
    required this.reduceMotion,
    required this.onTap,
  });

  final _ShellDestination destination;
  final bool isActive;
  final bool reduceMotion;
  final VoidCallback onTap;

  @override
  State<_FaroDockItem> createState() => _FaroDockItemState();
}

class _FaroDockItemState extends State<_FaroDockItem> {
  bool _pressed = false;
  bool _focused = false;

  void _setPressed(bool value) {
    if (_pressed == value || !mounted) return;
    setState(() => _pressed = value);
  }

  void _setFocused(bool value) {
    if (_focused == value || !mounted) return;
    setState(() => _focused = value);
  }

  void _activate() {
    widget.onTap();
  }

  @override
  Widget build(BuildContext context) {
    final bool isActive = widget.isActive;
    final Color iconColor = isActive
        ? FaroColors.onPurple
        : FaroColors.onPurple.withValues(alpha: 0.62);
    final double scale =
        (!widget.reduceMotion && _pressed) ? 0.96 : 1.0;
    final Duration pressDuration =
        widget.reduceMotion ? Duration.zero : FaroMotion.press;
    final Duration focusDuration =
        widget.reduceMotion ? Duration.zero : FaroMotion.state;

    return Semantics(
      label: widget.destination.label,
      button: true,
      selected: isActive,
      excludeSemantics: true,
      onTap: _activate,
      child: FocusableActionDetector(
        enabled: true,
        mouseCursor: SystemMouseCursors.click,
        onFocusChange: _setFocused,
        shortcuts: const <ShortcutActivator, Intent>{
          SingleActivator(LogicalKeyboardKey.enter): ActivateIntent(),
          SingleActivator(LogicalKeyboardKey.space): ActivateIntent(),
        },
        actions: <Type, Action<Intent>>{
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (ActivateIntent intent) {
              _activate();
              return null;
            },
          ),
        },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (_) => _setPressed(true),
          onTapUp: (_) => _setPressed(false),
          onTapCancel: () => _setPressed(false),
          onTap: _activate,
          child: AnimatedScale(
            scale: scale,
            duration: pressDuration,
            curve: FaroMotion.ease,
            child: SizedBox(
              height: 48,
              width: double.infinity,
              child: Center(
                child: AnimatedContainer(
                  duration: focusDuration,
                  curve: FaroMotion.ease,
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: _focused
                        ? Border.all(
                            color: FaroColors.onPurple,
                            width: 2,
                          )
                        : null,
                  ),
                  child: Icon(
                    widget.destination.icon,
                    size: 21,
                    color: iconColor,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

List<double> _saturationMatrix(double saturation) {
  const double lumR = 0.2126;
  const double lumG = 0.7152;
  const double lumB = 0.0722;
  final double inv = 1 - saturation;
  return <double>[
    lumR * inv + saturation,
    lumG * inv,
    lumB * inv,
    0,
    0,
    lumR * inv,
    lumG * inv + saturation,
    lumB * inv,
    0,
    0,
    lumR * inv,
    lumG * inv,
    lumB * inv + saturation,
    0,
    0,
    0,
    0,
    0,
    1,
    0,
  ];
}
