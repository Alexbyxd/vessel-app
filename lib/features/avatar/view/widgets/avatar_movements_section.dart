import 'package:flutter/material.dart';
import 'package:vessel_app/database/database.dart';
import 'package:vessel_app/shared/ui/faro_tokens.dart';

import 'avatar_backdrop.dart';
import 'avatar_labels.dart';

class AvatarMovementsSection extends StatelessWidget {
  const AvatarMovementsSection({
    super.key,
    required this.entries,
    required this.balance,
  });

  final List<CreditEntry> entries;
  final int balance;

  @override
  Widget build(BuildContext context) {
    return AvatarSoftCard(
      radius: FaroRadii.xl,
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              const Expanded(
                child: Text(
                  'Movimientos',
                  style: TextStyle(
                    fontSize: 15,
                    height: 20 / 15,
                    fontWeight: FontWeight.w900,
                    color: FaroColors.ink,
                  ),
                ),
              ),
              Semantics(
                label: 'Saldo actual: $balance créditos',
                child: Text(
                  '$balance créditos',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: FaroColors.ink,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          if (entries.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Text(
                'Todavía no hay movimientos. Completá una actividad para ganar créditos.',
                style: TextStyle(
                  fontSize: 11,
                  height: 15 / 11,
                  fontWeight: FontWeight.w600,
                  color: FaroColors.ink.withValues(alpha: 0.72),
                ),
              ),
            )
          else
            for (var i = 0; i < entries.length; i++) ...<Widget>[
              if (i > 0)
                Divider(
                  height: 1,
                  thickness: 1,
                  color: FaroColors.ink.withValues(alpha: 0.08),
                ),
              _MovementRow(entry: entries[i]),
            ],
        ],
      ),
    );
  }
}

class _MovementRow extends StatelessWidget {
  const _MovementRow({required this.entry});

  final CreditEntry entry;

  @override
  Widget build(BuildContext context) {
    final positive = entry.amount > 0;
    final signed = positive ? '+${entry.amount}' : '${entry.amount}';
    final date = formatAvatarDate(entry.createdAt);
    return Semantics(
      label:
          '$signed créditos · ${entry.reason} · $date',
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 9),
        child: Row(
          children: <Widget>[
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: positive ? FaroColors.mint : FaroColors.surfaceContainer,
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(
                positive
                    ? Icons.add_circle_outline_rounded
                    : Icons.shopping_bag_outlined,
                size: 17,
                color: positive ? FaroColors.mintInk : FaroColors.ink,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    entry.reason,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11.5,
                      height: 15 / 11.5,
                      fontWeight: FontWeight.w700,
                      color: FaroColors.ink,
                    ),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    date,
                    style: const TextStyle(
                      fontSize: 10,
                      height: 13 / 10,
                      fontWeight: FontWeight.w700,
                      color: FaroColors.muted,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(
              signed,
              style: TextStyle(
                fontSize: 13.5,
                height: 18 / 13.5,
                fontWeight: FontWeight.w900,
                color: positive ? FaroColors.mintInk : FaroColors.ink,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
