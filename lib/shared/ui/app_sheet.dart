import 'package:flutter/material.dart';
import 'package:vessel_app/shared/ui/glass_surface.dart';
import 'package:vessel_app/shared/ui/tokens.dart';

/// Material modal bottom sheet with a Liquid Glass header strip and an opaque
/// `surfaceContainerLowest` content area.
class AppSheet {
  const AppSheet._();

  static const Key sheetKey = ValueKey<String>('AppSheet.sheet');
  static const Key handleKey = ValueKey<String>('AppSheet.handle');
  static const Key contentKey = ValueKey<String>('AppSheet.content');

  static Future<T?> show<T>(
    BuildContext context, {
    required WidgetBuilder builder,
    String? title,
    IconData? leadingIcon,
  }) {
    return showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        final scheme = Theme.of(sheetContext).colorScheme;
        final spacing = AppSpacing.standard;
        final radii = AppRadii.standard;
        const topRadius = Radius.circular(28);

        return ClipRRect(
          key: sheetKey,
          borderRadius: const BorderRadius.vertical(top: topRadius),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              GlassSurface(
                borderRadius: 0,
                padding: EdgeInsets.fromLTRB(
                  spacing.containerPadding,
                  spacing.stackGap,
                  spacing.containerPadding,
                  spacing.stackGap,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Container(
                      key: handleKey,
                      width: 36,
                      height: 4,
                      decoration: BoxDecoration(
                        color: scheme.outlineVariant,
                        borderRadius: BorderRadius.circular(radii.full),
                      ),
                    ),
                    if (title != null || leadingIcon != null)
                      Padding(
                        padding: EdgeInsets.only(top: spacing.stackGap),
                        child: Row(
                          children: <Widget>[
                            if (leadingIcon != null) ...<Widget>[
                              Icon(
                                leadingIcon,
                                color: scheme.onSurfaceVariant,
                                size: 20,
                              ),
                              SizedBox(width: spacing.elementGap),
                            ],
                            if (title != null)
                              Expanded(
                                child: Text(
                                  title,
                                  style: AppTypography.headlineSm.copyWith(
                                    color: scheme.onSurface,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
              Flexible(
                child: DecoratedBox(
                  key: contentKey,
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerLowest,
                  ),
                  child: builder(sheetContext),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
