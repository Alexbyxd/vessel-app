import 'dart:math' as math;
import 'package:flutter/material.dart' hide VerticalDivider;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:ming_cute_icons/ming_cute_icons.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart'
    show Button, VerticalDivider;
import 'package:vessel_app/database/database.dart';
import 'package:vessel_app/shared/utils/ming_cute_icons_map.dart';
import '../viewmodel/finance_vm.dart';
import '../widgets/transaction_detail_modal.dart';
import '../widgets/nautical_refresh_indicator.dart';
import 'captains_tips_finance.dart';

class TransactionsBitacoraScreen extends ConsumerStatefulWidget {
  const TransactionsBitacoraScreen({super.key});

  @override
  ConsumerState<TransactionsBitacoraScreen> createState() =>
      _TransactionsBitacoraScreenState();
}

class _TransactionsBitacoraScreenState
    extends ConsumerState<TransactionsBitacoraScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _waveController;
  DateTimeRange? _selectedDateRange;
  String _selectedType = 'all'; // 'all', 'income', 'expense'
  int? _selectedCategoryId;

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

  Category _findCategory(List<Category> list, int id) {
    return list.firstWhere(
      (c) => c.id == id,
      orElse: () => Category(id: id, name: 'Otro', type: 'expense'),
    );
  }

  String _formatTransactionTime(DateTime dt) {
    final hour = dt.hour.toString().padLeft(2, '0');
    final minute = dt.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }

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

  String _formatHeaderDate(String dateStr) {
    try {
      final parts = dateStr.split('-');
      final y = int.parse(parts[0]);
      final m = int.parse(parts[1]);
      final d = int.parse(parts[2]);
      final date = DateTime(y, m, d);
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final yesterday = today.subtract(const Duration(days: 1));

      if (date == today) {
        return 'Hoy';
      }
      if (date == yesterday) {
        return 'Ayer';
      }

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
      return '$d de ${months[m - 1]}, $y';
    } catch (_) {
      return dateStr;
    }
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
                            ],
                          ),
                          const SizedBox(height: 16),
                          const Text(
                            'Bitácora de\nTransacciones',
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
                            'Historial completo de tu navegación financiera',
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

            // Content
            Expanded(
              child: stateAsync.when(
                data: (state) {
                  // Apply filters
                  final filteredTxs = state.transactions.where((tx) {
                    // Type filter
                    if (_selectedType == 'income' && tx.type != 'income') {
                      return false;
                    }
                    if (_selectedType == 'expense' && tx.type != 'expense') {
                      return false;
                    }

                    // Category filter
                    if (_selectedCategoryId != null &&
                        tx.categoryId != _selectedCategoryId) {
                      return false;
                    }

                    // Date Range filter
                    if (_selectedDateRange != null) {
                      final start = DateTime(
                        _selectedDateRange!.start.year,
                        _selectedDateRange!.start.month,
                        _selectedDateRange!.start.day,
                      );
                      final end = DateTime(
                        _selectedDateRange!.end.year,
                        _selectedDateRange!.end.month,
                        _selectedDateRange!.end.day,
                        23,
                        59,
                        59,
                        999,
                      );
                      if (tx.timestamp.isBefore(start) ||
                          tx.timestamp.isAfter(end)) {
                        return false;
                      }
                    }

                    return true;
                  }).toList();

                  // Group filtered transactions by date
                  final groupedTx = <String, List<Transaction>>{};
                  for (final tx in filteredTxs) {
                    final dateStr =
                        '${tx.timestamp.year}-${tx.timestamp.month.toString().padLeft(2, '0')}-${tx.timestamp.day.toString().padLeft(2, '0')}';
                    groupedTx.putIfAbsent(dateStr, () => []).add(tx);
                  }
                  final sortedDates = groupedTx.keys.toList()
                    ..sort((a, b) => b.compareTo(a));

                  return Column(
                    children: [
                      // Filter Panel
                      _buildFilterPanel(context, state.categories, state.transactions),
                      // Summary bar
                      _buildSummaryBar(filteredTxs),
                      if (_selectedType == 'expense')
                        CaptainTipLuxuryCard(
                          situation: 'transactions-filter-consumption',
                          title: 'Control de Consumo',
                          icon: MingCuteIcons.mgc_anchor_line,
                          margin: const EdgeInsets.only(
                            left: 16.0,
                            right: 16.0,
                            bottom: 12.0,
                          ),
                        ),
                      // Transaction List
                      Expanded(
                        child: NauticalRefreshIndicator(
                          onRefresh: () =>
                              ref.read(financeVmProvider.notifier).refresh(),
                          child: sortedDates.isEmpty
                              ? ListView(
                                  physics: const BouncingScrollPhysics(),
                                  children: [
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 48.0,
                                        horizontal: 24.0,
                                      ),
                                      child: Column(
                                        children: [
                                          Container(
                                            width: 80,
                                            height: 80,
                                            decoration: BoxDecoration(
                                              shape: BoxShape.circle,
                                              color: const Color(0xFF2A6767).withValues(alpha: 0.10),
                                              border: Border.all(
                                                color: const Color(0xFF2A6767).withValues(alpha: 0.20),
                                                width: 1.5,
                                              ),
                                            ),
                                            child: const Icon(
                                              MingCuteIcons.mgc_compass_3_line,
                                              color: Color(0xFF2A6767),
                                              size: 38,
                                            ),
                                          ),
                                          const SizedBox(height: 18),
                                          const Text(
                                            'Mar en Calma',
                                            style: TextStyle(
                                              color: Color(0xFF111827),
                                              fontSize: 18,
                                              fontWeight: FontWeight.bold,
                                              fontFamily: 'Plus Jakarta Sans',
                                            ),
                                          ),
                                          const SizedBox(height: 8),
                                          Text(
                                            'No se encontraron transacciones con los filtros seleccionados.',
                                            textAlign: TextAlign.center,
                                            style: TextStyle(
                                              color: Colors.grey[600],
                                              fontSize: 13,
                                              fontFamily: 'Plus Jakarta Sans',
                                            ),
                                          ),
                                          const SizedBox(height: 24),
                                          CaptainTipLuxuryCard(
                                            situation: 'dashboard-positive-net',
                                            title: 'Consejo Náutico',
                                            margin: EdgeInsets.zero,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                )
                              : ListView.builder(
                                  physics: const BouncingScrollPhysics(),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 8,
                                  ),
                                  itemCount: sortedDates.length,
                                  itemBuilder: (context, dateIdx) {
                                    final date = sortedDates[dateIdx];
                                    final txs = groupedTx[date]!;
                                    return Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        // ── Date header with daily totals ────────────────────
                                        Padding(
                                          padding: const EdgeInsets.only(
                                            top: 14,
                                            bottom: 8,
                                          ),
                                          child: Row(
                                            children: [
                                              Text(
                                                _formatHeaderDate(date),
                                                style: TextStyle(
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.bold,
                                                  color: Colors.grey[500],
                                                  letterSpacing: 0.5,
                                                ),
                                              ),
                                              const Spacer(),
                                              Builder(
                                                builder: (_) {
                                                  final dayIncome = txs
                                                      .where(
                                                        (t) =>
                                                            t.type == 'income',
                                                      )
                                                      .fold(
                                                        0.0,
                                                        (s, t) => s + t.amount,
                                                      );
                                                  if (dayIncome <= 0) {
                                                    return const SizedBox.shrink();
                                                  }
                                                  return Container(
                                                    padding:
                                                        const EdgeInsets.symmetric(
                                                          horizontal: 7,
                                                          vertical: 2,
                                                        ),
                                                    decoration: BoxDecoration(
                                                      color: const Color(
                                                        0xFF2A6767,
                                                      ).withValues(alpha: 0.10),
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                            8,
                                                          ),
                                                    ),
                                                    child: Text(
                                                      '+Bs. ${dayIncome.toStringAsFixed(0)}',
                                                      style: const TextStyle(
                                                        fontSize: 11,
                                                        fontWeight:
                                                            FontWeight.w700,
                                                        color: Color(
                                                          0xFF2A6767,
                                                        ),
                                                      ),
                                                    ),
                                                  );
                                                },
                                              ),
                                              const SizedBox(width: 6),
                                              Builder(
                                                builder: (_) {
                                                  final dayExpense = txs
                                                      .where(
                                                        (t) =>
                                                            t.type == 'expense',
                                                      )
                                                      .fold(
                                                        0.0,
                                                        (s, t) => s + t.amount,
                                                      );
                                                  if (dayExpense <= 0) {
                                                    return const SizedBox.shrink();
                                                  }
                                                  return Container(
                                                    padding:
                                                        const EdgeInsets.symmetric(
                                                          horizontal: 7,
                                                          vertical: 2,
                                                        ),
                                                    decoration: BoxDecoration(
                                                      color: const Color(
                                                        0xFF9C3F59,
                                                      ).withValues(alpha: 0.10),
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                            8,
                                                          ),
                                                    ),
                                                    child: Text(
                                                      '-Bs. ${dayExpense.toStringAsFixed(0)}',
                                                      style: const TextStyle(
                                                        fontSize: 11,
                                                        fontWeight:
                                                            FontWeight.w700,
                                                        color: Color(
                                                          0xFF9C3F59,
                                                        ),
                                                      ),
                                                    ),
                                                  );
                                                },
                                              ),
                                            ],
                                          ),
                                        ),
                                        ...txs.asMap().entries.map((entry) {
                                          final localIdx = entry.key;
                                          final tx = entry.value;
                                          final cat = _findCategory(
                                            state.categories,
                                            tx.categoryId,
                                          );
                                          final isExpense =
                                              tx.type == 'expense';
                                          final catColor = Color(
                                            cat.color ?? 0xFF9C3F59,
                                          );
                                          final amountColor = isExpense
                                              ? const Color(0xFF9C3F59)
                                              : const Color(0xFF2A6767);
                                          return Container(
                                            margin: const EdgeInsets.only(
                                              bottom: 8,
                                            ),
                                            decoration: BoxDecoration(
                                              color: Colors.white,
                                              borderRadius:
                                                  BorderRadius.circular(20),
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
                                            child: ClipRRect(
                                              borderRadius:
                                                  BorderRadius.circular(20),
                                              child: Material(
                                                color: Colors.transparent,
                                                child: InkWell(
                                                  borderRadius:
                                                      BorderRadius.circular(
                                                        20,
                                                      ),
                                                  onTap: () =>
                                                      showTransactionDetailModal(
                                                        context,
                                                        tx,
                                                        cat,
                                                      ),
                                                  child: Container(
                                                    padding:
                                                        const EdgeInsets.symmetric(
                                                          horizontal: 14,
                                                          vertical: 12,
                                                        ),
                                                    child: Row(
                                                      children: [
                                                        // Category Avatar with 12% tint and icon
                                                        Container(
                                                          width: 44,
                                                          height: 44,
                                                          decoration: BoxDecoration(
                                                            shape: BoxShape.circle,
                                                            color: catColor.withValues(alpha: 0.12),
                                                            border: Border.all(
                                                              color: catColor.withValues(alpha: 0.20),
                                                              width: 1,
                                                            ),
                                                          ),
                                                          child: Icon(
                                                            _getCategoryIcon(
                                                              cat.icon,
                                                            ),
                                                            color: catColor,
                                                            size: 20,
                                                          ),
                                                        ),
                                                        const SizedBox(
                                                          width: 12,
                                                        ),
                                                        Expanded(
                                                          child: Column(
                                                            crossAxisAlignment:
                                                                CrossAxisAlignment
                                                                    .start,
                                                            children: [
                                                              Text(
                                                                (tx.description != null && tx.description!.isNotEmpty)
                                                                    ? tx.description!
                                                                    : cat.name,
                                                                style: const TextStyle(
                                                                  fontWeight:
                                                                      FontWeight
                                                                          .bold,
                                                                  fontSize:
                                                                      14,
                                                                  color: Color(0xFF111827),
                                                                  fontFamily: 'Plus Jakarta Sans',
                                                                ),
                                                                maxLines: 1,
                                                                overflow:
                                                                    TextOverflow
                                                                        .ellipsis,
                                                              ),
                                                              const SizedBox(
                                                                height: 4,
                                                              ),
                                                              Row(
                                                                children: [
                                                                  Container(
                                                                    padding: const EdgeInsets.symmetric(
                                                                      horizontal:
                                                                          6,
                                                                      vertical:
                                                                          2,
                                                                    ),
                                                                    decoration: BoxDecoration(
                                                                      color: catColor.withValues(
                                                                        alpha: 0.10,
                                                                      ),
                                                                      borderRadius:
                                                                          BorderRadius.circular(
                                                                            6,
                                                                          ),
                                                                    ),
                                                                    child: Text(
                                                                      cat.name,
                                                                      style: TextStyle(
                                                                        fontSize:
                                                                            10,
                                                                        color:
                                                                            catColor,
                                                                        fontWeight:
                                                                            FontWeight.w600,
                                                                        fontFamily: 'Plus Jakarta Sans',
                                                                      ),
                                                                    ),
                                                                  ),
                                                                  const SizedBox(
                                                                    width:
                                                                        6,
                                                                  ),
                                                                  // Payment method badge
                                                                  Container(
                                                                    padding: const EdgeInsets.symmetric(
                                                                      horizontal: 6,
                                                                      vertical: 2,
                                                                    ),
                                                                    decoration: BoxDecoration(
                                                                      color: const Color(0xFF8C857B).withValues(alpha: 0.08),
                                                                      borderRadius: BorderRadius.circular(6),
                                                                    ),
                                                                    child: Row(
                                                                      mainAxisSize: MainAxisSize.min,
                                                                      children: [
                                                                        Icon(
                                                                          tx.paymentMethod == 'cash'
                                                                              ? MingCuteIcons.mgc_coin_line
                                                                              : MingCuteIcons.mgc_bank_card_line,
                                                                          size: 10,
                                                                          color: const Color(0xFF8C857B),
                                                                        ),
                                                                        const SizedBox(width: 3),
                                                                        Text(
                                                                          tx.paymentMethod == 'cash'
                                                                              ? 'Efectivo'
                                                                              : 'Tarjeta',
                                                                          style: const TextStyle(
                                                                            fontSize: 10,
                                                                            color: Color(0xFF8C857B),
                                                                            fontWeight: FontWeight.w600,
                                                                            fontFamily: 'Plus Jakarta Sans',
                                                                          ),
                                                                        ),
                                                                      ],
                                                                    ),
                                                                  ),
                                                                  const SizedBox(
                                                                    width:
                                                                        6,
                                                                  ),
                                                                  Icon(
                                                                    MingCuteIcons
                                                                        .mgc_time_line,
                                                                    size:
                                                                        11,
                                                                    color: Colors
                                                                        .grey[400],
                                                                  ),
                                                                  const SizedBox(
                                                                    width:
                                                                        3,
                                                                  ),
                                                                  Text(
                                                                    _formatTransactionTime(
                                                                      tx.timestamp,
                                                                    ),
                                                                    style: TextStyle(
                                                                      fontSize:
                                                                          10,
                                                                      color:
                                                                          Colors.grey[400],
                                                                      fontFamily: 'Plus Jakarta Sans',
                                                                    ),
                                                                  ),
                                                                ],
                                                              ),
                                                            ],
                                                          ),
                                                        ),
                                                        const SizedBox(
                                                          width: 10,
                                                        ),
                                                        // Monetary value
                                                        Text(
                                                          '${isExpense ? '-' : '+'}Bs. ${tx.amount.toStringAsFixed(2)}',
                                                          style: TextStyle(
                                                            fontWeight:
                                                                FontWeight
                                                                    .bold,
                                                            fontSize:
                                                                14.5,
                                                            color:
                                                                amountColor,
                                                            fontFamily: 'Plus Jakarta Sans',
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                  ),
                                                ),
                                              ),
                                            ),
                                          )
                                          .animate()
                                          .fadeIn(
                                            duration: 350.ms,
                                            delay: (60 * localIdx).ms,
                                            curve: Curves.easeOutQuad,
                                          )
                                          .slideX(
                                            begin: 0.05,
                                            duration: 350.ms,
                                            delay: (60 * localIdx).ms,
                                            curve: Curves.easeOutQuad,
                                          );
                                        }),
                                      ],
                                    );
                                  },
                                ),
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

  /// Summary bar: shows totals for the current filter
  Widget _buildSummaryBar(List<Transaction> txs) {
    if (txs.isEmpty) {
      return const SizedBox.shrink();
    }
    final totalIncome = txs
        .where((t) => t.type == 'income')
        .fold(0.0, (s, t) => s + t.amount);
    final totalExpense = txs
        .where((t) => t.type == 'expense')
        .fold(0.0, (s, t) => s + t.amount);
    final net = totalIncome - totalExpense;
    final isPositive = net >= 0;

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: const Color(0xFFFCFBF7),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFFF0E9D3),
          width: 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(
              0xFFFF8EAA,
            ).withValues(alpha: 0.08),
            blurRadius: 14,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: IntrinsicHeight(
        child: Row(
          children: [
            _buildSummaryStat(
              '+Bs. ${totalIncome.toStringAsFixed(0)}',
              'Ingresos',
              const Color(0xFF2A6767),
            ),
            const VerticalDivider(
              color: Color(0xFFDAC0C4),
              width: 24,
              thickness: 1,
            ),
            _buildSummaryStat(
              '-Bs. ${totalExpense.toStringAsFixed(0)}',
              'Gastos',
              const Color(0xFF9C3F59),
            ),
            const VerticalDivider(
              color: Color(0xFFDAC0C4),
              width: 24,
              thickness: 1,
            ),
            _buildSummaryStat(
              '${isPositive ? '+' : ''}Bs. ${net.toStringAsFixed(0)}',
              'Neto',
              isPositive ? const Color(0xFF2A6767) : const Color(0xFF9C3F59),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryStat(String value, String label, Color color) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            value,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w800,
              fontSize: 14,
              fontFamily: 'Plus Jakarta Sans',
              letterSpacing: -0.2,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            label,
            style: const TextStyle(
              color: Color(0xFF536164),
              fontSize: 11,
              fontFamily: 'Plus Jakarta Sans',
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterPanel(
    BuildContext context,
    List<Category> categories,
    List<Transaction> allTransactions,
  ) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      decoration: BoxDecoration(
        color: const Color(0xFFFCFBF7),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: const Color(0xFFF0E9D3),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFFF8EAA).withValues(alpha: 0.06),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Date range picker pill ──────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: InkWell(
              onTap: () async {
                final range = await showDateRangePicker(
                  context: context,
                  firstDate: DateTime(2020),
                  lastDate: DateTime(2101),
                  initialDateRange: _selectedDateRange,
                  builder: (context, child) {
                    return Theme(
                      data: Theme.of(context).copyWith(
                        colorScheme: const ColorScheme.light(
                          primary: Color(0xFF9C3F59),
                          onPrimary: Colors.white,
                          surface: Color(0xFFFCF9F8),
                          onSurface: Color(0xFF1C1B1B),
                        ),
                      ),
                      child: child!,
                    );
                  },
                );
                if (range != null) {
                  setState(() {
                    _selectedDateRange = range;
                  });
                }
              },
              borderRadius: BorderRadius.circular(16),
              child: Container(
                height: 48,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: const Color(0xFFF0E9D3),
                    width: 1,
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(
                      MingCuteIcons.mgc_calendar_line,
                      size: 18,
                      color: Color(0xFF9C3F59),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        _selectedDateRange == null
                            ? 'Filtrar por fecha'
                            : '${_selectedDateRange!.start.day}/${_selectedDateRange!.start.month}/${_selectedDateRange!.start.year} - ${_selectedDateRange!.end.day}/${_selectedDateRange!.end.month}/${_selectedDateRange!.end.year}',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF1C1B1B),
                          fontFamily: 'Plus Jakarta Sans',
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (_selectedDateRange != null)
                      GestureDetector(
                        onTap: () {
                          setState(() {
                            _selectedDateRange = null;
                          });
                        },
                        child: const Icon(
                          MingCuteIcons.mgc_close_fill,
                          size: 16,
                          color: Color(0xFF536164),
                        ),
                      )
                    else
                      const Icon(
                        MingCuteIcons.mgc_down_line,
                        size: 16,
                        color: Color(0xFF536164),
                      ),
                  ],
                ),
              ),
            ),
          ),

          const SizedBox(height: 12),

          // ── Segmented chips for "Todos", "Ingresos", "Gastos" ─────────────
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Container(
              height: 42,
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                color: const Color(0xFF536164).withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Row(
                children: [
                  _buildTypeSegment('all', 'Todos'),
                  _buildTypeSegment('income', 'Ingresos'),
                  _buildTypeSegment('expense', 'Gastos'),
                ],
              ),
            ),
          ),

          const SizedBox(height: 12),

          // ── Horizontal scroll of category chips with count badges ─────────
          SizedBox(
            height: 36,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              itemCount: categories.length + 1,
              itemBuilder: (context, index) {
                final isAll = index == 0;
                final cat = isAll ? null : categories[index - 1];
                final isSelected = isAll
                    ? _selectedCategoryId == null
                    : _selectedCategoryId == cat?.id;

                final catColor = isAll
                    ? const Color(0xFF536164)
                    : Color(cat?.color ?? 0xFF9C3F59);

                final count = isAll
                    ? allTransactions.length
                    : allTransactions
                        .where((t) => t.categoryId == cat?.id)
                        .length;

                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: InkWell(
                    onTap: () {
                      setState(() {
                        _selectedCategoryId = isAll ? null : cat?.id;
                      });
                    },
                    borderRadius: BorderRadius.circular(999),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: isSelected
                            ? catColor.withValues(alpha: 0.15)
                            : Colors.white,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: isSelected
                              ? catColor
                              : const Color(0xFFF0E9D3),
                          width: isSelected ? 1.5 : 1,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (!isAll) ...[
                            Icon(
                              _getCategoryIcon(cat?.icon),
                              size: 13,
                              color: isSelected
                                  ? catColor
                                  : const Color(0xFF536164),
                            ),
                            const SizedBox(width: 5),
                          ],
                          Text(
                            isAll ? 'Todas' : cat!.name,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: isSelected
                                  ? FontWeight.w800
                                  : FontWeight.w600,
                              color: isSelected
                                  ? catColor
                                  : const Color(0xFF536164),
                              fontFamily: 'Plus Jakarta Sans',
                            ),
                          ),
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 1.5,
                            ),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? catColor.withValues(alpha: 0.20)
                                  : const Color(0xFF536164).withValues(alpha: 0.10),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              '$count',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: isSelected
                                    ? catColor
                                    : const Color(0xFF536164),
                                fontFamily: 'Plus Jakarta Sans',
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTypeSegment(String type, String label) {
    final isSelected = _selectedType == type;
    return Expanded(
      child: GestureDetector(
        onTap: () {
          setState(() {
            _selectedType = type;
          });
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: isSelected
                ? const Color(0xFF9C3F59)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
              color: isSelected ? Colors.white : const Color(0xFF536164),
              fontFamily: 'Plus Jakarta Sans',
            ),
          ),
        ),
      ),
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
