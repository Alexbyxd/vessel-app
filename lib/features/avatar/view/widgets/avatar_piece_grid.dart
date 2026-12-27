import 'package:flutter/material.dart';
import 'package:vessel_app/features/avatar/viewmodel/avatar_vm.dart';
import 'package:vessel_app/shared/avatar/avatar_catalog.dart';
import 'package:vessel_app/shared/avatar/avatar_composer.dart';
import 'package:vessel_app/shared/avatar/avatar_piece.dart';
import 'package:vessel_app/shared/avatar/avatar_types.dart';
import 'package:vessel_app/shared/avatar/faro_avatar.dart';
import 'package:vessel_app/shared/ui/faro_tokens.dart';

import 'avatar_labels.dart';

const List<AvatarSlot> avatarWardrobeSlots = <AvatarSlot>[
  AvatarSlot.hair,
  AvatarSlot.top,
  AvatarSlot.bottom,
  AvatarSlot.shoes,
  AvatarSlot.eyewear,
  AvatarSlot.hat,
  AvatarSlot.accessory,
];

class AvatarSlotTabs extends StatelessWidget {
  const AvatarSlotTabs({
    super.key,
    required this.activeSlot,
    required this.onSelect,
  });

  final AvatarSlot activeSlot;
  final ValueChanged<AvatarSlot> onSelect;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 48,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 2),
        itemCount: avatarWardrobeSlots.length,
        separatorBuilder: (_, __) => const SizedBox(width: 6),
        itemBuilder: (context, index) {
          final slot = avatarWardrobeSlots[index];
          final count = avatarCatalog.where((p) => p.slot == slot).length;
          final active = slot == activeSlot;
          final label = avatarSlotLabel(slot);
          return Semantics(
            button: true,
            selected: active,
            label: '$label, $count piezas${active ? ', slot activo' : ''}',
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => onSelect(slot),
              child: AnimatedContainer(
                duration: FaroMotion.state,
                curve: FaroMotion.ease,
                constraints: const BoxConstraints(minHeight: 44, minWidth: 44),
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  gradient: active
                      ? const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: <Color>[
                            FaroColors.lavenderDeep,
                            FaroColors.purpleDeep,
                          ],
                        )
                      : LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: <Color>[
                            FaroColors.paper.withValues(alpha: 0.9),
                            FaroColors.surfaceContainer.withValues(alpha: 0.76),
                          ],
                        ),
                  borderRadius: BorderRadius.circular(FaroRadii.full),
                  border: Border.all(
                    color: active
                        ? FaroColors.paper.withValues(alpha: 0.42)
                        : FaroColors.ink.withValues(alpha: 0.08),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    ExcludeSemantics(
                      child: Text(
                        label,
                        style: TextStyle(
                          fontSize: 11,
                          height: 14 / 11,
                          fontWeight: FontWeight.w800,
                          color: active ? FaroColors.paper : FaroColors.ink,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    ExcludeSemantics(
                      child: Container(
                        constraints: const BoxConstraints(minWidth: 20),
                        height: 20,
                        padding: const EdgeInsets.symmetric(horizontal: 5),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: active
                              ? FaroColors.paper.withValues(alpha: 0.24)
                              : FaroColors.surfaceContainerHigh,
                          borderRadius: BorderRadius.circular(FaroRadii.full),
                        ),
                        child: Text(
                          '$count',
                          style: TextStyle(
                            fontSize: 9,
                            height: 10 / 9,
                            fontWeight: FontWeight.w800,
                            color: active ? FaroColors.paper : FaroColors.ink,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class AvatarPieceGrid extends StatelessWidget {
  const AvatarPieceGrid({
    super.key,
    required this.pieces,
    required this.outfit,
    required this.ownedIds,
    required this.onPieceTap,
  });

  final List<AvatarPiece> pieces;
  final AvatarOutfit outfit;
  final Set<String> ownedIds;
  final ValueChanged<AvatarPiece> onPieceTap;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 380 ? 3 : 2;
        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          padding: EdgeInsets.zero,
          itemCount: pieces.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            mainAxisExtent: 168,
          ),
          itemBuilder: (context, index) {
            final piece = pieces[index];
            final equipped = outfitItemForSlot(outfit, piece.slot) == piece.id;
            final locked = !equipped && !ownedIds.contains(piece.id);
            return _AvatarPieceCard(
              piece: piece,
              outfit: outfit,
              equipped: equipped,
              locked: locked,
              onTap: () => onPieceTap(piece),
            );
          },
        );
      },
    );
  }
}

class _AvatarPieceCard extends StatelessWidget {
  const _AvatarPieceCard({
    required this.piece,
    required this.outfit,
    required this.equipped,
    required this.locked,
    required this.onTap,
  });

  final AvatarPiece piece;
  final AvatarOutfit outfit;
  final bool equipped;
  final bool locked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final previewOutfit = outfitWithSlot(outfit, piece.slot, piece.id);
    final exclusive = piece.rarity == AvatarRarity.exclusivo;
    final stateLabel = equipped
        ? 'equipado'
        : locked
            ? 'bloqueado por ${piece.price} créditos'
            : 'equipar';
    return Semantics(
      key: ValueKey<String>('avatar_piece_${piece.id}'),
      button: true,
      selected: equipped,
      label: '${piece.name}, ${avatarRarityLabel(piece.rarity)}, $stateLabel',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: AnimatedContainer(
          duration: FaroMotion.state,
          curve: FaroMotion.ease,
          padding: const EdgeInsets.fromLTRB(4, 4, 4, 5),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: equipped
                  ? <Color>[
                      FaroColors.paper,
                      FaroColors.lavender.withValues(alpha: 0.55),
                      FaroColors.purpleTint.withValues(alpha: 0.72),
                    ]
                  : exclusive
                      ? <Color>[
                          FaroColors.paper,
                          FaroColors.pinkSoft.withValues(alpha: 0.52),
                          FaroColors.purpleTint.withValues(alpha: 0.62),
                        ]
                      : <Color>[
                          FaroColors.paper,
                          FaroColors.paper.withValues(alpha: 0.94),
                          FaroColors.surfaceContainer.withValues(alpha: 0.72),
                        ],
            ),
            borderRadius: BorderRadius.circular(FaroRadii.lg),
            border: Border.all(
              color: equipped
                  ? FaroColors.lavenderDeep.withValues(alpha: 0.44)
                  : exclusive
                      ? FaroColors.purpleInk.withValues(alpha: 0.34)
                      : FaroColors.paper.withValues(alpha: 0.96),
            ),
          ),
          child: Column(
            children: <Widget>[
              Expanded(
                child: Stack(
                  children: <Widget>[
                    Container(
                      width: double.infinity,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(FaroRadii.md),
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: <Color>[
                            FaroColors.purpleTint.withValues(alpha: 0.4),
                            FaroColors.paper.withValues(alpha: 0.18),
                          ],
                        ),
                      ),
                      alignment: Alignment.center,
                      child: Opacity(
                        key: ValueKey<String>(
                          'avatar_piece_preview_${piece.id}',
                        ),
                        opacity: locked ? 0.42 : 1,
                        child: ExcludeSemantics(
                          child: FaroAvatar(
                            outfit: previewOutfit,
                            size: 64,
                            semanticLabel: 'Vista previa de ${piece.name}',
                          ),
                        ),
                      ),
                    ),
                    if (exclusive)
                      Positioned(
                        left: 3,
                        top: 3,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 4,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: FaroColors.purpleInk,
                            borderRadius: BorderRadius.circular(
                              FaroRadii.full,
                            ),
                          ),
                          child: const Text(
                            'Exclusivo',
                            style: TextStyle(
                              fontSize: 7,
                              height: 9 / 7,
                              fontWeight: FontWeight.w900,
                              color: FaroColors.paper,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 3),
              Opacity(
                key: ValueKey<String>('avatar_piece_name_${piece.id}'),
                opacity: locked ? 0.74 : 1,
                child: SizedBox(
                  height: 24,
                  child: Center(
                    child: Text(
                      piece.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 9.5,
                        height: 11.5 / 9.5,
                        fontWeight: FontWeight.w800,
                        color: FaroColors.ink,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 2),
              SizedBox(
                height: 22,
                child: equipped
                    ? Container(
                        padding: const EdgeInsets.symmetric(horizontal: 7),
                        decoration: BoxDecoration(
                          color: FaroColors.mint,
                          borderRadius: BorderRadius.circular(FaroRadii.full),
                          border: Border.all(
                            color: FaroColors.mintDeep.withValues(alpha: 0.24),
                          ),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            Icon(
                              Icons.check_rounded,
                              size: 11,
                              color: FaroColors.mintInk,
                            ),
                            SizedBox(width: 3),
                            Text(
                              'Equipado',
                              style: TextStyle(
                                fontSize: 9,
                                height: 11 / 9,
                                fontWeight: FontWeight.w800,
                                color: FaroColors.mintInk,
                              ),
                            ),
                          ],
                        ),
                      )
                    : Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: <Widget>[
                          if (locked) ...<Widget>[
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 4,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: FaroColors.surfaceContainer,
                                borderRadius: BorderRadius.circular(
                                  FaroRadii.full,
                                ),
                                border: Border.all(
                                  color: FaroColors.ink.withValues(alpha: 0.08),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: <Widget>[
                                  const Icon(
                                    Icons.lock_rounded,
                                    size: 9,
                                    color: FaroColors.ink,
                                  ),
                                  const SizedBox(width: 2),
                                  Text(
                                    '${piece.price}',
                                    style: const TextStyle(
                                      fontSize: 9,
                                      height: 12 / 9,
                                      fontWeight: FontWeight.w800,
                                      color: FaroColors.ink,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 3),
                          ],
                          Flexible(
                            child: Text(
                              locked ? 'Desbloquear' : 'Equipar',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 8,
                                height: 10 / 8,
                                fontWeight: FontWeight.w800,
                                color: FaroColors.purpleInk,
                              ),
                            ),
                          ),
                        ],
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
