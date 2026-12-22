import 'package:flutter/material.dart';
import 'package:vessel_app/database/database.dart';
import 'package:vessel_app/features/dashboard/view/widgets/faro_ui.dart';
import 'package:vessel_app/features/finance/view/widgets/faro_finance_primitives.dart';
import 'package:vessel_app/features/finance/view/widgets/finance_widgets.dart';
import 'package:vessel_app/shared/ui/faro_tokens.dart';

/// Shows the Faro Pastel read-only transaction detail sheet: category hero,
/// signed amount, Gasto/Ingreso badge and the labelled bitácora rows.
Future<void> showTransactionDetailModal(
  BuildContext context,
  Transaction tx,
  Category cat,
) async {
  final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
  final isExpense = tx.type == 'expense';
  final storedColor = cat.color == null ? null : Color(cat.color!);
  final catColor = faroCategoryColor(cat.name, storedColor);
  final amountText = financeFormatSigned(tx.amount, isExpense: isExpense);
  final description = tx.description?.trim() ?? '';
  final isCash = tx.paymentMethod == 'cash';
  final methodLabel = isCash ? 'Efectivo' : 'Tarjeta';
  final methodIcon = isCash ? Icons.payments_rounded : Icons.credit_card_rounded;
  final badgeBackground =
      isExpense ? FaroColors.pinkSoft : FaroColors.mint;
  final badgeForeground =
      isExpense ? FaroColors.pinkInk : FaroColors.mintInk;
  final amountColor = isExpense ? FaroColors.ink : FaroColors.mintInk;

  await showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: FaroColors.paper.withValues(alpha: 0),
    barrierColor: FaroColors.ink.withValues(alpha: 0.46),
    sheetAnimationStyle: AnimationStyle(
      curve: FaroMotion.sheetCurve,
      duration: reduce ? Duration.zero : FaroMotion.sheet,
      reverseCurve: FaroMotion.ease,
      reverseDuration:
          reduce ? Duration.zero : const Duration(milliseconds: 260),
    ),
    builder: (sheetContext) {
      final rows = <Widget>[
        if (description.isNotEmpty)
          _DetailRow(
            icon: Icons.edit_rounded,
            background: FaroColors.lavender,
            foreground: FaroColors.lavenderDeep,
            label: 'Descripción',
            value: description,
          ),
        _DetailRow(
          icon: Icons.restaurant_rounded,
          background: FaroColors.peach,
          foreground: FaroColors.orangeDeep,
          label: 'Categoría',
          value: cat.name,
          trailingDot: catColor,
        ),
        _DetailRow(
          icon: methodIcon,
          background: FaroColors.mint,
          foreground: FaroColors.mintInk,
          label: 'Método de pago',
          value: methodLabel,
        ),
        _DetailRow(
          icon: Icons.calendar_today_rounded,
          background: FaroColors.lavender,
          foreground: FaroColors.lavenderDeep,
          label: 'Fecha',
          value: _formatDateDetail(tx.timestamp),
        ),
        _DetailRow(
          icon: Icons.schedule_rounded,
          background: FaroColors.butter,
          foreground: FaroColors.pinkInk,
          label: 'Hora',
          value: financeTransactionTime(tx.timestamp),
        ),
        _DetailRow(
          icon: Icons.tag_rounded,
          background: FaroColors.lavender,
          foreground: FaroColors.lavenderDeep,
          label: 'ID',
          value: '#${tx.id}',
        ),
      ];

      return Container(
        key: const ValueKey('transaction_detail_sheet'),
        clipBehavior: Clip.antiAlias,
        decoration: const BoxDecoration(
          color: FaroColors.paper,
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(34),
          ),
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              18,
              10,
              18,
              MediaQuery.viewInsetsOf(sheetContext).bottom + 22,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Center(
                  child: Container(
                    width: 42,
                    height: 5,
                    decoration: BoxDecoration(
                      color: FaroColors.ink.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(FaroRadii.full),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: <Widget>[
                    FaroCategoryTile(
                      category: cat,
                      color: catColor,
                      size: 42,
                      radius: 14,
                      semanticLabel: 'Categoría ${cat.name}',
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Semantics(
                            header: true,
                            child: Text(
                              'Detalle de transacción',
                              style: FaroText.titleScreen.copyWith(
                                color: FaroColors.ink,
                              ),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Registro de tu bitácora',
                            style: FaroText.bodyMd.copyWith(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              color: FaroColors.ink.withValues(alpha: 0.64),
                            ),
                          ),
                        ],
                      ),
                    ),
                    _CloseButton(
                      onTap: () => Navigator.of(sheetContext).pop(),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(FaroRadii.xl),
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: isExpense
                          ? <Color>[
                              FaroColors.peach.withValues(alpha: 0.92),
                              FaroColors.pinkSoft.withValues(alpha: 0.72),
                            ]
                          : <Color>[
                              FaroColors.mint.withValues(alpha: 0.92),
                              FaroColors.lavender.withValues(alpha: 0.72),
                            ],
                    ),
                    border: Border.all(
                      color: FaroColors.paper.withValues(alpha: 0.75),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          FaroCategoryTile(
                            category: cat,
                            color: catColor,
                            size: 52,
                            radius: 17,
                          ),
                          const SizedBox(width: 11),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Row(
                                  children: <Widget>[
                                    const Icon(
                                      Icons.payments_rounded,
                                      size: 12,
                                      color: FaroColors.ink,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      'MONTO',
                                      style: FaroText.microLabel.copyWith(
                                        fontSize: 9,
                                        height: 12 / 9,
                                        letterSpacing: 1.5,
                                        color: FaroColors.ink
                                            .withValues(alpha: 0.62),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 2),
                                FittedBox(
                                  fit: BoxFit.scaleDown,
                                  alignment: Alignment.centerLeft,
                                  child: Text(
                                    amountText,
                                    style: FaroText.headlineXl.copyWith(
                                      fontSize: 32,
                                      height: 35 / 32,
                                      color: amountColor,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 11,
                              vertical: 7,
                            ),
                            decoration: BoxDecoration(
                              color: badgeBackground,
                              borderRadius:
                                  BorderRadius.circular(FaroRadii.full),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: <Widget>[
                                Icon(
                                  isExpense
                                      ? Icons.arrow_upward_rounded
                                      : Icons.arrow_downward_rounded,
                                  size: 13,
                                  color: badgeForeground,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  isExpense ? 'Gasto' : 'Ingreso',
                                  style: FaroText.bodyMd.copyWith(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w800,
                                    color: badgeForeground,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.only(top: 10),
                        decoration: BoxDecoration(
                          border: Border(
                            top: BorderSide(
                              color: FaroColors.ink.withValues(alpha: 0.14),
                            ),
                          ),
                        ),
                        child: Row(
                          children: <Widget>[
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: FaroColors.paper.withValues(alpha: 0.72),
                                borderRadius:
                                    BorderRadius.circular(FaroRadii.full),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: <Widget>[
                                  Container(
                                    width: 16,
                                    height: 16,
                                    decoration: BoxDecoration(
                                      color: catColor,
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: FaroCategoryTile(
                                      category: cat,
                                      color: catColor,
                                      size: 16,
                                      radius: 6,
                                    ),
                                  ),
                                  const SizedBox(width: 5),
                                  Text(
                                    cat.name,
                                    style: FaroText.bodyMd.copyWith(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w800,
                                      color: FaroColors.ink,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const Spacer(),
                            const Icon(
                              Icons.lock_outline_rounded,
                              size: 12,
                              color: FaroColors.ink,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              'Solo lectura',
                              style: FaroText.microLabel.copyWith(
                                fontSize: 9,
                                height: 12 / 9,
                                letterSpacing: 0.6,
                                color: FaroColors.ink.withValues(alpha: 0.68),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: FaroColors.paperPill,
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Column(
                    children: <Widget>[
                      for (var i = 0; i < rows.length; i++) ...<Widget>[
                        rows[i],
                        if (i != rows.length - 1)
                          Divider(
                            height: 1,
                            color: FaroColors.ink.withValues(alpha: 0.10),
                          ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                FaroPressable(
                  key: const ValueKey('transaction_detail_close'),
                  onTap: () => Navigator.of(sheetContext).pop(),
                  semanticLabel: 'Cerrar detalle de transacción',
                  scale: 0.96,
                  child: Container(
                    height: 52,
                    decoration: BoxDecoration(
                      color: FaroColors.ink,
                      borderRadius: BorderRadius.circular(FaroRadii.full),
                      boxShadow: <BoxShadow>[
                        BoxShadow(
                          color: FaroColors.ink.withValues(alpha: 0.85),
                          blurRadius: 20,
                          spreadRadius: -14,
                          offset: const Offset(0, 12),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: <Widget>[
                        const Icon(
                          Icons.close_rounded,
                          size: 17,
                          color: FaroColors.paper,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Cerrar',
                          style: FaroText.bodyMd.copyWith(
                            fontSize: 13,
                            fontWeight: FontWeight.w900,
                            color: FaroColors.paper,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

class _CloseButton extends StatelessWidget {
  const _CloseButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return FaroPressable(
      onTap: onTap,
      semanticLabel: 'Cerrar',
      scale: 0.94,
      child: Container(
        width: 44,
        height: 44,
        decoration: const BoxDecoration(
          color: FaroColors.paperPill,
          shape: BoxShape.circle,
        ),
        child: const Icon(
          Icons.close_rounded,
          size: 19,
          color: FaroColors.ink,
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.icon,
    required this.background,
    required this.foreground,
    required this.label,
    required this.value,
    this.trailingDot,
  });

  final IconData icon;
  final Color background;
  final Color foreground;
  final String label;
  final String value;
  final Color? trailingDot;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: Row(
        children: <Widget>[
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: background,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 15, color: foreground),
          ),
          const SizedBox(width: 9),
          Text(
            label,
            style: FaroText.microLabel.copyWith(
              fontSize: 9.5,
              height: 13 / 9.5,
              letterSpacing: 0.8,
              color: FaroColors.ink.withValues(alpha: 0.72),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: <Widget>[
                if (trailingDot != null) ...<Widget>[
                  Container(
                    width: 9,
                    height: 9,
                    decoration: BoxDecoration(
                      color: trailingDot,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 5),
                ],
                Flexible(
                  child: Text(
                    value,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.end,
                    style: FaroText.bodyMd.copyWith(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: FaroColors.ink,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

String _formatDateDetail(DateTime dt) {
  const months = <String>[
    'Ene',
    'Feb',
    'Mar',
    'Abr',
    'May',
    'Jun',
    'Jul',
    'Ago',
    'Sep',
    'Oct',
    'Nov',
    'Dic',
  ];
  return '${dt.day} de ${months[dt.month - 1]}, ${dt.year}';
}
