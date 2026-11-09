import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:go_router/go_router.dart';
import 'package:ming_cute_icons/ming_cute_icons.dart';
import 'package:flutter_animate/flutter_animate.dart';

class SalomonShell extends StatefulWidget {
  final Widget child;

  const SalomonShell({
    super.key,
    required this.child,
  });

  @override
  State<SalomonShell> createState() => _SalomonShellState();
}

class _SalomonShellState extends State<SalomonShell> {
  bool _isVisible = true;

  int _getCurrentIndex(BuildContext context) {
    final String location = GoRouterState.of(context).uri.path;
    if (location.startsWith('/finance')) return 1;
    if (location.startsWith('/focus')) return 2;
    if (location.startsWith('/diary')) return 3;
    if (location.startsWith('/calendar')) return 4;
    return 0; // Default to /home (dashboard)
  }

  void _onTabSelected(int index) {
    switch (index) {
      case 0:
        context.go('/home');
        break;
      case 1:
        context.go('/finance');
        break;
      case 2:
        context.go('/focus');
        break;
      case 3:
        context.go('/diary');
        break;
      case 4:
        context.go('/calendar');
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentIndex = _getCurrentIndex(context);

    return Scaffold(
      extendBody: true, // Allows page content to scroll smoothly behind the floating bar
      body: NotificationListener<ScrollNotification>(
        onNotification: (ScrollNotification notification) {
          if (notification is UserScrollNotification) {
            if (notification.metrics.axis == Axis.vertical) {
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
          }
          return false;
        },
        child: widget.child,
      ),
      bottomNavigationBar: AnimatedSlide(
        offset: _isVisible ? Offset.zero : const Offset(0, 1.6),
        duration: const Duration(milliseconds: 320),
        curve: Curves.easeOutCubic,
        child: SafeArea(
          bottom: true,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16.0, 0.0, 16.0, 16.0),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(100),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                child: Container(
                  height: 66,
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFCFBF7).withValues(alpha: 0.90),
                    borderRadius: BorderRadius.circular(100),
                    border: Border.all(
                      color: const Color(0xFFF0E9D3),
                      width: 1.2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF2A6767).withValues(alpha: 0.10),
                        blurRadius: 28,
                        offset: const Offset(0, 8),
                      ),
                      BoxShadow(
                        color: const Color(0xFF9C3F59).withValues(alpha: 0.04),
                        blurRadius: 12,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _buildItem(
                        0,
                        MingCuteIcons.mgc_home_6_line,
                        'Inicio',
                        currentIndex == 0,
                      ),
                      _buildItem(
                        1,
                        MingCuteIcons.mgc_wallet_4_line,
                        'Finanzas',
                        currentIndex == 1,
                      ),
                      _buildItem(
                        2,
                        MingCuteIcons.mgc_compass_2_line,
                        'Enfoque',
                        currentIndex == 2,
                      ),
                      _buildItem(
                        3,
                        MingCuteIcons.mgc_quill_pen_line,
                        'Diario',
                        currentIndex == 3,
                      ),
                      _buildItem(
                        4,
                        MingCuteIcons.mgc_calendar_line,
                        'Agenda',
                        currentIndex == 4,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildItem(int index, IconData icon, String label, bool isActive) {
    // Theme color pairing: Teal for Finance & Focus, Berry for Home, Diary, Agenda
    final Color activeBgColor = (index == 1 || index == 2)
        ? const Color(0xFF2A6767)
        : const Color(0xFF9C3F59);

    return Expanded(
      flex: isActive ? 2 : 1,
      child: Center(
        child: GestureDetector(
          onTap: () => _onTabSelected(index),
          behavior: HitTestBehavior.opaque,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 260),
            curve: Curves.easeOutCubic,
            padding: EdgeInsets.symmetric(
              horizontal: isActive ? 12 : 8,
              vertical: 8,
            ),
            height: 48,
            decoration: BoxDecoration(
              color: isActive
                  ? activeBgColor
                  : const Color(0xFF2A6767).withValues(alpha: 0.04),
              borderRadius: BorderRadius.circular(100),
              border: isActive
                  ? Border.all(
                      color: const Color(0xFFF0E9D3).withValues(alpha: 0.5),
                      width: 1,
                    )
                  : null,
              boxShadow: isActive
                  ? [
                      BoxShadow(
                        color: activeBgColor.withValues(alpha: 0.28),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ]
                  : null,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  icon,
                  color: isActive ? Colors.white : const Color(0xFF536164),
                  size: 20,
                )
                .animate(
                  key: ValueKey('icon_${index}_$isActive'),
                )
                .scale(
                  begin: const Offset(0.85, 0.85),
                  end: const Offset(1.0, 1.0),
                  duration: 200.ms,
                  curve: Curves.easeOutBack,
                ),
                if (isActive) ...[
                  const SizedBox(width: 5),
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 11.5,
                        fontFamily: 'Plus Jakarta Sans',
                        letterSpacing: -0.2,
                      ),
                    )
                    .animate(
                      key: ValueKey('text_${index}_$isActive'),
                    )
                    .fadeIn(duration: 160.ms)
                    .slideX(begin: 0.15, end: 0, duration: 180.ms, curve: Curves.easeOut),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}


