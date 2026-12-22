import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show SystemUiOverlayStyle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vessel_app/database/database.dart';
import 'package:vessel_app/features/dashboard/view/widgets/faro_loading.dart';
import 'package:vessel_app/features/dashboard/view/widgets/faro_ui.dart';
import 'package:vessel_app/features/finance/view/widgets/faro_finance_primitives.dart';
import 'package:vessel_app/features/finance/widgets/nautical_refresh_indicator.dart';
import 'package:vessel_app/features/finance/widgets/transaction_detail_modal.dart';
import 'package:vessel_app/features/finance/view/widgets/finance_widgets.dart'
    show FaroFadeThrough;
import 'package:vessel_app/shared/ui/app_system_ui.dart';
import 'package:vessel_app/shared/ui/faro_tokens.dart';

import '../viewmodel/finance_vm.dart';

class TransactionsBitacoraScreen extends ConsumerStatefulWidget {
  const TransactionsBitacoraScreen({super.key});

  @override
  ConsumerState<TransactionsBitacoraScreen> createState() =>
      _TransactionsBitacoraScreenState();
}

class _FilteredDay {
  const _FilteredDay({
    required this.day,
    required this.transactions,
    required this.income,
    required this.expense,
  });

  final DateTime day;
  final List<Transaction> transactions;
  final double income;
  final double expense;
}

class _TransactionsBitacoraScreenState
    extends ConsumerState<TransactionsBitacoraScreen> {
  DateTimeRange? _selectedDateRange;
  String _selectedType = 'all'; // 'all', 'income', 'expense'
  int? _selectedCategoryId;

  void _clearFilters() {
    setState(() {
      _selectedDateRange = null;
      _selectedType = 'all';
      _selectedCategoryId = null;
    });
  }

  bool _matchesFilters(Transaction tx) {
    if (_selectedType == 'income' && tx.type != 'income') return false;
    if (_selectedType == 'expense' && tx.type != 'expense') return false;
    if (_selectedCategoryId != null &&
        tx.categoryId != _selectedCategoryId) {
      return false;
    }
    final range = _selectedDateRange;
    if (range != null) {
      final start = DateTime(
        range.start.year,
        range.start.month,
        range.start.day,
      );
      final end = DateTime(
        range.end.year,
        range.end.month,
        range.end.day,
        23,
        59,
        59,
        999,
      );
      if (tx.timestamp.isBefore(start) || tx.timestamp.isAfter(end)) {
        return false;
      }
    }
    return true;
  }

  Future<void> _pickDateRange(BuildContext context) async {
    final range = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime(2101),
      initialDateRange: _selectedDateRange,
      helpText: 'Filtrar por fecha',
      saveText: 'Aplicar rango',
      cancelText: 'Cancelar',
      builder: (pickerContext, child) {
        final theme = Theme.of(pickerContext);
        return Theme(
          data: theme.copyWith(
            colorScheme: theme.colorScheme.copyWith(
              primary: FaroColors.ink,
              onPrimary: FaroColors.paper,
              surface: FaroColors.paper,
              onSurface: FaroColors.ink,
              secondaryContainer: FaroColors.lavender,
              onSecondaryContainer: FaroColors.ink,
            ),
            dialogTheme: DialogThemeData(
              backgroundColor: FaroColors.paper,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(FaroRadii.xl),
              ),
            ),
          ),
          child: child ?? const SizedBox.shrink(),
        );
      },
    );
    if (!mounted) return;
    if (range != null) {
      setState(() => _selectedDateRange = range);
    }
  }

  String _dayTitle(DateTime day) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));
    if (day == today) return 'Hoy';
    if (day == yesterday) return 'Ayer';
    const months = <String>[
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
    return '${day.day} ${months[day.month - 1]}';
  }

  String _daySubtitle(DateTime day) {
    const months = <String>[
      'enero',
      'febrero',
      'marzo',
      'abril',
      'mayo',
      'junio',
      'julio',
      'agosto',
      'septiembre',
      'octubre',
      'noviembre',
      'diciembre',
    ];
    return '${day.day} de ${months[day.month - 1]}';
  }

  String _rangeLabel(DateTimeRange range) {
    String fmt(DateTime d) => '${d.day}/${d.month}/${d.year}';
    return '${fmt(range.start)} - ${fmt(range.end)}';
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
              child: stateAsync.when(
                data: (state) => _buildContent(context, state, padding),
                loading: () => _buildShimmer(padding),
                error: (err, stack) => _buildError(context, padding),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContent(
    BuildContext context,
    FinanceState state,
    EdgeInsets padding,
  ) {
    final filteredDays = <_FilteredDay>[];
    final allFiltered = <Transaction>[];
    for (final group in state.dayGroups) {
      final txs = group.transactions.where(_matchesFilters).toList();
      if (txs.isEmpty) continue;
      var income = 0.0;
      var expense = 0.0;
      for (final tx in txs) {
        if (tx.type == 'income') {
          income += tx.amount;
        } else if (tx.type == 'expense') {
          expense += tx.amount;
        }
      }
      filteredDays.add(
        _FilteredDay(
          day: group.date,
          transactions: txs,
          income: income,
          expense: expense,
        ),
      );
      allFiltered.addAll(txs);
    }

    final totalIncome = allFiltered
        .where((tx) => tx.type == 'income')
        .fold<double>(0.0, (sum, tx) => sum + tx.amount);
    final totalExpense = allFiltered
        .where((tx) => tx.type == 'expense')
        .fold<double>(0.0, (sum, tx) => sum + tx.amount);
    final net = totalIncome - totalExpense;
    final filterSignature =
        '${_selectedType}_${_selectedCategoryId ?? 'all'}_'
        '${_selectedDateRange?.start.millisecondsSinceEpoch ?? 'none'}_'
        '${_selectedDateRange?.end.millisecondsSinceEpoch ?? 'none'}';

    final contentChildren = <Widget>[
      FaroReveal(
        index: 0,
        child: _BitacoraMasthead(
          onBack: () => Navigator.maybePop(context),
        ),
      ),
      const SizedBox(height: 12),
      FaroReveal(
        index: 1,
        child: _buildFilterPanel(context, state),
      ),
      const SizedBox(height: 12),
      FaroFadeThrough(
        duration: _reduceMotion(context)
            ? Duration.zero
            : FaroMotion.state,
        child: KeyedSubtree(
          key: ValueKey<String>(filterSignature),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              _buildSummaryRow(totalIncome, totalExpense, net),
              const SizedBox(height: 10),
              if (filteredDays.isEmpty)
                _buildEmptyState()
              else ...<Widget>[
                for (var i = 0; i < filteredDays.length; i++) ...<Widget>[
                  _buildDayHeader(filteredDays[i]),
                  const SizedBox(height: 6),
                  for (final tx in filteredDays[i].transactions) ...<Widget>[
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: _buildMovementRow(state, tx),
                    ),
                  ],
                  const SizedBox(height: 6),
                ],
                _buildConsumptionCard(state, allFiltered, totalExpense),
              ],
            ],
          ),
        ),
      ),
    ];

    return NauticalRefreshIndicator(
      onRefresh: () => ref.read(financeVmProvider.notifier).refresh(),
      child: ListView(
        physics: const BouncingScrollPhysics(
          parent: AlwaysScrollableScrollPhysics(),
        ),
        padding: EdgeInsets.fromLTRB(
          16,
          padding.top + 16,
          16,
          padding.bottom + 120,
        ),
        children: contentChildren,
      ),
    );
  }

  bool _reduceMotion(BuildContext context) =>
      MediaQuery.maybeOf(context)?.disableAnimations ?? false;

  Widget _buildMovementRow(FinanceState state, Transaction tx) {
    final category = state.categoryById[tx.categoryId] ??
        Category(
          id: tx.categoryId,
          name: 'Sin categoría',
          type: tx.type,
        );
    return FaroFinanceMovementRow(
      transaction: tx,
      category: category,
      dayShare: state.dayShareOf(tx),
      onTap: () => showTransactionDetailModal(context, tx, category),
    );
  }

  Widget _buildSummaryRow(
    double totalIncome,
    double totalExpense,
    double net,
  ) {
    final netIsExpense = net < 0;
    final netValue = financeFormatSigned(net.abs(), isExpense: netIsExpense);
    return Row(
      key: const ValueKey('bitacora_summary_cards'),
      children: <Widget>[
        Expanded(
          child: _SummaryCard(
            label: 'Ingresos',
            value: financeFormatSigned(totalIncome, isExpense: false),
            icon: Icons.arrow_downward_rounded,
            background: FaroColors.mint,
            foreground: FaroColors.mintInk,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _SummaryCard(
            label: 'Gastos',
            value: financeFormatSigned(totalExpense, isExpense: true),
            icon: Icons.arrow_upward_rounded,
            background: FaroColors.pinkSoft,
            foreground: FaroColors.pinkInk,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _SummaryCard(
            label: 'Neto',
            value: netValue,
            icon: Icons.account_balance_wallet_rounded,
            background: FaroColors.lavender,
            foreground: FaroColors.purpleInk,
          ),
        ),
      ],
    );
  }

  Widget _buildFilterPanel(BuildContext context, FinanceState state) {
    final reduce = _reduceMotion(context);
    final typeIndex = switch (_selectedType) {
      'income' => 1,
      'expense' => 2,
      _ => 0,
    };
    final alignment = switch (typeIndex) {
      0 => Alignment.centerLeft,
      1 => Alignment.center,
      _ => Alignment.centerRight,
    };
    final range = _selectedDateRange;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(
              child: FaroPressable(
                key: const ValueKey('bitacora_date_filter'),
                onTap: () => _pickDateRange(context),
                semanticLabel: 'Filtrar por fecha',
                scale: 0.985,
                child: Container(
                  height: 46,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    color: FaroColors.paper,
                    borderRadius: BorderRadius.circular(FaroRadii.full),
                    border: Border.all(color: FaroColors.hairline),
                    boxShadow: FaroShadows.card,
                  ),
                  child: Row(
                    children: <Widget>[
                      const Icon(
                        Icons.calendar_today_rounded,
                        size: 16,
                        color: FaroColors.orangeDeep,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          range == null
                              ? 'Filtrar por fecha'
                              : _rangeLabel(range),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: FaroText.bodyMd.copyWith(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: range == null
                                ? FaroColors.ink
                                : FaroColors.ink,
                          ),
                        ),
                      ),
                      Container(
                        width: 26,
                        height: 26,
                        decoration: const BoxDecoration(
                          color: FaroColors.butter,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.chevron_right_rounded,
                          size: 15,
                          color: FaroColors.ink,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            if (range != null) ...<Widget>[
              const SizedBox(width: 7),
              FaroPressable(
                key: const ValueKey('bitacora_date_clear'),
                onTap: () => setState(() => _selectedDateRange = null),
                semanticLabel: 'Limpiar filtro de fecha',
                scale: 0.94,
                child: Container(
                  width: 44,
                  height: 44,
                  decoration: const BoxDecoration(
                    color: FaroColors.butter,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.close_rounded,
                    size: 18,
                    color: FaroColors.ink,
                  ),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 8),
        Container(
          height: 48,
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            color: FaroColors.paperPill,
            borderRadius: BorderRadius.circular(FaroRadii.full),
            border: Border.all(color: FaroColors.hairline),
          ),
          child: Stack(
            children: <Widget>[
              AnimatedAlign(
                duration:
                    reduce ? Duration.zero : FaroMotion.container,
                curve: FaroMotion.ease,
                alignment: alignment,
                child: FractionallySizedBox(
                  widthFactor: 1 / 3,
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
                    child: _TypeSegment(
                      key: const ValueKey('bitacora_type_all'),
                      label: 'Todos',
                      icon: Icons.explore_rounded,
                      selected: _selectedType == 'all',
                      onTap: () => setState(() => _selectedType = 'all'),
                    ),
                  ),
                  Expanded(
                    child: _TypeSegment(
                      key: const ValueKey('bitacora_type_income'),
                      label: 'Ingresos',
                      icon: Icons.arrow_downward_rounded,
                      selected: _selectedType == 'income',
                      onTap: () => setState(() => _selectedType = 'income'),
                    ),
                  ),
                  Expanded(
                    child: _TypeSegment(
                      key: const ValueKey('bitacora_type_expense'),
                      label: 'Gastos',
                      icon: Icons.arrow_upward_rounded,
                      selected: _selectedType == 'expense',
                      onTap: () => setState(() => _selectedType = 'expense'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 48,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            itemCount: state.categories.length + 1,
            separatorBuilder: (_, __) => const SizedBox(width: 7),
            itemBuilder: (context, index) {
              final isAll = index == 0;
              final category = isAll ? null : state.categories[index - 1];
              final selected = isAll
                  ? _selectedCategoryId == null
                  : _selectedCategoryId == category?.id;
              final storedColor = category?.color == null
                  ? null
                  : Color(category!.color!);
              final accent = isAll
                  ? FaroColors.lavenderDeep
                  : faroCategoryColor(category?.name, storedColor);
              final count = isAll
                  ? state.transactions.length
                  : state.transactions
                      .where((tx) => tx.categoryId == category?.id)
                      .length;
              final label = isAll ? 'Todas' : category!.name;

              return FaroPressable(
                key: ValueKey<String>(
                  isAll
                      ? 'bitacora_category_all'
                      : 'bitacora_category_${category!.id}',
                ),
                onTap: () => setState(() {
                  _selectedCategoryId = isAll ? null : category?.id;
                }),
                semanticLabel:
                    isAll ? 'Todas las categorías' : category!.name,
                selected: selected,
                scale: 0.96,
                child: AnimatedContainer(
                  duration: reduce ? Duration.zero : FaroMotion.state,
                  curve: FaroMotion.ease,
                  padding: const EdgeInsets.fromLTRB(10, 0, 10, 0),
                  decoration: BoxDecoration(
                    color: selected
                        ? accent.withValues(alpha: 0.24)
                        : FaroColors.paper,
                    borderRadius: BorderRadius.circular(FaroRadii.full),
                    border: Border.all(
                      color: selected ? accent : FaroColors.hairline,
                      width: selected ? 1.5 : 1,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      if (isAll) ...<Widget>[
                        Icon(
                          Icons.grid_view_rounded,
                          size: 14,
                          color: accent,
                        ),
                        const SizedBox(width: 5),
                      ] else ...<Widget>[
                        FaroCategoryTile(
                          category: category,
                          color: accent,
                          size: 24,
                          radius: 8,
                        ),
                        const SizedBox(width: 5),
                      ],
                      Text(
                        label,
                        style: FaroText.bodyMd.copyWith(
                          fontSize: 10.5,
                          fontWeight:
                              selected ? FontWeight.w800 : FontWeight.w600,
                          color: FaroColors.ink,
                        ),
                      ),
                      const SizedBox(width: 5),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: selected
                              ? accent.withValues(alpha: 0.24)
                              : FaroColors.paperPill,
                          borderRadius:
                              BorderRadius.circular(FaroRadii.sm),
                        ),
                        child: Text(
                          '$count',
                          style: FaroText.bodyMd.copyWith(
                            fontSize: 9,
                            fontWeight: FontWeight.w800,
                            color: FaroColors.ink.withValues(alpha: 0.72),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildDayHeader(_FilteredDay dayGroup) {
    return Padding(
      padding: const EdgeInsets.only(top: 2, bottom: 2),
      child: Row(
        children: <Widget>[
          Container(
            width: 26,
            height: 26,
            decoration: BoxDecoration(
              color: FaroColors.butter,
              borderRadius: BorderRadius.circular(9),
            ),
            child: const Icon(
              Icons.calendar_today_rounded,
              size: 13,
              color: FaroColors.ink,
            ),
          ),
          const SizedBox(width: 7),
          Text(
            _dayTitle(dayGroup.day),
            style: FaroText.bodyMd.copyWith(
              fontSize: 11,
              fontWeight: FontWeight.w900,
              letterSpacing: 0.3,
              color: FaroColors.ink,
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              _daySubtitle(dayGroup.day),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: FaroText.bodyMd.copyWith(
                fontSize: 9.5,
                fontWeight: FontWeight.w700,
                color: FaroColors.ink.withValues(alpha: 0.62),
              ),
            ),
          ),
          const SizedBox(width: 6),
          if (dayGroup.income > 0)
            _DayChip(
              label: financeFormatSigned(dayGroup.income, isExpense: false),
              background: FaroColors.mint,
              foreground: FaroColors.mintInk,
              icon: Icons.arrow_downward_rounded,
            ),
          if (dayGroup.income > 0 && dayGroup.expense > 0)
            const SizedBox(width: 5),
          if (dayGroup.expense > 0)
            _DayChip(
              label: financeFormatSigned(dayGroup.expense, isExpense: true),
              background: FaroColors.pinkSoft,
              foreground: FaroColors.pinkInk,
              icon: Icons.arrow_upward_rounded,
            ),
        ],
      ),
    );
  }

  Widget _buildConsumptionCard(
    FinanceState state,
    List<Transaction> filtered,
    double totalExpense,
  ) {
    final byCategory = <int, double>{};
    for (final tx in filtered) {
      if (tx.type != 'expense') continue;
      byCategory[tx.categoryId] =
          (byCategory[tx.categoryId] ?? 0.0) + tx.amount;
    }
    if (byCategory.isEmpty || totalExpense <= 0) {
      return const SizedBox.shrink();
    }
    final entries = byCategory.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final topEntry = entries.first;
    final category = state.categoryById[topEntry.key];
    final topName = category?.name ?? 'Sin categoría';
    final share = (topEntry.value / totalExpense).clamp(0.0, 1.0).toDouble();
    final percent = (share * 100).round();
    final reduce = _reduceMotion(context);

    return Padding(
      padding: const EdgeInsets.only(top: 2),
      child: Container(
        key: const ValueKey('bitacora_consumption_card'),
        padding: const EdgeInsets.fromLTRB(14, 13, 14, 14),
        decoration: BoxDecoration(
          color: FaroColors.ink,
          borderRadius: BorderRadius.circular(FaroRadii.xl),
          boxShadow: FaroShadows.card,
        ),
        child: Stack(
          children: <Widget>[
            Positioned(
              right: -34,
              top: -44,
              child: IgnorePointer(
                child: Container(
                  width: 120,
                  height: 120,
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
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            'Control de Consumo',
                            style: FaroText.microLabel.copyWith(
                              fontSize: 9,
                              height: 12 / 9,
                              letterSpacing: 1.1,
                              color:
                                  FaroColors.paper.withValues(alpha: 0.78),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '$topName lidera tu mes',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: FaroText.bodyMd.copyWith(
                              fontSize: 12,
                              fontWeight: FontWeight.w900,
                              color: FaroColors.paper,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 6,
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
                            '$percent%',
                            style: FaroText.bodyMd.copyWith(
                              fontSize: 10,
                              fontWeight: FontWeight.w900,
                              color: FaroColors.spark,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: <Widget>[
                    Semantics(
                      label:
                          'Control de consumo: $topName $percent por ciento de tus gastos del mes',
                      child: ExcludeSemantics(
                        child: SizedBox(
                          width: 68,
                          height: 68,
                          child: Stack(
                            alignment: Alignment.center,
                            children: <Widget>[
                              TweenAnimationBuilder<double>(
                                tween: Tween<double>(begin: 0, end: share),
                                duration: reduce
                                    ? Duration.zero
                                    : FaroMotion.ring,
                                curve: FaroMotion.barsCurve,
                                builder: (context, value, _) {
                                  return CustomPaint(
                                    size: const Size(68, 68),
                                    painter: _ConsumptionRingPainter(
                                      progress: value,
                                    ),
                                  );
                                },
                              ),
                              Text(
                                '$percent%',
                                style: FaroText.bodyMd.copyWith(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: -0.6,
                                  color: FaroColors.paper,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          Text(
                            '$topName es $percent% de tus gastos del mes.',
                            style: FaroText.bodyMd.copyWith(
                              fontSize: 11,
                              height: 1.38,
                              fontWeight: FontWeight.w700,
                              color:
                                  FaroColors.paper.withValues(alpha: 0.86),
                            ),
                          ),
                          const SizedBox(height: 8),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(FaroRadii.full),
                            child: Container(
                              height: 7,
                              color: FaroColors.paper.withValues(alpha: 0.14),
                              alignment: Alignment.centerLeft,
                              child: TweenAnimationBuilder<double>(
                                tween: Tween<double>(begin: 0, end: share),
                                duration: reduce
                                    ? Duration.zero
                                    : FaroMotion.bars,
                                curve: FaroMotion.barsCurve,
                                builder: (context, value, _) {
                                  return FractionallySizedBox(
                                    widthFactor:
                                        value.clamp(0.0, 1.0).toDouble(),
                                    heightFactor: 1,
                                    child: DecoratedBox(
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(
                                          FaroRadii.full,
                                        ),
                                        gradient: const LinearGradient(
                                          colors: <Color>[
                                            FaroColors.orange,
                                            FaroColors.spark,
                                          ],
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: <Widget>[
                              for (var i = 0;
                                  i < entries.length && i < 3;
                                  i++) ...<Widget>[
                                if (i > 0) const SizedBox(width: 9),
                                _LegendDot(
                                  color: i == 0
                                      ? FaroColors.orange
                                      : i == 1
                                          ? FaroColors.lavender
                                          : FaroColors.mint,
                                  label: state.categoryById[entries[i].key]
                                          ?.name ??
                                      'Sin categoría',
                                ),
                              ],
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Container(
      key: const ValueKey('bitacora_empty_state'),
      padding: const EdgeInsets.fromLTRB(14, 16, 14, 16),
      decoration: BoxDecoration(
        color: FaroColors.mint,
        borderRadius: BorderRadius.circular(FaroRadii.card),
      ),
      child: Column(
        children: <Widget>[
          Container(
            width: 66,
            height: 66,
            decoration: BoxDecoration(
              color: FaroColors.paper.withValues(alpha: 0.62),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.explore_rounded,
              size: 32,
              color: FaroColors.mintDeep,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Mar en Calma',
            style: FaroText.titleSection.copyWith(
              fontSize: 16,
              color: FaroColors.ink,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'No se encontraron transacciones con los filtros seleccionados.',
            textAlign: TextAlign.center,
            style: FaroText.bodyMd.copyWith(
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              color: FaroColors.mintInk,
            ),
          ),
          const SizedBox(height: 8),
          FaroPressable(
            key: const ValueKey('bitacora_clear_filters'),
            onTap: _clearFilters,
            semanticLabel: 'Limpiar filtros de búsqueda',
            scale: 0.96,
            child: Container(
              height: 44,
              padding: const EdgeInsets.symmetric(horizontal: 15),
              decoration: BoxDecoration(
                color: FaroColors.paper.withValues(alpha: 0.72),
                borderRadius: BorderRadius.circular(FaroRadii.full),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  const Icon(
                    Icons.refresh_rounded,
                    size: 15,
                    color: FaroColors.mintDeep,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'Limpiar filtros',
                    style: FaroText.bodyMd.copyWith(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w900,
                      color: FaroColors.ink,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildShimmer(EdgeInsets padding) {
    return Semantics(
      label: 'Cargando bitácora de transacciones',
      container: true,
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          16,
          padding.top + 16,
          16,
          padding.bottom + 120,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            const FaroShimmerBlock(
              height: 104,
              radius: FaroRadii.card,
            ),
            const SizedBox(height: 12),
            const Row(
              children: <Widget>[
                Expanded(
                  child: FaroShimmerBlock(height: 46, radius: 999),
                ),
                SizedBox(width: 8),
                FaroShimmerBlock(width: 44, height: 44, radius: 999),
              ],
            ),
            const SizedBox(height: 10),
            const FaroShimmerBlock(height: 48, radius: 999),
            const SizedBox(height: 10),
            const FaroShimmerBlock(height: 44, radius: 999),
            const SizedBox(height: 12),
            const Row(
              children: <Widget>[
                Expanded(
                  child: FaroShimmerBlock(height: 84, radius: 24),
                ),
                SizedBox(width: 8),
                Expanded(
                  child: FaroShimmerBlock(height: 84, radius: 24),
                ),
                SizedBox(width: 8),
                Expanded(
                  child: FaroShimmerBlock(height: 84, radius: 24),
                ),
              ],
            ),
            const SizedBox(height: 14),
            for (var i = 0; i < 3; i++) ...<Widget>[
              const FaroShimmerBlock(height: 66, radius: FaroRadii.lg),
              const SizedBox(height: 8),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildError(BuildContext context, EdgeInsets padding) {
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        16,
        padding.top + 16,
        16,
        padding.bottom + 120,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          const SizedBox(height: 20),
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
                    'No pudimos cargar tu bitácora.',
                    textAlign: TextAlign.center,
                    style: FaroText.titleSection.copyWith(
                      fontSize: 15,
                      color: FaroColors.ink,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Revisá tu conexión e intentá de nuevo. Tus movimientos siguen guardados.',
                  textAlign: TextAlign.center,
                  style: FaroText.bodyMd.copyWith(
                    fontSize: 11,
                    color: FaroColors.ink.withValues(alpha: 0.72),
                  ),
                ),
                const SizedBox(height: 12),
                FaroPressable(
                  key: const ValueKey('bitacora_retry'),
                  onTap: () =>
                      ref.read(financeVmProvider.notifier).refresh(),
                  semanticLabel: 'Reintentar carga de la bitácora',
                  scale: 0.96,
                  child: Container(
                    height: 48,
                    decoration: BoxDecoration(
                      color: FaroColors.ink,
                      borderRadius: BorderRadius.circular(FaroRadii.full),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: <Widget>[
                        const Icon(
                          Icons.refresh_rounded,
                          size: 16,
                          color: FaroColors.spark,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'Reintentar',
                          style: FaroText.bodyMd.copyWith(
                            fontSize: 12,
                            fontWeight: FontWeight.w900,
                            color: FaroColors.paper,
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

class _BitacoraMasthead extends StatelessWidget {
  const _BitacoraMasthead({required this.onBack});

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        _GlassBackButton(onTap: onBack),
        const SizedBox(width: 11),
        Expanded(
          child: Semantics(
            header: true,
            container: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'Bitácora de Transacciones',
                  style: FaroText.headlineXl.copyWith(
                    fontSize: 23,
                    height: 1.06,
                    letterSpacing: -0.8,
                    color: FaroColors.ink,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Historial completo de tu navegación financiera',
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
        const SizedBox(width: 8),
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: FaroColors.butter,
            borderRadius: BorderRadius.circular(15),
            boxShadow: FaroShadows.card,
          ),
          child: const Icon(
            Icons.sailing_rounded,
            size: 23,
            color: FaroColors.ink,
          ),
        ),
      ],
    );
  }
}

class _GlassBackButton extends StatelessWidget {
  const _GlassBackButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return FaroPressable(
      onTap: onTap,
      semanticLabel: 'Volver',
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
          child: const Icon(
            Icons.arrow_back_rounded,
            size: 20,
            color: FaroColors.ink,
          ),
        ),
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.background,
    required this.foreground,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color background;
  final Color foreground;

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
                  color: FaroColors.paper.withValues(alpha: 0.6),
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Icon(icon, size: 13, color: FaroColors.ink),
              ),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: FaroText.microLabel.copyWith(
                    fontSize: 8,
                    height: 11 / 8,
                    letterSpacing: 1,
                    color: FaroColors.ink.withValues(alpha: 0.68),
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
              style: FaroText.bodyMd.copyWith(
                fontSize: 12.5,
                fontWeight: FontWeight.w900,
                letterSpacing: -0.4,
                color: foreground,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TypeSegment extends StatelessWidget {
  const _TypeSegment({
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
            fontSize: 11,
            fontWeight: FontWeight.w800,
            color: color,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              Icon(icon, size: 14, color: color),
              const SizedBox(width: 5),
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

class _DayChip extends StatelessWidget {
  const _DayChip({
    required this.label,
    required this.background,
    required this.foreground,
    required this.icon,
  });

  final String label;
  final Color background;
  final Color foreground;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(FaroRadii.full),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: 10, color: foreground),
          const SizedBox(width: 3),
          Text(
            label,
            style: FaroText.bodyMd.copyWith(
              fontSize: 9,
              fontWeight: FontWeight.w800,
              color: foreground,
            ),
          ),
        ],
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: FaroText.bodyMd.copyWith(
            fontSize: 8.5,
            fontWeight: FontWeight.w800,
            color: FaroColors.paper.withValues(alpha: 0.78),
          ),
        ),
      ],
    );
  }
}

class _ConsumptionRingPainter extends CustomPainter {
  const _ConsumptionRingPainter({required this.progress});

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width - 7) / 2;
    final track = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 7
      ..color = FaroColors.paper.withValues(alpha: 0.14);
    canvas.drawCircle(center, radius, track);
    if (progress <= 0) return;
    final arc = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 7
      ..strokeCap = StrokeCap.round
      ..color = FaroColors.spark;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      2 * math.pi * progress.clamp(0.0, 1.0),
      false,
      arc,
    );
  }

  @override
  bool shouldRepaint(covariant _ConsumptionRingPainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}
