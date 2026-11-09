import 'dart:math' as math;
import 'package:flutter/material.dart' hide AlertDialog, TextField, showDialog;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:ming_cute_icons/ming_cute_icons.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart'
    show
        Alert,
        AlertDialog,
        Button,
        InputFeature,
        TabItem,
        Tabs,
        TextField,
        ToastLocation,
        showDialog,
        showToast;
import 'package:vessel_app/database/database.dart';
import '../viewmodel/finance_vm.dart';
import '../widgets/nautical_savings_progress.dart';
import 'captains_tips_finance.dart';

class GoalsArchipelagoScreen extends ConsumerStatefulWidget {
  const GoalsArchipelagoScreen({super.key});

  @override
  ConsumerState<GoalsArchipelagoScreen> createState() =>
      _GoalsArchipelagoScreenState();
}

class _GoalsArchipelagoScreenState extends ConsumerState<GoalsArchipelagoScreen>
    with TickerProviderStateMixin {
  int _tabIndex = 0;
  late AnimationController _waveController;

  @override
  void initState() {
    super.initState();
    _waveController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat();
  }

  @override
  void dispose() {
    _waveController.dispose();
    super.dispose();
  }

  void _showDeleteGoalDialog(BuildContext context, SavingsGoal goal) {
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Row(
            children: [
              Icon(
                MingCuteIcons.mgc_delete_2_line,
                color: Colors.redAccent,
              ),
              SizedBox(width: 8),
              Text('¿Eliminar Meta?'),
            ],
          ),
          content: Text(
            '¿Estás seguro de que deseás eliminar "${goal.name}"?\n\n'
            'Nota: Se te reembolsarán los ahorros acumulados (Bs. ${goal.savedAmount.toStringAsFixed(2)}) a sus cuentas de origen correspondientes (Efectivo/Tarjeta).',
          ),
          actions: [
            Button.ghost(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text(
                'Cancelar',
                style: TextStyle(color: Colors.grey),
              ),
            ),
            Button.destructive(
              onPressed: () async {
                Navigator.pop(dialogContext);
                final errorMessage = await ref
                    .read(financeVmProvider.notifier)
                    .deleteSavingsGoal(goal.id);
                if (!context.mounted) {
                  return;
                }
                if (errorMessage == null) {
                  showToast(
                    context: context,
                    location: ToastLocation.topCenter,
                    showDuration: const Duration(milliseconds: 3000),
                    builder: (context, overlay) => const Alert(
                      title: Text('Meta de ahorro eliminada con éxito.'),
                    ),
                  );
                } else {
                  showToast(
                    context: context,
                    location: ToastLocation.topCenter,
                    showDuration: const Duration(milliseconds: 3000),
                    builder: (context, overlay) =>
                        Alert.destructive(title: Text(errorMessage)),
                  );
                }
              },
              child: const Text('Eliminar'),
            ),
          ],
        );
      },
    );
  }

  void _showAllocateFundsDialog(BuildContext context, SavingsGoal goal) {
    final amountController = TextEditingController();
    String source = 'cash';

    String? warningText;
    String? amountError;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useRootNavigator: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            final deficit = goal.targetAmount - goal.savedAmount;

            // Simple formatting function for warning message
            String formatNum(double val) {
              return (val == val.toInt())
                  ? val.toInt().toString()
                  : val.toString();
            }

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

            return Container(
              decoration: const BoxDecoration(
                color: Color(0xFFFCFBF7),
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(28),
                  topRight: Radius.circular(28),
                ),
              ),
              padding: EdgeInsets.only(
                top: 16,
                left: 24,
                right: 24,
                bottom: MediaQuery.of(context).viewInsets.bottom + 24,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Handle bar
                    Center(
                      child: Container(
                        width: 44,
                        height: 4,
                        margin: const EdgeInsets.only(bottom: 18),
                        decoration: BoxDecoration(
                          color: const Color(0xFFE5E2E1),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    Text(
                      'Asignar a ${goal.name}',
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF2A6767),
                        fontFamily: 'Plus Jakarta Sans',
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Objetivo: Bs. ${goal.targetAmount.toStringAsFixed(2)} | Ahorrado: Bs. ${goal.savedAmount.toStringAsFixed(2)}',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey[600],
                        fontFamily: 'Plus Jakarta Sans',
                      ),
                    ),
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        Expanded(
                          child: source == 'cash'
                              ? Button.primary(
                                  onPressed: () =>
                                      setModalState(() => source = 'cash'),
                                  child: const Center(child: Text('Efectivo')),
                                )
                              : Button.outline(
                                  onPressed: () =>
                                      setModalState(() => source = 'cash'),
                                  child: const Center(child: Text('Efectivo')),
                                ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: source == 'card'
                              ? Button.primary(
                                  onPressed: () =>
                                      setModalState(() => source = 'card'),
                                  child: const Center(child: Text('Tarjeta')),
                                )
                              : Button.outline(
                                  onPressed: () =>
                                      setModalState(() => source = 'card'),
                                  child: const Center(child: Text('Tarjeta')),
                                ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: amountController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      placeholder: const Text('Monto a Asignar'),
                      features: const [
                        InputFeature.leading(Icon(MingCuteIcons.mgc_coin_line)),
                      ],
                      onChanged: (val) {
                        setModalState(() {
                          checkWarning();
                        });
                      },
                    ),
                    if (amountError != null) ...[
                      const SizedBox(height: 6),
                      Text(
                        amountError!,
                        style: const TextStyle(
                          color: Colors.redAccent,
                          fontSize: 12,
                        ),
                      ),
                    ],
                    if (warningText != null) ...[
                      const SizedBox(height: 12),
                      GestureDetector(
                        key: const Key('allocation_warning_link'),
                        onTap: () {
                          setModalState(() {
                            amountController.text = formatNum(deficit);
                            warningText = null;
                          });
                        },
                        child: Text(
                          warningText!,
                          style: const TextStyle(
                            color: Colors.redAccent,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            decoration: TextDecoration.underline,
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    CaptainTipLuxuryCard(
                      situation: 'allocate-dialog-helmsman',
                      title: 'Consejo del Timonel',
                      margin: EdgeInsets.zero,
                    ),
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        Expanded(
                          child: Button.ghost(
                            onPressed: () => Navigator.pop(context),
                            child: const Text('Cancelar'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Button.primary(
                            onPressed: () async {
                              final validationError = validateAmount(
                                amountController.text,
                              );
                              if (validationError != null) {
                                setModalState(
                                  () => amountError = validationError,
                                );
                                return;
                              }
                              final amount = double.parse(
                                amountController.text,
                              );
                              final errorMessage = await ref
                                  .read(financeVmProvider.notifier)
                                  .allocateSavings(
                                    goalId: goal.id,
                                    amount: amount,
                                    sourceBalanceType: source,
                                  );
                              if (!context.mounted) {
                                return;
                              }
                              if (errorMessage == null) {
                                Navigator.pop(context);
                                showToast(
                                  context: context,
                                  location: ToastLocation.topCenter,
                                  showDuration:
                                      const Duration(milliseconds: 3000),
                                  builder: (context, overlay) => const Alert(
                                    title: Text('¡Fondos asignados con éxito!'),
                                  ),
                                );
                              } else {
                                showToast(
                                  context: context,
                                  location: ToastLocation.topCenter,
                                  showDuration:
                                      const Duration(milliseconds: 3000),
                                  builder: (context, overlay) =>
                                      Alert.destructive(
                                    title: Text(errorMessage),
                                  ),
                                );
                              }
                            },
                            child: const Text('Asignar'),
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
      },
    );
  }

  void _showWithdrawSavingsBottomSheet(
    BuildContext context,
    SavingsGoal goal,
  ) {
    if (goal.savedAmount <= 0) {
      showToast(
        context: context,
        location: ToastLocation.topCenter,
        showDuration: const Duration(milliseconds: 3000),
        builder: (context, overlay) => const Alert.destructive(
          title: Text('Esta meta no tiene fondos acumulados para retirar.'),
        ),
      );
      return;
    }

    final amountController = TextEditingController();
    String target = 'cash';
    String? amountError;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useRootNavigator: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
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

            return Container(
              decoration: const BoxDecoration(
                color: Color(0xFFFCFBF7),
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(28),
                  topRight: Radius.circular(28),
                ),
              ),
              padding: EdgeInsets.only(
                top: 16,
                left: 24,
                right: 24,
                bottom: MediaQuery.of(context).viewInsets.bottom + 24,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: 44,
                        height: 4,
                        margin: const EdgeInsets.only(bottom: 18),
                        decoration: BoxDecoration(
                          color: const Color(0xFFE5E2E1),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    Text(
                      'Retirar de ${goal.name}',
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF9C3F59),
                        fontFamily: 'Plus Jakarta Sans',
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Disponible para retirar: Bs. ${goal.savedAmount.toStringAsFixed(2)}',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey[600],
                        fontFamily: 'Plus Jakarta Sans',
                      ),
                    ),
                    const SizedBox(height: 18),
                    const Text(
                      'Destino del retiro:',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF536164),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: target == 'cash'
                              ? Button.primary(
                                  onPressed: () =>
                                      setModalState(() => target = 'cash'),
                                  child: const Center(child: Text('Efectivo')),
                                )
                              : Button.outline(
                                  onPressed: () =>
                                      setModalState(() => target = 'cash'),
                                  child: const Center(child: Text('Efectivo')),
                                ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: target == 'card'
                              ? Button.primary(
                                  onPressed: () =>
                                      setModalState(() => target = 'card'),
                                  child: const Center(child: Text('Tarjeta')),
                                )
                              : Button.outline(
                                  onPressed: () =>
                                      setModalState(() => target = 'card'),
                                  child: const Center(child: Text('Tarjeta')),
                                ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: amountController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      placeholder: const Text('Monto a Retirar'),
                      features: const [
                        InputFeature.leading(Icon(MingCuteIcons.mgc_coin_line)),
                      ],
                    ),
                    if (amountError != null) ...[
                      const SizedBox(height: 6),
                      Text(
                        amountError!,
                        style: const TextStyle(
                          color: Colors.redAccent,
                          fontSize: 12,
                        ),
                      ),
                    ],
                    const SizedBox(height: 24),
                    Row(
                      children: [
                        Expanded(
                          child: Button.ghost(
                            onPressed: () => Navigator.pop(context),
                            child: const Text('Cancelar'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Button.primary(
                            onPressed: () async {
                              final validationError = validateAmount(
                                amountController.text,
                              );
                              if (validationError != null) {
                                setModalState(
                                  () => amountError = validationError,
                                );
                                return;
                              }
                              final amount = double.parse(
                                amountController.text,
                              );
                              final errorMessage = await ref
                                  .read(financeVmProvider.notifier)
                                  .withdrawSavings(
                                    goalId: goal.id,
                                    amount: amount,
                                    targetBalanceType: target,
                                  );
                              if (!context.mounted) {
                                return;
                              }
                              if (errorMessage == null) {
                                Navigator.pop(context);
                                showToast(
                                  context: context,
                                  location: ToastLocation.topCenter,
                                  showDuration:
                                      const Duration(milliseconds: 3000),
                                  builder: (context, overlay) => const Alert(
                                    title: Text('¡Fondos retirados con éxito!'),
                                  ),
                                );
                              } else {
                                showToast(
                                  context: context,
                                  location: ToastLocation.topCenter,
                                  showDuration:
                                      const Duration(milliseconds: 3000),
                                  builder: (context, overlay) =>
                                      Alert.destructive(
                                    title: Text(errorMessage),
                                  ),
                                );
                              }
                            },
                            child: const Text('Retirar'),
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
      },
    );
  }

  Future<void> _showAddGoalBottomSheet(BuildContext context) {
    final nameController = TextEditingController();
    final targetAmountController = TextEditingController();
    DateTime? targetDate;
    String? dateError;
    String? nameError;
    String? targetAmountError;

    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useRootNavigator: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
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

            return Container(
              decoration: const BoxDecoration(
                color: Color(0xFFFCFBF7),
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(28),
                  topRight: Radius.circular(28),
                ),
              ),
              padding: EdgeInsets.only(
                top: 16,
                left: 24,
                right: 24,
                bottom: MediaQuery.of(context).viewInsets.bottom + 24,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: 44,
                        height: 4,
                        margin: const EdgeInsets.only(bottom: 18),
                        decoration: BoxDecoration(
                          color: const Color(0xFFE5E2E1),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const Text(
                      'Nueva Meta de Ahorro',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF2A6767),
                        fontFamily: 'Plus Jakarta Sans',
                      ),
                    ),
                    const SizedBox(height: 20),
                    TextField(
                      controller: nameController,
                      placeholder: const Text('Nombre de la Meta'),
                      features: const [
                        InputFeature.leading(
                          Icon(MingCuteIcons.mgc_flag_3_line),
                        ),
                      ],
                    ),
                    if (nameError != null) ...[
                      const SizedBox(height: 6),
                      Text(
                        nameError!,
                        style: const TextStyle(
                          color: Colors.redAccent,
                          fontSize: 12,
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    TextField(
                      controller: targetAmountController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      placeholder: const Text('Monto Objetivo (Bs.)'),
                      features: const [
                        InputFeature.leading(
                          Icon(MingCuteIcons.mgc_coin_line),
                        ),
                      ],
                    ),
                    if (targetAmountError != null) ...[
                      const SizedBox(height: 6),
                      Text(
                        targetAmountError!,
                        style: const TextStyle(
                          color: Colors.redAccent,
                          fontSize: 12,
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    InkWell(
                      onTap: () async {
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: DateTime.now().add(
                            const Duration(days: 30),
                          ),
                          firstDate: DateTime.now(),
                          lastDate: DateTime(2100),
                        );
                        if (picked != null) {
                          setModalState(() {
                            targetDate = picked;
                            dateError = null;
                          });
                        }
                      },
                      child: InputDecorator(
                        decoration: InputDecoration(
                          labelText: 'Fecha Objetivo',
                          prefixIcon: const Icon(
                            MingCuteIcons.mgc_calendar_line,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                            borderSide: const BorderSide(
                              color: Color(0xFFF0E9D3),
                            ),
                          ),
                          errorText: dateError,
                        ),
                        child: Text(
                          targetDate == null
                              ? 'Seleccionar Fecha'
                              : '${targetDate!.year}-${targetDate!.month.toString().padLeft(2, '0')}-${targetDate!.day.toString().padLeft(2, '0')}',
                          style: TextStyle(
                            color: targetDate == null
                                ? Colors.grey[600]
                                : Colors.black87,
                            fontFamily: 'Plus Jakarta Sans',
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    Button.primary(
                      onPressed: () async {
                        if (targetDate == null) {
                          setModalState(() {
                            dateError =
                                'Por favor selecciona una fecha objetivo';
                          });
                          return;
                        }
                        final nameValidationError = validateName(
                          nameController.text,
                        );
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
                              targetAmount: double.parse(
                                targetAmountController.text,
                              ),
                              targetDate: targetDate!,
                            );
                        if (!context.mounted) {
                          return;
                        }
                        if (error == null) {
                          Navigator.pop(context);
                          showToast(
                            context: context,
                            location: ToastLocation.topCenter,
                            showDuration: const Duration(
                              milliseconds: 3000,
                            ),
                            builder: (context, overlay) => const Alert(
                              title: Text('¡Meta de ahorro creada!'),
                            ),
                          );
                        } else {
                          showToast(
                            context: context,
                            location: ToastLocation.topCenter,
                            showDuration: const Duration(
                              milliseconds: 3000,
                            ),
                            builder: (context, overlay) =>
                                Alert.destructive(title: Text(error)),
                          );
                        }
                      },
                      child: const Text('Crear Meta'),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final stateAsync = ref.watch(financeVmProvider);

    return Scaffold(
      backgroundColor: const Color(0xFFFCFBF7),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            // Custom Luxury Header matching finance_screen.dart
            Container(
              decoration: const BoxDecoration(
                color: Color(0xFFFCFBF7),
                border: Border(
                  bottom: BorderSide(color: Color(0xFFF0E9D3), width: 1),
                ),
              ),
              child: Stack(
                children: [
                  Positioned(
                    bottom: 0,
                    left: 0,
                    right: 0,
                    height: 35,
                    child: AnimatedBuilder(
                      animation: _waveController,
                      builder: (context, child) => CustomPaint(
                        painter: _HeaderWavePainter(
                          wavePhase: _waveController.value * 2 * math.pi,
                          waveColor1: const Color(
                            0xFFD9C693,
                          ).withValues(alpha: 0.08),
                          waveColor2: const Color(
                            0xFF1A5C5F,
                          ).withValues(alpha: 0.04),
                        ),
                      ),
                    ),
                  ),
                  SafeArea(
                    bottom: false,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(24, 16, 24, 20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Button.ghost(
                                onPressed: () => Navigator.maybePop(context),
                                child: const Icon(
                                  MingCuteIcons.mgc_arrow_left_line,
                                  color: Color(0xFF9C3F59),
                                ),
                              ),
                              const Spacer(),
                              // Luxury "+ Nueva Meta" button
                              GestureDetector(
                                onTap: () => _showAddGoalBottomSheet(context),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 8,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF2A6767),
                                    borderRadius: BorderRadius.circular(20),
                                    boxShadow: [
                                      BoxShadow(
                                        color: const Color(0xFF2A6767)
                                            .withValues(alpha: 0.20),
                                        blurRadius: 8,
                                        offset: const Offset(0, 3),
                                      ),
                                    ],
                                  ),
                                  child: const Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        MingCuteIcons.mgc_add_line,
                                        color: Colors.white,
                                        size: 16,
                                      ),
                                      SizedBox(width: 5),
                                      Text(
                                        'Nueva Meta',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 12,
                                          fontWeight: FontWeight.bold,
                                          fontFamily: 'Plus Jakarta Sans',
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          const Text(
                            'Archipiélago\nde Metas',
                            style: TextStyle(
                              fontSize: 30,
                              height: 1.2,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF111827),
                              fontFamily: 'serif',
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Islas y destinos de tu travesía de ahorro',
                            style: TextStyle(
                              fontSize: 13,
                              color: Colors.grey[600],
                              fontFamily: 'Plus Jakarta Sans',
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Content Body
            Expanded(
              child: stateAsync.when(
                data: (state) {
                  final activeGoals = state.goals
                      .where((g) => g.savedAmount < g.targetAmount)
                      .toList();
                  final completedGoals = state.goals
                      .where((g) => g.savedAmount >= g.targetAmount)
                      .toList();
                  final totalSaved = state.goals.fold(
                    0.0,
                    (sum, g) => sum + g.savedAmount,
                  );

                  return Column(
                    children: [
                      const SizedBox(height: 12),
                      // ── Stats summary: 3 luxury sub-cards ────────────────
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Row(
                          children: [
                            _buildStatSubCard(
                              title: 'Total Ahorrado',
                              value: 'Bs. ${totalSaved.toStringAsFixed(0)}',
                              icon: MingCuteIcons.mgc_coin_2_line,
                              accentColor: const Color(0xFF2A6767),
                            ),
                            const SizedBox(width: 8),
                            _buildStatSubCard(
                              title: 'Metas Activas',
                              value: '${activeGoals.length}',
                              icon: MingCuteIcons.mgc_sailboat_line,
                              accentColor: const Color(0xFFD97706),
                            ),
                            const SizedBox(width: 8),
                            _buildStatSubCard(
                              title: 'Completadas',
                              value: '${completedGoals.length}',
                              icon: MingCuteIcons.mgc_flag_3_line,
                              accentColor: const Color(0xFF9C3F59),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),

                      // Tab Bar
                      Container(
                        height: 46,
                        margin: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 4,
                        ),
                        child: Tabs(
                          index: _tabIndex,
                          onChanged: (i) => setState(() => _tabIndex = i),
                          expand: true,
                          children: const [
                            TabItem(child: Text('En Alta Mar')),
                            TabItem(child: Text('En Puerto')),
                          ],
                        ),
                      ),
                      const SizedBox(height: 6),

                      Expanded(
                        child: _tabIndex == 0
                            ? _buildGoalsList(
                                context,
                                activeGoals,
                                isActiveList: true,
                              )
                            : _buildGoalsList(
                                context,
                                completedGoals,
                                isActiveList: false,
                              ),
                      ),
                    ],
                  );
                },
                loading: () => const Center(
                  child: CircularProgressIndicator(color: Color(0xFF9C3F59)),
                ),
                error: (err, stack) => Center(child: Text('Error: $err')),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatSubCard({
    required String title,
    required String value,
    required IconData icon,
    required Color accentColor,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: const Color(0xFFF0E9D3),
            width: 1.0,
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF536164).withValues(alpha: 0.04),
              blurRadius: 10,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 14, color: accentColor),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    title,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: Colors.grey[600],
                      fontFamily: 'Plus Jakarta Sans',
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              value,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: accentColor,
                fontFamily: 'Plus Jakarta Sans',
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGoalsList(
    BuildContext context,
    List<SavingsGoal> goals, {
    required bool isActiveList,
  }) {
    if (goals.isEmpty && !isActiveList) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              MingCuteIcons.mgc_compass_line,
              size: 54,
              color: Colors.grey[400],
            ),
            const SizedBox(height: 12),
            Text(
              'No hay metas en el puerto',
              style: TextStyle(
                color: Colors.grey[600],
                fontSize: 15,
                fontWeight: FontWeight.bold,
                fontFamily: 'Plus Jakarta Sans',
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Las metas completadas al 100% atracarán aquí.',
              style: TextStyle(
                color: Colors.grey[500],
                fontSize: 12,
                fontFamily: 'Plus Jakarta Sans',
              ),
            ),
          ],
        ),
      );
    }

    final totalItems = goals.isEmpty
        ? 2
        : goals.length + (isActiveList ? 1 : 0);

    return ListView.builder(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.all(16),
      itemCount: totalItems,
      itemBuilder: (context, index) {
        if (isActiveList && index == 0) {
          return CaptainTipLuxuryCard(
            situation: 'goals-archipelago-header',
            title: 'Bitácora del Cofre',
            icon: MingCuteIcons.mgc_safe_box_line,
            margin: const EdgeInsets.only(bottom: 16),
          );
        }

        if (goals.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.only(top: 40.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    MingCuteIcons.mgc_compass_line,
                    size: 54,
                    color: Colors.grey[400],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'No hay metas en alta mar',
                    style: TextStyle(
                      color: Colors.grey[600],
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      fontFamily: 'Plus Jakarta Sans',
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Creá una nueva meta de ahorro con el botón superior.',
                    style: TextStyle(
                      color: Colors.grey[500],
                      fontSize: 12,
                      fontFamily: 'Plus Jakarta Sans',
                    ),
                  ),
                ],
              ),
            ),
          );
        }

        final goalIndex = isActiveList ? index - 1 : index;
        final goal = goals[goalIndex];
        final progressVal = (goal.savedAmount / goal.targetAmount).clamp(
          0.0,
          1.0,
        );

        return GestureDetector(
              onLongPress: () => _showWithdrawSavingsBottomSheet(context, goal),
              child: NauticalSavingsProgress(
                progress: progressVal,
                goalName: goal.name,
                savedAmount: goal.savedAmount,
                targetAmount: goal.targetAmount,
                targetDate: goal.targetDate,
                onAllocatePressed: () => _showAllocateFundsDialog(context, goal),
                onDeletePressed: () => _showDeleteGoalDialog(context, goal),
              ),
            )
            .animate()
            .fadeIn(
              duration: 400.ms,
              delay: (60 * goalIndex).ms,
              curve: Curves.easeOutQuad,
            )
            .slideY(
              begin: 0.2,
              duration: 400.ms,
              delay: (60 * goalIndex).ms,
              curve: Curves.easeOutCubic,
            );
      },
    );
  }
}

class _HeaderWavePainter extends CustomPainter {
  final double wavePhase;
  final Color waveColor1;
  final Color waveColor2;

  _HeaderWavePainter({
    required this.wavePhase,
    required this.waveColor1,
    required this.waveColor2,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final path1 = Path();
    path1.moveTo(0, h);

    final path2 = Path();
    path2.moveTo(0, h);

    final yBase = h * 0.5;
    const a1 = 4.0;
    const a2 = 2.5;
    final k1 = 2 * math.pi / w;
    final k2 = 3 * math.pi / w;

    for (double x = 0; x <= w; x++) {
      final y1 = yBase + a1 * math.sin(x * k1 + wavePhase);
      path1.lineTo(x, y1);

      final y2 = yBase + a2 * math.cos(x * k2 - wavePhase);
      path2.lineTo(x, y2);
    }

    path1.lineTo(w, h);
    path1.close();

    path2.lineTo(w, h);
    path2.close();

    canvas.drawPath(
      path1,
      Paint()
        ..color = waveColor1
        ..style = PaintingStyle.fill,
    );
    canvas.drawPath(
      path2,
      Paint()
        ..color = waveColor2
        ..style = PaintingStyle.fill,
    );
  }

  @override
  bool shouldRepaint(covariant _HeaderWavePainter oldDelegate) {
    return oldDelegate.wavePhase != wavePhase;
  }
}
