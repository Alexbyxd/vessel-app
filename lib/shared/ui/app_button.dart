import 'package:flutter/material.dart';
import 'package:vessel_app/shared/ui/press_scale.dart';
import 'package:vessel_app/shared/ui/tokens.dart';

/// Visual variants for [AppButton], mapped onto the Soft Tock token set.
enum AppButtonVariant { filled, tonal, outlined, text, danger }

/// Material 3 Expressive button built from the `app/DESIGN.md` tokens.
///
/// Height 46, radius [AppRadii.standard.lg], press feedback through
/// [PressScale] (ButtonScale .985) and a 50 % opacity disabled state.
class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    this.onPressed,
    this.variant = AppButtonVariant.filled,
    this.icon,
    this.expand = true,
    this.semanticLabel,
  });

  final String label;
  final VoidCallback? onPressed;
  final AppButtonVariant variant;
  final IconData? icon;
  final bool expand;
  final String? semanticLabel;

  static const double height = 46;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final radii = AppRadii.standard;
    final enabled = onPressed != null;

    final (Color background, Color foreground, Color? border) =
        switch (variant) {
      AppButtonVariant.filled => (
          scheme.primary,
          scheme.onPrimary,
          null,
        ),
      AppButtonVariant.tonal => (
          scheme.primaryFixed,
          scheme.onPrimaryContainer,
          null,
        ),
      AppButtonVariant.outlined => (
          Colors.transparent,
          scheme.primary,
          scheme.outline,
        ),
      AppButtonVariant.text => (
          Colors.transparent,
          scheme.primary,
          null,
        ),
      AppButtonVariant.danger => (
          scheme.error,
          scheme.onError,
          null,
        ),
    };

    final labelStyle = AppTypography.labelSm.copyWith(
      fontSize: 14,
      height: 18 / 14,
      fontWeight: FontWeight.w700,
      letterSpacing: 0,
      color: foreground,
    );

    final buttonStyle = ButtonStyle(
      backgroundColor: WidgetStatePropertyAll<Color>(background),
      foregroundColor: WidgetStatePropertyAll<Color>(foreground),
      overlayColor: const WidgetStatePropertyAll<Color>(Colors.transparent),
      elevation: const WidgetStatePropertyAll<double>(0),
      shadowColor: const WidgetStatePropertyAll<Color>(Colors.transparent),
      minimumSize: const WidgetStatePropertyAll<Size>(Size(0, height)),
      maximumSize: const WidgetStatePropertyAll<Size>(Size(double.infinity, height)),
      fixedSize: null,
      padding: const WidgetStatePropertyAll<EdgeInsetsGeometry>(
        EdgeInsets.symmetric(horizontal: 16),
      ),
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      visualDensity: VisualDensity.standard,
      shape: WidgetStatePropertyAll<OutlinedBorder>(
        RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radii.lg),
        ),
      ),
      side: border == null
          ? null
          : WidgetStatePropertyAll<BorderSide>(BorderSide(color: border)),
      textStyle: WidgetStatePropertyAll<TextStyle>(labelStyle),
    );

    final Widget content = Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: <Widget>[
        if (icon != null) ...<Widget>[
          Icon(icon, size: 18, color: foreground),
          const SizedBox(width: 6),
        ],
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: labelStyle,
          ),
        ),
      ],
    );

    final Widget button = switch (variant) {
      AppButtonVariant.filled ||
      AppButtonVariant.tonal ||
      AppButtonVariant.danger =>
        FilledButton(
          onPressed: enabled ? onPressed : null,
          style: buttonStyle,
          child: content,
        ),
      AppButtonVariant.outlined => OutlinedButton(
          onPressed: enabled ? onPressed : null,
          style: buttonStyle,
          child: content,
        ),
      AppButtonVariant.text => TextButton(
          onPressed: enabled ? onPressed : null,
          style: buttonStyle,
          child: content,
        ),
    };

    return PressScale(
      semanticLabel: semanticLabel ?? label,
      onTap: enabled ? onPressed : null,
      child: ExcludeSemantics(
        child: Opacity(
          opacity: enabled ? 1 : 0.5,
          child: SizedBox(
            width: expand ? double.infinity : null,
            height: height,
            child: button,
          ),
        ),
      ),
    );
  }
}
