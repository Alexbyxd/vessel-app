import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:vessel_app/features/avatar/view/widgets/avatar_backdrop.dart';
import 'package:vessel_app/features/avatar/view/widgets/avatar_movements_section.dart';
import 'package:vessel_app/features/avatar/view/widgets/avatar_piece_grid.dart';
import 'package:vessel_app/features/avatar/view/widgets/avatar_purchase_sheet.dart';
import 'package:vessel_app/features/avatar/viewmodel/avatar_vm.dart';
import 'package:vessel_app/shared/avatar/avatar_animator.dart';
import 'package:vessel_app/shared/avatar/avatar_catalog.dart';
import 'package:vessel_app/shared/avatar/avatar_piece.dart';
import 'package:vessel_app/shared/avatar/avatar_types.dart';
import 'package:vessel_app/shared/ui/faro_tokens.dart';

class AvatarScreen extends ConsumerStatefulWidget {
  const AvatarScreen({super.key});

  @override
  ConsumerState<AvatarScreen> createState() => _AvatarScreenState();
}

class _AvatarScreenState extends ConsumerState<AvatarScreen> {
  @override
  void initState() {
    super.initState();
    Future<void>.microtask(() {
      if (!mounted) return;
      ref.read(avatarVmProvider.notifier).load();
    });
  }

  void _handleBack() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/settings');
    }
  }

  Future<void> _handlePieceTap(AvatarPiece piece) async {
    final state = ref.read(avatarVmProvider);
    final equipped = outfitItemForSlot(state.outfit, piece.slot) == piece.id;
    if (equipped) return;

    if (state.ownedIds.contains(piece.id)) {
      await ref.read(avatarVmProvider.notifier).equip(piece.slot, piece.id);
      return;
    }

    await showAvatarPurchaseSheet(
      context: context,
      piece: piece,
      balance: state.balance,
      outfit: state.outfit,
      onUnlock: () => ref.read(avatarVmProvider.notifier).unlock(piece.id),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(avatarVmProvider);
    final activeSlot = state.activeSlot == AvatarSlot.body
        ? AvatarSlot.top
        : state.activeSlot;
    final pieces = avatarCatalog
        .where((piece) => piece.slot == activeSlot)
        .toList(growable: false);

    return Scaffold(
      backgroundColor: FaroColors.surface,
      body: Stack(
        children: <Widget>[
          const Positioned.fill(child: AvatarBackdrop()),
          SafeArea(
            child: Column(
              children: <Widget>[
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    FaroSpacing.page,
                    FaroSpacing.stack,
                    FaroSpacing.page,
                    0,
                  ),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 480),
                      child: _buildMasthead(state),
                    ),
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(
                      FaroSpacing.page,
                      FaroSpacing.stack,
                      FaroSpacing.page,
                      16,
                    ),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 480),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: <Widget>[
                            _buildPreview(state),
                            const SizedBox(height: FaroSpacing.stack),
                            AvatarSlotTabs(
                              activeSlot: activeSlot,
                              onSelect: (slot) => ref
                                  .read(avatarVmProvider.notifier)
                                  .selectSlot(slot),
                            ),
                            const SizedBox(height: FaroSpacing.stack),
                            if (state.errorMessage != null)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: _NoticeBar(
                                  key: const ValueKey<String>(
                                    'avatar_error_notice',
                                  ),
                                  message: state.errorMessage!,
                                  tone: FaroColors.pinkSoft,
                                  foreground: FaroColors.pinkInk,
                                ),
                              ),
                            AvatarPieceGrid(
                              pieces: pieces,
                              outfit: state.outfit,
                              ownedIds: state.ownedIds,
                              onPieceTap: _handlePieceTap,
                            ),
                            const SizedBox(height: FaroSpacing.section),
                            AvatarMovementsSection(
                              entries: state.entries,
                              balance: state.balance,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    FaroSpacing.page,
                    FaroSpacing.base,
                    FaroSpacing.page,
                    FaroSpacing.stack,
                  ),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 480),
                      child: _buildFooter(state),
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

  Widget _buildMasthead(AvatarState state) {
    return AvatarGlassPanel(
      key: const ValueKey<String>('avatar_masthead'),
      borderRadius: BorderRadius.circular(FaroRadii.xl),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(11, 10, 11, 10),
        child: Row(
          children: <Widget>[
            Semantics(
              button: true,
              label: 'Volver a Ajustes',
              child: GestureDetector(
                key: const ValueKey<String>('avatar_back_button'),
                behavior: HitTestBehavior.opaque,
                onTap: _handleBack,
                child: Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: <Color>[
                        FaroColors.paper.withValues(alpha: 0.9),
                        FaroColors.surfaceContainer.withValues(alpha: 0.78),
                      ],
                    ),
                    border: Border.all(
                      color: FaroColors.paper.withValues(alpha: 0.92),
                    ),
                  ),
                  child: const Icon(
                    Icons.arrow_back_rounded,
                    size: 20,
                    color: FaroColors.ink,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 9),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Text(
                    'Vestidor',
                    style: TextStyle(
                      fontSize: 25,
                      height: 27 / 25,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -0.9,
                      color: FaroColors.ink,
                    ),
                  ),
                  SizedBox(height: 2),
                  Text(
                    'Armá tu look de cubierta',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11,
                      height: 14 / 11,
                      fontWeight: FontWeight.w700,
                      color: FaroColors.muted,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Semantics(
              liveRegion: true,
              label: 'Saldo actual: ${state.balance} créditos',
              child: Container(
                padding: const EdgeInsets.fromLTRB(5, 4, 10, 4),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(FaroRadii.full),
                  gradient: const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: <Color>[
                      FaroColors.paper,
                      FaroColors.surfaceContainerHigh,
                    ],
                  ),
                  border: Border.all(color: FaroColors.paper),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Container(
                      width: 26,
                      height: 26,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(9),
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: <Color>[
                            FaroColors.butter,
                            FaroColors.spark,
                            FaroColors.orange,
                          ],
                        ),
                      ),
                      child: const Icon(
                        Icons.star_rounded,
                        size: 15,
                        color: FaroColors.faceInk,
                      ),
                    ),
                    const SizedBox(width: 6),
                    ExcludeSemantics(
                      child: Text(
                        '${state.balance} créditos',
                        style: const TextStyle(
                          fontSize: 11,
                          height: 14 / 11,
                          fontWeight: FontWeight.w800,
                          color: FaroColors.ink,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPreview(AvatarState state) {
    final isMasc = state.outfit.bodyId == 'body_masc';
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 10, 12, 10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(FaroRadii.card),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[
            FaroColors.paper,
            FaroColors.paper,
            FaroColors.lavender,
          ],
          stops: <double>[0, 0.58, 1],
        ),
        border: Border.all(color: FaroColors.paper),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: FaroColors.purpleDeep.withValues(alpha: 0.6),
            offset: const Offset(0, 18),
            blurRadius: 32,
            spreadRadius: -24,
          ),
        ],
      ),
      child: Row(
        children: <Widget>[
          SizedBox(
            width: 104,
            height: 156,
            child: Stack(
              alignment: Alignment.center,
              children: <Widget>[
                Positioned(
                  bottom: 4,
                  child: Container(
                    width: 88,
                    height: 18,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(FaroRadii.full),
                      color: FaroColors.lavender.withValues(alpha: 0.72),
                    ),
                  ),
                ),
                AvatarAnimator(
                  outfit: state.outfit,
                  size: 96,
                  animation: AvatarAnimation.idle,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const Text(
                  'Outfit actual',
                  style: TextStyle(
                    fontSize: 9.5,
                    height: 12 / 9.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.5,
                    color: FaroColors.muted,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Traje de Cubierta',
                  style: TextStyle(
                    fontSize: 20,
                    height: 22 / 20,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.6,
                    color: FaroColors.ink,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: _BodyPill(
                        label: 'Capitana',
                        active: !isMasc,
                        onTap: () => ref
                            .read(avatarVmProvider.notifier)
                            .setBody('body_fem'),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: _BodyPill(
                        label: 'Capitán',
                        active: isMasc,
                        onTap: () => ref
                            .read(avatarVmProvider.notifier)
                            .setBody('body_masc'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                const Text(
                  'Tocá una prenda para probarla en tu avatar.',
                  style: TextStyle(
                    fontSize: 10.5,
                    height: 14 / 10.5,
                    fontWeight: FontWeight.w600,
                    color: FaroColors.muted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFooter(AvatarState state) {
    return AvatarGlassPanel(
      key: const ValueKey<String>('avatar_footer'),
      borderRadius: BorderRadius.circular(FaroRadii.lg),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 7, 7, 7),
        child: Row(
          children: <Widget>[
            Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10),
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: <Color>[
                    FaroColors.butter,
                    FaroColors.spark,
                    FaroColors.orange,
                  ],
                ),
              ),
              child: const Icon(
                Icons.star_rounded,
                size: 17,
                color: FaroColors.faceInk,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  const Text(
                    'Saldo',
                    style: TextStyle(
                      fontSize: 8.5,
                      height: 10 / 8.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.2,
                      color: FaroColors.muted,
                    ),
                  ),
                  Text(
                    '${state.balance} créditos',
                    style: const TextStyle(
                      fontSize: 13,
                      height: 16 / 13,
                      fontWeight: FontWeight.w900,
                      color: FaroColors.ink,
                    ),
                  ),
                ],
              ),
            ),
            Semantics(
              button: true,
              label: 'Listo, guardar el outfit y volver a Ajustes',
              child: GestureDetector(
                key: const ValueKey<String>('avatar_done_button'),
                behavior: HitTestBehavior.opaque,
                onTap: _handleBack,
                child: Container(
                  constraints: const BoxConstraints(
                    minHeight: 44,
                    minWidth: 44,
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 15),
                  decoration: BoxDecoration(
                    color: FaroColors.ink,
                    borderRadius: BorderRadius.circular(FaroRadii.full),
                    border: Border.all(
                      color: FaroColors.paper.withValues(alpha: 0.24),
                    ),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Icon(
                        Icons.check_rounded,
                        size: 15,
                        color: FaroColors.paper,
                      ),
                      SizedBox(width: 6),
                      Text(
                        'Listo',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w900,
                          color: FaroColors.paper,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BodyPill extends StatelessWidget {
  const _BodyPill({
    required this.label,
    required this.active,
    required this.onTap,
  });

  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: active,
      label: 'Elegir cuerpo $label',
      child: GestureDetector(
        key: ValueKey<String>('avatar_body_${label.toLowerCase()}'),
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: AnimatedContainer(
          duration: FaroMotion.state,
          curve: FaroMotion.ease,
          constraints: const BoxConstraints(minHeight: 44, minWidth: 44),
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(FaroRadii.full),
            gradient: active
                ? const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: <Color>[
                      FaroColors.lavenderDeep,
                      FaroColors.purpleDeep,
                    ],
                  )
                : null,
            color: active ? null : FaroColors.surfaceContainer.withValues(
              alpha: 0.86,
            ),
            border: Border.all(
              color: active
                  ? FaroColors.paper.withValues(alpha: 0.42)
                  : FaroColors.ink.withValues(alpha: 0.08),
            ),
          ),
          child: ExcludeSemantics(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 10.5,
                height: 14 / 10.5,
                fontWeight: FontWeight.w800,
                color: active ? FaroColors.paper : FaroColors.ink,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NoticeBar extends StatelessWidget {
  const _NoticeBar({
    super.key,
    required this.message,
    required this.tone,
    required this.foreground,
  });

  final String message;
  final Color tone;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: tone,
          borderRadius: BorderRadius.circular(FaroRadii.md),
        ),
        child: Row(
          children: <Widget>[
            Icon(Icons.error_outline_rounded, size: 16, color: foreground),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                message,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: foreground,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
