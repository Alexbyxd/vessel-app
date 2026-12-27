import 'package:flutter/material.dart';
import 'package:vessel_app/features/avatar/viewmodel/avatar_vm.dart';
import 'package:vessel_app/shared/avatar/avatar_composer.dart';
import 'package:vessel_app/shared/avatar/avatar_piece.dart';
import 'package:vessel_app/shared/avatar/faro_avatar.dart';
import 'package:vessel_app/shared/ui/faro_tokens.dart';

import 'avatar_labels.dart';

Future<bool?> showAvatarPurchaseSheet({
  required BuildContext context,
  required AvatarPiece piece,
  required int balance,
  required AvatarOutfit outfit,
  required Future<bool> Function() onUnlock,
}) {
  final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
  return showModalBottomSheet<bool>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: FaroColors.paper.withValues(alpha: 0),
    elevation: 0,
    barrierColor: FaroColors.ink.withValues(alpha: 0.34),
    sheetAnimationStyle: AnimationStyle(
      duration: reduce ? Duration.zero : FaroMotion.sheet,
      reverseDuration: reduce ? Duration.zero : FaroMotion.sheetClose,
    ),
    builder: (sheetContext) {
      final media = MediaQuery.of(sheetContext);
      return Padding(
        padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
        child: Align(
          alignment: Alignment.bottomCenter,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: 480,
              maxHeight: media.size.height * 0.92,
            ),
            child: _AvatarPurchaseSheet(
              piece: piece,
              balance: balance,
              outfit: outfit,
              onUnlock: onUnlock,
            ),
          ),
        ),
      );
    },
  );
}

class _AvatarPurchaseSheet extends StatefulWidget {
  const _AvatarPurchaseSheet({
    required this.piece,
    required this.balance,
    required this.outfit,
    required this.onUnlock,
  });

  final AvatarPiece piece;
  final int balance;
  final AvatarOutfit outfit;
  final Future<bool> Function() onUnlock;

  @override
  State<_AvatarPurchaseSheet> createState() => _AvatarPurchaseSheetState();
}

class _AvatarPurchaseSheetState extends State<_AvatarPurchaseSheet> {
  bool _busy = false;

  Future<void> _unlock() async {
    if (_busy) return;
    setState(() => _busy = true);
    final ok = await widget.onUnlock();
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop(true);
    } else {
      setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final piece = widget.piece;
    final shortfall = piece.price - widget.balance;
    final canAfford = shortfall <= 0;
    // Si el saldo no alcanza no hay compra: el saldo después queda igual.
    final after = canAfford ? widget.balance - piece.price : widget.balance;
    final previewOutfit = outfitWithSlot(widget.outfit, piece.slot, piece.id);

    return Semantics(
      container: true,
      explicitChildNodes: true,
      scopesRoute: true,
      namesRoute: true,
      label: 'Ficha de compra',
      child: Container(
        key: const ValueKey<String>('avatar_purchase_sheet'),
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: <Color>[FaroColors.paper, FaroColors.surfaceContainerHigh],
          ),
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(FaroRadii.hero),
          ),
          border: Border(
            top: BorderSide(color: FaroColors.paper),
          ),
        ),
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 20),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Center(
                child: Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: FaroColors.ink.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(FaroRadii.full),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: <Widget>[
                  Container(
                    width: 86,
                    height: 126,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(FaroRadii.lg),
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: <Color>[
                          FaroColors.paper,
                          FaroColors.lavender.withValues(alpha: 0.72),
                        ],
                      ),
                    ),
                    alignment: Alignment.center,
                    child: ExcludeSemantics(
                      child: FaroAvatar(
                        outfit: previewOutfit,
                        size: 64,
                        semanticLabel: 'Vista previa de ${piece.name}',
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        const Text(
                          'Ficha de compra',
                          style: TextStyle(
                            fontSize: 9.5,
                            height: 12 / 9.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.6,
                            color: FaroColors.muted,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          piece.name,
                          style: const TextStyle(
                            fontSize: 21,
                            height: 24 / 21,
                            fontWeight: FontWeight.w900,
                            color: FaroColors.ink,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 5,
                          runSpacing: 5,
                          children: <Widget>[
                            _SheetChip(label: avatarRarityLabel(piece.rarity)),
                            _SheetChip(label: avatarSlotLabel(piece.slot)),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: <Widget>[
                      Text(
                        '${piece.price}',
                        style: const TextStyle(
                          fontSize: 22,
                          height: 24 / 22,
                          fontWeight: FontWeight.w900,
                          color: FaroColors.ink,
                        ),
                      ),
                      const Text(
                        'créditos',
                        style: TextStyle(
                          fontSize: 9,
                          fontWeight: FontWeight.w800,
                          color: FaroColors.muted,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Semantics(
                label: canAfford
                    ? 'Saldo antes ${widget.balance} créditos, saldo después $after créditos'
                    : 'Saldo antes ${widget.balance} créditos, no alcanza para desbloquear',
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: FaroColors.paper,
                    borderRadius: BorderRadius.circular(FaroRadii.md),
                    border: Border.all(
                      color: FaroColors.ink.withValues(alpha: 0.08),
                    ),
                  ),
                  child: Row(
                    children: <Widget>[
                      Expanded(
                        child: _BalanceCell(
                          label: 'Saldo antes',
                          value: '${widget.balance}',
                        ),
                      ),
                      const Icon(
                        Icons.arrow_forward_rounded,
                        size: 18,
                        color: FaroColors.muted,
                      ),
                      Expanded(
                        child: _BalanceCell(
                          label: 'Saldo después',
                          value: '$after',
                          alignEnd: true,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Se descuenta una sola vez del libro de créditos y la pieza queda en tu vestidor. Podés equiparla al instante.',
                style: TextStyle(
                  fontSize: 10.5,
                  height: 14 / 10.5,
                  fontWeight: FontWeight.w600,
                  color: FaroColors.ink.withValues(alpha: 0.72),
                ),
              ),
              if (!canAfford) ...<Widget>[
                const SizedBox(height: 10),
                Semantics(
                  liveRegion: true,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: FaroColors.pinkSoft,
                      borderRadius: BorderRadius.circular(FaroRadii.md),
                    ),
                    child: Row(
                      children: <Widget>[
                        const Icon(
                          Icons.error_outline_rounded,
                          size: 16,
                          color: FaroColors.pinkInk,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            'Te faltan $shortfall créditos',
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: FaroColors.pinkInk,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 14),
              Row(
                children: <Widget>[
                  Expanded(
                    child: OutlinedButton(
                      key: const ValueKey<String>('avatar_purchase_cancel'),
                      onPressed: _busy
                          ? null
                          : () => Navigator.of(context).pop(false),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(44, 48),
                        foregroundColor: FaroColors.ink,
                        side: BorderSide(
                          color: FaroColors.ink.withValues(alpha: 0.14),
                        ),
                        backgroundColor: FaroColors.surfaceContainer,
                        shape: const StadiumBorder(),
                      ),
                      child: const Text(
                        'Cancelar',
                        style: TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton.icon(
                      key: const ValueKey<String>('avatar_purchase_unlock'),
                      onPressed: canAfford && !_busy ? _unlock : null,
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(44, 48),
                        backgroundColor: FaroColors.ink,
                        foregroundColor: FaroColors.paper,
                        disabledBackgroundColor: FaroColors.surfaceContainerHigh,
                        disabledForegroundColor: FaroColors.muted,
                        shape: const StadiumBorder(),
                      ),
                      icon: const Icon(Icons.lock_rounded, size: 15),
                      label: const Text(
                        'Desbloquear',
                        style: TextStyle(fontWeight: FontWeight.w900),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SheetChip extends StatelessWidget {
  const _SheetChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: FaroColors.lavender,
        borderRadius: BorderRadius.circular(FaroRadii.full),
      ),
      child: Text(
        label,
        style: const TextStyle(
          fontSize: 9.5,
          fontWeight: FontWeight.w800,
          color: FaroColors.purpleInk,
        ),
      ),
    );
  }
}

class _BalanceCell extends StatelessWidget {
  const _BalanceCell({
    required this.label,
    required this.value,
    this.alignEnd = false,
  });

  final String label;
  final String value;
  final bool alignEnd;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment:
          alignEnd ? CrossAxisAlignment.end : CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          label,
          style: const TextStyle(
            fontSize: 9,
            fontWeight: FontWeight.w800,
            color: FaroColors.muted,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w900,
            color: FaroColors.ink,
          ),
        ),
      ],
    );
  }
}
