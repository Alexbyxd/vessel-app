import 'package:flutter/material.dart' hide Divider;
import 'package:flutter_animate/flutter_animate.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart'
    show Button, Divider;
import 'package:ming_cute_icons/ming_cute_icons.dart';
import 'package:vessel_app/database/database.dart';
import 'package:vessel_app/shared/utils/ming_cute_icons_map.dart';

/// Shows a nautical-themed transaction detail modal with catalejo animation.
Future<void> showTransactionDetailModal(
  BuildContext context,
  Transaction tx,
  Category cat,
) {
  final isExpense = tx.type == 'expense';
  final catColor = Color(cat.color ?? 0xFF9C3F59);

  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useRootNavigator: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) {
      return Container(
            decoration: BoxDecoration(
              color: const Color(0xFFFCFBF7),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(28),
                topRight: Radius.circular(28),
              ),
              border: Border.all(
                color: const Color(0xFFF0E9D3),
                width: 1.0,
              ),
            ),
            padding: EdgeInsets.only(
              top: 16,
              left: 24,
              right: 24,
              bottom: MediaQuery.of(ctx).viewInsets.bottom + 28,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Drag handle
                  Center(
                    child: Container(
                      width: 44,
                      height: 4,
                      decoration: BoxDecoration(
                        color: const Color(0xFFE5E2E1),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Large category icon with dual-ring nautical emblem
                  Stack(
                    alignment: Alignment.center,
                    children: [
                      Container(
                        width: 92,
                        height: 92,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: catColor.withValues(alpha: 0.25),
                            width: 2,
                          ),
                        ),
                      ),
                      Container(
                        width: 76,
                        height: 76,
                        decoration: BoxDecoration(
                          color: catColor.withValues(alpha: 0.12),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: catColor.withValues(alpha: 0.4),
                            width: 1.5,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: catColor.withValues(alpha: 0.2),
                              blurRadius: 16,
                              offset: const Offset(0, 6),
                            ),
                          ],
                        ),
                        child: Icon(
                          _getCategoryIcon(cat.icon),
                          color: catColor,
                          size: 36,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Amount (large)
                  Text(
                    '${isExpense ? '-' : '+'}Bs. ${tx.amount.toStringAsFixed(2)}',
                    style: TextStyle(
                      fontSize: 34,
                      fontWeight: FontWeight.bold,
                      color: isExpense
                          ? const Color(0xFF9C3F59)
                          : const Color(0xFF2A6767),
                      fontFamily: 'Plus Jakarta Sans',
                      letterSpacing: -0.5,
                    ),
                  ),
                  const SizedBox(height: 10),

                  // Type badge with nautical icon
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: isExpense
                          ? const Color(0xFF9C3F59).withValues(alpha: 0.10)
                          : const Color(0xFF2A6767).withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: isExpense
                            ? const Color(0xFF9C3F59).withValues(alpha: 0.25)
                            : const Color(0xFF2A6767).withValues(alpha: 0.25),
                        width: 1.0,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          isExpense
                              ? MingCuteIcons.mgc_sailboat_line
                              : MingCuteIcons.mgc_anchor_line,
                          size: 16,
                          color: isExpense
                              ? const Color(0xFF9C3F59)
                              : const Color(0xFF2A6767),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          isExpense ? 'Gasto' : 'Ingreso',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                            color: isExpense
                                ? const Color(0xFF9C3F59)
                                : const Color(0xFF2A6767),
                            fontFamily: 'Plus Jakarta Sans',
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Luxury voucher / credentials table card
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: const Color(0xFFF0E9D3),
                        width: 1.0,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF536164).withValues(alpha: 0.05),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        if (tx.description != null &&
                            tx.description!.isNotEmpty) ...[
                          _detailRow(
                            MingCuteIcons.mgc_document_3_line,
                            'Descripción',
                            tx.description!,
                          ),
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 4),
                            child: Divider(height: 1),
                          ),
                        ],
                        _detailRow(
                          MingCuteIcons.mgc_folder_line,
                          'Categoría',
                          cat.name,
                        ),
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 4),
                          child: Divider(height: 1),
                        ),
                        _detailRow(
                          tx.paymentMethod == 'cash'
                              ? MingCuteIcons.mgc_coin_line
                              : MingCuteIcons.mgc_bank_card_line,
                          'Método de pago',
                          tx.paymentMethod == 'cash' ? 'Efectivo' : 'Tarjeta',
                        ),
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 4),
                          child: Divider(height: 1),
                        ),
                        _detailRow(
                          MingCuteIcons.mgc_calendar_line,
                          'Fecha',
                          _formatDateDetail(tx.timestamp),
                        ),
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 4),
                          child: Divider(height: 1),
                        ),
                        _detailRow(
                          MingCuteIcons.mgc_time_line,
                          'Hora',
                          _formatTransactionTime(tx.timestamp),
                        ),
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 4),
                          child: Divider(height: 1),
                        ),
                        _detailRow(MingCuteIcons.mgc_tag_line, 'ID', '#${tx.id}'),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Close button
                  SizedBox(
                    width: double.infinity,
                    child: Button.primary(
                      onPressed: () => Navigator.pop(ctx),
                      leading: const Icon(MingCuteIcons.mgc_close_line, size: 18),
                      child: const Text(
                        'Cerrar',
                        style: TextStyle(
                          fontFamily: 'Plus Jakarta Sans',
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          )
          .animate()
          .scaleXY(begin: 0.3, duration: 600.ms, curve: Curves.easeOutQuart)
          .blurXY(begin: 12, duration: 500.ms, curve: Curves.easeOut)
          .fade(duration: 300.ms);
    },
  );
}

// ---------------------------------------------------------------------------
// Helpers
// ---------------------------------------------------------------------------

IconData _getCategoryIcon(String? iconName) {
  if (iconName != null && mingCuteIconsMap.containsKey(iconName)) {
    return mingCuteIconsMap[iconName]!;
  }
  switch (iconName) {
    case 'food':
      return MingCuteIcons.mgc_cookie_line;
    case 'transport':
      return MingCuteIcons.mgc_car_line;
    case 'entertainment':
      return MingCuteIcons.mgc_game_2_line;
    case 'utilities':
      return MingCuteIcons.mgc_flash_line;
    case 'health':
      return MingCuteIcons.mgc_heart_line;
    case 'salary':
      return MingCuteIcons.mgc_bank_card_line;
    case 'freelance':
      return MingCuteIcons.mgc_computer_line;
    default:
      return MingCuteIcons.mgc_coin_line;
  }
}

String _formatTransactionTime(DateTime dt) {
  final hour = dt.hour.toString().padLeft(2, '0');
  final minute = dt.minute.toString().padLeft(2, '0');
  return '$hour:$minute';
}

String _formatDateDetail(DateTime dt) {
  const months = [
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

Widget _detailRow(IconData icon, String label, String value) {
  return Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      children: [
        Icon(icon, size: 18, color: const Color(0xFF2A6767)),
        const SizedBox(width: 12),
        Text(label, style: TextStyle(fontSize: 13, color: Colors.grey[600])),
        const Spacer(),
        Flexible(
          child: Text(
            value,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
            textAlign: TextAlign.end,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    ),
  );
}
