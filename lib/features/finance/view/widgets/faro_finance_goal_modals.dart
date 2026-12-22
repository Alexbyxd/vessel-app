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
// New savings goal
// -----------------------------------------------------------------------------

Future<void> showFaroAddGoalSheet(
  BuildContext hostContext,
  WidgetRef ref, {
  ValueChanged<int>? onCreated,
}) async {
  final nameController = TextEditingController();
  final targetController = TextEditingController();
  DateTime? targetDate;
  String? dateError;
  String? nameError;
  String? targetAmountError;
  StateSetter? modalSetState;

  nameController
      .addListener(() => modalSetState?.call(() {}));
  targetController
      .addListener(() => modalSetState?.call(() {}));

  String? validateName(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'El nombre de la meta es requerido';
    }
    return null;
  }

  String? validateTargetAmount(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'El monto es requerido';
    }
    final parsed = double.tryParse(value.replaceAll(',', '.'));
    if (parsed == null || parsed <= 0) return 'Debe ser un número positivo';
    return null;
  }

  final future = showFaroFinanceSheet<void>(
    hostContext,
    title: 'Nueva Meta de Ahorro',
    subtitle: 'Dale un rumbo a tu próximo ahorro',
    leadingIcon: MingCuteIcons.mgc_flag_3_line,
    builder: (sheetContext) {
      return StatefulBuilder(
        builder: (context, setModalState) {
          modalSetState = setModalState;
          final parsedTarget =
              double.tryParse(targetController.text.replaceAll(',', '.')) ??
                  0.0;
          final today = DateTime.now();
          final todayMidnight = DateTime(today.year, today.month, today.day);
          final validDate =
              targetDate != null && !targetDate!.isBefore(todayMidnight);
          final days = validDate
              ? targetDate!.difference(todayMidnight).inDays
              : 0;
          final months = validDate ? math.max(1, (days / 30.44).ceil()) : 0;
          final monthly = months > 0 && parsedTarget > 0
              ? parsedTarget / months
              : 0.0;
          final dateLabel = targetDate == null
              ? 'Seleccionar fecha'
              : faroFinanceLongDate(targetDate!, includeYear: true);
          final nameValue = nameController.text.trim();

          Future<void> pickDate() async {
            final date = await showDatePicker(
              context: context,
              initialDate: (targetDate == null ||
                      targetDate!.isBefore(todayMidnight))
                  ? today.add(const Duration(days: 30))
                  : targetDate!,
              firstDate: todayMidnight,
              lastDate: DateTime(2100),
              selectableDayPredicate: (day) => !day.isBefore(todayMidnight),
            );
            if (date == null) return;
            final normalized = DateTime(date.year, date.month, date.day);
            setModalState(() {
              targetDate = normalized;
              dateError = normalized.isBefore(todayMidnight)
                  ? 'La fecha no puede estar en el pasado'
                  : null;
            });
          }

          Future<void> submit() async {
            final now = DateTime.now();
            final todayMid = DateTime(now.year, now.month, now.day);
            if (targetDate == null) {
              setModalState(
                () => dateError = 'Por favor selecciona una fecha objetivo',
              );
              return;
            }
            if (targetDate!.isBefore(todayMid)) {
              setModalState(
                () => dateError = 'La fecha no puede estar en el pasado',
              );
              return;
            }
            final nameValidationError = validateName(nameController.text);
            final amountValidationError =
                validateTargetAmount(targetController.text);
            if (nameValidationError != null || amountValidationError != null) {
              setModalState(() {
                nameError = nameValidationError;
                targetAmountError = amountValidationError;
              });
              return;
            }
            final (newGoalId, error) = await ref
                .read(financeVmProvider.notifier)
                .addSavingsGoal(
                  name: nameController.text.trim(),
                  targetAmount: double.parse(
                    targetController.text.replaceAll(',', '.'),
                  ),
                  targetDate: targetDate!,
                );
            if (!context.mounted) return;
            if (newGoalId != null) {
              Navigator.of(context).pop();
              if (hostContext.mounted) {
                faroFinanceSnack(hostContext, '¡Meta de ahorro creada!');
              }
              onCreated?.call(newGoalId);
            } else if (error != null) {
              faroFinanceSnack(context, error, error: true);
            }
          }

          return KeyedSubtree(
            key: const ValueKey('goal_form_map'),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                FaroFinanceTextField(
                  key: const ValueKey('goal_name_field'),
                  controller: nameController,
                  label: 'Nombre de la meta',
                  errorText: nameError,
                  onChanged: (_) {
                    if (nameError != null) {
                      setModalState(() => nameError = null);
                    }
                  },
                ),
                const SizedBox(height: 12),
                FaroFinanceTextField(
                  key: const ValueKey('goal_target_field'),
                  controller: targetController,
                  label: 'Monto objetivo',
                  prefixText: 'Bs.',
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  errorText: targetAmountError,
                  onChanged: (_) {
                    if (targetAmountError != null) {
                      setModalState(() => targetAmountError = null);
                    }
                  },
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: <Widget>[
                    for (final quick in <double>[500, 1000, 1500, 2000])
                      FaroFinanceAmountChip(
                        label: faroFinanceInputNumber(quick),
                        onTap: () {
                          targetController.text =
                              faroFinanceInputNumber(quick);
                          targetController.selection = TextSelection.collapsed(
                            offset: targetController.text.length,
                          );
                          setModalState(() => targetAmountError = null);
                        },
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  'Fecha objetivo',
                  style: FaroText.bodySm.copyWith(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    color: FaroColors.ink.withValues(alpha: 0.72),
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: FaroPressable(
                        key: const ValueKey('goal_date_field'),
                        onTap: pickDate,
                        semanticLabel: 'Seleccionar fecha objetivo',
                        scale: 0.985,
                        child: Container(
                          constraints: const BoxConstraints(minHeight: 48),
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          decoration: BoxDecoration(
                            color: FaroColors.paper,
                            borderRadius: BorderRadius.circular(FaroRadii.lg),
                            border: Border.all(
                              color: dateError != null
                                  ? FaroColors.pinkInk
                                  : FaroColors.hairline,
                              width: dateError != null ? 1.5 : 1,
                            ),
                          ),
                          child: Row(
                            children: <Widget>[
                              Icon(
                                MingCuteIcons.mgc_calendar_line,
                                size: 18,
                                color: dateError != null
                                    ? FaroColors.pinkInk
                                    : FaroColors.ink,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  dateLabel,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: FaroText.bodyMd.copyWith(
                                    fontSize: 13,
                                    color: targetDate == null
                                        ? FaroColors.ink.withValues(alpha: 0.45)
                                        : FaroColors.ink,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    if (validDate) ...<Widget>[
                      const SizedBox(width: 8),
                      Container(
                        height: 44,
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        decoration: BoxDecoration(
                          color: FaroColors.lavender,
                          borderRadius: BorderRadius.circular(FaroRadii.full),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            const Icon(
                              MingCuteIcons.mgc_time_line,
                              size: 14,
                              color: FaroColors.purpleInk,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              '$months ${months == 1 ? 'mes' : 'meses'}',
                              style: FaroText.labelXs.copyWith(
                                fontSize: 10,
                                fontWeight: FontWeight.w900,
                                color: FaroColors.purpleInk,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
                if (dateError != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 6, left: 4),
                    child: Semantics(
                      liveRegion: true,
                      child: Text(
                        dateError!,
                        style: FaroText.bodySm.copyWith(
                          color: FaroColors.pinkInk,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: FaroColors.paperWarm,
                    borderRadius: BorderRadius.circular(FaroRadii.xl),
                    border: Border.all(color: FaroColors.hairline),
                  ),
                  child: Row(
                    children: <Widget>[
                      FaroFinanceRing(
                        key: const ValueKey('goal_preview_ring'),
                        value: 0,
                        size: 54,
                        strokeWidth: 5.5,
                        color: FaroColors.lavenderDeep,
                        trackColor: FaroColors.paper,
                        child: Text(
                          '0%',
                          style: FaroText.labelXs.copyWith(
                            fontSize: 10,
                            fontWeight: FontWeight.w900,
                            color: FaroColors.ink,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              nameValue.isEmpty ? 'Tu próxima isla' : nameValue,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: FaroText.titleSection.copyWith(
                                color: FaroColors.ink,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              'Meta ${parsedTarget > 0 ? financeFormatBs(parsedTarget) : 'Bs. 0,00'}',
                              style: FaroText.bodySm.copyWith(
                                fontWeight: FontWeight.w800,
                                color: FaroColors.ink.withValues(alpha: 0.78),
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              validDate && monthly > 0
                                  ? '$months ${months == 1 ? 'mes' : 'meses'} de ahorro · ${financeFormatBs(monthly)} por mes'
                                  : 'Elegí una fecha para ver tu ritmo mensual',
                              style: FaroText.labelXs.copyWith(
                                fontSize: 9.5,
                                color: FaroColors.ink.withValues(alpha: 0.62),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                FaroFinanceButton(
                  key: const ValueKey('goal_submit_button'),
                  label: 'Crear Meta',
                  icon: MingCuteIcons.mgc_flag_3_line,
                  onPressed: submit,
                ),
              ],
            ),
          );
        },
      );
    },
  );
  await future;
}

// -----------------------------------------------------------------------------
// Allocate savings
// -----------------------------------------------------------------------------

Future<void> showFaroAllocateSheet(
  BuildContext hostContext,
  WidgetRef ref,
  SavingsGoal goal,
) async {
  final amountController = TextEditingController();
  var source = 'cash';
  String? amountError;
  StateSetter? modalSetState;
  final deficit = math.max(0.0, goal.targetAmount - goal.savedAmount);

  amountController.addListener(() => modalSetState?.call(() {}));

  String? validateAmount(String? value) {
    if (value == null || value.trim().isEmpty) return 'Monto requerido';
    final parsed = double.tryParse(value.replaceAll(',', '.'));
    if (parsed == null || parsed <= 0) return 'Debe ser un número positivo';
    if (parsed > deficit) {
      return 'No podés asignar más de lo requerido (Bs. ${deficit.toStringAsFixed(2)})';
    }
    return null;
  }

  final future = showFaroFinanceSheet<void>(
    hostContext,
    title: 'Asignar a ${goal.name}',
    subtitle: 'Sumá al rumbo de tu meta',
    leadingIcon: MingCuteIcons.mgc_coin_line,
    builder: (sheetContext) {
      return StatefulBuilder(
        builder: (context, setModalState) {
          modalSetState = setModalState;
          final liveState = ref.read(financeVmProvider).value;
          final cash = (liveState?.balances.cashBalance ?? 0)
              .clamp(0.0, double.infinity);
          final card = (liveState?.balances.cardBalance ?? 0)
              .clamp(0.0, double.infinity);
          final available = source == 'card' ? card : cash;
          final sourceName = source == 'card' ? 'Tarjeta' : 'Efectivo';
          final parsedAmount = double.tryParse(
                amountController.text.replaceAll(',', '.'),
              ) ??
              0.0;
          final effectiveAmount =
              parsedAmount.clamp(0.0, math.max(0.0, deficit)).toDouble();
          final currentProgress = goal.targetAmount > 0
              ? (goal.savedAmount / goal.targetAmount).clamp(0.0, 1.0)
              : 0.0;
          final nextProgress = goal.targetAmount > 0
              ? ((goal.savedAmount + effectiveAmount) / goal.targetAmount)
                  .clamp(0.0, 1.0)
              : 0.0;
          final currentPct = (currentProgress * 100).round();
          final nextPct = (nextProgress * 100).round();
          final suggestion = deficit <= 0
              ? 0.0
              : math.min(deficit, 200.0);
          final suggestionPct = goal.targetAmount > 0
              ? (((goal.savedAmount + suggestion) / goal.targetAmount) * 100)
                  .round()
                  .clamp(0, 100)
              : 0;
          final todoAmount = math.min(deficit, available);

          Future<void> submit() async {
            final validationError = validateAmount(amountController.text);
            if (validationError != null) {
              setModalState(() => amountError = validationError);
              return;
            }
            final amount = double.parse(
              amountController.text.replaceAll(',', '.'),
            );
            final errorMessage = await ref
                .read(financeVmProvider.notifier)
                .allocateSavings(
                  goalId: goal.id,
                  amount: amount,
                  sourceBalanceType: source,
                );
            if (!context.mounted) return;
            if (errorMessage == null) {
              Navigator.of(context).pop();
              if (hostContext.mounted) {
                faroFinanceSnack(hostContext, '¡Fondos asignados con éxito!');
              }
            } else {
              faroFinanceSnack(context, errorMessage, error: true);
            }
          }

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: FaroColors.lavender,
                  borderRadius: BorderRadius.circular(FaroRadii.xl),
                ),
                child: Row(
                  children: <Widget>[
                    FaroFinanceRing(
                      value: currentProgress,
                      size: 52,
                      strokeWidth: 5.5,
                      color: FaroColors.lavenderDeep,
                      trackColor: FaroColors.paper.withValues(alpha: 0.78),
                      child: Text(
                        '$currentPct%',
                        style: FaroText.labelXs.copyWith(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w900,
                          color: FaroColors.ink,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            goal.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: FaroText.titleSection.copyWith(
                              color: FaroColors.ink,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            '${financeFormatBs(goal.savedAmount)} de ${financeFormatBs(goal.targetAmount)}',
                            style: FaroText.bodySm.copyWith(
                              fontWeight: FontWeight.w800,
                              color: FaroColors.ink.withValues(alpha: 0.78),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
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
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: Text(
                            'Nuevo progreso',
                            style: FaroText.labelXs.copyWith(
                              fontSize: 9.5,
                              color: FaroColors.ink.withValues(alpha: 0.62),
                            ),
                          ),
                        ),
                        Text(
                          '$currentPct% → $nextPct%',
                          style: FaroText.bodyMd.copyWith(
                            fontWeight: FontWeight.w900,
                            color: FaroColors.ink,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    FaroFinanceGrowBar(
                      fraction: nextProgress,
                      color: FaroColors.lavenderDeep,
                      trackColor: FaroColors.surfaceContainer,
                      height: 8,
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: _FaroProgressCompare(
                            label: 'Actual',
                            percent: '$currentPct%',
                            active: false,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _FaroProgressCompare(
                            label: 'Después de asignar',
                            percent: '$nextPct%',
                            active: true,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'Origen',
                style: FaroText.bodySm.copyWith(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                  color: FaroColors.ink.withValues(alpha: 0.72),
                ),
              ),
              const SizedBox(height: 6),
              FaroFinanceSegmented(
                keyPrefix: 'allocate_source',
                selected: source,
                onChanged: (value) => setModalState(() => source = value),
                options: const <FaroFinanceSegmentOption>[
                  FaroFinanceSegmentOption(
                    value: 'cash',
                    label: 'Efectivo',
                    icon: MingCuteIcons.mgc_coin_line,
                  ),
                  FaroFinanceSegmentOption(
                    value: 'card',
                    label: 'Tarjeta',
                    icon: MingCuteIcons.mgc_bank_card_line,
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                '$sourceName disponible: ${financeFormatBs(available)}',
                style: FaroText.labelXs.copyWith(
                  fontSize: 9.5,
                  color: FaroColors.ink.withValues(alpha: 0.62),
                ),
              ),
              const SizedBox(height: 12),
              FaroFinanceTextField(
                key: const ValueKey('allocate_amount_field'),
                controller: amountController,
                label: 'Monto a asignar',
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
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: <Widget>[
                  for (final quick in <double>[100, 200, 500])
                    FaroFinanceAmountChip(
                      label: faroFinanceInputNumber(quick),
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
                          faroFinanceInputNumber(todoAmount);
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
                  color: FaroColors.butter,
                  borderRadius: BorderRadius.circular(FaroRadii.lg),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    const Icon(
                      MingCuteIcons.mgc_compass_2_line,
                      size: 18,
                      color: FaroColors.ink,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            'Consejo del Timonel',
                            style: FaroText.titleSection.copyWith(
                              fontSize: 12.5,
                              color: FaroColors.ink,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            suggestion > 0
                                ? 'Con ${financeFormatBs(suggestion)} esta semana llegás al $suggestionPct% de la meta antes de fin de mes.'
                                : 'La meta ya está completa; podés crear una nueva isla en tu Archipiélago.',
                            style: FaroText.bodySm.copyWith(
                              color: FaroColors.ink.withValues(alpha: 0.82),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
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
                      key: const ValueKey('allocate_submit_button'),
                      label: 'Asignar',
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

class _FaroProgressCompare extends StatelessWidget {
  const _FaroProgressCompare({
    required this.label,
    required this.percent,
    required this.active,
  });

  final String label;
  final String percent;
  final bool active;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: active ? FaroColors.lavender : FaroColors.paperWarm,
        borderRadius: BorderRadius.circular(FaroRadii.md),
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
          const SizedBox(height: 2),
          Text(
            percent,
            style: FaroText.titleSection.copyWith(
              color: FaroColors.ink,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// Withdraw savings
// -----------------------------------------------------------------------------

Future<void> showFaroWithdrawSheet(
  BuildContext hostContext,
  WidgetRef ref,
  SavingsGoal goal,
) async {
  if (goal.savedAmount <= 0) {
    faroFinanceSnack(
      hostContext,
      'Esta meta no tiene fondos acumulados para retirar.',
      error: true,
    );
    return;
  }
  final amountController = TextEditingController();
  var target = 'cash';
  String? amountError;
  StateSetter? modalSetState;

  amountController.addListener(() => modalSetState?.call(() {}));

  String? validateAmount(String? value) {
    if (value == null || value.trim().isEmpty) return 'Monto requerido';
    final parsed = double.tryParse(value.replaceAll(',', '.'));
    if (parsed == null || parsed <= 0) return 'Debe ser un número positivo';
    if (parsed > goal.savedAmount) {
      return 'No podés retirar más de lo ahorrado (Bs. ${goal.savedAmount.toStringAsFixed(2)})';
    }
    return null;
  }

  final future = showFaroFinanceSheet<void>(
    hostContext,
    title: 'Retirar de ${goal.name}',
    subtitle: 'Sacá solo lo que necesitás',
    leadingIcon: MingCuteIcons.mgc_wallet_4_line,
    builder: (sheetContext) {
      return StatefulBuilder(
        builder: (context, setModalState) {
          modalSetState = setModalState;
          final parsedAmount = double.tryParse(
                amountController.text.replaceAll(',', '.'),
              ) ??
              0.0;
          final effectiveAmount =
              parsedAmount.clamp(0.0, goal.savedAmount).toDouble();
          final nextSaved = math.max(0.0, goal.savedAmount - effectiveAmount);
          final nextProgress = goal.targetAmount > 0
              ? (nextSaved / goal.targetAmount).clamp(0.0, 1.0)
              : 0.0;
          final nextPct = (nextProgress * 100).round();
          final currentProgress = goal.targetAmount > 0
              ? (goal.savedAmount / goal.targetAmount).clamp(0.0, 1.0)
              : 0.0;
          final currentPct = (currentProgress * 100).round();

          Future<void> submit() async {
            final validationError = validateAmount(amountController.text);
            if (validationError != null) {
              setModalState(() => amountError = validationError);
              return;
            }
            final amount = double.parse(
              amountController.text.replaceAll(',', '.'),
            );
            final errorMessage = await ref
                .read(financeVmProvider.notifier)
                .withdrawSavings(
                  goalId: goal.id,
                  amount: amount,
                  targetBalanceType: target,
                );
            if (!context.mounted) return;
            if (errorMessage == null) {
              Navigator.of(context).pop();
              if (hostContext.mounted) {
                faroFinanceSnack(hostContext, '¡Fondos retirados con éxito!');
              }
            } else {
              faroFinanceSnack(context, errorMessage, error: true);
            }
          }

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: FaroColors.paperWarm,
                  borderRadius: BorderRadius.circular(FaroRadii.xl),
                  border: Border.all(color: FaroColors.hairline),
                ),
                child: Row(
                  children: <Widget>[
                    FaroFinanceRing(
                      value: currentProgress,
                      size: 54,
                      strokeWidth: 5.5,
                      color: FaroColors.lavenderDeep,
                      trackColor: FaroColors.paper,
                      child: Text(
                        '$currentPct%',
                        style: FaroText.labelXs.copyWith(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w900,
                          color: FaroColors.ink,
                        ),
                      ),
                    ),
                    const SizedBox(width: 11),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            'Disponible para retirar',
                            style: FaroText.labelXs.copyWith(
                              fontSize: 9,
                              color: FaroColors.ink.withValues(alpha: 0.62),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            financeFormatBs(goal.savedAmount),
                            style: FaroText.titleSection.copyWith(
                              color: FaroColors.ink,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${goal.name} · $currentPct% de la meta',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: FaroText.labelXs.copyWith(
                              fontSize: 9,
                              color: FaroColors.ink.withValues(alpha: 0.62),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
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
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: Text(
                            'Cómo queda la meta',
                            style: FaroText.labelXs.copyWith(
                              fontSize: 9.5,
                              color: FaroColors.ink.withValues(alpha: 0.62),
                            ),
                          ),
                        ),
                        Text(
                          '$currentPct% → $nextPct%',
                          style: FaroText.bodyMd.copyWith(
                            fontWeight: FontWeight.w900,
                            color: FaroColors.ink,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    FaroFinanceGrowBar(
                      fraction: nextProgress,
                      color: FaroColors.lavenderDeep,
                      trackColor: FaroColors.surfaceContainer,
                      height: 8,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'La meta vuelve a $nextPct% (${financeFormatBs(nextSaved)} de ${financeFormatBs(goal.targetAmount)}).',
                      style: FaroText.bodySm.copyWith(
                        color: FaroColors.ink,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'Destino del retiro',
                style: FaroText.bodySm.copyWith(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                  color: FaroColors.ink.withValues(alpha: 0.72),
                ),
              ),
              const SizedBox(height: 6),
              FaroFinanceSegmented(
                keyPrefix: 'withdraw_target',
                selected: target,
                onChanged: (value) => setModalState(() => target = value),
                options: const <FaroFinanceSegmentOption>[
                  FaroFinanceSegmentOption(
                    value: 'cash',
                    label: 'Efectivo',
                    icon: MingCuteIcons.mgc_coin_line,
                  ),
                  FaroFinanceSegmentOption(
                    value: 'card',
                    label: 'Tarjeta',
                    icon: MingCuteIcons.mgc_bank_card_line,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              FaroFinanceTextField(
                key: const ValueKey('withdraw_amount_field'),
                controller: amountController,
                label: 'Monto a retirar',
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
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: <Widget>[
                  for (final quick in <double>[50, 100, 200])
                    FaroFinanceAmountChip(
                      label: faroFinanceInputNumber(quick),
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
                          faroFinanceInputNumber(goal.savedAmount);
                      amountController.selection = TextSelection.collapsed(
                        offset: amountController.text.length,
                      );
                      setModalState(() => amountError = null);
                    },
                  ),
                ],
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
                      key: const ValueKey('withdraw_submit_button'),
                      label: 'Retirar',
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

// -----------------------------------------------------------------------------
// Delete goal dialog
// -----------------------------------------------------------------------------

Future<void> showFaroDeleteGoalDialog(
  BuildContext hostContext,
  WidgetRef ref,
  SavingsGoal goal,
) async {
  final reduce = MediaQuery.maybeOf(hostContext)?.disableAnimations ?? false;
  await showGeneralDialog<void>(
    context: hostContext,
    barrierDismissible: true,
    barrierLabel: 'Cerrar',
    barrierColor: FaroColors.ink.withValues(alpha: 0.42),
    transitionDuration: reduce ? Duration.zero : FaroMotion.sheet,
    pageBuilder: (dialogContext, _, _) {
      final progress = goal.targetAmount > 0
          ? (goal.savedAmount / goal.targetAmount).clamp(0.0, 1.0)
          : 0.0;
      return SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Semantics(
              container: true,
              explicitChildNodes: true,
              scopesRoute: true,
              namesRoute: true,
              label: '¿Eliminar Meta?',
              child: AlertDialog(
                key: const ValueKey('delete_goal_dialog'),
                backgroundColor: FaroColors.surface,
                surfaceTintColor: Colors.transparent,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(34),
                ),
                titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
                contentPadding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                actionsPadding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                title: Row(
                  children: <Widget>[
                    Container(
                      width: 34,
                      height: 34,
                      decoration: const BoxDecoration(
                        color: FaroColors.pinkSoft,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        MingCuteIcons.mgc_delete_2_line,
                        size: 17,
                        color: FaroColors.pinkInk,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        '¿Eliminar Meta?',
                        style: FaroText.titleScreen.copyWith(
                          color: FaroColors.ink,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ],
                ),
                content: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      Text(
                        'Se borra ${goal.name} del Archipiélago. Esta acción no se puede deshacer.',
                        style: FaroText.bodyMd.copyWith(
                          color: FaroColors.ink.withValues(alpha: 0.78),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: FaroColors.paperWarm,
                          borderRadius: BorderRadius.circular(FaroRadii.xl),
                          border: Border.all(color: FaroColors.hairline),
                        ),
                        child: Row(
                          children: <Widget>[
                            FaroFinanceRing(
                              value: progress,
                              size: 44,
                              strokeWidth: 5,
                              color: FaroColors.lavenderDeep,
                              trackColor: FaroColors.paper,
                              child: Text(
                                '${(progress * 100).round()}%',
                                style: FaroText.labelXs.copyWith(
                                  fontSize: 8,
                                  fontWeight: FontWeight.w900,
                                  color: FaroColors.ink,
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Text(
                                    'Meta de ahorro',
                                    style: FaroText.labelXs.copyWith(
                                      fontSize: 8.5,
                                      color: FaroColors.ink
                                          .withValues(alpha: 0.62),
                                    ),
                                  ),
                                  Text(
                                    goal.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: FaroText.bodyMd.copyWith(
                                      fontWeight: FontWeight.w900,
                                      color: FaroColors.ink,
                                    ),
                                  ),
                                  Text(
                                    '${financeFormatBs(goal.savedAmount)} ahorrados de ${financeFormatBs(goal.targetAmount)}',
                                    style: FaroText.labelXs.copyWith(
                                      fontSize: 9,
                                      color: FaroColors.ink
                                          .withValues(alpha: 0.72),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: FaroColors.mint,
                          borderRadius: BorderRadius.circular(FaroRadii.lg),
                        ),
                        child: Text(
                          'Se devolverán ${financeFormatBs(goal.savedAmount)} a tu saldo disponible (Efectivo/Tarjeta).',
                          style: FaroText.bodySm.copyWith(
                            color: FaroColors.mintInk,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                actions: <Widget>[
                  FaroFinanceButton(
                    key: const ValueKey('delete_goal_cancel'),
                    label: 'Cancelar',
                    variant: FaroFinanceButtonVariant.ghost,
                    expand: false,
                    height: 44,
                    onPressed: () => Navigator.of(dialogContext).pop(),
                  ),
                  FaroFinanceButton(
                    key: const ValueKey('delete_goal_confirm'),
                    label: 'Eliminar',
                    variant: FaroFinanceButtonVariant.danger,
                    expand: false,
                    height: 44,
                    onPressed: () async {
                      Navigator.of(dialogContext).pop();
                      final errorMessage = await ref
                          .read(financeVmProvider.notifier)
                          .deleteSavingsGoal(goal.id);
                      if (!hostContext.mounted) return;
                      faroFinanceSnack(
                        hostContext,
                        errorMessage ??
                            'Meta de ahorro eliminada y fondos reembolsados.',
                        error: errorMessage != null,
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    },
    transitionBuilder: (context, animation, secondaryAnimation, child) {
      if (reduce) return child;
      final curved = CurvedAnimation(
        parent: animation,
        curve: FaroMotion.sheetCurve,
      );
      return FadeTransition(
        opacity: curved,
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.94, end: 1).animate(curved),
          child: child,
        ),
      );
    },
  );
}
