import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:vessel_app/features/rewards/models/reward_event.dart';
import 'package:vessel_app/shared/ui/faro_tokens.dart';

const Duration _creditToastDuration = Duration(milliseconds: 2600);

/// Muestra un toast de vidrio con los créditos recién ganados.
void showCreditToast(BuildContext context, RewardEvent event) {
  final overlay = Overlay.maybeOf(context, rootOverlay: true);
  if (overlay == null) return;

  late final OverlayEntry entry;
  var removed = false;
  void remove() {
    if (removed) return;
    removed = true;
    entry.remove();
  }

  entry = OverlayEntry(
    builder: (_) => _CreditToast(event: event, onDismiss: remove),
  );
  overlay.insert(entry);
}

class _CreditToast extends StatefulWidget {
  const _CreditToast({required this.event, required this.onDismiss});

  final RewardEvent event;
  final VoidCallback onDismiss;

  @override
  State<_CreditToast> createState() => _CreditToastState();
}

class _CreditToastState extends State<_CreditToast> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(_creditToastDuration, widget.onDismiss);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final message = '+${widget.event.amount} créditos · ${widget.event.reason}';
    final topInset = MediaQuery.paddingOf(context).top;
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;

    return Positioned(
      top: topInset + 18,
      left: 16,
      right: 16,
      child: IgnorePointer(
        child: Align(
          alignment: Alignment.topCenter,
          child: Semantics(
            liveRegion: true,
            container: true,
            label: message,
            child: ExcludeSemantics(
              child: TweenAnimationBuilder<double>(
                tween: Tween<double>(begin: 0, end: 1),
                duration: reduceMotion ? Duration.zero : FaroMotion.page,
                curve: FaroMotion.ease,
                builder: (context, value, child) {
                  return Opacity(
                    opacity: value,
                    child: Transform.translate(
                      offset: Offset(0, 12 * (1 - value)),
                      child: child,
                    ),
                  );
                },
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(FaroRadii.full),
                  child: BackdropFilter(
                    filter: ui.ImageFilter.blur(
                      sigmaX: FaroGlass.blurSmall,
                      sigmaY: FaroGlass.blurSmall,
                    ),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: FaroColors.paper.withValues(alpha: 0.82),
                        borderRadius: BorderRadius.circular(FaroRadii.full),
                        border: Border.all(color: FaroGlass.borderLight),
                        boxShadow: FaroShadows.card,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Container(
                            width: 22,
                            height: 22,
                            decoration: const BoxDecoration(
                              color: FaroColors.spark,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.bolt_rounded,
                              size: 14,
                              color: FaroColors.faceInk,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              message,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: FaroText.bodyMd.copyWith(
                                fontWeight: FontWeight.w800,
                                color: FaroColors.ink,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
