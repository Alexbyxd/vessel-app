import 'dart:async';

import 'package:flutter/material.dart';
import 'package:vessel_app/shared/ui/app_alert.dart';
import 'package:vessel_app/shared/ui/press_scale.dart';
import 'package:vessel_app/shared/ui/tokens.dart';

/// Lightweight replacement for the legacy `showToast`.
///
/// Inserts an [OverlayEntry] above the bottom inset + 96 px (clearing the glass
/// dock), pill-shaped in `inverseSurface`/`inverseOnSurface`, with a live
/// region and auto-dismiss timer.
class AppSnackBar {
  const AppSnackBar._();

  static const Key surfaceKey = ValueKey<String>('AppSnackBar.surface');
  static const Key semanticsKey = ValueKey<String>('AppSnackBar.semantics');

  static OverlayEntry? _currentEntry;

  static void show(
    BuildContext context, {
    required String message,
    IconData? icon,
    AppAlertTone tone = AppAlertTone.info,
    String? actionLabel,
    VoidCallback? onAction,
    Duration duration = const Duration(seconds: 4),
  }) {
    final overlay = Overlay.maybeOf(context, rootOverlay: true);
    if (overlay == null) return;

    final previous = _currentEntry;
    _currentEntry = null;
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
          child: _AppSnackBarHost(
            message: message,
            icon: icon,
            tone: tone,
            actionLabel: actionLabel,
            onAction: onAction,
            duration: duration,
            onDismiss: () {
              if (identical(_currentEntry, entry)) {
                _currentEntry = null;
              }
              if (entry.mounted) {
                entry.remove();
              }
            },
            onDisposed: () {
              if (identical(_currentEntry, entry)) {
                _currentEntry = null;
              }
            },
          ),
        );
      },
    );
    _currentEntry = entry;
    overlay.insert(entry);
  }
}

class _AppSnackBarHost extends StatefulWidget {
  const _AppSnackBarHost({
    required this.message,
    required this.icon,
    required this.tone,
    required this.actionLabel,
    required this.onAction,
    required this.duration,
    required this.onDismiss,
    required this.onDisposed,
  });

  final String message;
  final IconData? icon;
  final AppAlertTone tone;
  final String? actionLabel;
  final VoidCallback? onAction;
  final Duration duration;
  final VoidCallback onDismiss;
  final VoidCallback onDisposed;

  @override
  State<_AppSnackBarHost> createState() => _AppSnackBarHostState();
}

class _AppSnackBarHostState extends State<_AppSnackBarHost> {
  Timer? _timer;
  bool _dismissed = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer(widget.duration, _dismiss);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _timer = null;
    widget.onDisposed();
    super.dispose();
  }

  void _dismiss() {
    if (_dismissed) return;
    _dismissed = true;
    _timer?.cancel();
    _timer = null;
    widget.onDismiss();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final spacing = AppSpacing.standard;
    final radii = AppRadii.standard;

    final (IconData defaultIcon, Color accent) = switch (widget.tone) {
      AppAlertTone.error => (Icons.error, scheme.errorContainer),
      AppAlertTone.success => (Icons.check_circle, scheme.tertiaryFixed),
      AppAlertTone.warning => (
          Icons.warning_amber_rounded,
          scheme.primaryFixed,
        ),
      AppAlertTone.info => (Icons.info_outline, scheme.secondaryContainer),
    };

    final content = Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Icon(widget.icon ?? defaultIcon, color: accent, size: 20),
        SizedBox(width: spacing.elementGap),
        Expanded(
          child: Text(
            widget.message,
            style: AppTypography.bodyMd.copyWith(
              color: scheme.onInverseSurface,
            ),
          ),
        ),
        if (widget.actionLabel != null) ...<Widget>[
          SizedBox(width: spacing.elementGap),
          PressScale(
            semanticLabel: widget.actionLabel,
            onTap: () {
              widget.onAction?.call();
              _dismiss();
            },
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: spacing.elementGap,
                vertical: spacing.elementGap / 2,
              ),
              child: Text(
                widget.actionLabel!,
                style: AppTypography.labelSm.copyWith(
                  color: scheme.onInverseSurface,
                ),
              ),
            ),
          ),
        ],
      ],
    );

    return Material(
      type: MaterialType.transparency,
      child: Semantics(
        key: AppSnackBar.semanticsKey,
        container: true,
        liveRegion: true,
        child: DecoratedBox(
          key: AppSnackBar.surfaceKey,
          decoration: BoxDecoration(
            color: scheme.inverseSurface,
            borderRadius: BorderRadius.circular(radii.full),
            boxShadow: AppShadows.standard.dock,
          ),
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: spacing.containerPadding,
              vertical: spacing.stackGap,
            ),
            child: content,
          ),
        ),
      ),
    );
  }
}
