import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:ming_cute_icons/ming_cute_icons.dart';
import 'package:vessel_app/shared/ui/press_scale.dart';
import 'package:vessel_app/shared/ui/tokens.dart';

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
    final Color contentColor = titleColor ??
        (isTealTheme ? AppColors.tertiary : AppColors.primary);

    final bool canPop = Navigator.canPop(context);
    final glass = AppGlass.standard;
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;

    Widget leadingWidget;
    if (canPop) {
      leadingWidget = _HeaderIconButton(
        margin: const EdgeInsets.only(left: 8),
        icon: MingCuteIcons.mgc_arrow_left_line,
        color: contentColor,
        semanticLabel: 'Volver',
        leadingOpacity: leadingOpacity,
        onTap: () => Navigator.maybePop(context),
      );
    } else {
      leadingWidget = _HeaderIconButton(
        margin: const EdgeInsets.only(left: 8),
        icon: MingCuteIcons.mgc_menu_line,
        color: contentColor,
        semanticLabel: 'Abrir menú',
        leadingOpacity: leadingOpacity,
        onTap: () {
          final scaffold = Scaffold.maybeOf(context);
          if (scaffold != null && scaffold.hasDrawer) {
            scaffold.openDrawer();
          }
        },
      );
    }

    final Widget trailingWidget;
    if (showSettingsOrBack) {
      trailingWidget = _HeaderIconButton(
        margin: const EdgeInsets.only(right: 8),
        icon: MingCuteIcons.mgc_more_2_line,
        color: contentColor,
        semanticLabel: 'Más opciones',
        onTap: () {},
      );
    } else {
      trailingWidget = const SizedBox(width: 48);
    }

    final useGradient = backgroundGradient != null || !reduceMotion;

    final Widget bar = Container(
      key: const ValueKey('section_header_surface'),
      decoration: BoxDecoration(
        color: useGradient ? null : AppColors.surface,
        gradient: useGradient
            ? (backgroundGradient ??
                LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: <Color>[glass.tintTop, glass.tintBottom],
                ))
            : null,
        border: Border.all(color: glass.border),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: AppColors.primaryContainer.withValues(alpha: 0.1),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Stack(
        children: <Widget>[
          SafeArea(
            bottom: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                SizedBox(
                  height: 62.0,
                  child: NavigationToolbar(
                    leading: leadingWidget,
                    middle: Text(
                      title,
                      style: TextStyle(
                        color: contentColor,
                        fontWeight: FontWeight.bold,
                        fontSize: 24,
                        fontFamily: AppTypography.fontFamily,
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
          if (!reduceMotion)
            Positioned(
              left: 0,
              right: 0,
              top: 0,
              child: Container(
                key: const ValueKey('section_header_specular'),
                height: 1,
                color: glass.specular,
              ),
            ),
        ],
      ),
    );

    return ClipRect(
      child: reduceMotion
          ? bar
          : BackdropFilter(
              filter: ImageFilter.blur(
                sigmaX: glass.blur,
                sigmaY: glass.blur,
              ),
              child: bar,
            ),
    );
  }

  @override
  Size get preferredSize =>
      Size.fromHeight(64.0 + (bottom?.preferredSize.height ?? 0.0));
}

class _HeaderIconButton extends StatelessWidget {
  const _HeaderIconButton({
    required this.icon,
    required this.color,
    required this.semanticLabel,
    required this.onTap,
    this.margin,
    this.leadingOpacity,
  });

  final IconData icon;
  final Color color;
  final String semanticLabel;
  final VoidCallback onTap;
  final EdgeInsetsGeometry? margin;
  final double? leadingOpacity;

  @override
  Widget build(BuildContext context) {
    final glass = AppGlass.standard;
    final background = leadingOpacity != null
        ? AppColors.surfaceContainerLowest.withValues(alpha: leadingOpacity!)
        : AppColors.onSurface.withValues(alpha: 0.06);
    return Semantics(
      label: semanticLabel,
      button: true,
      excludeSemantics: true,
      onTap: onTap,
      child: PressScale(
        onTap: onTap,
        scale: 0.94,
        child: Padding(
          padding: margin ?? EdgeInsets.zero,
          child: Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: background,
              shape: leadingOpacity != null ? BoxShape.circle : BoxShape.rectangle,
              borderRadius:
                  leadingOpacity != null ? null : BorderRadius.circular(14),
              border: Border.all(
                color: glass.border.withValues(alpha: 0.85),
              ),
            ),
            child: Center(
              child: Icon(icon, color: color, size: 24),
            ),
          ),
        ),
      ),
    );
  }
}
