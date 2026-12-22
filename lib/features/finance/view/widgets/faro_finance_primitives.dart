import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:vessel_app/database/database.dart';
import 'package:vessel_app/features/dashboard/view/widgets/faro_ui.dart';
import 'package:vessel_app/shared/ui/faro_tokens.dart';

/// `Bs. 2.140,50` — agrupación es-ES con coma decimal y signo opcional.
///
/// Conserva el comportamiento del formateador legacy: un monto negativo
/// también antepone `-`; `negative` permite forzar el signo sobre magnitudes.
String financeFormatBs(double amount, {bool negative = false}) {
  final isNegative = negative || amount < 0;
  final parts = amount.abs().toStringAsFixed(2).split('.');
  final intPart = parts[0];
  final grouped = StringBuffer();
  for (var i = 0; i < intPart.length; i++) {
    if (i > 0 && (intPart.length - i) % 3 == 0) {
      grouped.write('.');
    }
    grouped.write(intPart[i]);
  }
  final decimalPart = parts.length > 1 ? ',${parts[1]}' : ',00';
  return '${isNegative ? '-' : ''}Bs. $grouped$decimalPart';
}

/// `−Bs. 35,00` para gastos y `+Bs. 450,00` para ingresos.
String financeFormatSigned(double amount, {required bool isExpense}) {
  final sign = isExpense ? '−' : '+';
  return '$sign${financeFormatBs(amount.abs())}';
}

String _normalizeFinanceLabel(String? value) {
  if (value == null) return '';
  return value
      .trim()
      .toLowerCase()
      .replaceAll('á', 'a')
      .replaceAll('é', 'e')
      .replaceAll('í', 'i')
      .replaceAll('ó', 'o')
      .replaceAll('ú', 'u');
}

/// Color pastel Faro de las cinco categorías habituales; para el resto usa el
/// color guardado en la categoría o lavanda como fallback.
Color faroCategoryColor(String? name, Color? stored) {
  switch (_normalizeFinanceLabel(name)) {
    case 'comida':
      return FaroColors.peach;
    case 'transporte':
      return FaroColors.lavender;
    case 'salidas':
      return FaroColors.pinkSoft;
    case 'estudio':
      return FaroColors.mint;
    case 'salud':
      return FaroColors.butter;
    default:
      return stored ?? FaroColors.lavender;
  }
}

IconData _faroCategoryIcon(Category? category, IconData? explicit) {
  if (explicit != null) return explicit;
  final iconKey = _normalizeFinanceLabel(category?.icon);
  if (iconKey.isNotEmpty) {
    if (iconKey.contains('food') || iconKey.contains('cookie')) {
      return Icons.restaurant_rounded;
    }
    if (iconKey.contains('car') || iconKey.contains('bus')) {
      return Icons.directions_bus_rounded;
    }
    if (iconKey.contains('game')) return Icons.celebration_rounded;
    if (iconKey.contains('flash')) return Icons.bolt_rounded;
    if (iconKey.contains('heart')) return Icons.favorite_rounded;
    if (iconKey.contains('book')) return Icons.menu_book_rounded;
    if (iconKey.contains('coin') || iconKey.contains('wallet')) {
      return Icons.payments_rounded;
    }
    if (iconKey.contains('card') || iconKey.contains('bank')) {
      return Icons.credit_card_rounded;
    }
  }
  switch (_normalizeFinanceLabel(category?.name)) {
    case 'comida':
      return Icons.restaurant_rounded;
    case 'transporte':
      return Icons.directions_bus_rounded;
    case 'salidas':
      return Icons.local_cafe_rounded;
    case 'estudio':
      return Icons.menu_book_rounded;
    case 'salud':
      return Icons.favorite_rounded;
    default:
      return Icons.sell_rounded;
  }
}

/// Tile de ícono de categoría Faro (38 px, radio 13 por defecto).
class FaroCategoryTile extends StatelessWidget {
  const FaroCategoryTile({
    super.key,
    this.category,
    this.color,
    this.icon,
    this.size = 38,
    this.radius = 13,
    this.semanticLabel,
  });

  final Category? category;
  final Color? color;
  final IconData? icon;
  final double size;
  final double radius;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final storedColor =
        category?.color == null ? null : Color(category!.color!);
    final resolvedColor =
        color ?? faroCategoryColor(category?.name, storedColor);
    final resolvedIcon = _faroCategoryIcon(category, icon);
    final tile = Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: resolvedColor,
        borderRadius: BorderRadius.circular(radius),
      ),
      child: Icon(
        resolvedIcon,
        size: size * 18 / 38,
        color: FaroColors.ink,
      ),
    );
    if (semanticLabel == null) return ExcludeSemantics(child: tile);
    return Semantics(label: semanticLabel, image: true, child: tile);
  }
}

/// Pill de vidrio claro Faro sobre capas flotantes.
class FaroGlassPill extends StatelessWidget {
  const FaroGlassPill({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
    this.onTap,
    this.semanticLabel,
    this.radius = FaroRadii.full,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final String? semanticLabel;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final borderRadius = BorderRadius.circular(radius);
    Widget pill = Container(
      decoration: BoxDecoration(
        color: FaroGlass.lightTint,
        borderRadius: borderRadius,
        border: Border.all(color: FaroGlass.borderLight),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: <Widget>[
          Padding(padding: padding, child: child),
          Positioned(
            top: 0,
            left: 14,
            right: 14,
            child: IgnorePointer(
              child: ExcludeSemantics(
                child: Container(
                  height: 1,
                  decoration: BoxDecoration(
                    color: FaroGlass.specularLight,
                    borderRadius: BorderRadius.circular(FaroRadii.full),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
    if (!reduce) {
      pill = faroBackdropBlur(
        sigma: FaroGlass.blurSmall,
        borderRadius: borderRadius,
        child: pill,
      );
    }
    if (onTap == null) {
      if (semanticLabel == null) return pill;
      return Semantics(label: semanticLabel, child: pill);
    }
    return FaroPressable(
      onTap: onTap!,
      semanticLabel: semanticLabel,
      scale: 0.985,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 44, minWidth: 44),
        child: Center(
          widthFactor: 1,
          heightFactor: 1,
          child: pill,
        ),
      ),
    );
  }
}

/// Fila de movimiento Faro: rail de categoría, tile, título, meta
/// `Categoría · HH:mm`, método, monto firmado y cuota del día.
class FaroFinanceMovementRow extends StatelessWidget {
  const FaroFinanceMovementRow({
    super.key,
    required this.transaction,
    required this.category,
    this.dayShare = 0,
    this.onTap,
    this.showChevron = true,
  });

  final Transaction transaction;
  final Category? category;
  final double dayShare;
  final VoidCallback? onTap;
  final bool showChevron;

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final isExpense = transaction.type == 'expense';
    final storedColor =
        category?.color == null ? null : Color(category!.color!);
    final categoryColor = faroCategoryColor(category?.name, storedColor);
    final categoryName = category?.name ?? 'Sin categoría';
    final description = transaction.description?.trim() ?? '';
    final title = description.isEmpty ? categoryName : description;
    final hour = transaction.timestamp.hour.toString().padLeft(2, '0');
    final minute = transaction.timestamp.minute.toString().padLeft(2, '0');
    final time = '$hour:$minute';
    final isCash = transaction.paymentMethod == 'cash';
    final methodLabel = isCash ? 'Efectivo' : 'Tarjeta';
    final methodIcon =
        isCash ? Icons.payments_rounded : Icons.credit_card_rounded;
    final amountText =
        financeFormatSigned(transaction.amount, isExpense: isExpense);
    final hasShare = dayShare > 0;
    final share = hasShare ? dayShare.clamp(0.0, 1.0).toDouble() : 0.0;
    final sharePercent = (share * 100).round();
    final supportInk = FaroColors.ink.withValues(alpha: 0.72);
    final metaStyle = FaroText.bodySm.copyWith(
      fontSize: 9.5,
      height: 13 / 9.5,
      fontWeight: FontWeight.w700,
      color: supportInk,
    );
    final shareNote = hasShare
        ? ' Representa $sharePercent por ciento del movimiento de hoy.'
        : '';
    final semanticLabel =
        '$title, ${isExpense ? 'gasto' : 'ingreso'} en $categoryName '
        'con ${methodLabel.toLowerCase()} a las $time, $amountText.'
        '$shareNote${showChevron ? ' Abrir detalle.' : ''}';

    Widget barFill(double factor) {
      return FractionallySizedBox(
        widthFactor: factor,
        heightFactor: 1,
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(FaroRadii.full),
            gradient: LinearGradient(
              colors: isExpense
                  ? <Color>[FaroColors.orange, FaroColors.lavender]
                  : <Color>[FaroColors.mintDeep, FaroColors.lavender],
            ),
          ),
        ),
      );
    }

    final quotaBar = SizedBox(
      width: 38,
      height: 5,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(FaroRadii.full),
        child: ColoredBox(
          color: FaroColors.surfaceContainer,
          child: Align(
            alignment: Alignment.centerLeft,
            child: reduce
                ? barFill(share)
                : TweenAnimationBuilder<double>(
                    tween: Tween<double>(begin: 0, end: share),
                    duration: FaroMotion.bars,
                    curve: FaroMotion.barsCurve,
                    builder: (context, value, child) {
                      return barFill(value.clamp(0.0, 1.0).toDouble());
                    },
                  ),
          ),
        ),
      ),
    );

    final row = Container(
      key: ValueKey<String>('movement_${transaction.id}'),
      decoration: BoxDecoration(
        color: FaroColors.paper,
        borderRadius: BorderRadius.circular(FaroRadii.lg),
        boxShadow: FaroShadows.card,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(FaroRadii.lg),
        child: Stack(
          children: <Widget>[
            Positioned(
              left: 0,
              top: 0,
              bottom: 0,
              width: 4,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: categoryColor,
                  borderRadius: const BorderRadius.horizontal(
                    right: Radius.circular(4),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 8, 9, 8),
              child: Row(
                children: <Widget>[
                  FaroCategoryTile(
                    category: category,
                    color: categoryColor,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: FaroText.bodyMd.copyWith(
                            fontSize: 12.5,
                            height: 16 / 12.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.125,
                            color: FaroColors.ink,
                            fontFeatures: const <ui.FontFeature>[
                              ui.FontFeature.tabularFigures(),
                            ],
                          ),
                        ),
                        const SizedBox(height: 3),
                        Row(
                          children: <Widget>[
                            Container(
                              width: 6,
                              height: 6,
                              decoration: BoxDecoration(
                                color: categoryColor,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 4),
                            Flexible(
                              child: Text(
                                '$categoryName · $time',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: metaStyle,
                              ),
                            ),
                            const SizedBox(width: 5),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2.5,
                              ),
                              decoration: BoxDecoration(
                                color: FaroColors.paperPill,
                                borderRadius: BorderRadius.circular(7),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: <Widget>[
                                  Icon(
                                    methodIcon,
                                    size: 10,
                                    color: supportInk,
                                  ),
                                  const SizedBox(width: 3),
                                  Text(
                                    methodLabel,
                                    style: FaroText.labelXs.copyWith(
                                      fontSize: 8.5,
                                      height: 11 / 8.5,
                                      fontWeight: FontWeight.w800,
                                      color: supportInk,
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
                  const SizedBox(width: 6),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Text(
                        amountText,
                        maxLines: 1,
                        style: FaroText.bodyMd.copyWith(
                          fontSize: 13,
                          height: 16 / 13,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -0.26,
                          color: isExpense
                              ? FaroColors.ink
                              : FaroColors.mintDeep,
                          fontFeatures: const <ui.FontFeature>[
                            ui.FontFeature.tabularFigures(),
                          ],
                        ),
                      ),
                      if (hasShare) ...<Widget>[
                        const SizedBox(height: 4),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            quotaBar,
                            const SizedBox(width: 4),
                            Text(
                              '$sharePercent%',
                              style: FaroText.labelXs.copyWith(
                                fontSize: 9,
                                height: 11 / 9,
                                fontWeight: FontWeight.w800,
                                color: supportInk,
                                fontFeatures: const <ui.FontFeature>[
                                  ui.FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                  if (showChevron) ...<Widget>[
                    const SizedBox(width: 6),
                    Icon(
                      Icons.chevron_right_rounded,
                      size: 18,
                      color: supportInk,
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );

    return FaroPressable(
      onTap: onTap ?? () {},
      semanticLabel: semanticLabel,
      button: onTap != null,
      child: ExcludeSemantics(child: row),
    );
  }
}
