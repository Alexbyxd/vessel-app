import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ming_cute_icons/ming_cute_icons.dart';
import 'package:vessel_app/database/database.dart';
import 'package:vessel_app/features/dashboard/view/widgets/faro_ui.dart';
import 'package:vessel_app/features/finance/view/widgets/faro_finance_common.dart';
import 'package:vessel_app/features/finance/view/widgets/faro_finance_primitives.dart';
import 'package:vessel_app/features/finance/viewmodel/finance_vm.dart';
import 'package:vessel_app/shared/ui/faro_tokens.dart';

// -----------------------------------------------------------------------------
// Transfer balances
// -----------------------------------------------------------------------------

Future<void> showFaroTransferSheet(
  BuildContext hostContext,
  WidgetRef ref,
  FinanceState state,
) async {
  final amountController = TextEditingController();
  var from = 'cash';
  var to = 'card';
  var turns = 0.0;
  String? amountError;
  StateSetter? modalSetState;

  amountController.addListener(() => modalSetState?.call(() {}));

  final future = showFaroFinanceSheet<void>(
    hostContext,
    title: 'Transferir Fondos',
    subtitle: 'Movimiento entre tus cuentas',
    leadingIcon: MingCuteIcons.mgc_transfer_3_line,
    builder: (sheetContext) {
      return StatefulBuilder(
        builder: (context, setModalState) {
          modalSetState = setModalState;
          final liveState = ref.read(financeVmProvider).value ?? state;
          final cash = liveState.balances.cashBalance.clamp(0.0, double.infinity);
          final card = liveState.balances.cardBalance.clamp(0.0, double.infinity);
          final fromAvailable = from == 'card' ? card : cash;
          final toAvailable = to == 'card' ? card : cash;
          final parsedAmount = double.tryParse(
                amountController.text.replaceAll(',', '.'),
              ) ??
              0.0;
          final effectiveAmount =
              parsedAmount.clamp(0.0, fromAvailable).toDouble();
          final newCash = from == 'cash'
              ? math.max(0.0, cash - effectiveAmount)
              : cash + effectiveAmount;
          final newCard = from == 'card'
              ? math.max(0.0, card - effectiveAmount)
              : card + effectiveAmount;
          final reduce =
              MediaQuery.maybeOf(context)?.disableAnimations ?? false;

          String? validateAmount(String? value) {
            if (value == null || value.trim().isEmpty) {
              return 'El monto es requerido';
            }
            final parsed = double.tryParse(value.replaceAll(',', '.'));
            if (parsed == null || parsed <= 0) {
              return 'Debe ser un número positivo';
            }
            if (parsed > fromAvailable) {
              final fromName = from == 'card' ? 'Tarjeta' : 'Efectivo';
              return 'Saldo insuficiente en $fromName (disponible: Bs. ${fromAvailable.toStringAsFixed(2)})';
            }
            return null;
          }

          Future<void> submit() async {
            final validation = validateAmount(amountController.text);
            if (validation != null) {
              setModalState(() => amountError = validation);
              return;
            }
            final amount = double.parse(
              amountController.text.replaceAll(',', '.'),
            );
            final result = await ref
                .read(financeVmProvider.notifier)
                .transferBalances(amount: amount, fromType: from, toType: to);
            if (!context.mounted) return;
            if (result == null) {
              Navigator.of(context).pop();
              if (hostContext.mounted) {
                faroFinanceSnack(hostContext, '¡Transferencia completada!');
              }
            } else {
              faroFinanceSnack(context, result, error: true);
            }
          }

          Widget accountColumn({
            required String label,
            required String account,
            required double available,
            required bool alignEnd,
          }) {
            final isCash = account == 'cash';
            final icon = isCash
                ? MingCuteIcons.mgc_coin_line
                : MingCuteIcons.mgc_bank_card_line;
            final name = isCash ? 'Efectivo' : 'Tarjeta';
            return Column(
              crossAxisAlignment:
                  alignEnd ? CrossAxisAlignment.end : CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  label,
                  style: FaroText.microLabel.copyWith(
                    fontSize: 9,
                    color: FaroColors.ink.withValues(alpha: 0.62),
                  ),
                ),
                const SizedBox(height: 5),
                Row(
                  mainAxisAlignment:
                      alignEnd ? MainAxisAlignment.end : MainAxisAlignment.start,
                  children: <Widget>[
                    if (!alignEnd) ...<Widget>[
                      Icon(icon, size: 17, color: FaroColors.purpleInk),
                      const SizedBox(width: 5),
                    ],
                    Flexible(
                      child: Text(
                        name,
                        overflow: TextOverflow.ellipsis,
                        style: FaroText.titleSection.copyWith(
                          color: FaroColors.ink,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                    if (alignEnd) ...<Widget>[
                      const SizedBox(width: 5),
                      Icon(icon, size: 17, color: FaroColors.purpleInk),
                    ],
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  'Disp: ${financeFormatBs(available)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: FaroText.labelXs.copyWith(
                    fontSize: 9,
                    color: FaroColors.ink.withValues(alpha: 0.62),
                  ),
                ),
              ],
            );
          }

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: FaroColors.paperWarm,
                  borderRadius: BorderRadius.circular(FaroRadii.xl),
                  border: Border.all(color: FaroColors.hairline),
                ),
                child: Row(
                  children: <Widget>[
                    Expanded(
                      child: accountColumn(
                        label: 'ORIGEN',
                        account: from,
                        available: fromAvailable,
                        alignEnd: false,
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: FaroPressable(
                        key: const ValueKey('transfer_swap_button'),
                        onTap: () {
                          setModalState(() {
                            final temp = from;
                            from = to;
                            to = temp;
                            turns += 0.5;
                          });
                        },
                        semanticLabel: 'Intercambiar origen y destino',
                        scale: 0.96,
                        child: SizedBox(
                          width: 44,
                          height: 44,
                          child: Center(
                            child: Container(
                              width: 40,
                              height: 40,
                              decoration: const BoxDecoration(
                                color: FaroColors.ink,
                                shape: BoxShape.circle,
                              ),
                              child: AnimatedRotation(
                                turns: turns,
                                duration:
                                    reduce ? Duration.zero : FaroMotion.state,
                                curve: FaroMotion.ease,
                                child: const Icon(
                                  MingCuteIcons.mgc_transfer_3_line,
                                  color: FaroColors.paper,
                                  size: 19,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: accountColumn(
                        label: 'DESTINO',
                        account: to,
                        available: toAvailable,
                        alignEnd: true,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              FaroFinanceTextField(
                key: const ValueKey('transfer_amount_field'),
                controller: amountController,
                label: 'Monto a transferir (Bs.)',
                prefixText: 'Bs.',
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                errorText: amountError,
                onChanged: (_) {
                  if (amountError != null) {
                    setModalState(() => amountError = null);
                  }
                },
              ),
              const SizedBox(height: 6),
              Text(
                'Disponible ${financeFormatBs(fromAvailable)}',
                style: FaroText.labelXs.copyWith(
                  fontSize: 9.5,
                  color: FaroColors.ink.withValues(alpha: 0.62),
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: <Widget>[
                  for (final quick in <double>[100, 200, 300])
                    FaroFinanceAmountChip(
                      label: 'Bs. ${faroFinanceInputNumber(quick)}',
                      onTap: () {
                        amountController.text = faroFinanceInputNumber(quick);
                        amountController.selection = TextSelection.collapsed(
                          offset: amountController.text.length,
                        );
                        setModalState(() => amountError = null);
                      },
                    ),
                  FaroFinanceAmountChip(
                    label: 'Todo',
                    onTap: () {
                      amountController.text =
                          faroFinanceInputNumber(fromAvailable);
                      amountController.selection = TextSelection.collapsed(
                        offset: amountController.text.length,
                      );
                      setModalState(() => amountError = null);
                    },
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: FaroColors.paper,
                  borderRadius: BorderRadius.circular(FaroRadii.xl),
                  border: Border.all(color: FaroColors.hairline),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Text(
                      'Así quedan tus saldos',
                      style: FaroText.titleSection.copyWith(
                        fontSize: 12.5,
                        color: FaroColors.ink,
                      ),
                    ),
                    const SizedBox(height: 10),
                    _FaroBalancePreviewRow(
                      name: 'Efectivo',
                      from: financeFormatBs(cash),
                      to: financeFormatBs(newCash),
                      icon: MingCuteIcons.mgc_coin_line,
                    ),
                    const SizedBox(height: 8),
                    _FaroBalancePreviewRow(
                      name: 'Tarjeta',
                      from: financeFormatBs(card),
                      to: financeFormatBs(newCard),
                      icon: MingCuteIcons.mgc_bank_card_line,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Efectivo queda en ${financeFormatBs(newCash)} y Tarjeta en ${financeFormatBs(newCard)}.',
                      style: FaroText.labelXs.copyWith(
                        fontSize: 9.5,
                        color: FaroColors.ink.withValues(alpha: 0.72),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              Row(
                children: <Widget>[
                  Expanded(
                    child: FaroFinanceButton(
                      label: 'Cancelar',
                      variant: FaroFinanceButtonVariant.ghost,
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FaroFinanceButton(
                      key: const ValueKey('transfer_submit_button'),
                      label: 'Transferir',
                      onPressed: submit,
                    ),
                  ),
                ],
              ),
            ],
          );
        },
      );
    },
  );
  await future;
}

class _FaroBalancePreviewRow extends StatelessWidget {
  const _FaroBalancePreviewRow({
    required this.name,
    required this.from,
    required this.to,
    required this.icon,
  });

  final String name;
  final String from;
  final String to;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Container(
          width: 30,
          height: 30,
          decoration: BoxDecoration(
            color: FaroColors.lavender,
            borderRadius: BorderRadius.circular(FaroRadii.sm),
          ),
          child: Icon(icon, size: 15, color: FaroColors.purpleInk),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                name,
                style: FaroText.bodyMd.copyWith(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w900,
                  color: FaroColors.ink,
                ),
              ),
              Text(
                'desde $from',
                style: FaroText.labelXs.copyWith(
                  fontSize: 9,
                  color: FaroColors.ink.withValues(alpha: 0.62),
                ),
              ),
            ],
          ),
        ),
        Text(
          to,
          style: FaroText.bodyMd.copyWith(
            fontSize: 12,
            fontWeight: FontWeight.w900,
            color: FaroColors.ink,
          ),
        ),
      ],
    );
  }
}

// -----------------------------------------------------------------------------
// Adjust balances
// -----------------------------------------------------------------------------

Future<void> showFaroAdjustSheet(
  BuildContext hostContext,
  WidgetRef ref,
  FinanceState state,
) async {
  final cashController = TextEditingController(
    text: state.balances.cashBalance.toStringAsFixed(2),
  );
  final cardController = TextEditingController(
    text: state.balances.cardBalance.toStringAsFixed(2),
  );
  String? error;
  StateSetter? modalSetState;

  cashController.addListener(() => modalSetState?.call(() {}));
  cardController.addListener(() => modalSetState?.call(() {}));

  String deltaLabel(double current, String text) {
    final parsed = double.tryParse(text.trim().replaceAll(',', '.'));
    if (parsed == null) return 'Sin cambios';
    final diff = parsed - current;
    if (diff.abs() < 0.005) return 'Sin cambios';
    return '${diff > 0 ? '+' : '−'}${financeFormatBs(diff.abs())}';
  }

  double? parsedOrNull(String text) =>
      double.tryParse(text.trim().replaceAll(',', '.'));

  final future = showFaroFinanceSheet<void>(
    hostContext,
    title: 'Ajustar Saldos',
    subtitle: 'Sincronizá tus fondos con la realidad',
    leadingIcon: MingCuteIcons.mgc_settings_3_line,
    builder: (sheetContext) {
      return StatefulBuilder(
        builder: (context, setModalState) {
          modalSetState = setModalState;
          final cashDelta =
              deltaLabel(state.balances.cashBalance, cashController.text);
          final cardDelta =
              deltaLabel(state.balances.cardBalance, cardController.text);
          final parsedCash = parsedOrNull(cashController.text);
          final parsedCard = parsedOrNull(cardController.text);

          Future<void> submit() async {
            final cash = parsedOrNull(cashController.text);
            final card = parsedOrNull(cardController.text);
            if (cash == null || cash < 0 || card == null || card < 0) {
              setModalState(
                () => error = 'Ingresá montos válidos mayores o iguales a 0.',
              );
              return;
            }
            final result = await ref
                .read(financeVmProvider.notifier)
                .adjustBalances(newCashBalance: cash, newCardBalance: card);
            if (!context.mounted) return;
            if (result == null) {
              Navigator.of(context).pop();
              if (hostContext.mounted) {
                faroFinanceSnack(hostContext, '¡Saldos actualizados!');
              }
            } else {
              setModalState(() => error = result);
            }
          }

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: FaroColors.paperWarm,
                  borderRadius: BorderRadius.circular(FaroRadii.lg),
                  border: Border.all(color: FaroColors.hairline),
                ),
                child: Text(
                  'Qué hace este ajuste: corregí el saldo real de cada cuenta. La diferencia no se registra como gasto.',
                  style: FaroText.bodySm.copyWith(
                    color: FaroColors.ink.withValues(alpha: 0.78),
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              _FaroAdjustAccountCard(
                title: 'Efectivo',
                subtitle: 'Cuenta en mano',
                icon: MingCuteIcons.mgc_coin_line,
                current: state.balances.cashBalance,
                next: parsedCash,
                delta: cashDelta,
              ),
              const SizedBox(height: 10),
              FaroFinanceTextField(
                key: const ValueKey('adjust_cash_field'),
                controller: cashController,
                label: 'Nuevo saldo en Efectivo (Bs.)',
                prefixText: 'Bs.',
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                onChanged: (_) {
                  if (error != null) setModalState(() => error = null);
                },
              ),
              const SizedBox(height: 14),
              _FaroAdjustAccountCard(
                title: 'Tarjeta',
                subtitle: 'Cuenta bancaria',
                icon: MingCuteIcons.mgc_bank_card_line,
                current: state.balances.cardBalance,
                next: parsedCard,
                delta: cardDelta,
              ),
              const SizedBox(height: 10),
              FaroFinanceTextField(
                key: const ValueKey('adjust_card_field'),
                controller: cardController,
                label: 'Nuevo saldo en Tarjeta (Bs.)',
                prefixText: 'Bs.',
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                onChanged: (_) {
                  if (error != null) setModalState(() => error = null);
                },
              ),
              if (error != null) ...<Widget>[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: FaroColors.pinkSoft,
                    borderRadius: BorderRadius.circular(FaroRadii.lg),
                  ),
                  child: Row(
                    children: <Widget>[
                      const Icon(
                        MingCuteIcons.mgc_warning_line,
                        size: 16,
                        color: FaroColors.pinkInk,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          error!,
                          style: FaroText.bodySm.copyWith(
                            color: FaroColors.pinkInk,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 20),
              Row(
                children: <Widget>[
                  Expanded(
                    child: FaroFinanceButton(
                      label: 'Cancelar',
                      variant: FaroFinanceButtonVariant.ghost,
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FaroFinanceButton(
                      key: const ValueKey('adjust_submit_button'),
                      label: 'Guardar',
                      onPressed: submit,
                    ),
                  ),
                ],
              ),
            ],
          );
        },
      );
    },
  );
  await future;
}

class _FaroAdjustAccountCard extends StatelessWidget {
  const _FaroAdjustAccountCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.current,
    required this.next,
    required this.delta,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final double current;
  final double? next;
  final String delta;

  @override
  Widget build(BuildContext context) {
    final hasDelta = delta != 'Sin cambios';
    final positive = next != null && next! - current > 0;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: FaroColors.paper,
        borderRadius: BorderRadius.circular(FaroRadii.xl),
        border: Border.all(color: FaroColors.hairline),
      ),
      child: Row(
        children: <Widget>[
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: FaroColors.lavender,
              borderRadius: BorderRadius.circular(FaroRadii.sm),
            ),
            child: Icon(icon, size: 19, color: FaroColors.purpleInk),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Text(
                      title,
                      style: FaroText.titleSection.copyWith(
                        color: FaroColors.ink,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: FaroText.labelXs.copyWith(
                          fontSize: 9,
                          color: FaroColors.ink.withValues(alpha: 0.62),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  'Actual ${financeFormatBs(current)}',
                  style: FaroText.labelXs.copyWith(
                    fontSize: 9.5,
                    color: FaroColors.ink.withValues(alpha: 0.72),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: <Widget>[
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
                decoration: BoxDecoration(
                  color: hasDelta
                      ? (positive ? FaroColors.mint : FaroColors.pinkSoft)
                      : FaroColors.paperPill,
                  borderRadius: BorderRadius.circular(FaroRadii.full),
                ),
                child: Text(
                  delta,
                  style: FaroText.labelXs.copyWith(
                    fontSize: 8.5,
                    fontWeight: FontWeight.w900,
                    color: hasDelta
                        ? (positive
                            ? FaroColors.mintInk
                            : FaroColors.pinkInk)
                        : FaroColors.ink.withValues(alpha: 0.62),
                  ),
                ),
              ),
              const SizedBox(height: 3),
              Text(
                next == null ? 'Nuevo —' : 'Nuevo ${financeFormatBs(next!)}',
                style: FaroText.labelXs.copyWith(
                  fontSize: 9,
                  color: FaroColors.ink.withValues(alpha: 0.72),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// Storm limit
// -----------------------------------------------------------------------------

Future<void> showFaroStormLimitSheet(
  BuildContext hostContext,
  WidgetRef ref,
  FinanceState state,
) async {
  final controller = TextEditingController(
    text: (state.balances.stormLimit ?? 1000.0).toStringAsFixed(0),
  );
  String? limitError;
  StateSetter? modalSetState;

  controller.addListener(() => modalSetState?.call(() {}));

  String? validateLimit(String? value) {
    if (value == null || value.trim().isEmpty) return 'El monto es requerido';
    final parsed = double.tryParse(value.trim().replaceAll(',', '.'));
    if (parsed == null || parsed < 0) {
      return 'Debe ser un número válido >= 0';
    }
    return null;
  }

  final future = showFaroFinanceSheet<void>(
    hostContext,
    title: 'Límite de la Tormenta',
    subtitle: 'Tu límite mensual de gastos',
    leadingIcon: MingCuteIcons.mgc_steering_wheel_line,
    builder: (sheetContext) {
      return StatefulBuilder(
        builder: (context, setModalState) {
          modalSetState = setModalState;
          final liveState = ref.read(financeVmProvider).value ?? state;
          final parsedLimit =
              double.tryParse(controller.text.trim().replaceAll(',', '.'));
          final limit = parsedLimit ?? 0.0;
          final expense = liveState.monthExpense;
          final usage = limit > 0 ? expense / limit : (expense > 0 ? 1.0 : 0.0);
          final pct = (usage * 100).round();
          final remaining = limit - expense;
          final overLimit = usage > 1;
          final ringColor = overLimit
              ? FaroColors.pinkInk
              : (usage >= 0.8 ? FaroColors.orangeDeep : FaroColors.mintDeep);

          Future<void> submit() async {
            final validation = validateLimit(controller.text);
            if (validation != null) {
              setModalState(() => limitError = validation);
              return;
            }
            final value = double.parse(
              controller.text.trim().replaceAll(',', '.'),
            );
            final errorMessage = await ref
                .read(financeVmProvider.notifier)
                .updateStormLimit(value);
            if (!context.mounted) return;
            if (errorMessage == null) {
              Navigator.of(context).pop();
              if (hostContext.mounted) {
                faroFinanceSnack(
                  hostContext,
                  'Límite de alerta actualizado',
                );
              }
            } else {
              faroFinanceSnack(context, errorMessage, error: true);
            }
          }

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: FaroColors.purpleDeepest,
                  borderRadius: BorderRadius.circular(FaroRadii.xl),
                ),
                child: Row(
                  children: <Widget>[
                    FaroFinanceRing(
                      value: usage.clamp(0.0, 1.0).toDouble(),
                      size: 66,
                      strokeWidth: 7,
                      color: ringColor,
                      trackColor: FaroColors.paper.withValues(alpha: 0.24),
                      semanticLabel: '$pct por ciento usado',
                      child: Text(
                        '$pct%',
                        style: FaroText.bodyMd.copyWith(
                          fontSize: 13,
                          fontWeight: FontWeight.w900,
                          color: FaroColors.paper,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            overLimit ? 'Tormenta a la vista' : 'Marea bajo control',
                            style: FaroText.labelXs.copyWith(
                              fontSize: 9,
                              fontWeight: FontWeight.w900,
                              color: FaroColors.spark,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            '$pct% usado',
                            style: FaroText.titleSection.copyWith(
                              color: FaroColors.paper,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            'Cuando la tormenta se acerca, el Faro te avisa antes de que el mes se te vaya de las manos.',
                            style: FaroText.bodySm.copyWith(
                              fontSize: 10.5,
                              color: FaroColors.paper.withValues(alpha: 0.78),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: <Widget>[
                  Expanded(
                    child: _FaroLimitStat(
                      label: 'Gastaste',
                      value: financeFormatBs(expense),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _FaroLimitStat(
                      label: 'Límite',
                      value: financeFormatBs(limit),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _FaroLimitStat(
                      label: remaining >= 0 ? 'Restan' : 'Excedido',
                      value: financeFormatBs(remaining.abs()),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              FaroFinanceTextField(
                key: const ValueKey('storm_limit_field'),
                controller: controller,
                label: 'Monto de alerta (Bs.)',
                prefixText: 'Bs.',
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                errorText: limitError,
                onChanged: (_) {
                  if (limitError != null) {
                    setModalState(() => limitError = null);
                  }
                },
              ),
              const SizedBox(height: 12),
              Text(
                'Montos sugeridos',
                style: FaroText.bodySm.copyWith(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                  color: FaroColors.ink.withValues(alpha: 0.72),
                ),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: <Widget>[
                  for (final suggested in <double>[1000, 1200, 1500, 2000])
                    FaroFinanceAmountChip(
                      label: financeFormatBs(suggested).replaceAll(',00', ''),
                      onTap: () {
                        controller.text = faroFinanceInputNumber(suggested);
                        controller.selection = TextSelection.collapsed(
                          offset: controller.text.length,
                        );
                        setModalState(() => limitError = null);
                      },
                    ),
                ],
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: FaroColors.paperWarm,
                  borderRadius: BorderRadius.circular(FaroRadii.lg),
                  border: Border.all(color: FaroColors.hairline),
                ),
                child: Text(
                  '«Límite de la Tormenta» es como el Faro llama a tu tope mensual de gastos. Al guardar, el Faro de Gastos te avisa cuando un gasto te acerca al límite: te avisamos al 80 % y si superás el 100 %.',
                  style: FaroText.bodySm.copyWith(
                    color: FaroColors.ink.withValues(alpha: 0.78),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Row(
                children: <Widget>[
                  Expanded(
                    child: FaroFinanceButton(
                      label: 'Cancelar',
                      variant: FaroFinanceButtonVariant.ghost,
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FaroFinanceButton(
                      key: const ValueKey('storm_limit_submit'),
                      label: 'Guardar Límite',
                      onPressed: submit,
                    ),
                  ),
                ],
              ),
            ],
          );
        },
      );
    },
  );
  await future;
}

class _FaroLimitStat extends StatelessWidget {
  const _FaroLimitStat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
      decoration: BoxDecoration(
        color: FaroColors.paper,
        borderRadius: BorderRadius.circular(FaroRadii.md),
        border: Border.all(color: FaroColors.hairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            label,
            style: FaroText.labelXs.copyWith(
              fontSize: 8.5,
              color: FaroColors.ink.withValues(alpha: 0.62),
            ),
          ),
          const SizedBox(height: 3),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: FaroText.bodyMd.copyWith(
                fontSize: 11.5,
                fontWeight: FontWeight.w900,
                color: FaroColors.ink,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// Tide detail (income / expense)
// -----------------------------------------------------------------------------

Future<void> showFaroTideDetailSheet(
  BuildContext hostContext,
  FinanceState state, {
  required bool isIncome,
}) {
  return showFaroFinanceSheet<void>(
    hostContext,
    title: isIncome ? 'Ingresos' : 'Gastos',
    subtitle: 'Detalle de marea',
    leadingIcon: isIncome
        ? MingCuteIcons.mgc_trending_up_line
        : MingCuteIcons.mgc_trending_down_line,
    builder: (_) => _FaroTideDetailSheetBody(
      state: state,
      isIncome: isIncome,
    ),
  );
}

class _FaroTideDetailSheetBody extends StatefulWidget {
  const _FaroTideDetailSheetBody({
    required this.state,
    required this.isIncome,
  });

  final FinanceState state;
  final bool isIncome;

  @override
  State<_FaroTideDetailSheetBody> createState() =>
      _FaroTideDetailSheetBodyState();
}

class _FaroTideDetailSheetBodyState extends State<_FaroTideDetailSheetBody> {
  String _period = '3m';

  String get _type => widget.isIncome ? 'income' : 'expense';

  double _sumForMonth(int year, int month) {
    var total = 0.0;
    for (final tx in widget.state.transactions) {
      if (tx.type != _type) continue;
      if (tx.timestamp.year == year && tx.timestamp.month == month) {
        total += tx.amount;
      }
    }
    return total;
  }

  List<MapEntry<String, double>> _monthlyTotals(int months, DateTime now) {
    final result = <MapEntry<String, double>>[];
    for (var i = months - 1; i >= 0; i--) {
      final dt = DateTime(now.year, now.month - i, 1);
      result.add(
        MapEntry<String, double>(
          faroFinanceShortMonth(dt.month),
          _sumForMonth(dt.year, dt.month),
        ),
      );
    }
    return result;
  }

  List<MapEntry<Category?, double>> _topCategories(DateTime now) {
    final totals = <int, double>{};
    for (final tx in widget.state.transactions) {
      if (tx.type != _type) continue;
      if (tx.timestamp.year != now.year || tx.timestamp.month != now.month) {
        continue;
      }
      totals[tx.categoryId] = (totals[tx.categoryId] ?? 0) + tx.amount;
    }
    final byId = widget.state.categoryById;
    final entries = totals.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return entries
        .take(5)
        .map((entry) => MapEntry<Category?, double>(byId[entry.key], entry.value))
        .toList();
  }

  String _compactBs(double amount) {
    final digits = amount.abs().round().toString();
    final grouped = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) grouped.write('.');
      grouped.write(digits[i]);
    }
    return 'Bs. $grouped';
  }

  @override
  Widget build(BuildContext context) {
    final now = widget.state.now ?? DateTime.now();
    final thisMonth = _sumForMonth(now.year, now.month);
    final prev = DateTime(now.year, now.month - 1, 1);
    final prevMonth = _sumForMonth(prev.year, prev.month);
    final diff = thisMonth - prevMonth;
    final diffPct = prevMonth > 0 ? (diff / prevMonth) * 100 : null;
    final diffColor = widget.isIncome
        ? (diff >= 0 ? FaroColors.mintDeep : FaroColors.pinkInk)
        : (diff <= 0 ? FaroColors.mintDeep : FaroColors.pinkInk);
    final barColor =
        widget.isIncome ? FaroColors.mintDeep : FaroColors.orangeDeep;
    final barEnd = widget.isIncome ? FaroColors.mint : FaroColors.butter;
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;

    final months = _period == '3m' ? 3 : 6;
    final totals = _monthlyTotals(months, now);
    final maxValue = totals.fold<double>(
      0,
      (current, entry) => math.max(current, entry.value),
    );
    final average = totals.isEmpty
        ? 0.0
        : totals.fold<double>(0, (sum, entry) => sum + entry.value) /
            totals.length;
    MapEntry<String, double>? peak;
    for (final entry in totals) {
      if (peak == null || entry.value > peak.value) peak = entry;
    }
    final categories = _topCategories(now);
    final maxCat = categories.isEmpty ? 0.0 : categories.first.value;
    final hasCurrent = thisMonth > 0;
    final lastEntry = totals.last;
    final previousEntry = totals.length > 1 ? totals[totals.length - 2] : null;
    final directionUp = diff >= 0;
    final tideCaption = previousEntry == null
        ? 'Marea del mes en curso.'
        : '${lastEntry.key} ${directionUp ? 'subió' : 'bajó'} ${financeFormatBs(diff.abs())}${diffPct == null ? '' : ' (${faroFinanceSignedPercent(diffPct)} %)'} vs. ${previousEntry.key} · la marea viene ${directionUp ? 'creciendo' : 'bajando'}.';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(
              child: _FaroTideSummary(
                label: 'Este mes',
                value: financeFormatBs(thisMonth),
                valueColor: FaroColors.ink,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _FaroTideSummary(
                label: 'Mes anterior',
                value: financeFormatBs(prevMonth),
                valueColor: FaroColors.ink.withValues(alpha: 0.72),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _FaroTideSummary(
                label: 'Diferencia',
                value:
                    '${diff >= 0 ? '+' : '−'}${financeFormatBs(diff.abs())}',
                valueColor: diffColor,
                extra: diffPct == null
                    ? null
                    : '${faroFinanceSignedPercent(diffPct)} %',
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        FaroFinanceSegmented(
          keyPrefix: 'tide_period',
          selected: _period,
          onChanged: (value) => setState(() => _period = value),
          options: const <FaroFinanceSegmentOption>[
            FaroFinanceSegmentOption(
              value: '3m',
              label: '3 meses',
              icon: Icons.calendar_view_month_rounded,
            ),
            FaroFinanceSegmentOption(
              value: '6m',
              label: '6 meses',
              icon: Icons.calendar_month_rounded,
            ),
          ],
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
          decoration: BoxDecoration(
            color: FaroColors.paperWarm,
            borderRadius: BorderRadius.circular(FaroRadii.xl),
            border: Border.all(color: FaroColors.hairline),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      '${widget.isIncome ? 'Ingresos' : 'Gastos'} por mes',
                      style: FaroText.titleSection.copyWith(
                        fontSize: 12.5,
                        color: FaroColors.ink,
                      ),
                    ),
                  ),
                  AnimatedSwitcher(
                    duration: reduce ? Duration.zero : FaroMotion.state,
                    switchInCurve: FaroMotion.ease,
                    switchOutCurve: FaroMotion.ease,
                    child: Text(
                      '$months ${months == 1 ? 'mes' : 'meses'} · Media ${_compactBs(average)}',
                      key: ValueKey<String>('tide_avg_$months'),
                      style: FaroText.labelXs.copyWith(
                        fontSize: 8.5,
                        color: FaroColors.ink.withValues(alpha: 0.62),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              if (peak != null && peak.value > 0)
                Text(
                  'Pico ${peak.key} · ${_compactBs(peak.value)}',
                  style: FaroText.labelXs.copyWith(
                    fontSize: 9,
                    fontWeight: FontWeight.w900,
                    color: barColor,
                  ),
                ),
              const SizedBox(height: 10),
              SizedBox(
                key: const ValueKey('tide_chart'),
                height: 142,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: <Widget>[
                    for (final entry in totals)
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: <Widget>[
                            Expanded(
                              child: Align(
                                alignment: Alignment.bottomCenter,
                                child: AnimatedContainer(
                                  key: ValueKey<String>(
                                    'tide_bar_${entry.key}_$_period',
                                  ),
                                  duration: reduce
                                      ? Duration.zero
                                      : FaroMotion.state,
                                  curve: FaroMotion.barsCurve,
                                  width: 18,
                                  height: maxValue > 0
                                      ? 8 + (entry.value / maxValue) * 92
                                      : 8,
                                  margin:
                                      const EdgeInsets.symmetric(horizontal: 6),
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      begin: Alignment.bottomCenter,
                                      end: Alignment.topCenter,
                                      colors: <Color>[barColor, barEnd],
                                    ),
                                    borderRadius: const BorderRadius.vertical(
                                      top: Radius.circular(8),
                                      bottom: Radius.circular(4),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              entry.key,
                              style: FaroText.labelXs.copyWith(
                                fontSize: 8.5,
                                color: FaroColors.ink.withValues(alpha: 0.62),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              AnimatedSwitcher(
                duration: reduce ? Duration.zero : FaroMotion.state,
                switchInCurve: FaroMotion.ease,
                switchOutCurve: FaroMotion.ease,
                child: Text(
                  tideCaption,
                  key: ValueKey<String>('tide_caption_${_period}_$directionUp'),
                  style: FaroText.labelXs.copyWith(
                    fontSize: 9,
                    color: FaroColors.ink.withValues(alpha: 0.72),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        Row(
          children: <Widget>[
            Expanded(
              child: Text(
                'Top categorías',
                style: FaroText.titleSection.copyWith(
                  color: FaroColors.ink,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
            Text(
              'Total ${financeFormatBs(thisMonth)}',
              style: FaroText.labelXs.copyWith(
                fontSize: 9,
                color: FaroColors.ink.withValues(alpha: 0.62),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (!hasCurrent || categories.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Text(
              'Sin movimientos este mes',
              style: FaroText.bodyMd.copyWith(
                color: FaroColors.ink.withValues(alpha: 0.72),
              ),
            ),
          )
        else
          for (var i = 0; i < categories.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          categories[i].key?.name ?? 'Sin categoría',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: FaroText.bodyMd.copyWith(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: FaroColors.ink,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        financeFormatBs(categories[i].value),
                        style: FaroText.bodyMd.copyWith(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w900,
                          color: FaroColors.ink,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    thisMonth > 0
                        ? '${(categories[i].value / thisMonth * 100).round()} % del total'
                        : '',
                    style: FaroText.labelXs.copyWith(
                      fontSize: 8.5,
                      color: FaroColors.ink.withValues(alpha: 0.62),
                    ),
                  ),
                  const SizedBox(height: 5),
                  FaroFinanceGrowBar(
                    fraction: maxCat > 0 ? categories[i].value / maxCat : 0,
                    color: categories[i].key == null
                        ? barColor
                        : faroCategoryColor(
                            categories[i].key!.name,
                            categories[i].key!.color == null
                                ? null
                                : Color(categories[i].key!.color!),
                          ),
                    height: 6,
                    index: i,
                    staggerMilliseconds: 70,
                  ),
                ],
              ),
            ),
      ],
    );
  }
}

class _FaroTideSummary extends StatelessWidget {
  const _FaroTideSummary({
    required this.label,
    required this.value,
    required this.valueColor,
    this.extra,
  });

  final String label;
  final String value;
  final Color valueColor;
  final String? extra;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
      decoration: BoxDecoration(
        color: FaroColors.paper,
        borderRadius: BorderRadius.circular(FaroRadii.md),
        border: Border.all(color: FaroColors.hairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: FaroText.labelXs.copyWith(
              fontSize: 8.5,
              color: FaroColors.ink.withValues(alpha: 0.62),
            ),
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: FaroText.labelXs.copyWith(
                fontSize: 11,
                fontWeight: FontWeight.w900,
                color: valueColor,
              ),
            ),
          ),
          if (extra != null)
            Text(
              extra!,
              style: FaroText.labelXs.copyWith(
                fontSize: 8,
                color: valueColor,
              ),
            ),
        ],
      ),
    );
  }
}
