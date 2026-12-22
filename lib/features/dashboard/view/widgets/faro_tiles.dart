import 'package:flutter/material.dart';
import 'package:ming_cute_icons/ming_cute_icons.dart';
import 'package:vessel_app/features/dashboard/view/widgets/faro_ui.dart';
import 'package:vessel_app/shared/ui/faro_tokens.dart';

class FaroTiles extends StatelessWidget {
  const FaroTiles({
    super.key,
    required this.todaySpending,
    required this.focusSessions,
    required this.onSpendingTap,
    required this.onFocusTap,
  });

  final double todaySpending;
  final int focusSessions;
  final VoidCallback onSpendingTap;
  final VoidCallback onFocusTap;

  @override
  Widget build(BuildContext context) {
    final sessionsLabel =
        '$focusSessions ${focusSessions == 1 ? 'sesión' : 'sesiones'}';
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Expanded(
            child: _FaroTile(
              key: const ValueKey('dashboard_tile_spending'),
              color: FaroColors.peach,
              chipColor: FaroColors.orangeDeep,
              icon: MingCuteIcons.mgc_wallet_4_line,
              label: 'Gastos de hoy',
              value: faroFormatBs(todaySpending),
              semanticLabel: 'Gastos de hoy: ${faroFormatBs(todaySpending)}',
              onTap: onSpendingTap,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _FaroTile(
              key: const ValueKey('dashboard_tile_focus'),
              color: FaroColors.lavender,
              chipColor: FaroColors.lavenderDeep,
              icon: MingCuteIcons.mgc_time_line,
              label: 'Enfoque hoy',
              value: sessionsLabel,
              semanticLabel: 'Enfoque hoy: $sessionsLabel',
              onTap: onFocusTap,
            ),
          ),
        ],
      ),
    );
  }
}

class _FaroTile extends StatelessWidget {
  const _FaroTile({
    super.key,
    required this.color,
    required this.chipColor,
    required this.icon,
    required this.label,
    required this.value,
    required this.semanticLabel,
    required this.onTap,
  });

  final Color color;
  final Color chipColor;
  final IconData icon;
  final String label;
  final String value;
  final String semanticLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return FaroPressable(
      semanticLabel: semanticLabel,
      scale: 0.985,
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.fromLTRB(13, 12, 13, 13),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(FaroRadii.xl),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                color: chipColor,
                borderRadius: BorderRadius.circular(FaroRadii.sm),
              ),
              child: Center(
                child: Icon(icon, size: 17, color: FaroColors.paper),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: FaroText.bodySm.copyWith(
                color: FaroColors.onInkSoft,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: FaroText.titleTile.copyWith(color: FaroColors.ink),
            ),
          ],
        ),
      ),
    );
  }
}
