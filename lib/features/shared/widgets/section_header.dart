import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' show Button;
import 'package:ming_cute_icons/ming_cute_icons.dart';

class SectionHeader extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final bool isTealTheme;
  final bool showSettingsOrBack;
  final PreferredSizeWidget? bottom;
  final Gradient? backgroundGradient;
  final Color? titleColor;
  final double? leadingOpacity;

  const SectionHeader({
    super.key,
    required this.title,
    this.isTealTheme = false,
    this.showSettingsOrBack = true,
    this.bottom,
    this.backgroundGradient,
    this.titleColor,
    this.leadingOpacity,
  });

  @override
  Widget build(BuildContext context) {
    final PreferredSizeWidget? bottomWidget = bottom;
    final Color contentColor =
        titleColor ??
        (isTealTheme
            ? const Color(0xFF2A6767) // Teal
            : const Color(0xFF9C3F59)); // Berry

    final bool canPop = Navigator.canPop(context);

    Widget? leadingWidget;
    Widget? trailingWidget;

    if (canPop) {
      leadingWidget = Container(
        margin: const EdgeInsets.only(left: 8),
        decoration: leadingOpacity != null
            ? BoxDecoration(
                color: Colors.white.withValues(alpha: leadingOpacity!),
                shape: BoxShape.circle,
              )
            : null,
        child: Button.ghost(
          child: Icon(
            MingCuteIcons.mgc_arrow_left_line,
            color: contentColor,
            size: 24,
          ),
          onPressed: () {
            Navigator.maybePop(context);
          },
        ),
      );
    } else {
      leadingWidget = Container(
        margin: const EdgeInsets.only(left: 8),
        decoration: leadingOpacity != null
            ? BoxDecoration(
                color: Colors.white.withValues(alpha: leadingOpacity!),
                shape: BoxShape.circle,
              )
            : null,
        child: Button.ghost(
          child: Icon(
            MingCuteIcons.mgc_menu_line,
            color: contentColor,
            size: 24,
          ),
          onPressed: () {
            final scaffold = Scaffold.maybeOf(context);
            if (scaffold != null && scaffold.hasDrawer) {
              scaffold.openDrawer();
            }
          },
        ),
      );
    }

    if (showSettingsOrBack) {
      trailingWidget = Container(
        margin: const EdgeInsets.only(right: 8),
        child: Button.ghost(
          child: Icon(
            MingCuteIcons.mgc_more_2_line, // Vertical options
            color: contentColor,
            size: 24,
          ),
          onPressed: () {
            // Default options action
          },
        ),
      );
    } else {
      trailingWidget = const SizedBox(width: 48);
    }

    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
        child: Container(
          decoration: BoxDecoration(
            color: backgroundGradient != null
                ? null
                : const Color(0xFFFCF9F8).withValues(alpha: 0.8),
            gradient: backgroundGradient,
            boxShadow: [
              BoxShadow(
                color: const Color(0xFFFF8EAA).withValues(alpha: 0.1),
                blurRadius: 4,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: SafeArea(
            bottom: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  height: 64.0,
                  child: NavigationToolbar(
                    leading: leadingWidget,
                    middle: Text(
                      title,
                      style: TextStyle(
                        color: contentColor,
                        fontWeight: FontWeight.bold,
                        fontSize: 24,
                        fontFamily: 'Plus Jakarta Sans',
                      ),
                    ),
                    trailing: trailingWidget,
                    centerMiddle: true,
                  ),
                ),
                bottomWidget ?? const SizedBox.shrink(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Size get preferredSize =>
      Size.fromHeight(64.0 + (bottom?.preferredSize.height ?? 0.0));
}
