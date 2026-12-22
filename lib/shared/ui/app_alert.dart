import 'package:flutter/material.dart';
import 'package:vessel_app/shared/ui/tokens.dart';

/// Semantic tone for inline alerts and snackbars.
enum AppAlertTone { info, success, warning, error }

/// Tonal alert banner replacing the legacy `Alert` component.
///
/// Uses only container/on-container token pairs from `app/DESIGN.md`, rounds
/// with `AppRadii.lg` and announces itself as a live region.
class AppAlert extends StatelessWidget {
  const AppAlert({
    super.key,
    required this.message,
    this.tone = AppAlertTone.info,
    this.icon,
    this.action,
    this.semanticLabel,
  });

  static const Key surfaceKey = ValueKey<String>('AppAlert.surface');
  static const Key semanticsKey = ValueKey<String>('AppAlert.semantics');

  final String message;
  final AppAlertTone tone;
  final IconData? icon;
  final Widget? action;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final spacing = AppSpacing.standard;
    final radii = AppRadii.standard;

    final (Color background, Color foreground, IconData defaultIcon) =
        switch (tone) {
      AppAlertTone.error => (
          scheme.errorContainer,
          scheme.onErrorContainer,
          Icons.error,
        ),
      AppAlertTone.success => (
          scheme.tertiaryFixed,
          scheme.onTertiaryContainer,
          Icons.check_circle,
        ),
      AppAlertTone.warning => (
          scheme.primaryFixed,
          scheme.onPrimaryContainer,
          Icons.warning_amber_rounded,
        ),
      AppAlertTone.info => (
          scheme.secondaryContainer,
          scheme.onSecondaryFixedVariant,
          Icons.info_outline,
        ),
    };

    return Semantics(
      key: semanticsKey,
      container: true,
      liveRegion: true,
      label: semanticLabel,
      explicitChildNodes: semanticLabel != null,
      child: DecoratedBox(
        key: surfaceKey,
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(radii.lg),
        ),
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: spacing.stackGap,
            vertical: spacing.base,
          ),
          child: Row(
            children: <Widget>[
              Icon(icon ?? defaultIcon, color: foreground, size: 20),
              SizedBox(width: spacing.elementGap),
              Expanded(
                child: Text(
                  message,
                  style: AppTypography.bodyMd.copyWith(color: foreground),
                ),
              ),
              if (action != null) ...<Widget>[
                SizedBox(width: spacing.elementGap),
                action!,
              ],
            ],
          ),
        ),
      ),
    );
  }
}
