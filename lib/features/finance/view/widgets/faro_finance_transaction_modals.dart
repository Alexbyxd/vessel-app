import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ming_cute_icons/ming_cute_icons.dart';
import 'package:vessel_app/database/database.dart';
import 'package:vessel_app/features/dashboard/view/widgets/faro_ui.dart';
import 'package:vessel_app/features/finance/view/widgets/faro_finance_category_modal.dart';
import 'package:vessel_app/features/finance/view/widgets/faro_finance_common.dart';
import 'package:vessel_app/features/finance/view/widgets/faro_finance_primitives.dart';
import 'package:vessel_app/features/finance/viewmodel/finance_vm.dart';
import 'package:vessel_app/shared/ui/faro_tokens.dart';

typedef FaroTransactionRegistered = void Function({
  required double amount,
  required String type,
  required String categoryName,
  required String paymentMethod,
});

Future<void> showFaroAddTransactionSheet(
  BuildContext hostContext,
  WidgetRef ref, {
  required FaroTransactionRegistered onRegistered,
}) async {
  final initialState = ref.read(financeVmProvider).value;
  if (initialState == null) return;
  if (initialState.categories.isEmpty) {
    faroFinanceSnack(
      hostContext,
      'No hay categorías disponibles. Por favor, realiza el onboarding primero.',
      error: true,
    );
    return;
  }

  final amountController = TextEditingController();
  final descriptionController = TextEditingController();
  var type = 'expense';
  var paymentMethod = 'cash';
  var selectedCategoryId = initialState.categories.first.id;
  final knownCategoryIds = initialState.categories.map((c) => c.id).toSet();
  String? amountError;
  StateSetter? modalSetState;

  amountController.addListener(() => modalSetState?.call(() {}));

  String? validateAmount(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'El monto es requerido';
    }
    final parsed = double.tryParse(value.replaceAll(',', '.'));
    if (parsed == null || parsed <= 0) {
      return 'Debe ser un número positivo';
    }
    return null;
  }

  final future = showFaroFinanceSheet<void>(
    hostContext,
    title: 'Nueva Transacción',
    subtitle: 'Registrá un movimiento en tu bitácora',
    leadingIcon: MingCuteIcons.mgc_compass_fill,
    builder: (sheetContext) {
      return StatefulBuilder(
        builder: (context, setModalState) {
          modalSetState = setModalState;
          final liveState =
              ref.read(financeVmProvider).value ?? initialState;
          final filteredCategories = liveState.categories
              .where((c) => c.type == type)
              .toList();
          for (final category in filteredCategories) {
            if (!knownCategoryIds.contains(category.id)) {
              knownCategoryIds.add(category.id);
              selectedCategoryId = category.id;
            }
          }
          final topCategories = filteredCategories.take(10).toList();
          if (topCategories.isNotEmpty &&
              !topCategories.any((c) => c.id == selectedCategoryId)) {
            selectedCategoryId = topCategories.first.id;
          }
          final effectiveCategoryId = topCategories.isEmpty
              ? null
              : selectedCategoryId;
          final parsedAmount =
              double.tryParse(amountController.text.replaceAll(',', '.')) ??
                  0.0;
          final limit = liveState.stormLimit ?? 1000.0;
          final projected = liveState.monthExpense + parsedAmount;
          final projectedUsage =
              limit > 0 ? projected / limit : (projected > 0 ? 1.0 : 0.0);
          final nearLimit = type == 'expense' &&
              parsedAmount > 0 &&
              (limit <= 0 || projectedUsage >= 0.8);
          final reduce =
              MediaQuery.maybeOf(context)?.disableAnimations ?? false;

          Future<void> submit() async {
            final validationError = validateAmount(amountController.text);
            if (validationError != null) {
              setModalState(() => amountError = validationError);
              return;
            }
            if (effectiveCategoryId == null) {
              faroFinanceSnack(
                context,
                'Elegí una categoría para continuar.',
                error: true,
              );
              return;
            }
            final amount = double.parse(
              amountController.text.replaceAll(',', '.'),
            );
            final description = descriptionController.text.trim();
            final errorMessage = await ref
                .read(financeVmProvider.notifier)
                .addTransaction(
                  categoryId: effectiveCategoryId,
                  amount: amount,
                  type: type,
                  paymentMethod: paymentMethod,
                  description: description.isEmpty ? null : description,
                );
            if (!context.mounted) return;
            if (errorMessage == null) {
              final categoryName = liveState.categories
                  .firstWhere(
                    (c) => c.id == effectiveCategoryId,
                    orElse: () => Category(
                      id: effectiveCategoryId,
                      name: 'Sin categoría',
                      type: type,
                    ),
                  )
                  .name;
              Navigator.of(context).pop();
              onRegistered(
                amount: amount,
                type: type,
                categoryName: categoryName,
                paymentMethod: paymentMethod,
              );
            } else {
              faroFinanceSnack(context, errorMessage, error: true);
            }
          }

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              KeyedSubtree(
                key: const ValueKey('bubble_type'),
                child: FaroFinanceSegmented(
                  keyPrefix: 'tx_type',
                  selected: type,
                  onChanged: (value) {
                    setModalState(() {
                      type = value;
                      final list = liveState.categories
                          .where((c) => c.type == value)
                          .toList();
                      if (list.isNotEmpty) {
                        selectedCategoryId = list.first.id;
                      }
                    });
                  },
                  options: const <FaroFinanceSegmentOption>[
                    FaroFinanceSegmentOption(
                      value: 'expense',
                      label: 'Gasto',
                      icon: MingCuteIcons.mgc_arrow_left_down_line,
                    ),
                    FaroFinanceSegmentOption(
                      value: 'income',
                      label: 'Ingreso',
                      icon: MingCuteIcons.mgc_arrow_right_up_line,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              KeyedSubtree(
                key: const ValueKey('bubble_payment'),
                child: FaroFinanceSegmented(
                  keyPrefix: 'tx_payment',
                  semanticLabel: 'Método',
                  selected: paymentMethod,
                  onChanged: (value) =>
                      setModalState(() => paymentMethod = value),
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
              ),
              const SizedBox(height: 16),
              KeyedSubtree(
                key: const ValueKey('bubble_category'),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'Categoría',
                      style: FaroText.bodySm.copyWith(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        color: FaroColors.ink.withValues(alpha: 0.72),
                      ),
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      height: 92,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        physics: const BouncingScrollPhysics(),
                        children: <Widget>[
                          ...topCategories.map((category) {
                            final selected = category.id == effectiveCategoryId;
                            final stored = category.color == null
                                ? null
                                : Color(category.color!);
                            final catColor =
                                faroCategoryColor(category.name, stored);
                            final iconInk = catColor.computeLuminance() < 0.42
                                ? FaroColors.paper
                                : FaroColors.ink;
                            return Padding(
                              padding: const EdgeInsets.only(right: 10),
                              child: FaroPressable(
                                key: ValueKey('tx_category_${category.id}'),
                                onTap: () {
                                  setModalState(
                                    () => selectedCategoryId = category.id,
                                  );
                                },
                                semanticLabel: 'Categoría ${category.name}',
                                selected: selected,
                                scale: 0.96,
                                child: SizedBox(
                                  width: 66,
                                  child: Column(
                                    children: <Widget>[
                                      AnimatedScale(
                                        scale: selected ? 1.06 : 1,
                                        duration: reduce
                                            ? Duration.zero
                                            : FaroMotion.spring,
                                        curve: FaroMotion.springCurve,
                                        child: AnimatedContainer(
                                          duration: reduce
                                              ? Duration.zero
                                              : FaroMotion.state,
                                          curve: FaroMotion.ease,
                                          width: 54,
                                          height: 54,
                                          decoration: BoxDecoration(
                                            shape: BoxShape.circle,
                                            color: catColor,
                                            border: Border.all(
                                              color: selected
                                                  ? FaroColors.ink
                                                  : FaroColors.paper
                                                      .withValues(alpha: 0.7),
                                              width: selected ? 2.5 : 1.5,
                                            ),
                                            boxShadow: selected
                                                ? <BoxShadow>[
                                                    BoxShadow(
                                                      color: FaroColors.ink
                                                          .withValues(alpha: 0.18),
                                                      blurRadius: 14,
                                                      spreadRadius: -8,
                                                      offset: const Offset(0, 6),
                                                    ),
                                                  ]
                                                : null,
                                          ),
                                          child: Icon(
                                            faroFinanceIconFor(category),
                                            color: iconInk,
                                            size: 24,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: 5),
                                      Text(
                                        category.name,
                                        textAlign: TextAlign.center,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: FaroText.bodySm.copyWith(
                                          fontSize: 10.5,
                                          fontWeight: selected
                                              ? FontWeight.w900
                                              : FontWeight.w600,
                                          color: FaroColors.ink,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          }),
                          FaroPressable(
                            key: const ValueKey('tx_new_category'),
                            onTap: () async {
                              await showFaroAddCategorySheet(sheetContext);
                              if (context.mounted) setModalState(() {});
                            },
                            semanticLabel: 'Nueva categoría',
                            scale: 0.96,
                            child: SizedBox(
                              width: 66,
                              child: Column(
                                children: <Widget>[
                                  Container(
                                    width: 54,
                                    height: 54,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: FaroColors.paperWarm,
                                      border: Border.all(
                                        color: FaroColors.hairline,
                                        width: 1.5,
                                      ),
                                    ),
                                    child: const Icon(
                                      MingCuteIcons.mgc_add_line,
                                      color: FaroColors.purpleInk,
                                      size: 24,
                                    ),
                                  ),
                                  const SizedBox(height: 5),
                                  Text(
                                    '+ Nueva',
                                    style: FaroText.bodySm.copyWith(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w800,
                                      color: FaroColors.purpleInk,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              KeyedSubtree(
                key: const ValueKey('bubble_amount'),
                child: FaroFinanceTextField(
                  key: const ValueKey('tx_amount_field'),
                  controller: amountController,
                  label: 'Monto (Bs.)',
                  prefixText: 'Bs.',
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  errorText: amountError,
                  semanticLabel: 'Monto de la transacción',
                  onChanged: (_) {
                    if (amountError != null) {
                      setModalState(() => amountError = null);
                    }
                  },
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: <Widget>[
                  for (final quick in <double>[20, 35, 50, 100])
                    FaroFinanceAmountChip(
                      label: faroFinanceInputNumber(quick),
                      onTap: () {
                        amountController.text = faroFinanceInputNumber(quick);
                        amountController.selection =
                            TextSelection.collapsed(offset: amountController.text.length);
                        setModalState(() => amountError = null);
                      },
                    ),
                ],
              ),
              const SizedBox(height: 12),
              KeyedSubtree(
                key: const ValueKey('bubble_description'),
                child: FaroFinanceTextField(
                  key: const ValueKey('tx_description_field'),
                  controller: descriptionController,
                  label: 'Descripción (opcional)',
                  semanticLabel: 'Descripción de la transacción',
                ),
              ),
              if (nearLimit) ...<Widget>[
                const SizedBox(height: 14),
                KeyedSubtree(
                  key: const ValueKey('high_expense_warning'),
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: FaroColors.butter,
                      borderRadius: BorderRadius.circular(FaroRadii.lg),
                      border: Border.all(color: FaroColors.spark),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        Row(
                          children: <Widget>[
                            const Icon(
                              MingCuteIcons.mgc_lighthouse_line,
                              size: 18,
                              color: FaroColors.ink,
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                'El Faro de Gastos',
                                style: FaroText.titleSection.copyWith(
                                  color: FaroColors.ink,
                                ),
                              ),
                            ),
                            Text(
                              limit > 0
                                  ? '${(projectedUsage * 100).round()}%'
                                  : '100%',
                              style: FaroText.bodyMd.copyWith(
                                fontWeight: FontWeight.w900,
                                color: FaroColors.ink,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        FaroFinanceGrowBar(
                          fraction: limit > 0
                              ? projectedUsage.clamp(0.0, 1.0).toDouble()
                              : 1.0,
                          color: FaroColors.orangeDeep,
                          trackColor: FaroColors.paper.withValues(alpha: 0.7),
                          height: 8,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Con este gasto quedás al ${limit > 0 ? (projectedUsage * 100).round() : 100}% de tu límite mensual. Podés ajustarlo después.',
                          style: FaroText.bodySm.copyWith(
                            color: FaroColors.ink,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${financeFormatBs(projected)} gastados · Límite ${financeFormatBs(limit)}',
                          style: FaroText.labelXs.copyWith(
                            fontSize: 9.5,
                            color: FaroColors.ink.withValues(alpha: 0.72),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 20),
              KeyedSubtree(
                key: const ValueKey('bubble_button'),
                child: FaroFinanceButton(
                  label: 'Agregar Transacción',
                  semanticLabel: 'Agregar Transacción',
                  icon: MingCuteIcons.mgc_add_line,
                  onPressed: submit,
                ),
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
// Celebration overlay
// -----------------------------------------------------------------------------

void showFaroTransactionCelebration(
  BuildContext context, {
  required double amount,
  required String type,
  required String categoryName,
  required String paymentMethod,
}) {
  final overlay = Overlay.maybeOf(context, rootOverlay: true);
  if (overlay == null) return;
  late final OverlayEntry entry;
  var removed = false;
  void remove() {
    if (removed) return;
    removed = true;
    if (entry.mounted) entry.remove();
  }

  entry = OverlayEntry(
    builder: (_) => Positioned.fill(
      child: _FaroCelebrationOverlay(
        amount: amount,
        type: type,
        categoryName: categoryName,
        paymentMethod: paymentMethod,
        onFinished: remove,
      ),
    ),
  );
  overlay.insert(entry);
}

class _FaroCelebrationOverlay extends StatefulWidget {
  const _FaroCelebrationOverlay({
    required this.amount,
    required this.type,
    required this.categoryName,
    required this.paymentMethod,
    required this.onFinished,
  });

  final double amount;
  final String type;
  final String categoryName;
  final String paymentMethod;
  final VoidCallback onFinished;

  @override
  State<_FaroCelebrationOverlay> createState() =>
      _FaroCelebrationOverlayState();
}

class _FaroCelebrationOverlayState extends State<_FaroCelebrationOverlay>
    with TickerProviderStateMixin {
  late final AnimationController _cardController;
  late final AnimationController _checkController;
  late final AnimationController _confettiController;
  late final Timer _timer;
  bool _reduceMotion = false;
  bool _started = false;

  @override
  void initState() {
    super.initState();
    _cardController = AnimationController(
      vsync: this,
      duration: FaroMotion.spring,
    );
    _checkController = AnimationController(
      vsync: this,
      duration: FaroMotion.bounce,
    );
    _confettiController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    _timer = Timer(const Duration(milliseconds: 2400), widget.onFinished);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    _reduceMotion = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (_reduceMotion) {
      _cardController.value = 1;
      _checkController.value = 1;
      _confettiController.value = 1;
    } else {
      _cardController.forward(from: 0);
      _checkController.forward(from: 0);
      _confettiController.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _timer.cancel();
    _cardController.dispose();
    _checkController.dispose();
    _confettiController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isExpense = widget.type == 'expense';
    final title = isExpense ? '¡Gasto Registrado!' : '¡Ingreso Registrado!';
    final methodLabel =
        widget.paymentMethod == 'cash' ? 'Efectivo' : 'Tarjeta';
    final methodIcon = widget.paymentMethod == 'cash'
        ? MingCuteIcons.mgc_coin_line
        : MingCuteIcons.mgc_bank_card_line;
    final time = faroFinanceTime(DateTime.now());
    final cardCurve = CurvedAnimation(
      parent: _cardController,
      curve: FaroMotion.springCurve,
    );
    final cardScale = Tween<double>(begin: 0.82, end: 1).animate(cardCurve);
    final cardOpacity = CurvedAnimation(
      parent: _cardController,
      curve: const Interval(0, 0.45, curve: FaroMotion.ease),
    );
    final checkScale = TweenSequence<double>(<TweenSequenceItem<double>>[
      TweenSequenceItem<double>(
        tween: Tween<double>(begin: 1, end: 1.16)
            .chain(CurveTween(curve: FaroMotion.ease)),
        weight: 45,
      ),
      TweenSequenceItem<double>(
        tween: Tween<double>(begin: 1.16, end: 1)
            .chain(CurveTween(curve: FaroMotion.ease)),
        weight: 55,
      ),
    ]).animate(_checkController);

    return Material(
      type: MaterialType.transparency,
      child: Semantics(
        container: true,
        liveRegion: true,
        label:
            '$title por ${financeFormatBs(widget.amount)} en ${widget.categoryName} con $methodLabel. Bitácora financiera actualizada.',
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          excludeFromSemantics: true,
          onTap: widget.onFinished,
          child: ColoredBox(
            color: FaroColors.ink.withValues(alpha: 0.46),
            child: Stack(
              alignment: Alignment.center,
              children: <Widget>[
                Positioned.fill(
                  child: IgnorePointer(
                    child: AnimatedBuilder(
                      animation: _confettiController,
                      builder: (context, child) {
                        return CustomPaint(
                          painter: _FaroConfettiPainter(
                            progress: _reduceMotion
                                ? 1
                                : _confettiController.value,
                          ),
                        );
                      },
                    ),
                  ),
                ),
                FadeTransition(
                  opacity: cardOpacity,
                  child: ScaleTransition(
                    scale: cardScale,
                    child: Container(
                      key: const ValueKey('finance_celebration'),
                      margin: const EdgeInsets.symmetric(horizontal: 24),
                      padding: const EdgeInsets.fromLTRB(20, 22, 20, 18),
                      decoration: BoxDecoration(
                        color: FaroColors.paper,
                        borderRadius: BorderRadius.circular(FaroRadii.card),
                        boxShadow: FaroShadows.card,
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          ScaleTransition(
                            scale: checkScale,
                            child: Container(
                              width: 62,
                              height: 62,
                              decoration: const BoxDecoration(
                                color: FaroColors.mint,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                MingCuteIcons.mgc_check_circle_line,
                                size: 32,
                                color: FaroColors.mintInk,
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            title,
                            textAlign: TextAlign.center,
                            style: FaroText.headlineCard.copyWith(
                              fontSize: 23,
                              color: FaroColors.ink,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            financeFormatBs(widget.amount),
                            style: FaroText.titleTile.copyWith(
                              color: FaroColors.ink,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Wrap(
                            alignment: WrapAlignment.center,
                            spacing: 8,
                            runSpacing: 6,
                            children: <Widget>[
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: FaroColors.lavender,
                                  borderRadius:
                                      BorderRadius.circular(FaroRadii.full),
                                ),
                                child: Text(
                                  widget.categoryName,
                                  style: FaroText.labelXs.copyWith(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w900,
                                    color: FaroColors.purpleInk,
                                  ),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: FaroColors.paperPill,
                                  borderRadius:
                                      BorderRadius.circular(FaroRadii.full),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: <Widget>[
                                    Icon(
                                      methodIcon,
                                      size: 12,
                                      color: FaroColors.ink,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      methodLabel,
                                      style: FaroText.labelXs.copyWith(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w900,
                                        color: FaroColors.ink,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: FaroColors.paperPill,
                                  borderRadius:
                                      BorderRadius.circular(FaroRadii.full),
                                ),
                                child: Text(
                                  time,
                                  style: FaroText.labelXs.copyWith(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w900,
                                    color: FaroColors.ink,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          Text(
                            'Bitácora financiera actualizada',
                            textAlign: TextAlign.center,
                            style: FaroText.bodySm.copyWith(
                              color: FaroColors.ink.withValues(alpha: 0.72),
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Tocá la tarjeta para cerrar',
                            textAlign: TextAlign.center,
                            style: FaroText.labelXs.copyWith(
                              fontSize: 9,
                              color: FaroColors.ink.withValues(alpha: 0.55),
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
        ),
      ),
    );
  }
}

class _FaroConfettiPainter extends CustomPainter {
  const _FaroConfettiPainter({required this.progress});

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    const colors = <Color>[
      FaroColors.spark,
      FaroColors.pink,
      FaroColors.mint,
      FaroColors.lavenderStream,
      FaroColors.butter,
    ];
    final center = Offset(size.width / 2, size.height / 2);
    for (var i = 0; i < 18; i++) {
      final angle = i * math.pi * 2 / 18 + (i % 3) * 0.4;
      final distance = (size.shortestSide * 0.22) +
          (size.shortestSide * 0.25) * progress * (0.65 + (i % 4) * 0.12);
      final point = center +
          Offset(math.cos(angle), math.sin(angle)) * distance +
          Offset(0, 18 * progress);
      final alpha = (1 - progress * 0.35).clamp(0.25, 1.0);
      final paint = Paint()
        ..color = colors[i % colors.length].withValues(alpha: alpha);
      final radius = 3.0 + (i % 3) * 1.2;
      if (i.isEven) {
        paintFaroSpark(canvas, point, radius * 1.8, paint.color);
      } else {
        canvas.drawCircle(point, radius, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _FaroConfettiPainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}
