import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show SystemUiOverlayStyle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vessel_app/database/database.dart';
import 'package:vessel_app/features/dashboard/view/widgets/faro_loading.dart';
import 'package:vessel_app/features/dashboard/view/widgets/faro_ui.dart';
import 'package:vessel_app/features/finance/view/widgets/faro_finance_primitives.dart';
import 'package:vessel_app/features/finance/view/widgets/finance_widgets.dart'
    show FaroFadeThrough;
import 'package:vessel_app/features/finance/widgets/nautical_savings_progress.dart';
import 'package:vessel_app/shared/ui/app_system_ui.dart';
import 'package:vessel_app/shared/ui/faro_tokens.dart';

import '../viewmodel/finance_vm.dart';
import 'captains_tips_finance.dart';

class GoalsArchipelagoScreen extends ConsumerStatefulWidget {
  const GoalsArchipelagoScreen({super.key});

  @override
  ConsumerState<GoalsArchipelagoScreen> createState() =>
      _GoalsArchipelagoScreenState();
}

class _GoalsArchipelagoScreenState extends ConsumerState<GoalsArchipelagoScreen> {
  int _tabIndex = 0;

  void _showMessage(
    BuildContext context,
    String message, {
    bool isError = false,
  }) {
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor:
            isError ? FaroColors.pinkInk : FaroColors.ink,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(FaroRadii.lg),
        ),
        content: Row(
          children: <Widget>[
            Icon(
              isError
                  ? Icons.error_outline_rounded
                  : Icons.check_circle_rounded,
              size: 18,
              color: FaroColors.paper,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                message,
                style: FaroText.bodyMd.copyWith(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: FaroColors.paper,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showDeleteGoalDialog(
    BuildContext context,
    SavingsGoal goal,
  ) async {
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    await showDialog<void>(
      context: context,
      barrierColor: FaroColors.ink.withValues(alpha: 0.46),
      animationStyle: AnimationStyle(
        curve: FaroMotion.sheetCurve,
        duration: reduce ? Duration.zero : FaroMotion.sheet,
        reverseCurve: FaroMotion.ease,
        reverseDuration:
            reduce ? Duration.zero : const Duration(milliseconds: 260),
      ),
      builder: (dialogContext) {
        return Dialog(
          backgroundColor: FaroColors.paper,
          insetPadding: const EdgeInsets.symmetric(horizontal: 22),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(FaroRadii.xl),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: FaroColors.pinkSoft,
                        borderRadius: BorderRadius.circular(FaroRadii.sm),
                      ),
                      child: const Icon(
                        Icons.delete_outline_rounded,
                        size: 20,
                        color: FaroColors.pinkInk,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        '¿Eliminar Meta?',
                        style: FaroText.titleSection.copyWith(
                          fontSize: 18,
                          color: FaroColors.ink,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  '¿Estás seguro de que deseás eliminar "${goal.name}"?\n\n'
                  'Nota: Se te reembolsarán los ahorros acumulados (Bs. ${goal.savedAmount.toStringAsFixed(2)}) a sus cuentas de origen correspondientes (Efectivo/Tarjeta).',
                  style: FaroText.bodyMd.copyWith(
                    fontSize: 12,
                    height: 1.45,
                    color: FaroColors.ink.withValues(alpha: 0.72),
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: _FaroButton(
                        label: 'Cancelar',
                        variant: _FaroButtonVariant.ghost,
                        expanded: true,
                        onPressed: () => Navigator.of(dialogContext).pop(),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _FaroButton(
                        label: 'Eliminar',
                        icon: Icons.delete_outline_rounded,
                        variant: _FaroButtonVariant.danger,
                        expanded: true,
                        onPressed: () async {
                          Navigator.of(dialogContext).pop();
                          final errorMessage = await ref
                              .read(financeVmProvider.notifier)
                              .deleteSavingsGoal(goal.id);
                          if (!context.mounted) return;
                          _showMessage(
                            context,
                            errorMessage ??
                                'Meta de ahorro eliminada con éxito.',
                            isError: errorMessage != null,
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _showAllocateFundsDialog(
    BuildContext hostContext,
    SavingsGoal goal,
  ) async {
    final amountController = TextEditingController();
    var source = 'cash';
    String? warningText;
    String? amountError;
    final deficit =
        (goal.targetAmount - goal.savedAmount).clamp(0.0, double.infinity);

    String formatNum(double val) {
      return (val == val.toInt()) ? val.toInt().toString() : val.toString();
    }

    String? validateAmount(String? value) {
      if (value == null || value.trim().isEmpty) {
        return 'Monto requerido';
      }
      final val = double.tryParse(value);
      if (val == null || val <= 0) {
        return 'Debe ser un número positivo';
      }
      if (val > deficit) {
        return 'No podés asignar más de lo requerido (Bs. ${deficit.toStringAsFixed(2)})';
      }
      return null;
    }

    await _showFaroSheet<void>(
      hostContext,
      title: 'Asignar a ${goal.name}',
      subtitle: 'Mové fondos hacia tu cofre',
      leadingIcon: Icons.savings_rounded,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            void checkWarning() {
              final text = amountController.text.trim();
              final amount = double.tryParse(text) ?? 0.0;
              if (amount > deficit) {
                warningText =
                    'No podés asignar Bs. ${formatNum(amount)} ya que sobrepasa el objetivo. ¿Querés asignar Bs. ${formatNum(deficit)} en su lugar?';
              } else {
                warningText = null;
              }
            }

            Future<void> submit() async {
              final validationError = validateAmount(amountController.text);
              if (validationError != null) {
                setModalState(() => amountError = validationError);
                return;
              }
              final amount = double.parse(amountController.text);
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
                  _showMessage(hostContext, '¡Fondos asignados con éxito!');
                }
              } else {
                _showMessage(context, errorMessage, isError: true);
              }
            }

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Text(
                  'Objetivo: ${financeFormatBs(goal.targetAmount)} · Ahorrado: ${financeFormatBs(goal.savedAmount)}',
                  style: FaroText.bodyMd.copyWith(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: FaroColors.ink.withValues(alpha: 0.72),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: _SourceButton(
                        label: 'Efectivo',
                        icon: Icons.payments_rounded,
                        selected: source == 'cash',
                        onTap: () => setModalState(() => source = 'cash'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _SourceButton(
                        label: 'Tarjeta',
                        icon: Icons.credit_card_rounded,
                        selected: source == 'card',
                        onTap: () => setModalState(() => source = 'card'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                _FaroField(
                  fieldKey: const ValueKey('allocate_amount_field'),
                  controller: amountController,
                  label: 'Monto a asignar',
                  prefixText: 'Bs.',
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  errorText: amountError,
                  onChanged: (_) {
                    setModalState(() {
                      checkWarning();
                      if (amountError != null) amountError = null;
                    });
                  },
                ),
                if (warningText != null) ...<Widget>[
                  const SizedBox(height: 10),
                  Semantics(
                    button: true,
                    label: warningText,
                    child: GestureDetector(
                      key: const Key('allocation_warning_link'),
                      behavior: HitTestBehavior.opaque,
                      onTap: () {
                        setModalState(() {
                          amountController.text = formatNum(deficit);
                          warningText = null;
                          amountError = null;
                        });
                      },
                      child: Container(
                        padding: const EdgeInsets.all(11),
                        decoration: BoxDecoration(
                          color: FaroColors.peach,
                          borderRadius: BorderRadius.circular(FaroRadii.md),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            const Icon(
                              Icons.bolt_rounded,
                              size: 17,
                              color: FaroColors.orangeDeep,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                warningText!,
                                style: FaroText.bodyMd.copyWith(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  color: FaroColors.ink,
                                  decoration: TextDecoration.underline,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                _TipNote(
                  title: 'Consejo del Timonel',
                  message: getFinancialTip(
                    'allocate-dialog-helmsman',
                    DateTime.now(),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: _FaroButton(
                        label: 'Cancelar',
                        variant: _FaroButtonVariant.ghost,
                        expanded: true,
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _FaroButton(
                        label: 'Asignar',
                        icon: Icons.check_rounded,
                        expanded: true,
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
  }

  Future<void> _showWithdrawSavingsBottomSheet(
    BuildContext hostContext,
    SavingsGoal goal,
  ) async {
    if (goal.savedAmount <= 0) {
      _showMessage(
        hostContext,
        'Esta meta no tiene fondos acumulados para retirar.',
        isError: true,
      );
      return;
    }

    final amountController = TextEditingController();
    var target = 'cash';
    String? amountError;

    String? validateAmount(String? value) {
      if (value == null || value.trim().isEmpty) {
        return 'Monto requerido';
      }
      final val = double.tryParse(value);
      if (val == null || val <= 0) {
        return 'Debe ser un número positivo';
      }
      if (val > goal.savedAmount) {
        return 'No podés retirar más de lo ahorrado (Bs. ${goal.savedAmount.toStringAsFixed(2)})';
      }
      return null;
    }

    await _showFaroSheet<void>(
      hostContext,
      title: 'Retirar de ${goal.name}',
      subtitle: 'Retirá fondos de tu cofre',
      leadingIcon: Icons.account_balance_wallet_rounded,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            Future<void> submit() async {
              final validationError = validateAmount(amountController.text);
              if (validationError != null) {
                setModalState(() => amountError = validationError);
                return;
              }
              final amount = double.parse(amountController.text);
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
                  _showMessage(hostContext, '¡Fondos retirados con éxito!');
                }
              } else {
                _showMessage(context, errorMessage, isError: true);
              }
            }

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Text(
                  'Disponible para retirar: ${financeFormatBs(goal.savedAmount)}',
                  style: FaroText.bodyMd.copyWith(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: FaroColors.ink.withValues(alpha: 0.72),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Destino del retiro:',
                  style: FaroText.microLabel.copyWith(
                    fontSize: 9.5,
                    letterSpacing: 1.1,
                    color: FaroColors.ink.withValues(alpha: 0.72),
                  ),
                ),
                const SizedBox(height: 7),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: _SourceButton(
                        label: 'Efectivo',
                        icon: Icons.payments_rounded,
                        selected: target == 'cash',
                        onTap: () => setModalState(() => target = 'cash'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _SourceButton(
                        label: 'Tarjeta',
                        icon: Icons.credit_card_rounded,
                        selected: target == 'card',
                        onTap: () => setModalState(() => target = 'card'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                _FaroField(
                  fieldKey: const ValueKey('withdraw_amount_field'),
                  controller: amountController,
                  label: 'Monto a retirar',
                  prefixText: 'Bs.',
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  errorText: amountError,
                  onChanged: (_) {
                    if (amountError != null) {
                      setModalState(() => amountError = null);
                    }
                  },
                ),
                const SizedBox(height: 16),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: _FaroButton(
                        label: 'Cancelar',
                        variant: _FaroButtonVariant.ghost,
                        expanded: true,
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _FaroButton(
                        label: 'Retirar',
                        icon: Icons.arrow_upward_rounded,
                        expanded: true,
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
  }

  Future<void> _showAddGoalBottomSheet(BuildContext hostContext) async {
    final nameController = TextEditingController();
    final targetAmountController = TextEditingController();
    DateTime? targetDate;
    String? dateError;
    String? nameError;
    String? targetAmountError;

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
      final val = double.tryParse(value);
      if (val == null || val <= 0) {
        return 'Debe ser un número positivo';
      }
      return null;
    }

    await _showFaroSheet<void>(
      hostContext,
      title: 'Nueva Meta de Ahorro',
      subtitle: 'Creá tu próxima isla',
      leadingIcon: Icons.flag_rounded,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            Future<void> pickDate() async {
              final today = DateTime.now();
              final todayMidnight = DateTime(
                today.year,
                today.month,
                today.day,
              );
              final picked = await showDatePicker(
                context: context,
                initialDate: (targetDate == null ||
                        targetDate!.isBefore(todayMidnight))
                    ? today.add(const Duration(days: 30))
                    : targetDate!,
                firstDate: todayMidnight,
                lastDate: DateTime(2100),
              );
              if (picked != null) {
                final normalized = DateTime(
                  picked.year,
                  picked.month,
                  picked.day,
                );
                setModalState(() {
                  targetDate = normalized;
                  dateError = normalized.isBefore(todayMidnight)
                      ? 'La fecha no puede estar en el pasado'
                      : null;
                });
              }
            }

            Future<void> submit() async {
              final today = DateTime.now();
              final todayMidnight =
                  DateTime(today.year, today.month, today.day);
              if (targetDate == null) {
                setModalState(() {
                  dateError = 'Por favor selecciona una fecha objetivo';
                });
                return;
              }
              if (targetDate!.isBefore(todayMidnight)) {
                setModalState(() {
                  dateError = 'La fecha no puede estar en el pasado';
                });
                return;
              }
              final nameValidationError = validateName(nameController.text);
              final amountValidationError = validateTargetAmount(
                targetAmountController.text,
              );
              if (nameValidationError != null ||
                  amountValidationError != null) {
                setModalState(() {
                  nameError = nameValidationError;
                  targetAmountError = amountValidationError;
                });
                return;
              }
              final (_, error) = await ref
                  .read(financeVmProvider.notifier)
                  .addSavingsGoal(
                    name: nameController.text.trim(),
                    targetAmount: double.parse(targetAmountController.text),
                    targetDate: targetDate!,
                  );
              if (!context.mounted) return;
              if (error == null) {
                Navigator.of(context).pop();
                if (hostContext.mounted) {
                  _showMessage(hostContext, '¡Meta de ahorro creada!');
                }
              } else {
                _showMessage(context, error, isError: true);
              }
            }

            final dateLabel = targetDate == null
                ? 'Seleccionar Fecha'
                : '${targetDate!.year}-${targetDate!.month.toString().padLeft(2, '0')}-${targetDate!.day.toString().padLeft(2, '0')}';

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                _FaroField(
                  fieldKey: const ValueKey('goal_name_field'),
                  controller: nameController,
                  label: 'Nombre de la Meta',
                  errorText: nameError,
                ),
                const SizedBox(height: 12),
                _FaroField(
                  fieldKey: const ValueKey('goal_target_field'),
                  controller: targetAmountController,
                  label: 'Monto Objetivo (Bs.)',
                  prefixText: 'Bs.',
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  errorText: targetAmountError,
                ),
                const SizedBox(height: 12),
                Text(
                  'Fecha Objetivo',
                  style: FaroText.microLabel.copyWith(
                    fontSize: 9.5,
                    letterSpacing: 1.1,
                    color: FaroColors.ink.withValues(alpha: 0.72),
                  ),
                ),
                const SizedBox(height: 6),
                FaroPressable(
                  key: const ValueKey('goal_date_field'),
                  onTap: pickDate,
                  semanticLabel: 'Seleccionar fecha objetivo',
                  scale: 0.985,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 13,
                    ),
                    decoration: BoxDecoration(
                      color: FaroColors.paperPill,
                      borderRadius: BorderRadius.circular(FaroRadii.md),
                      border: Border.all(
                        color: dateError != null
                            ? FaroColors.pinkInk
                            : FaroColors.hairline,
                        width: dateError != null ? 1.5 : 1,
                      ),
                    ),
                    child: Row(
                      children: <Widget>[
                        const Icon(
                          Icons.calendar_today_rounded,
                          size: 18,
                          color: FaroColors.lavenderDeep,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            dateLabel,
                            style: FaroText.bodyMd.copyWith(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: targetDate == null
                                  ? FaroColors.ink.withValues(alpha: 0.62)
                                  : FaroColors.ink,
                            ),
                          ),
                        ),
                        const Icon(
                          Icons.expand_more_rounded,
                          size: 18,
                          color: FaroColors.ink,
                        ),
                      ],
                    ),
                  ),
                ),
                if (dateError != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 6, left: 4),
                    child: Semantics(
                      liveRegion: true,
                      child: Text(
                        dateError!,
                        style: FaroText.bodyMd.copyWith(
                          fontSize: 11,
                          color: FaroColors.pinkInk,
                        ),
                      ),
                    ),
                  ),
                const SizedBox(height: 18),
                _FaroButton(
                  label: 'Crear Meta',
                  icon: Icons.flag_rounded,
                  expanded: true,
                  onPressed: submit,
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final stateAsync = ref.watch(financeVmProvider);
    final brightness = Theme.of(context).brightness;
    final padding = MediaQuery.paddingOf(context);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppSystemUi.of(brightness),
      child: Scaffold(
        extendBody: true,
        backgroundColor: FaroColors.surface,
        body: Stack(
          children: <Widget>[
            const Positioned.fill(child: FaroBackdrop()),
            Positioned.fill(
              child: Column(
                children: <Widget>[
                  Padding(
                    padding: EdgeInsets.fromLTRB(
                      16,
                      padding.top + 16,
                      16,
                      0,
                    ),
                    child: FaroReveal(
                      index: 0,
                      child: _GoalsMasthead(
                        onCreate: () => _showAddGoalBottomSheet(context),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Expanded(
                    child: stateAsync.when(
                      data: (state) => _buildData(
                        context,
                        state,
                        padding,
                      ),
                      loading: () => _buildShimmer(padding),
                      error: (err, stack) => _buildError(context, padding),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildData(
    BuildContext context,
    FinanceState state,
    EdgeInsets padding,
  ) {
    final activeGoals = state.goals
        .where((goal) => state.goalProgress(goal) < 1)
        .toList();
    final completedGoals = state.goals
        .where((goal) => state.goalProgress(goal) >= 1)
        .toList();

    return Column(
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: FaroReveal(
            index: 1,
            child: Row(
              children: <Widget>[
                Expanded(
                  child: _StatCard(
                    label: 'Total Ahorrado',
                    value: financeFormatBs(state.totalSaved),
                    sub: 'en ${state.goals.length} ${state.goals.length == 1 ? 'isla' : 'islas'}',
                    icon: Icons.account_balance_wallet_rounded,
                    background: FaroColors.lavender,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _StatCard(
                    label: 'Metas Activas',
                    value: '${state.activeGoalsCount}',
                    sub: 'navegando',
                    icon: Icons.sailing_rounded,
                    background: FaroColors.mint,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _StatCard(
                    label: 'Completadas',
                    value: '${state.completedGoalsCount}',
                    sub: 'en puerto',
                    icon: Icons.check_circle_rounded,
                    background: FaroColors.peach,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: FaroReveal(
            index: 2,
            child: _GoalsTabSwitcher(
              index: _tabIndex,
              onChanged: (value) => setState(() => _tabIndex = value),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: FaroFadeThrough(
            duration: _reduceMotion(context)
                ? Duration.zero
                : FaroMotion.state,
            child: KeyedSubtree(
              key: ValueKey<int>(_tabIndex),
              child: _buildGoalsList(
                context,
                state: state,
                goals: _tabIndex == 0 ? activeGoals : completedGoals,
                isActiveList: _tabIndex == 0,
                bottomInset: padding.bottom,
              ),
            ),
          ),
        ),
      ],
    );
  }

  bool _reduceMotion(BuildContext context) =>
      MediaQuery.maybeOf(context)?.disableAnimations ?? false;

  Widget _buildGoalsList(
    BuildContext context, {
    required FinanceState state,
    required List<SavingsGoal> goals,
    required bool isActiveList,
    required double bottomInset,
  }) {
    final listPadding = EdgeInsets.fromLTRB(16, 4, 16, bottomInset + 120);
    final children = <Widget>[];

    if (goals.isEmpty) {
      children.add(
        Padding(
          padding: const EdgeInsets.only(top: 22, bottom: 8),
          child: _EmptyGoalsState(
            icon: isActiveList
                ? Icons.sailing_rounded
                : Icons.anchor_rounded,
            title: isActiveList
                ? 'No hay metas en alta mar'
                : 'No hay metas en el puerto',
            message: isActiveList
                ? 'Creá una nueva meta de ahorro con el botón superior.'
                : 'Las metas completadas al 100% atracarán aquí.',
          ),
        ),
      );
    } else {
      for (var index = 0; index < goals.length; index++) {
        final goal = goals[index];
        final progress = state.goalProgress(goal);
        children.add(
          FaroReveal(
            index: (index + 1).clamp(0, 10),
            child: Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _LongPressIsland(
                onLongPress: () =>
                    _showWithdrawSavingsBottomSheet(context, goal),
                child: NauticalSavingsProgress(
                  key: ValueKey('goal_card_${goal.id}'),
                  goalId: goal.id,
                  progress: progress,
                  goalName: goal.name,
                  savedAmount: goal.savedAmount,
                  targetAmount: goal.targetAmount,
                  targetDate: goal.targetDate,
                  onAllocatePressed: () =>
                      _showAllocateFundsDialog(context, goal),
                  onWithdrawPressed: () =>
                      _showWithdrawSavingsBottomSheet(context, goal),
                  onDeletePressed: () =>
                      _showDeleteGoalDialog(context, goal),
                ),
              ),
            ),
          ),
        );
      }
    }

    children.add(
      Padding(
        padding: const EdgeInsets.only(top: 4),
        child: FaroReveal(
          index: goals.isEmpty ? 1 : (goals.length + 1).clamp(0, 12),
          child: _GoalTipCard(
            goalCount: state.goals.length,
            message: getFinancialTip(
              'goals-archipelago-header',
              DateTime.now(),
            ),
          ),
        ),
      ),
    );

    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: listPadding,
      children: children,
    );
  }

  Widget _buildShimmer(EdgeInsets padding) {
    return Semantics(
      label: 'Cargando metas de ahorro',
      container: true,
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(16, 4, 16, padding.bottom + 120),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            const Row(
              children: <Widget>[
                Expanded(
                  child: FaroShimmerBlock(height: 74, radius: 28),
                ),
                SizedBox(width: 8),
                Expanded(
                  child: FaroShimmerBlock(height: 74, radius: 28),
                ),
                SizedBox(width: 8),
                Expanded(
                  child: FaroShimmerBlock(height: 74, radius: 28),
                ),
              ],
            ),
            const SizedBox(height: 12),
            const FaroShimmerBlock(
              height: 50,
              radius: FaroRadii.full,
            ),
            const SizedBox(height: 12),
            for (var i = 0; i < 2; i++) ...<Widget>[
              const FaroShimmerBlock(
                height: 210,
                radius: FaroRadii.card,
              ),
              const SizedBox(height: 12),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildError(BuildContext context, EdgeInsets padding) {
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(16, 8, 16, padding.bottom + 120),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: FaroColors.paper,
              borderRadius: BorderRadius.circular(FaroRadii.xl),
              border: Border.all(color: FaroColors.hairline),
              boxShadow: FaroShadows.card,
            ),
            child: Column(
              children: <Widget>[
                Container(
                  width: 58,
                  height: 58,
                  decoration: BoxDecoration(
                    color: FaroColors.pinkSoft,
                    borderRadius: BorderRadius.circular(FaroRadii.squircle),
                  ),
                  child: const Icon(
                    Icons.error_outline_rounded,
                    size: 28,
                    color: FaroColors.pinkInk,
                  ),
                ),
                const SizedBox(height: 10),
                Semantics(
                  liveRegion: true,
                  child: Text(
                    'No pudimos cargar tus metas de ahorro.',
                    textAlign: TextAlign.center,
                    style: FaroText.titleSection.copyWith(
                      fontSize: 15,
                      color: FaroColors.ink,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Revisá tu conexión e intentá de nuevo. Tus metas siguen guardadas.',
                  textAlign: TextAlign.center,
                  style: FaroText.bodyMd.copyWith(
                    fontSize: 11,
                    color: FaroColors.ink.withValues(alpha: 0.72),
                  ),
                ),
                const SizedBox(height: 12),
                _FaroButton(
                  key: const ValueKey('goals_retry'),
                  label: 'Reintentar',
                  icon: Icons.refresh_rounded,
                  expanded: true,
                  onPressed: () =>
                      ref.read(financeVmProvider.notifier).refresh(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _GoalsMasthead extends StatelessWidget {
  const _GoalsMasthead({required this.onCreate});

  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        _GlassCircleButton(
          semanticLabel: 'Volver',
          icon: Icons.arrow_back_rounded,
          onTap: () => Navigator.maybePop(context),
        ),
        const SizedBox(width: 11),
        Expanded(
          child: Semantics(
            header: true,
            container: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'Archipiélago de Metas',
                  style: FaroText.headlineXl.copyWith(
                    fontSize: 23,
                    height: 1.06,
                    letterSpacing: -0.8,
                    color: FaroColors.ink,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Islas y destinos de tu travesía de ahorro',
                  style: FaroText.bodyMd.copyWith(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: FaroColors.ink.withValues(alpha: 0.72),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 10),
        _GlassCircleButton(
          key: const ValueKey('add_goal_button'),
          semanticLabel: 'Nueva Meta',
          icon: Icons.add_rounded,
          onTap: onCreate,
        ),
      ],
    );
  }
}

class _GlassCircleButton extends StatelessWidget {
  const _GlassCircleButton({
    super.key,
    required this.semanticLabel,
    required this.icon,
    required this.onTap,
  });

  final String semanticLabel;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return FaroPressable(
      onTap: onTap,
      semanticLabel: semanticLabel,
      scale: 0.94,
      child: faroBackdropBlur(
        sigma: FaroGlass.blurSmall,
        borderRadius: BorderRadius.circular(FaroRadii.full),
        child: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: FaroGlass.lightTint,
            shape: BoxShape.circle,
            border: Border.all(color: FaroGlass.borderLight),
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: FaroColors.ink.withValues(alpha: 0.16),
                blurRadius: 16,
                spreadRadius: -10,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Icon(icon, size: 20, color: FaroColors.ink),
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.label,
    required this.value,
    required this.sub,
    required this.icon,
    required this.background,
  });

  final String label;
  final String value;
  final String sub;
  final IconData icon;
  final Color background;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 10, 10, 11),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(24),
        boxShadow: FaroShadows.card,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: FaroColors.paper.withValues(alpha: 0.62),
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Icon(icon, size: 13, color: FaroColors.ink),
              ),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: FaroText.microLabel.copyWith(
                    fontSize: 7.5,
                    height: 1.15,
                    letterSpacing: 0.6,
                    color: FaroColors.ink.withValues(alpha: 0.72),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              maxLines: 1,
              style: FaroText.headlineCard.copyWith(
                fontSize: 18,
                height: 22 / 18,
                letterSpacing: -0.7,
                color: FaroColors.ink,
              ),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            sub,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: FaroText.bodyMd.copyWith(
              fontSize: 8.5,
              fontWeight: FontWeight.w800,
              color: FaroColors.ink.withValues(alpha: 0.64),
            ),
          ),
        ],
      ),
    );
  }
}

class _GoalsTabSwitcher extends StatelessWidget {
  const _GoalsTabSwitcher({required this.index, required this.onChanged});

  final int index;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final duration = reduce ? Duration.zero : FaroMotion.container;

    return Container(
      height: 50,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: FaroColors.paper.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(FaroRadii.full),
        border: Border.all(color: FaroGlass.borderLight),
      ),
      child: Stack(
        children: <Widget>[
          AnimatedAlign(
            duration: duration,
            curve: FaroMotion.ease,
            alignment:
                index == 0 ? Alignment.centerLeft : Alignment.centerRight,
            child: FractionallySizedBox(
              widthFactor: 0.5,
              heightFactor: 1,
              child: Container(
                decoration: BoxDecoration(
                  color: FaroColors.ink,
                  borderRadius: BorderRadius.circular(FaroRadii.full),
                  boxShadow: <BoxShadow>[
                    BoxShadow(
                      color: FaroColors.ink.withValues(alpha: 0.5),
                      blurRadius: 8,
                      spreadRadius: -5,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Row(
            children: <Widget>[
              Expanded(
                child: _TabButton(
                  key: const ValueKey('goals_tab_sea'),
                  label: 'En Alta Mar',
                  icon: Icons.sailing_rounded,
                  selected: index == 0,
                  onTap: () => onChanged(0),
                ),
              ),
              const SizedBox(width: 2),
              Expanded(
                child: _TabButton(
                  key: const ValueKey('goals_tab_port'),
                  label: 'En Puerto',
                  icon: Icons.anchor_rounded,
                  selected: index == 1,
                  onTap: () => onChanged(1),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TabButton extends StatelessWidget {
  const _TabButton({
    super.key,
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final color = selected
        ? FaroColors.paper
        : FaroColors.ink.withValues(alpha: 0.72);
    return FaroPressable(
      onTap: onTap,
      semanticLabel: label,
      selected: selected,
      scale: 0.96,
      child: Semantics(
        selected: selected,
        child: AnimatedDefaultTextStyle(
          duration: reduce ? Duration.zero : FaroMotion.state,
          curve: FaroMotion.ease,
          style: FaroText.bodyMd.copyWith(
            fontSize: 11.5,
            fontWeight: FontWeight.w800,
            color: color,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              Icon(icon, size: 15, color: color),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LongPressIsland extends StatefulWidget {
  const _LongPressIsland({required this.child, this.onLongPress});

  final Widget child;
  final VoidCallback? onLongPress;

  @override
  State<_LongPressIsland> createState() => _LongPressIslandState();
}

class _LongPressIslandState extends State<_LongPressIsland> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onLongPressStart: (_) {
        if (!reduce) setState(() => _pressed = true);
      },
      onLongPressEnd: (_) {
        if (_pressed) setState(() => _pressed = false);
        widget.onLongPress?.call();
      },
      onLongPressCancel: () {
        if (_pressed) setState(() => _pressed = false);
      },
      child: AnimatedScale(
        scale: _pressed && !reduce ? 1.04 : 1.0,
        duration: reduce ? Duration.zero : FaroMotion.state,
        curve: FaroMotion.ease,
        child: widget.child,
      ),
    );
  }
}

class _EmptyGoalsState extends StatelessWidget {
  const _EmptyGoalsState({
    required this.icon,
    required this.title,
    required this.message,
  });

  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 16, 14, 18),
      decoration: BoxDecoration(
        color: FaroColors.paper,
        borderRadius: BorderRadius.circular(FaroRadii.card),
        border: Border.all(color: FaroColors.hairline),
        boxShadow: FaroShadows.card,
      ),
      child: Column(
        children: <Widget>[
          Container(
            width: 74,
            height: 74,
            decoration: BoxDecoration(
              color: FaroColors.lavender.withValues(alpha: 0.75),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 34, color: FaroColors.ink),
          ),
          const SizedBox(height: 12),
          Text(
            title,
            textAlign: TextAlign.center,
            style: FaroText.titleSection.copyWith(
              fontSize: 14,
              color: FaroColors.ink,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            message,
            textAlign: TextAlign.center,
            style: FaroText.bodyMd.copyWith(
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              color: FaroColors.ink.withValues(alpha: 0.72),
            ),
          ),
        ],
      ),
    );
  }
}

class _GoalTipCard extends StatelessWidget {
  const _GoalTipCard({required this.goalCount, required this.message});

  final int goalCount;
  final String message;

  @override
  Widget build(BuildContext context) {
    if (message.isEmpty) return const SizedBox.shrink();
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 13, 14, 14),
      decoration: BoxDecoration(
        color: FaroColors.ink,
        borderRadius: BorderRadius.circular(FaroRadii.xl),
        boxShadow: FaroShadows.card,
      ),
      child: Stack(
        children: <Widget>[
          Positioned(
            right: -30,
            top: -44,
            child: IgnorePointer(
              child: Container(
                width: 118,
                height: 118,
                decoration: BoxDecoration(
                  color: FaroColors.lavenderDeep.withValues(alpha: 0.25),
                  shape: BoxShape.circle,
                ),
              ),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      color: FaroColors.paper.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.explore_rounded,
                      size: 16,
                      color: FaroColors.spark,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Bitácora del Cofre',
                    style: FaroText.microLabel.copyWith(
                      fontSize: 9,
                      height: 12 / 9,
                      letterSpacing: 1.2,
                      color: FaroColors.paper.withValues(alpha: 0.78),
                    ),
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: FaroColors.spark.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(FaroRadii.full),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        const Icon(
                          Icons.auto_awesome_rounded,
                          size: 12,
                          color: FaroColors.spark,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '$goalCount ${goalCount == 1 ? 'isla' : 'islas'}',
                          style: FaroText.bodyMd.copyWith(
                            fontSize: 9.5,
                            fontWeight: FontWeight.w900,
                            color: FaroColors.spark,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                message,
                style: FaroText.bodyMd.copyWith(
                  fontSize: 11,
                  height: 1.4,
                  fontWeight: FontWeight.w700,
                  color: FaroColors.paper.withValues(alpha: 0.88),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TipNote extends StatelessWidget {
  const _TipNote({required this.title, required this.message});

  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    if (message.isEmpty) return const SizedBox.shrink();
    return Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: FaroColors.paperPill,
        borderRadius: BorderRadius.circular(FaroRadii.md),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const Icon(
            Icons.explore_rounded,
            size: 18,
            color: FaroColors.lavenderDeep,
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  title,
                  style: FaroText.bodyMd.copyWith(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w900,
                    color: FaroColors.ink,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '“$message”',
                  style: FaroText.bodyMd.copyWith(
                    fontSize: 10.5,
                    fontStyle: FontStyle.italic,
                    height: 1.4,
                    color: FaroColors.ink.withValues(alpha: 0.72),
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

class _SourceButton extends StatelessWidget {
  const _SourceButton({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return FaroPressable(
      onTap: onTap,
      semanticLabel: label,
      selected: selected,
      scale: 0.96,
      child: Container(
        height: 46,
        decoration: BoxDecoration(
          color: selected ? FaroColors.ink : FaroColors.paperPill,
          borderRadius: BorderRadius.circular(FaroRadii.full),
          border: Border.all(
            color: selected ? FaroColors.ink : FaroColors.hairline,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            Icon(
              icon,
              size: 16,
              color: selected ? FaroColors.spark : FaroColors.ink,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: FaroText.bodyMd.copyWith(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color: selected ? FaroColors.paper : FaroColors.ink,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FaroField extends StatelessWidget {
  const _FaroField({
    required this.controller,
    required this.label,
    this.fieldKey,
    this.prefixText,
    this.keyboardType,
    this.errorText,
    this.onChanged,
  });

  final TextEditingController controller;
  final String label;
  final Key? fieldKey;
  final String? prefixText;
  final TextInputType? keyboardType;
  final String? errorText;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text(
          label,
          style: FaroText.microLabel.copyWith(
            fontSize: 9.5,
            letterSpacing: 1.1,
            color: FaroColors.ink.withValues(alpha: 0.72),
          ),
        ),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: FaroColors.paper,
            borderRadius: BorderRadius.circular(FaroRadii.md),
            border: Border.all(
              color: errorText != null
                  ? FaroColors.pinkInk
                  : FaroColors.purpleSoft.withValues(alpha: 0.5),
              width: errorText != null ? 1.5 : 1.2,
            ),
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: FaroColors.lavenderDeep.withValues(alpha: 0.14),
                blurRadius: 0,
                spreadRadius: 3,
              ),
            ],
          ),
          child: Row(
            children: <Widget>[
              if (prefixText != null) ...<Widget>[
                Text(
                  prefixText!,
                  style: FaroText.bodyMd.copyWith(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: FaroColors.ink.withValues(alpha: 0.62),
                  ),
                ),
                const SizedBox(width: 8),
              ],
              Expanded(
                child: TextField(
                  key: fieldKey,
                  controller: controller,
                  keyboardType: keyboardType,
                  onChanged: onChanged,
                  cursorColor: FaroColors.lavenderDeep,
                  style: FaroText.bodyMd.copyWith(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: FaroColors.ink,
                  ),
                  decoration: const InputDecoration(
                    isDense: true,
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.symmetric(vertical: 14),
                  ),
                ),
              ),
            ],
          ),
        ),
        if (errorText != null)
          Padding(
            padding: const EdgeInsets.only(top: 5, left: 4),
            child: Semantics(
              liveRegion: true,
              child: Text(
                errorText!,
                style: FaroText.bodyMd.copyWith(
                  fontSize: 10.5,
                  color: FaroColors.pinkInk,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

enum _FaroButtonVariant { primary, ghost, danger }

class _FaroButton extends StatelessWidget {
  const _FaroButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.variant = _FaroButtonVariant.primary,
    this.expanded = false,
  });

  final String label;
  final VoidCallback onPressed;
  final IconData? icon;
  final _FaroButtonVariant variant;
  final bool expanded;

  @override
  Widget build(BuildContext context) {
    final Color background;
    final Color foreground;
    final Color? iconColor;
    switch (variant) {
      case _FaroButtonVariant.primary:
        background = FaroColors.ink;
        foreground = FaroColors.paper;
        iconColor = FaroColors.spark;
      case _FaroButtonVariant.ghost:
        background = FaroColors.paperPill;
        foreground = FaroColors.ink;
        iconColor = FaroColors.ink;
      case _FaroButtonVariant.danger:
        background = FaroColors.pinkSoft;
        foreground = FaroColors.pinkInk;
        iconColor = FaroColors.pinkInk;
    }

    final button = FaroPressable(
      onTap: onPressed,
      semanticLabel: label,
      scale: 0.96,
      child: Container(
        height: 50,
        width: expanded ? double.infinity : null,
        padding: EdgeInsets.symmetric(horizontal: expanded ? 12 : 16),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(FaroRadii.full),
          boxShadow: variant == _FaroButtonVariant.primary
              ? <BoxShadow>[
                  BoxShadow(
                    color: FaroColors.ink.withValues(alpha: 0.8),
                    blurRadius: 18,
                    spreadRadius: -14,
                    offset: const Offset(0, 12),
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisSize: expanded ? MainAxisSize.max : MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            if (icon != null) ...<Widget>[
              Icon(icon, size: 16, color: iconColor),
              const SizedBox(width: 6),
            ],
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: FaroText.bodyMd.copyWith(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w900,
                  color: foreground,
                ),
              ),
            ),
          ],
        ),
      ),
    );
    return button;
  }
}

Future<T?> _showFaroSheet<T>(
  BuildContext context, {
  required String title,
  required String subtitle,
  required IconData leadingIcon,
  required WidgetBuilder builder,
}) {
  final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
  return showModalBottomSheet<T>(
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
      return Container(
        clipBehavior: Clip.antiAlias,
        decoration: const BoxDecoration(
          color: FaroColors.paper,
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(34),
          ),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.viewInsetsOf(sheetContext).bottom,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                const SizedBox(height: 10),
                Container(
                  width: 42,
                  height: 5,
                  decoration: BoxDecoration(
                    color: FaroColors.ink.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(FaroRadii.full),
                  ),
                ),
                const SizedBox(height: 10),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    children: <Widget>[
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: FaroColors.lavender,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Icon(
                          leadingIcon,
                          size: 20,
                          color: FaroColors.purpleInk,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Semantics(
                              header: true,
                              child: Text(
                                title,
                                style: FaroText.titleScreen.copyWith(
                                  color: FaroColors.ink,
                                ),
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              subtitle,
                              style: FaroText.bodyMd.copyWith(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                color: FaroColors.ink.withValues(alpha: 0.64),
                              ),
                            ),
                          ],
                        ),
                      ),
                      FaroPressable(
                        onTap: () => Navigator.of(sheetContext).pop(),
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
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                Flexible(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                    child: builder(sheetContext),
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
