import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:ming_cute_icons/ming_cute_icons.dart';
import 'package:vessel_app/database/database.dart';
import 'package:vessel_app/features/dashboard/view/widgets/faro_loading.dart';
import 'package:vessel_app/features/dashboard/view/widgets/faro_ui.dart';
import 'package:vessel_app/features/finance/view/widgets/faro_finance_common.dart';
import 'package:vessel_app/features/finance/view/widgets/faro_finance_primitives.dart';
import 'package:vessel_app/features/finance/viewmodel/finance_vm.dart';
import 'package:vessel_app/features/finance/widgets/nautical_savings_progress.dart';
import 'package:vessel_app/shared/ui/faro_tokens.dart';

// -----------------------------------------------------------------------------
// Masthead
// -----------------------------------------------------------------------------

class FaroFinanceMasthead extends StatelessWidget {
  const FaroFinanceMasthead({
    super.key,
    required this.userName,
    required this.onAddTransaction,
  });

  final String userName;
  final VoidCallback onAddTransaction;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final cleanName = userName.trim().isEmpty ? 'Capitán' : userName.trim();
    final greeting = '${faroFinanceGreeting(now)} $cleanName';
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: <Widget>[
        const _FaroFinanceAvatar(),
        const SizedBox(width: 11),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Container(
                    width: 24,
                    height: 24,
                    decoration: const BoxDecoration(
                      color: FaroColors.lavender,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      MingCuteIcons.mgc_wallet_line,
                      size: 14,
                      color: FaroColors.purpleInk,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      'Finanzas',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: FaroText.headlineXl.copyWith(
                        color: FaroColors.ink,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                greeting,
                key: const ValueKey('finance_greeting'),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: FaroText.bodyMd.copyWith(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: FaroColors.ink.withValues(alpha: 0.76),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                faroFinanceEyebrow(now),
                key: const ValueKey('finance_date_eyebrow'),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: FaroText.microLabel.copyWith(
                  fontSize: 9,
                  color: FaroColors.ink.withValues(alpha: 0.62),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        FaroPressable(
          key: const ValueKey('add_transaction_button'),
          onTap: onAddTransaction,
          semanticLabel: 'Nueva transacción',
          scale: 0.96,
          child: SizedBox(
            width: 44,
            height: 44,
            child: faroBackdropBlur(
              sigma: 18,
              borderRadius: BorderRadius.circular(FaroRadii.full),
              child: Stack(
                alignment: Alignment.center,
                children: <Widget>[
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: <Color>[
                          FaroColors.paper.withValues(alpha: 0.72),
                          FaroColors.paper.withValues(alpha: 0.52),
                        ],
                      ),
                      border: Border.all(color: FaroGlass.borderLight),
                      boxShadow: <BoxShadow>[
                        BoxShadow(
                          color: FaroColors.ink.withValues(alpha: 0.20),
                          blurRadius: 16,
                          spreadRadius: -12,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                  ),
                  Positioned(
                    top: 2,
                    left: 12,
                    right: 12,
                    child: Container(
                      height: 1,
                      decoration: BoxDecoration(
                        color: FaroColors.paper.withValues(alpha: 0.95),
                        borderRadius: BorderRadius.circular(FaroRadii.full),
                      ),
                    ),
                  ),
                  const Icon(
                    MingCuteIcons.mgc_add_line,
                    size: 22,
                    color: FaroColors.ink,
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _FaroFinanceAvatar extends StatelessWidget {
  const _FaroFinanceAvatar();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 46,
      height: 46,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[FaroColors.butterSoft, FaroColors.apricot],
        ),
        border: Border.all(color: FaroColors.paper, width: 2.5),
        boxShadow: <BoxShadow>[
          const BoxShadow(
            color: FaroColors.apricotDeep,
            spreadRadius: 1.5,
            blurRadius: 0,
          ),
          BoxShadow(
            color: FaroColors.ink.withValues(alpha: 0.18),
            blurRadius: 16,
            spreadRadius: -10,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Center(
        child: CustomPaint(
          size: const Size(28, 28),
          painter: const _FaroSmileyPainter(),
        ),
      ),
    );
  }
}

class _FaroSmileyPainter extends CustomPainter {
  const _FaroSmileyPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.shortestSide / 32;
    canvas.save();
    canvas.scale(scale, scale);
    const center = Offset(16, 16);
    canvas.drawCircle(center, 12, Paint()..color = FaroColors.butter);
    final stroke = Paint()
      ..color = FaroColors.faceInk
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    canvas.drawCircle(center, 12, stroke);
    final eye = Paint()..color = FaroColors.faceInk;
    canvas.drawCircle(const Offset(11.6, 14), 1.5, eye);
    canvas.drawCircle(const Offset(20.4, 14), 1.5, eye);
    final smile = Path()
      ..moveTo(11, 19.4)
      ..cubicTo(13.4, 23.6, 18.6, 23.6, 21, 19.4);
    canvas.drawPath(smile, stroke);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _FaroSmileyPainter oldDelegate) => false;
}

// -----------------------------------------------------------------------------
// Search pill
// -----------------------------------------------------------------------------

class FaroFinanceSearchPill extends StatelessWidget {
  const FaroFinanceSearchPill({
    super.key,
    required this.controller,
    required this.hint,
    required this.hasQuery,
    required this.onClear,
  });

  final TextEditingController controller;
  final String hint;
  final bool hasQuery;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 48,
      padding: const EdgeInsets.only(left: 14, right: 4),
      decoration: BoxDecoration(
        color: FaroColors.paper.withValues(alpha: 0.82),
        borderRadius: BorderRadius.circular(FaroRadii.full),
        border: Border.all(color: FaroGlass.borderLight),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: FaroColors.ink.withValues(alpha: 0.12),
            blurRadius: 16,
            spreadRadius: -12,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: <Widget>[
          const Icon(
            MingCuteIcons.mgc_search_line,
            size: 18,
            color: FaroColors.ink,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              key: const ValueKey('finance_search_field'),
              controller: controller,
              style: FaroText.bodyMd.copyWith(
                fontSize: 12.5,
                color: FaroColors.ink,
              ),
              decoration: InputDecoration(
                hintText: hint,
                hintStyle: FaroText.bodyMd.copyWith(
                  fontSize: 12.5,
                  color: FaroColors.ink.withValues(alpha: 0.48),
                ),
                border: InputBorder.none,
                isDense: true,
                contentPadding: EdgeInsets.zero,
              ),
            ),
          ),
          if (hasQuery)
            FaroPressable(
              key: const ValueKey('finance_search_clear'),
              onTap: onClear,
              semanticLabel: 'Limpiar búsqueda',
              scale: 0.96,
              child: const SizedBox(
                width: 44,
                height: 44,
                child: Icon(
                  MingCuteIcons.mgc_close_circle_line,
                  size: 18,
                  color: FaroColors.ink,
                ),
              ),
            ),
          Semantics(
            container: true,
            button: true,
            label: 'Buscar por voz',
            child: SizedBox(
              key: const ValueKey('finance_mic_button'),
              width: 44,
              height: 44,
              child: Center(
                child: Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: FaroColors.lavender,
                    shape: BoxShape.circle,
                    border: Border.all(color: FaroGlass.borderLight),
                  ),
                  child: const Icon(
                    MingCuteIcons.mgc_mic_line,
                    size: 17,
                    color: FaroColors.purpleInk,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// Tabs with sliding thumb + FadeThrough panel switcher
// -----------------------------------------------------------------------------

class FaroFinanceTabs extends StatelessWidget {
  const FaroFinanceTabs({
    super.key,
    required this.index,
    required this.onChanged,
  });

  final int index;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    return Container(
      height: 54,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: FaroColors.paperPill,
        borderRadius: BorderRadius.circular(FaroRadii.full),
        border: Border.all(color: FaroColors.hairline),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final thumbWidth = (constraints.maxWidth - 8) / 2;
          return Stack(
            children: <Widget>[
              AnimatedPositioned(
                duration: reduce ? Duration.zero : FaroMotion.container,
                curve: FaroMotion.ease,
                left: index == 0 ? 0 : thumbWidth,
                top: 0,
                bottom: 0,
                width: thumbWidth,
                child: Container(
                  decoration: BoxDecoration(
                    color: FaroColors.paper,
                    borderRadius: BorderRadius.circular(FaroRadii.full),
                    boxShadow: FaroShadows.card,
                  ),
                ),
              ),
              Row(
                children: <Widget>[
                  Expanded(
                    child: _FaroTabButton(
                      key: const ValueKey('finance_tab_transactions'),
                      label: 'Transacciones',
                      icon: MingCuteIcons.mgc_list_check_line,
                      selected: index == 0,
                      onTap: () => onChanged(0),
                    ),
                  ),
                  Expanded(
                    child: _FaroTabButton(
                      key: const ValueKey('finance_tab_goals'),
                      label: 'Metas de Ahorro',
                      icon: MingCuteIcons.mgc_target_line,
                      selected: index == 1,
                      onTap: () => onChanged(1),
                    ),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}

class _FaroTabButton extends StatelessWidget {
  const _FaroTabButton({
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
    return FaroPressable(
      onTap: onTap,
      semanticLabel: label,
      selected: selected,
      scale: 0.985,
      child: SizedBox(
        height: 46,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            Icon(
              icon,
              size: 16,
              color: selected
                  ? FaroColors.purpleInk
                  : FaroColors.ink.withValues(alpha: 0.62),
            ),
            const SizedBox(width: 5),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: FaroText.bodyMd.copyWith(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                  color: selected ? FaroColors.ink : FaroColors.ink.withValues(alpha: 0.72),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class FaroFinanceTabPanels extends StatelessWidget {
  const FaroFinanceTabPanels({
    super.key,
    required this.index,
    required this.transactionsPanel,
    required this.goalsPanel,
  });

  final int index;
  final Widget transactionsPanel;
  final Widget goalsPanel;

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final duration = reduce ? Duration.zero : const Duration(milliseconds: 300);
    return AnimatedSwitcher(
      duration: duration,
      switchInCurve: FaroMotion.ease,
      switchOutCurve: FaroMotion.ease,
      layoutBuilder: (currentChild, previousChildren) {
        return Stack(
          alignment: Alignment.topCenter,
          children: <Widget>[
            ...previousChildren,
            if (currentChild != null) currentChild,
          ],
        );
      },
      transitionBuilder: (child, animation) {
        final curved = CurvedAnimation(parent: animation, curve: FaroMotion.ease);
        return FadeTransition(
          opacity: curved,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.985, end: 1).animate(curved),
            child: child,
          ),
        );
      },
      child: KeyedSubtree(
        key: ValueKey<String>('finance_panel_$index'),
        child: index == 0 ? transactionsPanel : goalsPanel,
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// Hero card
// -----------------------------------------------------------------------------

class FaroFinanceHeroCard extends StatelessWidget {
  const FaroFinanceHeroCard({
    super.key,
    required this.state,
    required this.onLimitTap,
    required this.onIncomeTap,
    required this.onExpenseTap,
  });

  final FinanceState state;
  final VoidCallback onLimitTap;
  final VoidCallback onIncomeTap;
  final VoidCallback onExpenseTap;

  @override
  Widget build(BuildContext context) {
    final total = state.totalBalance;
    final amountDigits = financeFormatBs(total).replaceFirst('Bs. ', '');
    final delta = state.expenseDeltaAmount;
    final percent = state.expenseDeltaPercent;
    final deltaSign = delta >= 0 ? '+' : '−';
    final deltaText =
        '$deltaSign${financeFormatBs(delta.abs())} · ${faroFinanceSignedPercent(percent)} % vs. mes anterior';
    final deltaGood = delta <= 0;
    final usage = state.stormUsage;
    final usageClamped = usage.clamp(0.0, 1.0).toDouble();
    final limit = state.stormLimit ?? 1000.0;
    final monthsCovered = limit > 0 ? total / limit : 0.0;
    final cashShare = state.cashShare;
    final cardShare = state.cardShare;

    return Container(
      key: const ValueKey('finance_hero'),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(FaroRadii.hero),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[
            FaroColors.purple,
            FaroColors.purpleDeep,
            FaroColors.purpleDeepest,
          ],
        ),
        boxShadow: FaroShadows.hero,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(FaroRadii.hero),
        child: Stack(
          children: <Widget>[
            Positioned(
              top: -36,
              right: -24,
              child: IgnorePointer(
                child: Container(
                  width: 170,
                  height: 170,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: <Color>[
                        FaroColors.paper.withValues(alpha: 0.18),
                        FaroColors.paper.withValues(alpha: 0),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Row(
                              children: <Widget>[
                                const Icon(
                                  MingCuteIcons.mgc_wallet_line,
                                  size: 14,
                                  color: FaroColors.paper,
                                ),
                                const SizedBox(width: 5),
                                Text(
                                  'SALDO TOTAL',
                                  style: FaroText.microLabel.copyWith(
                                    fontSize: 9.5,
                                    color: FaroColors.paper
                                        .withValues(alpha: 0.82),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.baseline,
                                textBaseline: TextBaseline.alphabetic,
                                children: <Widget>[
                                  Text(
                                    'Bs.',
                                    style: FaroText.titleHero.copyWith(
                                      color: FaroColors.paper
                                          .withValues(alpha: 0.82),
                                      fontSize: 18,
                                    ),
                                  ),
                                  const SizedBox(width: 5),
                                  Text(
                                    amountDigits,
                                    key: const ValueKey(
                                      'finance_total_balance',
                                    ),
                                    style: FaroText.displayScore.copyWith(
                                      color: FaroColors.paper,
                                      fontSize: 54,
                                      letterSpacing: -2.4,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 10),
                            Align(
                              alignment: Alignment.centerLeft,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: deltaGood
                                      ? FaroColors.mint
                                      : FaroColors.pinkSoft,
                                  borderRadius:
                                      BorderRadius.circular(FaroRadii.full),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: <Widget>[
                                    Icon(
                                      deltaGood
                                          ? MingCuteIcons.mgc_trending_down_line
                                          : MingCuteIcons.mgc_trending_up_line,
                                      size: 14,
                                      color: deltaGood
                                          ? FaroColors.mintInk
                                          : FaroColors.pinkInk,
                                    ),
                                    const SizedBox(width: 5),
                                    Flexible(
                                      child: Text(
                                        deltaText,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: FaroText.labelXs.copyWith(
                                          fontSize: 9.5,
                                          fontWeight: FontWeight.w900,
                                          color: deltaGood
                                              ? FaroColors.mintInk
                                              : FaroColors.pinkInk,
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
                      const SizedBox(width: 8),
                      const _FaroHeroChestDoodle(),
                    ],
                  ),
                  const SizedBox(height: 14),
                  _FaroWeekTrend(state: state),
                  const SizedBox(height: 12),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: _FaroHeroGlassBox(
                          icon: MingCuteIcons.mgc_coin_line,
                          label: 'Efectivo',
                          percent: (cashShare * 100).round(),
                          amount: financeFormatBs(state.balances.cashBalance),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _FaroHeroGlassBox(
                          icon: MingCuteIcons.mgc_bank_card_line,
                          label: 'Tarjeta',
                          percent: (cardShare * 100).round(),
                          amount: financeFormatBs(state.balances.cardBalance),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Semantics(
                    label:
                        'Reparto del saldo: ${(cashShare * 100).round()} por ciento en efectivo, ${(cardShare * 100).round()} por ciento en tarjeta',
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(FaroRadii.full),
                      child: SizedBox(
                        height: 8,
                        child: LayoutBuilder(
                          builder: (context, constraints) {
                            final width = constraints.maxWidth;
                            return Stack(
                              children: <Widget>[
                                Container(
                                  color: FaroColors.paper.withValues(alpha: 0.22),
                                ),
                                Positioned(
                                  left: 0,
                                  top: 0,
                                  bottom: 0,
                                  width: width * cashShare,
                                  child: const ColoredBox(color: FaroColors.mint),
                                ),
                                Positioned(
                                  left: width * cashShare,
                                  top: 0,
                                  bottom: 0,
                                  width: width * cardShare,
                                  child: const ColoredBox(
                                    color: FaroColors.lavenderStream,
                                  ),
                                ),
                              ],
                            );
                          },
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  FaroPressable(
                    key: const ValueKey('finance_limit_row'),
                    onTap: onLimitTap,
                    semanticLabel:
                        '${(usage * 100).round()} por ciento del límite mensual. Ajustar límite.',
                    scale: 0.985,
                    child: Row(
                      children: <Widget>[
                        FaroFinanceRing(
                          value: usageClamped,
                          size: 32,
                          strokeWidth: 4,
                          color: FaroColors.spark,
                          trackColor: FaroColors.paper.withValues(alpha: 0.3),
                          child: const Icon(
                            MingCuteIcons.mgc_shield_line,
                            size: 12,
                            color: FaroColors.spark,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            '${(usage * 100).round()}% del límite mensual',
                            style: FaroText.bodySm.copyWith(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                              color: FaroColors.paper,
                            ),
                          ),
                        ),
                        if (monthsCovered > 0)
                          Text(
                            '${monthsCovered.toStringAsFixed(1).replaceAll('.', ',')} meses',
                            style: FaroText.labelXs.copyWith(
                              fontSize: 9.5,
                              color: FaroColors.paper.withValues(alpha: 0.78),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: _FaroHeroFlow(
                          key: const ValueKey('finance_income_flow'),
                          label: 'Ingresos',
                          amount: financeFormatBs(state.monthIncome),
                          icon: MingCuteIcons.mgc_arrow_down_line,
                          onTap: onIncomeTap,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _FaroHeroFlow(
                          key: const ValueKey('finance_expense_flow'),
                          label: 'Gastos',
                          amount: financeFormatBs(state.monthExpense),
                          icon: MingCuteIcons.mgc_arrow_up_line,
                          onTap: onExpenseTap,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FaroHeroGlassBox extends StatelessWidget {
  const _FaroHeroGlassBox({
    required this.icon,
    required this.label,
    required this.percent,
    required this.amount,
  });

  final IconData icon;
  final String label;
  final int percent;
  final String amount;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
      decoration: BoxDecoration(
        color: FaroGlass.heroChipTint,
        borderRadius: BorderRadius.circular(FaroRadii.md),
        border: Border.all(color: FaroGlass.borderDark),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(icon, size: 13, color: FaroColors.paper),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: FaroText.labelXs.copyWith(
                    fontSize: 9.5,
                    color: FaroColors.paper.withValues(alpha: 0.86),
                  ),
                ),
              ),
              Text(
                '$percent%',
                style: FaroText.labelXs.copyWith(
                  fontSize: 9,
                  color: FaroColors.paper.withValues(alpha: 0.78),
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              amount,
              style: FaroText.bodyMd.copyWith(
                fontSize: 13,
                fontWeight: FontWeight.w900,
                color: FaroColors.paper,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FaroHeroFlow extends StatelessWidget {
  const _FaroHeroFlow({
    super.key,
    required this.label,
    required this.amount,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final String amount;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return FaroPressable(
      onTap: onTap,
      semanticLabel: 'Ver detalle de $label',
      scale: 0.985,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: FaroGlass.heroChipTint,
          borderRadius: BorderRadius.circular(FaroRadii.md),
          border: Border.all(color: FaroGlass.borderDark),
        ),
        child: Row(
          children: <Widget>[
            Icon(icon, size: 15, color: FaroColors.mint),
            const SizedBox(width: 5),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    label,
                    style: FaroText.labelXs.copyWith(
                      fontSize: 9,
                      color: FaroColors.paper.withValues(alpha: 0.78),
                    ),
                  ),
                  Text(
                    amount,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: FaroText.bodyMd.copyWith(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w900,
                      color: FaroColors.paper,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              MingCuteIcons.mgc_information_line,
              size: 14,
              color: FaroColors.paper,
            ),
          ],
        ),
      ),
    );
  }
}

class _FaroHeroChestDoodle extends StatelessWidget {
  const _FaroHeroChestDoodle();

  @override
  Widget build(BuildContext context) {
    return const SizedBox(
      width: 76,
      height: 76,
      child: CustomPaint(painter: _FaroChestPainter()),
    );
  }
}

class _FaroChestPainter extends CustomPainter {
  const _FaroChestPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 120;
    canvas.save();
    canvas.scale(s, s);
    canvas.drawCircle(
      const Offset(64, 62),
      46,
      Paint()..color = FaroColors.purpleSoft.withValues(alpha: 0.55),
    );
    final chest = Path()
      ..moveTo(24, 62)
      ..cubicTo(24, 52, 30, 44, 37, 41)
      ..lineTo(79, 41)
      ..cubicTo(86, 44, 92, 52, 92, 62)
      ..lineTo(92, 82)
      ..cubicTo(92, 85.3, 89.3, 88, 86, 88)
      ..lineTo(30, 88)
      ..cubicTo(26.7, 88, 24, 85.3, 24, 82)
      ..close();
    canvas.drawPath(chest, Paint()..color = FaroColors.butter);
    final outline = Paint()
      ..color = FaroColors.ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(chest, outline);
    canvas.drawLine(const Offset(24, 62), const Offset(92, 62), outline);
    final band = Paint()
      ..color = FaroColors.orange
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round;
    final bandPath = Path()
      ..moveTo(30, 62)
      ..cubicTo(30, 54, 35, 48, 41, 46)
      ..lineTo(79, 46)
      ..quadraticBezierTo(86, 48, 91, 62);
    canvas.drawPath(bandPath, band);
    final lock = RRect.fromRectAndRadius(
      const Rect.fromLTWH(55, 55, 13, 13),
      const Radius.circular(3.2),
    );
    canvas.drawRRect(lock, Paint()..color = FaroColors.pink);
    canvas.drawRRect(lock, outline);
    canvas.drawLine(const Offset(61.5, 68), const Offset(61.5, 74), outline);
    paintFaroSpark(canvas, const Offset(94, 28), 7.4, FaroColors.spark);
    canvas.drawCircle(const Offset(20, 40), 4, Paint()..color = FaroColors.spark);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _FaroChestPainter oldDelegate) => false;
}

class _FaroWeekTrend extends StatelessWidget {
  const _FaroWeekTrend({required this.state});

  final FinanceState state;

  @override
  Widget build(BuildContext context) {
    final totals = state.weekTotals;
    final maxValue = totals.fold<double>(
      0,
      (current, day) => math.max(current, day.expense + day.income),
    );
    final weekNet = totals.fold<double>(
      0,
      (sum, day) => sum + day.income - day.expense,
    );
    final netText =
        '${weekNet >= 0 ? '+' : '−'}${financeFormatBs(weekNet.abs())}';
    const dayLetters = <String>['L', 'M', 'M', 'J', 'V', 'S', 'D'];
    return Semantics(
      container: true,
      label:
          'Tendencia de los últimos 7 días. Variación neta $netText.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              const Icon(
                MingCuteIcons.mgc_trending_up_line,
                size: 13,
                color: FaroColors.spark,
              ),
              const SizedBox(width: 4),
              Text(
                '7 días',
                style: FaroText.labelXs.copyWith(
                  fontSize: 9,
                  color: FaroColors.paper.withValues(alpha: 0.78),
                ),
              ),
              const Spacer(),
              Text(
                netText,
                style: FaroText.labelXs.copyWith(
                  fontSize: 9.5,
                  fontWeight: FontWeight.w900,
                  color: FaroColors.paper,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          SizedBox(
            key: const ValueKey('finance_week_bars'),
            height: 46,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: <Widget>[
                for (var i = 0; i < totals.length; i++)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 2),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: <Widget>[
                          Expanded(
                            child: _FaroWeekBar(
                              index: i,
                              fraction: maxValue > 0
                                  ? (totals[i].expense + totals[i].income) /
                                      maxValue
                                  : 0.28,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            dayLetters[i],
                            style: FaroText.labelXs.copyWith(
                              fontSize: 8,
                              color: FaroColors.paper.withValues(alpha: 0.68),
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
    );
  }
}

class _FaroWeekBar extends StatefulWidget {
  const _FaroWeekBar({required this.index, required this.fraction});

  final int index;
  final double fraction;

  @override
  State<_FaroWeekBar> createState() => _FaroWeekBarState();
}

class _FaroWeekBarState extends State<_FaroWeekBar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    final total = FaroMotion.bars.inMilliseconds + FaroMotion.stagger.inMilliseconds * 6;
    _controller = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: total),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (_reduceMotion != reduce) {
      _reduceMotion = reduce;
      if (reduce) {
        _controller.value = 1;
      } else {
        _controller.forward(from: 0);
      }
    } else if (!reduce && !_controller.isAnimating && _controller.value == 0) {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bar = AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final total = FaroMotion.bars.inMilliseconds +
            FaroMotion.stagger.inMilliseconds * 6;
        final delay = (FaroMotion.stagger.inMilliseconds * widget.index) / total;
        final span = FaroMotion.bars.inMilliseconds / total;
        final t = _reduceMotion
            ? 1.0
            : ((_controller.value - delay) / span).clamp(0.0, 1.0);
        final curved = FaroMotion.barsCurve.transform(t);
        final height = 0.18 + 0.82 * widget.fraction.clamp(0.0, 1.0) * curved;
        return Align(
          alignment: Alignment.bottomCenter,
          child: FractionallySizedBox(
            heightFactor: height.clamp(0.0, 1.0),
            widthFactor: 0.72,
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(FaroRadii.full),
                gradient: LinearGradient(
                  begin: Alignment.bottomCenter,
                  end: Alignment.topCenter,
                  colors: widget.index == 6
                      ? const <Color>[FaroColors.spark, FaroColors.paper]
                      : <Color>[
                          FaroColors.paper.withValues(alpha: 0.46),
                          FaroColors.paper.withValues(alpha: 0.78),
                        ],
                ),
              ),
            ),
          ),
        );
      },
    );
    return bar;
  }
}

// -----------------------------------------------------------------------------
// Paz Mental + monthly limit
// -----------------------------------------------------------------------------

class FaroFinancePazMentalCard extends StatelessWidget {
  const FaroFinancePazMentalCard({
    super.key,
    required this.state,
    required this.onAdjustLimit,
  });

  final FinanceState state;
  final VoidCallback onAdjustLimit;

  @override
  Widget build(BuildContext context) {
    final score = state.pazMentalScore;
    final usage = state.stormUsage;
    final usageClamped = usage.clamp(0.0, 1.0).toDouble();
    final limit = state.stormLimit ?? 1000.0;
    final status = state.pazMentalStatus;
    final atDay = status == 'Al día';
    final accent = atDay ? FaroColors.mintDeep : FaroColors.pinkInk;
    final remaining = limit - state.monthExpense;
    final now = state.now ?? DateTime.now();
    final daysLeft = faroFinanceDaysLeftInMonth(now);
    final daysLabel = daysLeft == 0 ? 'Último día' : '$daysLeft días';

    return Container(
      key: const ValueKey('monthly_limit_block'),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: FaroColors.paper,
        borderRadius: BorderRadius.circular(FaroRadii.xl),
        boxShadow: FaroShadows.card,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              FaroFinanceRing(
                value: score,
                size: 60,
                strokeWidth: 6.5,
                color: accent,
                trackColor: FaroColors.surfaceContainer,
                semanticLabel:
                    'Paz Mental ${(score * 100).round()} por ciento',
                child: Text(
                  '${(score * 100).round()}%',
                  style: FaroText.bodyMd.copyWith(
                    fontSize: 13,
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
                    Row(
                      children: <Widget>[
                        const Icon(
                          MingCuteIcons.mgc_happy_line,
                          size: 16,
                          color: FaroColors.mintDeep,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          'Paz Mental',
                          style: FaroText.titleSection.copyWith(
                            color: FaroColors.ink,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'LÍMITE MENSUAL',
                      style: FaroText.microLabel.copyWith(
                        fontSize: 8.5,
                        color: FaroColors.ink.withValues(alpha: 0.62),
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${financeFormatBs(state.monthExpense)} de ${financeFormatBs(limit)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: FaroText.bodyMd.copyWith(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        color: FaroColors.ink,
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
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: atDay ? FaroColors.mint : FaroColors.pinkSoft,
                      borderRadius: BorderRadius.circular(FaroRadii.full),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Icon(
                          MingCuteIcons.mgc_shield_line,
                          size: 12,
                          color: atDay
                              ? FaroColors.mintInk
                              : FaroColors.pinkInk,
                        ),
                        const SizedBox(width: 3),
                        Text(
                          status,
                          style: FaroText.labelXs.copyWith(
                            fontSize: 9,
                            fontWeight: FontWeight.w900,
                            color: atDay
                                ? FaroColors.mintInk
                                : FaroColors.pinkInk,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    '${(usage * 100).round()}% usado',
                    style: FaroText.labelXs.copyWith(
                      fontSize: 8.5,
                      color: FaroColors.ink.withValues(alpha: 0.62),
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          FaroFinanceGrowBar(
            key: const ValueKey('finance_limit_progress'),
            fraction: usageClamped,
            color: accent,
            height: 8,
            trackColor: FaroColors.surfaceContainer,
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 10,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            alignment: WrapAlignment.spaceBetween,
            children: <Widget>[
              Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  const Icon(
                    MingCuteIcons.mgc_wallet_line,
                    size: 13,
                    color: FaroColors.ink,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    remaining >= 0
                        ? 'Quedan ${financeFormatBs(remaining)}'
                        : 'Excedido ${financeFormatBs(remaining.abs())}',
                    style: FaroText.labelXs.copyWith(
                      fontSize: 10,
                      color: FaroColors.ink.withValues(alpha: 0.78),
                    ),
                  ),
                ],
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  const Icon(
                    MingCuteIcons.mgc_calendar_line,
                    size: 13,
                    color: FaroColors.ink,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    daysLabel,
                    style: FaroText.labelXs.copyWith(
                      fontSize: 10,
                      color: FaroColors.ink.withValues(alpha: 0.78),
                    ),
                  ),
                ],
              ),
              FaroFinanceButton(
                key: const ValueKey('finance_adjust_limit_button'),
                label: 'Ajustar límite',
                icon: MingCuteIcons.mgc_settings_3_line,
                variant: FaroFinanceButtonVariant.ghost,
                expand: false,
                height: 44,
                onPressed: onAdjustLimit,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// Spotlight savings goal
// -----------------------------------------------------------------------------

class FaroFinanceGoalSpotlight extends StatelessWidget {
  const FaroFinanceGoalSpotlight({
    super.key,
    required this.state,
    required this.onAssign,
    required this.onOpenArchipelago,
    required this.onCreateGoal,
  });

  final FinanceState state;
  final ValueChanged<SavingsGoal> onAssign;
  final VoidCallback onOpenArchipelago;
  final VoidCallback onCreateGoal;

  @override
  Widget build(BuildContext context) {
    final goal = state.spotlightGoal;
    if (goal == null) {
      return FaroPressable(
        key: const ValueKey('finance_create_goal_cta'),
        onTap: onCreateGoal,
        semanticLabel: 'Creá tu primera meta de ahorro',
        scale: 0.985,
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: FaroColors.lavender,
            borderRadius: BorderRadius.circular(FaroRadii.card),
          ),
          child: Row(
            children: <Widget>[
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: FaroColors.paper.withValues(alpha: 0.72),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  MingCuteIcons.mgc_flag_3_line,
                  size: 20,
                  color: FaroColors.purpleInk,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'Creá tu primera meta de ahorro',
                      style: FaroText.titleSection.copyWith(
                        color: FaroColors.ink,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'Dale un rumbo a tu próximo ahorro y el Faro te acompaña.',
                      style: FaroText.bodySm.copyWith(
                        color: FaroColors.ink.withValues(alpha: 0.72),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const Icon(
                MingCuteIcons.mgc_arrow_right_line,
                size: 18,
                color: FaroColors.purpleInk,
              ),
            ],
          ),
        ),
      );
    }

    final progress = state.goalProgress(goal);
    final active = state.activeGoalsCount;
    final activeLabel = active == 1 ? '1 activa' : '$active activas';
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: FaroColors.lavender,
        borderRadius: BorderRadius.circular(FaroRadii.card),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: FaroColors.lavenderDeep.withValues(alpha: 0.30),
            blurRadius: 24,
            spreadRadius: -18,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              FaroFinanceRing(
                value: progress,
                size: 58,
                strokeWidth: 6,
                color: FaroColors.lavenderDeep,
                trackColor: FaroColors.paper.withValues(alpha: 0.78),
                semanticLabel:
                    '${(progress * 100).round()} por ciento de la meta',
                child: Text(
                  '${(progress * 100).round()}%',
                  style: FaroText.bodyMd.copyWith(
                    fontSize: 12.5,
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
                    Row(
                      children: <Widget>[
                        const Icon(
                          MingCuteIcons.mgc_target_line,
                          size: 13,
                          color: FaroColors.purpleInk,
                        ),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            'Metas de ahorro · $activeLabel',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: FaroText.microLabel.copyWith(
                              fontSize: 8.5,
                              color: FaroColors.ink.withValues(alpha: 0.72),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: <Widget>[
                        const Icon(
                          MingCuteIcons.mgc_flag_3_line,
                          size: 15,
                          color: FaroColors.purpleInk,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            goal.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: FaroText.titleSection.copyWith(
                              color: FaroColors.ink,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Row(
                      children: <Widget>[
                        const Icon(
                          MingCuteIcons.mgc_coin_line,
                          size: 13,
                          color: FaroColors.ink,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            '${financeFormatBs(goal.savedAmount)} de ${financeFormatBs(goal.targetAmount)}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: FaroText.bodySm.copyWith(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: FaroColors.ink.withValues(alpha: 0.78),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: <Widget>[
              Expanded(
                child: FaroFinanceButton(
                  key: const ValueKey('finance_assign_funds_button'),
                  label: 'Asignar fondos',
                  icon: MingCuteIcons.mgc_add_line,
                  variant: FaroFinanceButtonVariant.solid,
                  onPressed: () => onAssign(goal),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: FaroFinanceButton(
                  key: const ValueKey('finance_open_archipelago_button'),
                  label: 'Archipiélago',
                  icon: MingCuteIcons.mgc_compass_2_line,
                  variant: FaroFinanceButtonVariant.ghost,
                  onPressed: onOpenArchipelago,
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
// Categories ranking
// -----------------------------------------------------------------------------

class FaroFinanceCategoriesCard extends StatelessWidget {
  const FaroFinanceCategoriesCard({
    super.key,
    required this.state,
    required this.onAddCategory,
  });

  final FinanceState state;
  final VoidCallback onAddCategory;

  @override
  Widget build(BuildContext context) {
    final stats = state.categoryStats;
    final expenseCategories =
        state.categories.where((c) => c.type == 'expense').length;
    final incomeCategories =
        state.categories.where((c) => c.type == 'income').length;
    final expenseLabel = expenseCategories == 1
        ? '1 categoría de gasto'
        : '$expenseCategories categorías de gasto';
    final incomeLabel = incomeCategories == 1
        ? '1 de ingreso'
        : '$incomeCategories de ingreso';

    return Container(
      key: const ValueKey('finance_categories_card'),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: FaroColors.paper,
        borderRadius: BorderRadius.circular(FaroRadii.xl),
        boxShadow: FaroShadows.card,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: FaroColors.lavender,
                  borderRadius: BorderRadius.circular(FaroRadii.sm),
                ),
                child: const Icon(
                  MingCuteIcons.mgc_tag_line,
                  size: 19,
                  color: FaroColors.purpleInk,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'Categorías',
                      style: FaroText.titleSection.copyWith(
                        color: FaroColors.ink,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '$expenseLabel · $incomeLabel',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: FaroText.labelXs.copyWith(
                        fontSize: 9.5,
                        color: FaroColors.ink.withValues(alpha: 0.62),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              FaroFinanceButton(
                key: const ValueKey('finance_add_category_button'),
                label: 'Categoría',
                icon: MingCuteIcons.mgc_add_line,
                variant: FaroFinanceButtonVariant.ghost,
                expand: false,
                height: 44,
                onPressed: onAddCategory,
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (stats.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: Center(
                child: Text(
                  state.categories.isEmpty
                      ? 'Sin categorías aún'
                      : 'Sin movimientos este mes',
                  style: FaroText.bodyMd.copyWith(
                    color: FaroColors.ink.withValues(alpha: 0.72),
                  ),
                ),
              ),
            )
          else
            for (var i = 0; i < stats.length; i++)
              Padding(
                padding: EdgeInsets.only(bottom: i == stats.length - 1 ? 0 : 10),
                child: _FaroCategoryRankRow(stat: stats[i], index: i),
              ),
        ],
      ),
    );
  }
}

class _FaroCategoryRankRow extends StatelessWidget {
  const _FaroCategoryRankRow({required this.stat, required this.index});

  final FinanceCategoryStat stat;
  final int index;

  @override
  Widget build(BuildContext context) {
    final stored = stat.category.color == null
        ? null
        : Color(stat.category.color!);
    final color = faroCategoryColor(stat.category.name, stored);
    final countLabel = stat.count == 1 ? '1 movimiento' : '${stat.count} movimientos';
    final markColor = index == 0
        ? FaroColors.butterSoft
        : (index == 1 ? FaroColors.lavender : FaroColors.mint);
    return Semantics(
      container: true,
      label:
          'Puesto ${index + 1}: ${stat.category.name}, $countLabel, ${financeFormatBs(stat.total)}',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 24,
                height: 24,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: markColor,
                  shape: BoxShape.circle,
                ),
                child: Text(
                  '${index + 1}',
                  style: FaroText.labelXs.copyWith(
                    fontSize: 10,
                    fontWeight: FontWeight.w900,
                    color: FaroColors.ink,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              FaroCategoryTile(
                category: stat.category,
                color: color,
                size: 26,
                radius: 9,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      stat.category.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: FaroText.bodyMd.copyWith(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: FaroColors.ink,
                      ),
                    ),
                    Text(
                      countLabel,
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
              const SizedBox(width: 8),
              Text(
                financeFormatBs(stat.total),
                style: FaroText.bodyMd.copyWith(
                  fontSize: 12,
                  fontWeight: FontWeight.w900,
                  color: FaroColors.ink,
                  fontFeatures: const <ui.FontFeature>[
                    ui.FontFeature.tabularFigures(),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Padding(
            padding: const EdgeInsets.only(left: 32),
            child: FaroFinanceGrowBar(
              fraction: stat.share,
              color: color,
              height: 6,
              index: index,
              staggerMilliseconds: 70,
            ),
          ),
        ],
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// Quick actions
// -----------------------------------------------------------------------------

class FaroFinanceQuickActions extends StatelessWidget {
  const FaroFinanceQuickActions({
    super.key,
    required this.onTransaction,
    required this.onCategory,
    required this.onTransfer,
    required this.onAdjust,
  });

  final VoidCallback onTransaction;
  final VoidCallback onCategory;
  final VoidCallback onTransfer;
  final VoidCallback onAdjust;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Expanded(
          child: _FaroQuickActionTile(
            key: const ValueKey('quick_transaction'),
            label: 'Transacción',
            icon: MingCuteIcons.mgc_add_line,
            color: FaroColors.peach,
            semanticLabel: 'Nueva transacción',
            onTap: onTransaction,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _FaroQuickActionTile(
            key: const ValueKey('quick_category'),
            label: 'Categoría',
            icon: MingCuteIcons.mgc_tag_line,
            color: FaroColors.lavender,
            semanticLabel: 'Nueva categoría',
            onTap: onCategory,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _FaroQuickActionTile(
            key: const ValueKey('quick_transfer'),
            label: 'Transferir',
            icon: MingCuteIcons.mgc_transfer_3_line,
            color: FaroColors.mint,
            semanticLabel: 'Transferir fondos entre efectivo y tarjeta',
            onTap: onTransfer,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _FaroQuickActionTile(
            key: const ValueKey('quick_adjust'),
            label: 'Ajustar Saldo',
            icon: MingCuteIcons.mgc_settings_3_line,
            color: FaroColors.pinkSoft,
            semanticLabel: 'Ajustar saldo de efectivo o tarjeta',
            onTap: onAdjust,
          ),
        ),
      ],
    );
  }
}

class _FaroQuickActionTile extends StatelessWidget {
  const _FaroQuickActionTile({
    super.key,
    required this.label,
    required this.icon,
    required this.color,
    required this.semanticLabel,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final Color color;
  final String semanticLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return FaroPressable(
      onTap: onTap,
      semanticLabel: semanticLabel,
      scale: 0.96,
      child: Container(
        height: 86,
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 10),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(FaroRadii.lg),
          boxShadow: <BoxShadow>[
            BoxShadow(
              color: FaroColors.ink.withValues(alpha: 0.10),
              blurRadius: 16,
              spreadRadius: -12,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: FaroColors.paper.withValues(alpha: 0.58),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 18, color: FaroColors.ink),
            ),
            const SizedBox(height: 7),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                maxLines: 1,
                style: FaroText.labelXs.copyWith(
                  fontSize: 10,
                  fontWeight: FontWeight.w900,
                  color: FaroColors.ink,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// Recent movements
// -----------------------------------------------------------------------------

class _FaroDaySlice {
  const _FaroDaySlice({
    required this.date,
    required this.transactions,
    required this.income,
    required this.expense,
  });

  final DateTime date;
  final List<Transaction> transactions;
  final double income;
  final double expense;
}

List<_FaroDaySlice> _filterDayGroups(FinanceState state, String query) {
  final q = query.trim().toLowerCase();
  final byId = state.categoryById;
  final result = <_FaroDaySlice>[];
  for (final group in state.dayGroups) {
    final filtered = q.isEmpty
        ? group.transactions
        : group.transactions.where((tx) {
            final cat = byId[tx.categoryId];
            final description = (tx.description ?? '').toLowerCase();
            final categoryName = (cat?.name ?? '').toLowerCase();
            return description.contains(q) || categoryName.contains(q);
          }).toList();
    if (filtered.isEmpty) continue;
    var income = 0.0;
    var expense = 0.0;
    for (final tx in filtered) {
      if (tx.type == 'income') {
        income += tx.amount;
      } else if (tx.type == 'expense') {
        expense += tx.amount;
      }
    }
    result.add(
      _FaroDaySlice(
        date: group.date,
        transactions: filtered,
        income: q.isEmpty ? group.income : income,
        expense: q.isEmpty ? group.expense : expense,
      ),
    );
  }
  return result;
}

class FaroFinanceMovementsSection extends StatelessWidget {
  const FaroFinanceMovementsSection({
    super.key,
    required this.state,
    required this.searchQuery,
    required this.onOpenBitacora,
    required this.onOpenTransaction,
    required this.onAddTransaction,
  });

  final FinanceState state;
  final String searchQuery;
  final VoidCallback onOpenBitacora;
  final void Function(Transaction tx, Category category) onOpenTransaction;
  final VoidCallback onAddTransaction;

  @override
  Widget build(BuildContext context) {
    final reference = state.now ?? DateTime.now();
    final groups = _filterDayGroups(state, searchQuery);
    final byId = state.categoryById;
    final hasQuery = searchQuery.trim().isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          children: <Widget>[
            Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                color: FaroColors.lavender,
                borderRadius: BorderRadius.circular(FaroRadii.sm),
              ),
              child: const Icon(
                MingCuteIcons.mgc_list_check_line,
                size: 16,
                color: FaroColors.purpleInk,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Movimientos recientes',
                style: FaroText.titleSection.copyWith(
                  color: FaroColors.ink,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
            const SizedBox(width: 8),
            FaroPressable(
              key: const Key('ver_bitacora_btn'),
              onTap: onOpenBitacora,
              semanticLabel: 'Ver la bitácora completa de transacciones',
              scale: 0.96,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 44, minWidth: 44),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(
                      'Ver bitácora',
                      style: FaroText.labelXs.copyWith(
                        fontSize: 10,
                        fontWeight: FontWeight.w900,
                        color: FaroColors.purpleInk,
                      ),
                    ),
                    const SizedBox(width: 3),
                    const Icon(
                      MingCuteIcons.mgc_arrow_right_line,
                      size: 14,
                      color: FaroColors.purpleInk,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (groups.isEmpty)
          Padding(
            key: const ValueKey('finance_empty_transactions'),
            padding: const EdgeInsets.symmetric(vertical: 24),
            child: Column(
              children: <Widget>[
                Container(
                  width: 54,
                  height: 54,
                  decoration: const BoxDecoration(
                    color: FaroColors.lavender,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    MingCuteIcons.mgc_history_line,
                    size: 26,
                    color: FaroColors.purpleInk,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  hasQuery
                      ? 'No se encontraron transacciones con los filtros seleccionados.'
                      : 'Aún no hay transacciones.',
                  textAlign: TextAlign.center,
                  style: FaroText.bodyMd.copyWith(
                    color: FaroColors.ink.withValues(alpha: 0.72),
                  ),
                ),
                if (!hasQuery) ...<Widget>[
                  const SizedBox(height: 4),
                  Text(
                    'Registrá tu primer gasto o ingreso y el cofre empieza a llenarse.',
                    textAlign: TextAlign.center,
                    style: FaroText.bodySm.copyWith(
                      color: FaroColors.ink.withValues(alpha: 0.62),
                    ),
                  ),
                  const SizedBox(height: 12),
                  FaroFinanceButton(
                    label: 'Agregar Transacción',
                    icon: MingCuteIcons.mgc_add_line,
                    expand: false,
                    onPressed: onAddTransaction,
                  ),
                ],
              ],
            ),
          )
        else
          for (var g = 0; g < groups.length; g++) ...<Widget>[
            Padding(
              padding: const EdgeInsets.only(top: 4, bottom: 8),
              child: Row(
                children: <Widget>[
                  const Icon(
                    MingCuteIcons.mgc_calendar_line,
                    size: 13,
                    color: FaroColors.ink,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    faroFinanceDayHeader(groups[g].date, reference),
                    style: FaroText.labelXs.copyWith(
                      fontSize: 10,
                      fontWeight: FontWeight.w900,
                      color: FaroColors.ink,
                    ),
                  ),
                  const Spacer(),
                  if (groups[g].income > 0)
                    _FaroDayChip(
                      key: ValueKey('day_chip_income_$g'),
                      label: financeFormatSigned(
                        groups[g].income,
                        isExpense: false,
                      ),
                      background: FaroColors.mint,
                      foreground: FaroColors.mintInk,
                    ),
                  if (groups[g].income > 0 && groups[g].expense > 0)
                    const SizedBox(width: 5),
                  if (groups[g].expense > 0)
                    _FaroDayChip(
                      key: ValueKey('day_chip_expense_$g'),
                      label: financeFormatSigned(
                        groups[g].expense,
                        isExpense: true,
                      ),
                      background: FaroColors.pinkSoft,
                      foreground: FaroColors.pinkInk,
                    ),
                ],
              ),
            ),
            for (var r = 0; r < groups[g].transactions.length; r++)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: FaroReveal(
                  index: math.min(10, r + g),
                  child: FaroFinanceMovementRow(
                    transaction: groups[g].transactions[r],
                    category: byId[groups[g].transactions[r].categoryId],
                    dayShare: state.dayShareOf(groups[g].transactions[r]),
                    onTap: () {
                      final tx = groups[g].transactions[r];
                      onOpenTransaction(
                        tx,
                        faroFinanceCategoryOrFallback(byId, tx),
                      );
                    },
                  ),
                ),
              ),
          ],
      ],
    );
  }
}

class _FaroDayChip extends StatelessWidget {
  const _FaroDayChip({
    super.key,
    required this.label,
    required this.background,
    required this.foreground,
  });

  final String label;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(FaroRadii.full),
      ),
      child: Text(
        label,
        style: FaroText.labelXs.copyWith(
          fontSize: 9,
          fontWeight: FontWeight.w900,
          color: foreground,
        ),
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// El Faro del Capitán
// -----------------------------------------------------------------------------

class FaroFinanceCaptainCard extends StatelessWidget {
  const FaroFinanceCaptainCard({
    super.key,
    required this.state,
    required this.onSecureSavings,
    required this.onAdjustSails,
  });

  final FinanceState state;
  final VoidCallback onSecureSavings;
  final VoidCallback onAdjustSails;

  @override
  Widget build(BuildContext context) {
    final limit = state.stormLimit ?? 1000.0;
    final usage = state.stormUsage;
    final usageClamped = usage.clamp(0.0, 1.0).toDouble();
    final pct = (usage * 100).round();
    final now = state.now ?? DateTime.now();
    final daysLeft = faroFinanceDaysLeftInMonth(now);
    final daysValue = daysLeft == 0 ? 'Último día' : '$daysLeft días';
    final advice = _captainAdvice(state);

    return Container(
      key: const ValueKey('finance_captain_card'),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(FaroRadii.card),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[FaroColors.ink, FaroColors.purpleDeepest],
        ),
        boxShadow: FaroShadows.dock,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Container(
                          width: 26,
                          height: 26,
                          decoration: const BoxDecoration(
                            color: FaroColors.purpleSoft,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            MingCuteIcons.mgc_compass_2_line,
                            size: 15,
                            color: FaroColors.paper,
                          ),
                        ),
                        const SizedBox(width: 7),
                        Text(
                          'El Faro del Capitán',
                          style: FaroText.labelXs.copyWith(
                            fontSize: 10,
                            fontWeight: FontWeight.w900,
                            color: FaroColors.spark,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Marea al $pct% del límite',
                      style: FaroText.titleTile.copyWith(
                        fontSize: 20,
                        height: 23 / 20,
                        color: FaroColors.paper,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      advice,
                      style: FaroText.bodyMd.copyWith(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: FaroColors.paper.withValues(alpha: 0.82),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const SizedBox(
                width: 92,
                height: 92,
                child: CustomPaint(painter: _FaroLighthousePainter()),
              ),
            ],
          ),
          const SizedBox(height: 12),
          FaroFinanceGrowBar(
            key: const ValueKey('finance_faro_progress'),
            fraction: usageClamped,
            color: FaroColors.spark,
            trackColor: FaroColors.paper.withValues(alpha: 0.18),
            height: 8,
          ),
          const SizedBox(height: 12),
          Row(
            children: <Widget>[
              Expanded(
                child: _FaroCaptainStat(
                  label: 'Gastado',
                  value: financeFormatBs(state.monthExpense),
                  icon: MingCuteIcons.mgc_arrow_up_line,
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: _FaroCaptainStat(
                  label: 'Límite',
                  value: financeFormatBs(limit),
                  icon: MingCuteIcons.mgc_target_line,
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: _FaroCaptainStat(
                  label: 'Quedan',
                  value: daysValue,
                  icon: MingCuteIcons.mgc_calendar_line,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: <Widget>[
              Expanded(
                child: _FaroCaptainButton(
                  key: const ValueKey('faro_secure_savings'),
                  label: 'Asegurar Ahorro',
                  icon: MingCuteIcons.mgc_shield_line,
                  primary: true,
                  onTap: onSecureSavings,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _FaroCaptainButton(
                  key: const ValueKey('faro_adjust_sails'),
                  label: 'Ajustar Velas',
                  icon: MingCuteIcons.mgc_settings_3_line,
                  primary: false,
                  onTap: onAdjustSails,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

String _captainAdvice(FinanceState state) {
  final limit = state.stormLimit ?? 1000.0;
  final usage = state.stormUsage;
  final pct = (usage * 100).round();
  final now = state.now ?? DateTime.now();
  final days = math.max(1, faroFinanceDaysLeftInMonth(now));
  final remaining = math.max(0.0, limit - state.monthExpense);
  final topCategory =
      state.categoryStats.isEmpty ? null : state.categoryStats.first.category.name;
  if (limit <= 0) {
    return 'Definí un límite mensual para que el Faro te avise antes de la tormenta.';
  }
  if (usage > 1) {
    return 'Te pasaste ${financeFormatBs(state.monthExpense - limit)} del límite. Frená los gastos $days días y volvé a puerto.';
  }
  if (usage >= 0.8) {
    final perDay = remaining / days;
    final target = topCategory ?? 'tus gastos';
    return 'Bajá $target a ${financeFormatBs(perDay)} por día y cerrás el mes sin tormenta.';
  }
  if (usage >= 0.5) {
    return 'Vas al $pct% del límite. Te quedan ${financeFormatBs(remaining)} para $days días.';
  }
  return 'Marea en calma: te quedan ${financeFormatBs(remaining)} y $days días por delante.';
}

class _FaroCaptainStat extends StatelessWidget {
  const _FaroCaptainStat({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      decoration: BoxDecoration(
        color: FaroColors.paper.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(FaroRadii.md),
        border: Border.all(color: FaroGlass.borderDark),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(icon, size: 11, color: FaroColors.spark),
              const SizedBox(width: 3),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: FaroText.labelXs.copyWith(
                    fontSize: 8.5,
                    color: FaroColors.paper.withValues(alpha: 0.72),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: FaroText.labelXs.copyWith(
                fontSize: 10.5,
                fontWeight: FontWeight.w900,
                color: FaroColors.paper,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FaroCaptainButton extends StatelessWidget {
  const _FaroCaptainButton({
    super.key,
    required this.label,
    required this.icon,
    required this.primary,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool primary;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return FaroPressable(
      onTap: onTap,
      semanticLabel: label,
      scale: 0.96,
      child: Container(
        height: 44,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        decoration: BoxDecoration(
          color: primary ? FaroColors.lavender : Colors.transparent,
          borderRadius: BorderRadius.circular(FaroRadii.full),
          border: primary ? null : Border.all(color: FaroGlass.borderDark),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            Icon(
              icon,
              size: 15,
              color: primary ? FaroColors.purpleInk : FaroColors.paper,
            ),
            const SizedBox(width: 5),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: FaroText.bodyMd.copyWith(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                  color: primary ? FaroColors.purpleInk : FaroColors.paper,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FaroLighthousePainter extends CustomPainter {
  const _FaroLighthousePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 120;
    canvas.save();
    canvas.scale(s, s);
    canvas.drawCircle(
      const Offset(62, 62),
      46,
      Paint()..color = FaroColors.purpleSoft.withValues(alpha: 0.45),
    );
    canvas.drawPath(
      Path()
        ..moveTo(42, 34)
        ..lineTo(8, 24)
        ..lineTo(14, 46)
        ..close(),
      Paint()..color = FaroColors.spark.withValues(alpha: 0.92),
    );
    canvas.drawPath(
      Path()
        ..moveTo(42, 34)
        ..lineTo(84, 16)
        ..lineTo(88, 36)
        ..close(),
      Paint()..color = FaroColors.spark.withValues(alpha: 0.45),
    );
    final outline = Paint()
      ..color = FaroColors.ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final tower = Path()
      ..moveTo(32, 92)
      ..lineTo(38, 48)
      ..lineTo(58, 48)
      ..lineTo(64, 92)
      ..close();
    canvas.drawPath(tower, Paint()..color = FaroColors.paper);
    canvas.drawPath(tower, outline);
    final stripe = Paint()
      ..color = FaroColors.orange
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(const Offset(36, 68), const Offset(60, 68), stripe);
    canvas.drawLine(const Offset(34, 80), const Offset(62, 80), stripe);
    final lantern = RRect.fromRectAndRadius(
      const Rect.fromLTWH(37, 34, 22, 15),
      const Radius.circular(4),
    );
    canvas.drawRRect(lantern, Paint()..color = FaroColors.butter);
    canvas.drawRRect(lantern, outline);
    final roof = Path()
      ..moveTo(35, 34)
      ..lineTo(48, 20)
      ..lineTo(61, 34)
      ..close();
    canvas.drawPath(roof, Paint()..color = FaroColors.pink);
    canvas.drawPath(roof, outline);
    final door = Path()
      ..moveTo(44, 92)
      ..lineTo(44, 82)
      ..arcToPoint(
        const Offset(52, 82),
        radius: const Radius.circular(4),
      )
      ..lineTo(52, 92)
      ..close();
    canvas.drawPath(door, Paint()..color = FaroColors.ink);
    final wave = Path()
      ..moveTo(20, 94)
      ..quadraticBezierTo(34, 86, 50, 90)
      ..quadraticBezierTo(68, 94, 86, 88)
      ..lineTo(84, 98)
      ..quadraticBezierTo(64, 106, 42, 102)
      ..quadraticBezierTo(30, 100, 20, 100)
      ..close();
    canvas.drawPath(wave, Paint()..color = FaroColors.peach);
    canvas.drawPath(wave, outline);
    paintFaroSpark(canvas, const Offset(96, 26), 7.4, FaroColors.spark);
    canvas.drawCircle(const Offset(18, 70), 4, Paint()..color = FaroColors.spark);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _FaroLighthousePainter oldDelegate) => false;
}

// -----------------------------------------------------------------------------
// Savings goals tab
// -----------------------------------------------------------------------------

class FaroFinanceGoalsTab extends StatelessWidget {
  const FaroFinanceGoalsTab({
    super.key,
    required this.state,
    required this.searchQuery,
    required this.newlyCreatedGoalId,
    required this.onNewGoal,
    required this.onOpenArchipelago,
    required this.onAllocate,
    required this.onWithdraw,
    required this.onDelete,
    required this.onLaunchAnimationComplete,
  });

  final FinanceState state;
  final String searchQuery;
  final int? newlyCreatedGoalId;
  final VoidCallback onNewGoal;
  final VoidCallback onOpenArchipelago;
  final ValueChanged<SavingsGoal> onAllocate;
  final ValueChanged<SavingsGoal> onWithdraw;
  final ValueChanged<SavingsGoal> onDelete;
  final ValueChanged<int> onLaunchAnimationComplete;

  @override
  Widget build(BuildContext context) {
    final q = searchQuery.trim().toLowerCase();
    final sorted = List<SavingsGoal>.from(state.goals)
      ..sort((a, b) => b.id.compareTo(a.id));
    final filtered = q.isEmpty
        ? sorted
        : sorted.where((goal) => goal.name.toLowerCase().contains(q)).toList();
    final hasQuery = q.isNotEmpty;
    final countLabel = filtered.length == 1
        ? '${filtered.length} meta'
        : '${filtered.length} metas';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(
              child: FaroFinanceButton(
                key: const ValueKey('goals_new_button'),
                label: 'Nueva Meta',
                icon: MingCuteIcons.mgc_flag_3_line,
                onPressed: onNewGoal,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: FaroFinanceButton(
                key: const ValueKey('goals_archipelago_button'),
                label: 'Archipiélago',
                icon: MingCuteIcons.mgc_compass_2_line,
                variant: FaroFinanceButtonVariant.ghost,
                onPressed: onOpenArchipelago,
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Row(
          children: <Widget>[
            Text(
              'Tus metas',
              style: FaroText.titleSection.copyWith(
                color: FaroColors.ink,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: FaroColors.lavender,
                borderRadius: BorderRadius.circular(FaroRadii.full),
              ),
              child: Text(
                countLabel,
                style: FaroText.labelXs.copyWith(
                  fontSize: 9.5,
                  fontWeight: FontWeight.w900,
                  color: FaroColors.purpleInk,
                ),
              ),
            ),
            const Spacer(),
            Text(
              'Ahorrado ${financeFormatBs(state.totalSaved)}',
              style: FaroText.labelXs.copyWith(
                fontSize: 9.5,
                color: FaroColors.ink.withValues(alpha: 0.62),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (filtered.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 30),
            child: Column(
              children: <Widget>[
                Container(
                  width: 54,
                  height: 54,
                  decoration: const BoxDecoration(
                    color: FaroColors.lavender,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    MingCuteIcons.mgc_flag_3_line,
                    size: 26,
                    color: FaroColors.purpleInk,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  hasQuery
                      ? 'No se encontraron metas de ahorro.'
                      : 'No tenés metas de ahorro aún.',
                  textAlign: TextAlign.center,
                  style: FaroText.bodyMd.copyWith(
                    color: FaroColors.ink.withValues(alpha: 0.72),
                  ),
                ),
                if (!hasQuery) ...<Widget>[
                  const SizedBox(height: 4),
                  Text(
                    'Creá tu primera meta de ahorro y divisá tu próxima isla.',
                    textAlign: TextAlign.center,
                    style: FaroText.bodySm.copyWith(
                      color: FaroColors.ink.withValues(alpha: 0.62),
                    ),
                  ),
                ],
              ],
            ),
          )
        else
          for (var i = 0; i < filtered.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  GestureDetector(
                    onLongPress: () => onWithdraw(filtered[i]),
                    child: NauticalSavingsProgress(
                      key: ValueKey(filtered[i].id),
                      goalId: filtered[i].id,
                      progress: state.goalProgress(filtered[i]),
                      goalName: filtered[i].name,
                      savedAmount: filtered[i].savedAmount,
                      targetAmount: filtered[i].targetAmount,
                      targetDate: filtered[i].targetDate,
                      onAllocatePressed: () => onAllocate(filtered[i]),
                      onWithdrawPressed: () => onWithdraw(filtered[i]),
                      onDeletePressed: () => onDelete(filtered[i]),
                      isNewGoal: newlyCreatedGoalId == filtered[i].id,
                      onLaunchAnimationComplete: () {
                        if (newlyCreatedGoalId == filtered[i].id) {
                          onLaunchAnimationComplete(filtered[i].id);
                        }
                      },
                    ),
                  ),
                ],
              ),
            ),
      ],
    );
  }
}

// -----------------------------------------------------------------------------
// Loading state
// -----------------------------------------------------------------------------

class FaroFinanceLoadingView extends StatelessWidget {
  const FaroFinanceLoadingView({super.key});

  @override
  Widget build(BuildContext context) {
    final padding = MediaQuery.paddingOf(context);
    return Semantics(
      container: true,
      label: 'Cargando finanzas',
      child: SingleChildScrollView(
        key: const ValueKey('finance_loading'),
        physics: const NeverScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(
          16,
          padding.top + 14,
          16,
          padding.bottom + 96,
        ),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    const FaroShimmerBlock(
                      width: 46,
                      height: 46,
                      radius: FaroRadii.full,
                    ),
                    const SizedBox(width: 11),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            'Cargando finanzas',
                            style: FaroText.titleScreen.copyWith(
                              color: FaroColors.ink,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            'Preparando tu tablero',
                            style: FaroText.bodySm.copyWith(
                              color: FaroColors.ink.withValues(alpha: 0.62),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const FaroShimmerBlock(
                      width: 44,
                      height: 44,
                      radius: FaroRadii.full,
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                const FaroShimmerBlock(height: 48, radius: FaroRadii.full),
                const SizedBox(height: 10),
                const FaroShimmerBlock(height: 54, radius: FaroRadii.full),
                const SizedBox(height: 12),
                const FaroShimmerBlock(height: 250, radius: FaroRadii.hero),
                const SizedBox(height: 12),
                const FaroShimmerBlock(height: 128, radius: FaroRadii.xl),
                const SizedBox(height: 12),
                const FaroShimmerBlock(height: 118, radius: FaroRadii.card),
                const SizedBox(height: 12),
                const FaroShimmerBlock(height: 190, radius: FaroRadii.xl),
                const SizedBox(height: 14),
                const FaroShimmerBlock(height: 86, radius: FaroRadii.lg),
                const SizedBox(height: 14),
                for (var i = 0; i < 3; i++) ...<Widget>[
                  const FaroShimmerBlock(height: 64, radius: FaroRadii.lg),
                  const SizedBox(height: 8),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
