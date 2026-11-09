import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart'
    hide AlertDialog, Divider, TextField, showDialog;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:ming_cute_icons/ming_cute_icons.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart'
    show
        Alert,
        AlertDialog,
        Bone,
        Button,
        Divider,
        InputFeature,
        SkeletonExtension,
        TabItem,
        Tabs,
        TextField,
        ToastLocation,
        showDialog,
        showToast;
import 'package:flex_color_picker/flex_color_picker.dart';
import 'package:vessel_app/database/database.dart';
import 'package:vessel_app/shared/utils/ming_cute_icons_map.dart';
import '../viewmodel/finance_vm.dart';
import '../widgets/wave_curtain_transition.dart';
import '../widgets/nautical_savings_progress.dart';
import '../widgets/transaction_detail_modal.dart';
import 'goals_archipelago_screen.dart';
import 'transactions_bitacora_screen.dart';
import 'captains_tips_finance.dart';

class FinanceScreen extends ConsumerStatefulWidget {
  const FinanceScreen({super.key});

  @override
  ConsumerState<FinanceScreen> createState() => _FinanceScreenState();
}

class _FinanceScreenState extends ConsumerState<FinanceScreen>
    with TickerProviderStateMixin {
  int? _newlyCreatedGoalId;
  late final AnimationController _waveController;
  int _tabIndex = 0;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _waveController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat();
    _searchController.addListener(() {
      setState(() {
        _searchQuery = _searchController.text;
      });
    });
    Future.microtask(() {
      ref.read(financeVmProvider.notifier).refresh();
    });
  }

  @override
  void dispose() {
    _waveController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  String _getGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Buen día,';
    if (hour < 18) return 'Buenas tardes,';
    return 'Buenas noches,';
  }

  Future<void> _showAddTransactionBottomSheet(
    BuildContext context,
    FinanceState initialState,
  ) async {
    if (initialState.categories.isEmpty) {
      showToast(
        context: context,
        location: ToastLocation.topCenter,
        showDuration: const Duration(milliseconds: 3000),
        builder: (context, overlay) => const Alert.destructive(
          title: Text(
            'No hay categorías disponibles. Por favor, realiza el onboarding primero.',
          ),
        ),
      );
      return;
    }

    final amountController = TextEditingController();
    final descriptionController = TextEditingController();
    String type = 'expense';
    String paymentMethod = 'cash';
    int selectedCategoryId = initialState.categories.first.id;
    final Set<int> knownCategoryIds = initialState.categories
        .map((c) => c.id)
        .toSet();
    String? amountError;

    String? validateAmount(String? value) {
      if (value == null || value.trim().isEmpty) return 'El monto es requerido';
      final val = double.tryParse(value);
      if (val == null || val <= 0) return 'Debe ser un número positivo';
      return null;
    }

    StateSetter? modalStateSetter;
    amountController.addListener(() {
      if (modalStateSetter != null) {
        modalStateSetter!(() {});
      }
    });

    final bubbleEffects = <Effect<dynamic>>[
      SlideEffect(
        begin: const Offset(0, 0.15),
        duration: 400.ms,
        curve: Curves.easeOutCubic,
      ),
      FadeEffect(duration: 350.ms),
    ];

    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useRootNavigator: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Consumer(
          builder: (context, ref, child) {
            final liveState = ref.watch(financeVmProvider).value;
            if (liveState == null) return const SizedBox.shrink();

            return StatefulBuilder(
              builder: (context, setModalState) {
                modalStateSetter = setModalState;
                final filteredCategories = liveState.categories
                    .where((c) => c.type == type)
                    .toList();

                // If there's a new category that we don't know about, auto-select it!
                for (final cat in filteredCategories) {
                  if (!knownCategoryIds.contains(cat.id)) {
                    knownCategoryIds.add(cat.id);
                    selectedCategoryId = cat.id;
                  }
                }

                final top10Categories = filteredCategories.take(10).toList();
                if (top10Categories.isNotEmpty &&
                    !top10Categories.any((c) => c.id == selectedCategoryId)) {
                  selectedCategoryId = top10Categories.first.id;
                }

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
                            decoration: BoxDecoration(
                              color: const Color(0xFFE5E2E1),
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                        ),
                        // Bubble 1: Title
                        Animate(
                          key: const ValueKey('bubble_title'),
                          delay: 60.ms,
                          effects: bubbleEffects,
                          child: const Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              SizedBox(height: 18),
                              Row(
                                children: [
                                  Icon(
                                    MingCuteIcons.mgc_compass_fill,
                                    color: Color(0xFF2A6767),
                                    size: 22,
                                  ),
                                  SizedBox(width: 8),
                                  Text(
                                    'Nueva Transacción',
                                    style: TextStyle(
                                      fontSize: 20,
                                      fontWeight: FontWeight.bold,
                                      color: Color(0xFF2A6767),
                                      fontFamily: 'Plus Jakarta Sans',
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        // Bubble 2: Type Segmented Capsule
                        Animate(
                          key: const ValueKey('bubble_type'),
                          delay: 120.ms,
                          effects: bubbleEffects,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              const SizedBox(height: 18),
                              Container(
                                padding: const EdgeInsets.all(4),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF0E9D3).withValues(alpha: 0.6),
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color: const Color(0xFFF0E9D3),
                                    width: 1.0,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: GestureDetector(
                                        onTap: () {
                                          setModalState(() {
                                            type = 'expense';
                                            final list = liveState.categories
                                                .where((c) => c.type == 'expense')
                                                .toList();
                                            if (list.isNotEmpty) {
                                              selectedCategoryId = list.first.id;
                                            }
                                          });
                                        },
                                        child: AnimatedContainer(
                                          duration: const Duration(milliseconds: 200),
                                          padding: const EdgeInsets.symmetric(vertical: 10),
                                          decoration: BoxDecoration(
                                            color: type == 'expense'
                                                ? const Color(0xFF9C3F59)
                                                : Colors.transparent,
                                            borderRadius: BorderRadius.circular(12),
                                            boxShadow: type == 'expense'
                                                ? [
                                                    BoxShadow(
                                                      color: const Color(0xFF9C3F59).withValues(alpha: 0.35),
                                                      blurRadius: 8,
                                                      offset: const Offset(0, 2),
                                                    ),
                                                  ]
                                                : null,
                                          ),
                                          child: Row(
                                            mainAxisAlignment: MainAxisAlignment.center,
                                            children: [
                                              Icon(
                                                MingCuteIcons.mgc_arrow_left_down_line,
                                                size: 16,
                                                color: type == 'expense'
                                                    ? Colors.white
                                                    : const Color(0xFF536164),
                                              ),
                                              const SizedBox(width: 6),
                                              Text(
                                                'Gasto',
                                                style: TextStyle(
                                                  fontFamily: 'Plus Jakarta Sans',
                                                  fontWeight: FontWeight.bold,
                                                  fontSize: 14,
                                                  color: type == 'expense'
                                                      ? Colors.white
                                                      : const Color(0xFF536164),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 4),
                                    Expanded(
                                      child: GestureDetector(
                                        onTap: () {
                                          setModalState(() {
                                            type = 'income';
                                            final list = liveState.categories
                                                .where((c) => c.type == 'income')
                                                .toList();
                                            if (list.isNotEmpty) {
                                              selectedCategoryId = list.first.id;
                                            }
                                          });
                                        },
                                        child: AnimatedContainer(
                                          duration: const Duration(milliseconds: 200),
                                          padding: const EdgeInsets.symmetric(vertical: 10),
                                          decoration: BoxDecoration(
                                            color: type == 'income'
                                                ? const Color(0xFF2A6767)
                                                : Colors.transparent,
                                            borderRadius: BorderRadius.circular(12),
                                            boxShadow: type == 'income'
                                                ? [
                                                    BoxShadow(
                                                      color: const Color(0xFF2A6767).withValues(alpha: 0.35),
                                                      blurRadius: 8,
                                                      offset: const Offset(0, 2),
                                                    ),
                                                  ]
                                                : null,
                                          ),
                                          child: Row(
                                            mainAxisAlignment: MainAxisAlignment.center,
                                            children: [
                                              Icon(
                                                MingCuteIcons.mgc_arrow_right_up_line,
                                                size: 16,
                                                color: type == 'income'
                                                    ? Colors.white
                                                    : const Color(0xFF536164),
                                              ),
                                              const SizedBox(width: 6),
                                              Text(
                                                'Ingreso',
                                                style: TextStyle(
                                                  fontFamily: 'Plus Jakarta Sans',
                                                  fontWeight: FontWeight.bold,
                                                  fontSize: 14,
                                                  color: type == 'income'
                                                      ? Colors.white
                                                      : const Color(0xFF536164),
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
                            ],
                          ),
                        ),
                        // Bubble 3: Payment method Segmented Capsule
                        Animate(
                          key: const ValueKey('bubble_payment'),
                          delay: 180.ms,
                          effects: bubbleEffects,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              const SizedBox(height: 14),
                              Container(
                                padding: const EdgeInsets.all(4),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF0E9D3).withValues(alpha: 0.6),
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color: const Color(0xFFF0E9D3),
                                    width: 1.0,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: GestureDetector(
                                        onTap: () => setModalState(() => paymentMethod = 'cash'),
                                        child: AnimatedContainer(
                                          duration: const Duration(milliseconds: 200),
                                          padding: const EdgeInsets.symmetric(vertical: 9),
                                          decoration: BoxDecoration(
                                            color: paymentMethod == 'cash'
                                                ? const Color(0xFF2A6767)
                                                : Colors.transparent,
                                            borderRadius: BorderRadius.circular(12),
                                            boxShadow: paymentMethod == 'cash'
                                                ? [
                                                    BoxShadow(
                                                      color: const Color(0xFF2A6767).withValues(alpha: 0.3),
                                                      blurRadius: 6,
                                                      offset: const Offset(0, 2),
                                                    ),
                                                  ]
                                                : null,
                                          ),
                                          child: Row(
                                            mainAxisAlignment: MainAxisAlignment.center,
                                            children: [
                                              Icon(
                                                MingCuteIcons.mgc_coin_line,
                                                size: 16,
                                                color: paymentMethod == 'cash'
                                                    ? Colors.white
                                                    : const Color(0xFF536164),
                                              ),
                                              const SizedBox(width: 6),
                                              Text(
                                                'Efectivo',
                                                style: TextStyle(
                                                  fontFamily: 'Plus Jakarta Sans',
                                                  fontWeight: FontWeight.bold,
                                                  fontSize: 13,
                                                  color: paymentMethod == 'cash'
                                                      ? Colors.white
                                                      : const Color(0xFF536164),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 4),
                                    Expanded(
                                      child: GestureDetector(
                                        onTap: () => setModalState(() => paymentMethod = 'card'),
                                        child: AnimatedContainer(
                                          duration: const Duration(milliseconds: 200),
                                          padding: const EdgeInsets.symmetric(vertical: 9),
                                          decoration: BoxDecoration(
                                            color: paymentMethod == 'card'
                                                ? const Color(0xFF2A6767)
                                                : Colors.transparent,
                                            borderRadius: BorderRadius.circular(12),
                                            boxShadow: paymentMethod == 'card'
                                                ? [
                                                    BoxShadow(
                                                      color: const Color(0xFF2A6767).withValues(alpha: 0.3),
                                                      blurRadius: 6,
                                                      offset: const Offset(0, 2),
                                                    ),
                                                  ]
                                                : null,
                                          ),
                                          child: Row(
                                            mainAxisAlignment: MainAxisAlignment.center,
                                            children: [
                                              Icon(
                                                MingCuteIcons.mgc_bank_card_line,
                                                size: 16,
                                                color: paymentMethod == 'card'
                                                    ? Colors.white
                                                    : const Color(0xFF536164),
                                              ),
                                              const SizedBox(width: 6),
                                              Text(
                                                'Tarjeta',
                                                style: TextStyle(
                                                  fontFamily: 'Plus Jakarta Sans',
                                                  fontWeight: FontWeight.bold,
                                                  fontSize: 13,
                                                  color: paymentMethod == 'card'
                                                      ? Colors.white
                                                      : const Color(0xFF536164),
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
                            ],
                          ),
                        ),
                        // Bubble 4: Category selector
                        Animate(
                          key: const ValueKey('bubble_category'),
                          delay: 240.ms,
                          effects: bubbleEffects,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              const SizedBox(height: 20),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Padding(
                                    padding: EdgeInsets.only(bottom: 12.0),
                                    child: Text(
                                      'Categoría',
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.bold,
                                        color: Color(0xFF2A6767),
                                        fontFamily: 'Plus Jakarta Sans',
                                      ),
                                    ),
                                  ),
                                  SizedBox(
                                    height: 100,
                                    child: ListView.builder(
                                      scrollDirection: Axis.horizontal,
                                      physics: const BouncingScrollPhysics(),
                                      itemCount: top10Categories.length + 1,
                                      itemBuilder: (context, index) {
                                        if (index == top10Categories.length) {
                                          return Padding(
                                            padding: const EdgeInsets.only(
                                              right: 8.0,
                                            ),
                                            child: GestureDetector(
                                              onTap: () {
                                                _showAddCategoryBottomSheet(
                                                  context,
                                                );
                                              },
                                              child: Column(
                                                children: [
                                                  Container(
                                                    width: 58,
                                                    height: 58,
                                                    decoration: BoxDecoration(
                                                      shape: BoxShape.circle,
                                                      border: Border.all(
                                                        color: const Color(0xFFF0E9D3),
                                                        width: 2.0,
                                                      ),
                                                      color: Colors.white,
                                                    ),
                                                    child: const Icon(
                                                      MingCuteIcons.mgc_add_line,
                                                      color: Color(0xFF2A6767),
                                                      size: 24,
                                                    ),
                                                  ),
                                                  const SizedBox(height: 6),
                                                  const Text(
                                                    '+ Nueva',
                                                    style: TextStyle(
                                                      fontSize: 11,
                                                      color: Color(0xFF2A6767),
                                                      fontWeight: FontWeight.bold,
                                                      fontFamily: 'Plus Jakarta Sans',
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          );
                                        }

                                        final c = top10Categories[index];
                                        final isSelected =
                                            c.id == selectedCategoryId;
                                        final catColor = Color(
                                          c.color ?? 0xFF9C3F59,
                                        );

                                        return Padding(
                                          padding: const EdgeInsets.only(
                                            right: 12.0,
                                          ),
                                          child: GestureDetector(
                                            onTap: () {
                                              setModalState(() {
                                                selectedCategoryId = c.id;
                                              });
                                            },
                                            child: Column(
                                              children: [
                                                AnimatedContainer(
                                                  duration: const Duration(
                                                    milliseconds: 200,
                                                  ),
                                                  width: 58,
                                                  height: 58,
                                                  decoration: BoxDecoration(
                                                    shape: BoxShape.circle,
                                                    color: isSelected
                                                        ? catColor
                                                        : catColor.withValues(
                                                            alpha: 0.12,
                                                          ),
                                                    border: isSelected
                                                        ? Border.all(
                                                            color: Colors.white,
                                                            width: 2.5,
                                                          )
                                                        : Border.all(
                                                            color: catColor.withValues(alpha: 0.2),
                                                            width: 1.0,
                                                          ),
                                                    boxShadow: isSelected
                                                        ? [
                                                            BoxShadow(
                                                              color: catColor
                                                                  .withValues(
                                                                    alpha: 0.4,
                                                                  ),
                                                              blurRadius: 10,
                                                              offset:
                                                                  const Offset(
                                                                    0,
                                                                    4,
                                                                  ),
                                                            ),
                                                          ]
                                                        : null,
                                                  ),
                                                  child: Icon(
                                                    _getCategoryIcon(c.icon),
                                                    color: isSelected
                                                        ? Colors.white
                                                        : catColor,
                                                    size: 26,
                                                  ),
                                                ),
                                                const SizedBox(height: 6),
                                                SizedBox(
                                                  width: 68,
                                                  child: Text(
                                                    c.name,
                                                    textAlign: TextAlign.center,
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style: TextStyle(
                                                      fontSize: 11,
                                                      fontWeight: isSelected
                                                          ? FontWeight.bold
                                                          : FontWeight.w500,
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
                                        );
                                      },
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        // Bubble 5: Amount
                        Animate(
                          key: const ValueKey('bubble_amount'),
                          delay: 300.ms,
                          effects: bubbleEffects,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              const SizedBox(height: 16),
                              Container(
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: const Color(0xFFF0E9D3),
                                    width: 1.0,
                                  ),
                                ),
                                child: TextField(
                                  controller: amountController,
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                        decimal: true,
                                      ),
                                  placeholder: const Text('Monto (Bs.)'),
                                  features: const [
                                    InputFeature.leading(
                                      Icon(
                                        MingCuteIcons.mgc_coin_line,
                                        color: Color(0xFF2A6767),
                                      ),
                                    ),
                                  ],
                                ),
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
                            ],
                          ),
                        ),
                        // Bubble 6: Description
                        Animate(
                          key: const ValueKey('bubble_description'),
                          delay: 360.ms,
                          effects: bubbleEffects,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              const SizedBox(height: 14),
                              Container(
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: const Color(0xFFF0E9D3),
                                    width: 1.0,
                                  ),
                                ),
                                child: TextField(
                                  controller: descriptionController,
                                  placeholder: const Text(
                                    'Descripción (Opcional)',
                                  ),
                                  features: const [
                                    InputFeature.leading(
                                      Icon(
                                        MingCuteIcons.mgc_document_3_line,
                                        color: Color(0xFF2A6767),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        // El Faro de Gastos Warning Card
                        Builder(
                          builder: (context) {
                            final parsedAmount =
                                double.tryParse(amountController.text) ?? 0.0;
                            final isHighExpense =
                                type == 'expense' && parsedAmount > 200.0;
                            if (!isHighExpense) return const SizedBox.shrink();

                            return Animate(
                              key: const ValueKey('high_expense_warning'),
                              effects: [
                                SlideEffect(
                                  begin: const Offset(0, -0.1),
                                  duration: 250.ms,
                                  curve: Curves.easeOutCubic,
                                ),
                                FadeEffect(duration: 250.ms),
                              ],
                              child: Padding(
                                padding: const EdgeInsets.only(top: 16.0),
                                child: Container(
                                  padding: const EdgeInsets.all(16),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFFFF0EE),
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(
                                      color: const Color(0xFF9C3F59).withValues(alpha: 0.3),
                                      width: 1.0,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: const Color(0xFF9C3F59).withValues(alpha: 0.06),
                                        blurRadius: 10,
                                        offset: const Offset(0, 4),
                                      ),
                                    ],
                                  ),
                                  child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.all(6),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFF9C3F59).withValues(alpha: 0.15),
                                          shape: BoxShape.circle,
                                        ),
                                        child: const Icon(
                                          MingCuteIcons.mgc_compass_fill,
                                          color: Color(0xFF9C3F59),
                                          size: 20,
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            const Text(
                                              'El Faro de Gastos',
                                              style: TextStyle(
                                                color: Color(0xFF9C3F59),
                                                fontSize: 13,
                                                fontWeight: FontWeight.bold,
                                                fontFamily: 'Plus Jakarta Sans',
                                              ),
                                            ),
                                            const SizedBox(height: 3),
                                            Text(
                                              getFinancialTip(
                                                'transaction-dialog-high-expense',
                                                DateTime.now(),
                                              ),
                                              style: const TextStyle(
                                                color: Color(0xFF680016),
                                                fontSize: 12,
                                                fontWeight: FontWeight.w500,
                                                height: 1.4,
                                                fontFamily: 'Plus Jakarta Sans',
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                        // Bubble 7: Add button
                        Animate(
                          key: const ValueKey('bubble_button'),
                          delay: 420.ms,
                          effects: bubbleEffects,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              const SizedBox(height: 24),
                              Button.primary(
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
                                  final desc = descriptionController.text
                                      .trim();
                                  final errorMessage = await ref
                                      .read(financeVmProvider.notifier)
                                      .addTransaction(
                                        categoryId: selectedCategoryId,
                                        amount: amount,
                                        type: type,
                                        paymentMethod: paymentMethod,
                                        description: desc.isEmpty ? null : desc,
                                      );
                                  if (errorMessage == null) {
                                    if (context.mounted) {
                                      Navigator.pop(context);
                                      _showTransactionCelebrationOverlay(
                                        context,
                                        amount,
                                        type,
                                      );
                                    }
                                  } else {
                                    if (context.mounted) {
                                      showToast(
                                        context: context,
                                        location: ToastLocation.topCenter,
                                        showDuration: const Duration(
                                          milliseconds: 3000,
                                        ),
                                        builder: (context, overlay) =>
                                            Alert.destructive(
                                              title: Text(errorMessage),
                                            ),
                                      );
                                    }
                                  }
                                },
                                child: const Text(
                                  'Agregar Transacción',
                                  style: TextStyle(
                                    fontFamily: 'Plus Jakarta Sans',
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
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

            return Animate(
              key: const ValueKey('goal_form_map'),
              effects: [
                // Buoy Rise — el modal sube desde abajo como una boya emergiendo
                SlideEffect(
                  begin: const Offset(0, 0.8),
                  duration: 550.ms,
                  curve: Curves.easeOutCubic,
                ),
                FadeEffect(duration: 350.ms),
              ],
              child: Container(
                decoration: const BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(28),
                    topRight: Radius.circular(28),
                  ),
                ),
                padding: EdgeInsets.only(
                  top: 24,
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
                          width: 40,
                          height: 4,
                          decoration: BoxDecoration(
                            color: Colors.grey[300],
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'Nueva Meta de Ahorro',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF2A6767),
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
                          )
                          .animate()
                          .fadeIn(
                            delay: 120.ms,
                            duration: 400.ms,
                            curve: Curves.easeOutQuad,
                          )
                          .slideY(
                            begin: 0.3,
                            delay: 120.ms,
                            duration: 400.ms,
                            curve: Curves.easeOutCubic,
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
                            placeholder: const Text('Monto Objetivo'),
                            features: const [
                              InputFeature.leading(
                                Icon(MingCuteIcons.mgc_coin_line),
                              ),
                            ],
                          )
                          .animate()
                          .fadeIn(
                            delay: 220.ms,
                            duration: 400.ms,
                            curve: Curves.easeOutQuad,
                          )
                          .slideY(
                            begin: 0.3,
                            delay: 220.ms,
                            duration: 400.ms,
                            curve: Curves.easeOutCubic,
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
                              final today = DateTime.now();
                              final todayMidnight = DateTime(
                                today.year,
                                today.month,
                                today.day,
                              );
                              final date = await showDatePicker(
                                context: context,
                                initialDate:
                                    (targetDate == null ||
                                        targetDate!.isBefore(todayMidnight))
                                    ? today.add(const Duration(days: 30))
                                    : targetDate!,
                                firstDate: todayMidnight,
                                lastDate: DateTime(2100),
                                selectableDayPredicate: (day) {
                                  return !day.isBefore(todayMidnight);
                                },
                              );
                              if (date != null) {
                                final normalizedDate = DateTime(
                                  date.year,
                                  date.month,
                                  date.day,
                                );
                                setModalState(() {
                                  targetDate = normalizedDate;
                                  if (normalizedDate.isBefore(todayMidnight)) {
                                    dateError =
                                        'La fecha no puede estar en el pasado';
                                  } else {
                                    dateError = null;
                                  }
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
                                  borderRadius: BorderRadius.circular(12),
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
                                      : Colors.black,
                                ),
                              ),
                            ),
                          )
                          .animate()
                          .fadeIn(
                            delay: 320.ms,
                            duration: 400.ms,
                            curve: Curves.easeOutQuad,
                          )
                          .slideY(
                            begin: 0.3,
                            delay: 320.ms,
                            duration: 400.ms,
                            curve: Curves.easeOutCubic,
                          ),
                      const SizedBox(height: 24),

                      Button.primary(
                            onPressed: () async {
                              final today = DateTime.now();
                              final todayMidnight = DateTime(
                                today.year,
                                today.month,
                                today.day,
                              );
                              if (targetDate == null) {
                                setModalState(() {
                                  dateError =
                                      'Por favor selecciona una fecha objetivo';
                                });
                                return;
                              }
                              if (targetDate!.isBefore(todayMidnight)) {
                                setModalState(() {
                                  dateError =
                                      'La fecha no puede estar en el pasado';
                                });
                                return;
                              }
                              final nameValidationError = validateName(
                                nameController.text,
                              );
                              final amountValidationError =
                                  validateTargetAmount(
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
                              if (dateError == null) {
                                final (newGoalId, error) = await ref
                                    .read(financeVmProvider.notifier)
                                    .addSavingsGoal(
                                      name: nameController.text.trim(),
                                      targetAmount: double.parse(
                                        targetAmountController.text,
                                      ),
                                      targetDate: targetDate!,
                                    );
                                if (!context.mounted) return;
                                if (newGoalId != null) {
                                  setState(() {
                                    _newlyCreatedGoalId = newGoalId;
                                  });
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
                                } else if (error != null) {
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
                              }
                            },
                            child: const Text('Crear Meta'),
                          )
                          .animate()
                          .fadeIn(
                            delay: 420.ms,
                            duration: 400.ms,
                            curve: Curves.easeOutQuad,
                          )
                          .scaleXY(
                            begin: 0.85,
                            delay: 420.ms,
                            duration: 500.ms,
                            curve: Curves.easeOutBack,
                          ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _showAllocateFundsDialog(BuildContext context, SavingsGoal goal) {
    _showAllocateSavingsBottomSheet(context, goal);
  }

  void _showAllocateSavingsBottomSheet(BuildContext context, SavingsGoal goal) {
    final amountController = TextEditingController();
    String source = 'cash';
    String? amountError;

    String? validateAmount(String? value) {
      if (value == null || value.trim().isEmpty) {
        return 'Monto requerido';
      }
      final val = double.tryParse(value);
      if (val == null || val <= 0) {
        return 'Debe ser un número positivo';
      }
      final deficit = goal.targetAmount - goal.savedAmount;
      if (val > deficit) {
        return 'No podés asignar más de lo requerido (Bs. ${deficit.toStringAsFixed(2)})';
      }
      return null;
    }

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useRootNavigator: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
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
                                Navigator.pop(context);
                                showToast(
                                  context: context,
                                  location: ToastLocation.topCenter,
                                  showDuration: const Duration(milliseconds: 3000),
                                  builder: (context, overlay) => const Alert(
                                    title: Text('¡Fondos asignados con éxito!'),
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

  void _showTransferBottomSheet(BuildContext context, FinanceState state) {
    final amountController = TextEditingController();
    String from = 'cash';
    String to = 'card';
    String? amountError;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useRootNavigator: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            final fromAvailable = from == 'card'
                ? state.balances.cardBalance
                : state.balances.cashBalance;
            final toAvailable = to == 'card'
                ? state.balances.cardBalance
                : state.balances.cashBalance;

            String? validateAmount(String? value) {
              if (value == null || value.trim().isEmpty) {
                return 'El monto es requerido';
              }
              final val = double.tryParse(value);
              if (val == null || val <= 0) {
                return 'Debe ser un número positivo';
              }
              if (val > fromAvailable) {
                final fromName = from == 'card' ? 'Tarjeta' : 'Efectivo';
                return 'Saldo insuficiente en $fromName (disponible: Bs. ${fromAvailable.clamp(0.0, double.infinity).toStringAsFixed(2)})';
              }
              return null;
            }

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
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: const Color(0xFF2A6767).withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(
                            MingCuteIcons.mgc_transfer_3_line,
                            color: Color(0xFF2A6767),
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 10),
                        const Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Transferir Fondos',
                              style: TextStyle(
                                fontSize: 19,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF2A6767),
                                fontFamily: 'Plus Jakarta Sans',
                              ),
                            ),
                            Text(
                              'Movimiento entre tus cuentas',
                              style: TextStyle(
                                fontSize: 12,
                                color: Color(0xFF536164),
                                fontFamily: 'Plus Jakarta Sans',
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),

                    // Visual Account Interchange
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: const Color(0xFFF0E9D3)),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF536164).withValues(alpha: 0.04),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          // Origen
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'ORIGEN',
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF536164),
                                    letterSpacing: 0.5,
                                    fontFamily: 'Plus Jakarta Sans',
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Row(
                                  children: [
                                    Icon(
                                      from == 'cash'
                                          ? MingCuteIcons.mgc_coin_line
                                          : MingCuteIcons.mgc_bank_card_line,
                                      size: 18,
                                      color: const Color(0xFF2A6767),
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      from == 'cash' ? 'Efectivo' : 'Tarjeta',
                                      style: const TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.bold,
                                        color: Color(0xFF1E293B),
                                        fontFamily: 'Plus Jakarta Sans',
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Disp: Bs. ${fromAvailable.clamp(0.0, double.infinity).toStringAsFixed(2)}',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: Color(0xFF2A6767),
                                    fontWeight: FontWeight.w600,
                                    fontFamily: 'Plus Jakarta Sans',
                                  ),
                                ),
                              ],
                            ),
                          ),

                          // Interchange Button
                          GestureDetector(
                            onTap: () {
                              setModalState(() {
                                final temp = from;
                                from = to;
                                to = temp;
                              });
                            },
                            child: Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: const Color(0xFF2A6767),
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color: const Color(0xFF2A6767).withValues(alpha: 0.35),
                                    blurRadius: 8,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: const Icon(
                                MingCuteIcons.mgc_transfer_3_line,
                                color: Colors.white,
                                size: 18,
                              ),
                            ),
                          ),

                          // Destino
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                const Text(
                                  'DESTINO',
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF536164),
                                    letterSpacing: 0.5,
                                    fontFamily: 'Plus Jakarta Sans',
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.end,
                                  children: [
                                    Text(
                                      to == 'cash' ? 'Efectivo' : 'Tarjeta',
                                      style: const TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.bold,
                                        color: Color(0xFF1E293B),
                                        fontFamily: 'Plus Jakarta Sans',
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Icon(
                                      to == 'cash'
                                          ? MingCuteIcons.mgc_coin_line
                                          : MingCuteIcons.mgc_bank_card_line,
                                      size: 18,
                                      color: const Color(0xFF2A6767),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Saldo: Bs. ${toAvailable.clamp(0.0, double.infinity).toStringAsFixed(2)}',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: Color(0xFF536164),
                                    fontWeight: FontWeight.w500,
                                    fontFamily: 'Plus Jakarta Sans',
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),

                    // Amount input
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: const Color(0xFFF0E9D3),
                          width: 1.0,
                        ),
                      ),
                      child: TextField(
                        controller: amountController,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        placeholder: const Text('Monto a Transferir (Bs.)'),
                        features: const [
                          InputFeature.leading(
                            Icon(
                              MingCuteIcons.mgc_coin_line,
                              color: Color(0xFF2A6767),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (amountError != null) ...[
                      const SizedBox(height: 6),
                      Text(
                        amountError!,
                        style: const TextStyle(
                          color: Colors.redAccent,
                          fontSize: 12,
                          fontFamily: 'Plus Jakarta Sans',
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
                              final err = validateAmount(amountController.text);
                              if (err != null) {
                                setModalState(() => amountError = err);
                                return;
                              }
                              final amount = double.parse(amountController.text);
                              final res = await ref.read(financeVmProvider.notifier).transferBalances(
                                amount: amount,
                                fromType: from,
                                toType: to,
                              );
                              if (!context.mounted) return;
                              if (res == null) {
                                Navigator.pop(context);
                                showToast(
                                  context: context,
                                  location: ToastLocation.topCenter,
                                  showDuration: const Duration(milliseconds: 3000),
                                  builder: (context, overlay) => const Alert(title: Text('¡Transferencia completada!')),
                                );
                              } else {
                                showToast(
                                  context: context,
                                  location: ToastLocation.topCenter,
                                  showDuration: const Duration(milliseconds: 3000),
                                  builder: (context, overlay) => Alert.destructive(title: Text(res)),
                                );
                              }
                            },
                            child: const Text(
                              'Transferir',
                              style: TextStyle(
                                fontFamily: 'Plus Jakarta Sans',
                                fontWeight: FontWeight.bold,
                              ),
                            ),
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

  void _showAdjustBalanceBottomSheet(BuildContext context, FinanceState state) {
    final cashController = TextEditingController(text: state.balances.cashBalance.toStringAsFixed(2));
    final cardController = TextEditingController(text: state.balances.cardBalance.toStringAsFixed(2));
    String? error;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useRootNavigator: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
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
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: const Color(0xFF2A6767).withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(
                            MingCuteIcons.mgc_settings_3_line,
                            color: Color(0xFF2A6767),
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 10),
                        const Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Ajustar Saldos',
                              style: TextStyle(
                                fontSize: 19,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF2A6767),
                                fontFamily: 'Plus Jakarta Sans',
                              ),
                            ),
                            Text(
                              'Sincronizá tus fondos con la realidad',
                              style: TextStyle(
                                fontSize: 12,
                                color: Color(0xFF536164),
                                fontFamily: 'Plus Jakarta Sans',
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),

                    // Cash Account Card
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: const Color(0xFFF0E9D3)),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF536164).withValues(alpha: 0.04),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(
                                MingCuteIcons.mgc_coin_line,
                                size: 18,
                                color: Color(0xFF2A6767),
                              ),
                              const SizedBox(width: 8),
                              const Text(
                                'Efectivo',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                  color: Color(0xFF1E293B),
                                  fontFamily: 'Plus Jakarta Sans',
                                ),
                              ),
                              const Spacer(),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF2A6767).withValues(alpha: 0.08),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  'Actual: Bs. ${state.balances.cashBalance.toStringAsFixed(2)}',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFF2A6767),
                                    fontFamily: 'Plus Jakarta Sans',
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          TextField(
                            controller: cashController,
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            placeholder: const Text('Nuevo saldo en Efectivo (Bs.)'),
                            features: const [
                              InputFeature.leading(
                                Icon(
                                  MingCuteIcons.mgc_coin_line,
                                  color: Color(0xFF2A6767),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Card Account Card
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: const Color(0xFFF0E9D3)),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF536164).withValues(alpha: 0.04),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(
                                MingCuteIcons.mgc_bank_card_line,
                                size: 18,
                                color: Color(0xFF2A6767),
                              ),
                              const SizedBox(width: 8),
                              const Text(
                                'Tarjeta',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                  color: Color(0xFF1E293B),
                                  fontFamily: 'Plus Jakarta Sans',
                                ),
                              ),
                              const Spacer(),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF2A6767).withValues(alpha: 0.08),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  'Actual: Bs. ${state.balances.cardBalance.toStringAsFixed(2)}',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFF2A6767),
                                    fontFamily: 'Plus Jakarta Sans',
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          TextField(
                            controller: cardController,
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            placeholder: const Text('Nuevo saldo en Tarjeta (Bs.)'),
                            features: const [
                              InputFeature.leading(
                                Icon(
                                  MingCuteIcons.mgc_bank_card_line,
                                  color: Color(0xFF2A6767),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    if (error != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        error!,
                        style: const TextStyle(
                          color: Colors.redAccent,
                          fontSize: 12,
                          fontFamily: 'Plus Jakarta Sans',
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
                              final cash = double.tryParse(cashController.text);
                              final card = double.tryParse(cardController.text);
                              if (cash == null || cash < 0 || card == null || card < 0) {
                                setModalState(() => error = 'Ingresá montos válidos mayores o iguales a 0.');
                                return;
                              }
                              final res = await ref.read(financeVmProvider.notifier).adjustBalances(
                                newCashBalance: cash,
                                newCardBalance: card,
                              );
                              if (!context.mounted) return;
                              if (res == null) {
                                Navigator.pop(context);
                                showToast(
                                  context: context,
                                  location: ToastLocation.topCenter,
                                  showDuration: const Duration(milliseconds: 3000),
                                  builder: (context, overlay) => const Alert(title: Text('¡Saldos actualizados!')),
                                );
                              } else {
                                showToast(
                                  context: context,
                                  location: ToastLocation.topCenter,
                                  showDuration: const Duration(milliseconds: 3000),
                                  builder: (context, overlay) => Alert.destructive(title: Text(res)),
                                );
                              }
                            },
                            child: const Text(
                              'Guardar',
                              style: TextStyle(
                                fontFamily: 'Plus Jakarta Sans',
                                fontWeight: FontWeight.bold,
                              ),
                            ),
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

  void _showWithdrawSavingsBottomSheet(BuildContext context, SavingsGoal goal) {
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
              if (value == null || value.trim().isEmpty) return 'Monto requerido';
              final val = double.tryParse(value);
              if (val == null || val <= 0) return 'Debe ser un número positivo';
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
                      style: TextStyle(fontSize: 12, color: Colors.grey[600], fontFamily: 'Plus Jakarta Sans'),
                    ),
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        Expanded(
                          child: target == 'cash'
                              ? Button.primary(
                                  onPressed: () => setModalState(() => target = 'cash'),
                                  child: const Center(child: Text('Efectivo')),
                                )
                              : Button.outline(
                                  onPressed: () => setModalState(() => target = 'cash'),
                                  child: const Center(child: Text('Efectivo')),
                                ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: target == 'card'
                              ? Button.primary(
                                  onPressed: () => setModalState(() => target = 'card'),
                                  child: const Center(child: Text('Tarjeta')),
                                )
                              : Button.outline(
                                  onPressed: () => setModalState(() => target = 'card'),
                                  child: const Center(child: Text('Tarjeta')),
                                ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: amountController,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      placeholder: const Text('Monto a Retirar'),
                      features: const [
                        InputFeature.leading(Icon(MingCuteIcons.mgc_coin_line)),
                      ],
                    ),
                    if (amountError != null) ...[
                      const SizedBox(height: 6),
                      Text(amountError!, style: const TextStyle(color: Colors.redAccent, fontSize: 12)),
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
                              final validationError = validateAmount(amountController.text);
                              if (validationError != null) {
                                setModalState(() => amountError = validationError);
                                return;
                              }
                              final amount = double.parse(amountController.text);
                              final errorMessage = await ref.read(financeVmProvider.notifier).withdrawSavings(
                                goalId: goal.id,
                                amount: amount,
                                targetBalanceType: target,
                              );
                              if (!context.mounted) return;
                              if (errorMessage == null) {
                                Navigator.pop(context);
                                showToast(
                                  context: context,
                                  location: ToastLocation.topCenter,
                                  showDuration: const Duration(milliseconds: 3000),
                                  builder: (context, overlay) => const Alert(title: Text('¡Fondos retirados con éxito!')),
                                );
                              } else {
                                showToast(
                                  context: context,
                                  location: ToastLocation.topCenter,
                                  showDuration: const Duration(milliseconds: 3000),
                                  builder: (context, overlay) => Alert.destructive(title: Text(errorMessage)),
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

  void _confirmDeleteGoal(BuildContext context, SavingsGoal goal) {
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Row(
            children: [
              const Icon(
                MingCuteIcons.mgc_delete_2_line,
                color: Colors.redAccent,
              ),
              const SizedBox(width: 8),
              const Text('¿Eliminar Meta?'),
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
                if (!context.mounted) return;
                if (errorMessage == null) {
                  showToast(
                    context: context,
                    location: ToastLocation.topCenter,
                    showDuration: const Duration(milliseconds: 3000),
                    builder: (context, overlay) => const Alert(
                      title: Text(
                        'Meta de ahorro eliminada y fondos reembolsados.',
                      ),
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

  @override
  Widget build(BuildContext context) {
    final stateAsync = ref.watch(financeVmProvider);

    return Scaffold(
      backgroundColor: const Color(0xFFFCFBF7),
      body: stateAsync.when(
        data: (state) => _buildContent(context, state),
        loading: () => _buildShimmerLoading(),
        error: (err, stack) => Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                MingCuteIcons.mgc_alert_line,
                size: 48,
                color: Colors.red,
              ),
              const SizedBox(height: 16),
              Text('Error: $err'),
              Button.primary(
                onPressed: () => ref.read(financeVmProvider.notifier).refresh(),
                child: const Text('Reintentar'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildContent(BuildContext context, FinanceState state) {
    final user = state.userProfile;
    final userName = user?.fullName ?? 'Sam';

    // Clamp individual balances to 0.0 at minimum so that the UI display
    // and the total sum calculation remain mathematically consistent (Total = Cash + Card).
    final cash = state.balances.cashBalance.clamp(0.0, double.infinity);
    final card = state.balances.cardBalance.clamp(0.0, double.infinity);
    final total = cash + card;

    // Calculate financial ratio based on the custom user stormLimit
    final limit = state.balances.stormLimit ?? 1000.0;
    double ratio = 1.0;
    if (limit > 0) {
      ratio = (total / limit).clamp(0.0, 1.0);
    } else if (total <= 0) {
      ratio = 0.0;
    }

    // Month-over-month income/expense comparison for Tide Gauge chips
    final now = DateTime.now();
    final firstThisMonth = DateTime(now.year, now.month, 1);
    final firstLastMonth = DateTime(now.year, now.month - 1, 1);
    double incomeThisMonth = 0, incomePrevMonth = 0;
    double expenseThisMonth = 0, expensePrevMonth = 0;
    for (final tx in state.transactions) {
      final t = tx.timestamp;
      if (!t.isBefore(firstThisMonth)) {
        if (tx.type == 'income') {
          incomeThisMonth += tx.amount;
        } else {
          expenseThisMonth += tx.amount;
        }
      } else if (!t.isBefore(firstLastMonth)) {
        if (tx.type == 'income') {
          incomePrevMonth += tx.amount;
        } else {
          expensePrevMonth += tx.amount;
        }
      }
    }
    final double? incomeChange = incomePrevMonth > 0
        ? ((incomeThisMonth - incomePrevMonth) / incomePrevMonth * 100)
        : null;
    final double? expenseChange = expensePrevMonth > 0
        ? ((expenseThisMonth - expensePrevMonth) / expensePrevMonth * 100)
        : null;

    // Filter transactions by search query
    final filteredTxs = state.transactions.where((tx) {
      if (_searchQuery.isEmpty) return true;
      final q = _searchQuery.toLowerCase();
      final cat = _findCategory(state.categories, tx.categoryId);
      final descMatch = tx.description?.toLowerCase().contains(q) ?? false;
      final catMatch = cat.name.toLowerCase().contains(q);
      final amountMatch = tx.amount.toString().contains(q);
      return descMatch || catMatch || amountMatch;
    }).toList();

    // Filter goals by search query
    final sortedGoals = List<SavingsGoal>.from(state.goals)
      ..sort((a, b) => b.id.compareTo(a.id));
    final filteredGoals = sortedGoals.where((goal) {
      if (_searchQuery.isEmpty) return true;
      return goal.name.toLowerCase().contains(_searchQuery.toLowerCase());
    }).toList();

    // Group display transactions by date
    final groupedTx = <String, List<Transaction>>{};
    for (final tx in filteredTxs) {
      final dateStr =
          '${tx.timestamp.year}-${tx.timestamp.month.toString().padLeft(2, '0')}-${tx.timestamp.day.toString().padLeft(2, '0')}';
      groupedTx.putIfAbsent(dateStr, () => []).add(tx);
    }
    final sortedDates = groupedTx.keys.toList()..sort((a, b) => b.compareTo(a));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Header with Wave Animation & Search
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
                        0xFF2A6767,
                      ).withValues(alpha: 0.08),
                      waveColor2: const Color(
                        0xFF9C3F59,
                      ).withValues(alpha: 0.04),
                    ),
                  ),
                ),
              ),
              SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 16, 24, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // User profile row
                      Row(
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: const Color(
                                0xFF2A6767,
                              ).withValues(alpha: 0.1),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: const Color(0xFFF0E9D3),
                              ),
                            ),
                            child: const Icon(
                              MingCuteIcons.mgc_wallet_4_line,
                              color: Color(0xFF2A6767),
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _getGreeting(),
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey[500],
                                  fontWeight: FontWeight.w500,
                                  fontFamily: 'Plus Jakarta Sans',
                                ),
                              ),
                              Text(
                                userName,
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF111827),
                                  fontFamily: 'Plus Jakarta Sans',
                                ),
                              ),
                            ],
                          ),
                          const Spacer(),
                          Material(
                            color: Colors.transparent,
                            child: InkWell(
                              onTap: () => _showAddTransactionBottomSheet(
                                context,
                                state,
                              ),
                              borderRadius: BorderRadius.circular(100),
                              child: Container(
                                width: 42,
                                height: 42,
                                decoration: BoxDecoration(
                                  color: const Color(0xFF2A6767),
                                  shape: BoxShape.circle,
                                  boxShadow: [
                                    BoxShadow(
                                      color: const Color(
                                        0xFF2A6767,
                                      ).withValues(alpha: 0.25),
                                      blurRadius: 10,
                                      offset: const Offset(0, 4),
                                    ),
                                  ],
                                ),
                                child: const Icon(
                                  MingCuteIcons.mgc_add_line,
                                  color: Colors.white,
                                  size: 22,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      // Serif slogan text
                      const Text(
                        'Domina tus mareas\nfinancieras con calma.',
                        style: TextStyle(
                          fontSize: 28,
                          height: 1.2,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF111827),
                          fontFamily: 'serif',
                        ),
                      ),
                      const SizedBox(height: 20),
                      // Search bar
                      Container(
                        height: 48,
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFFFFF),
                          border: Border.all(color: const Color(0xFFF0E9D3)),
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF2A6767).withValues(alpha: 0.04),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              MingCuteIcons.mgc_search_line,
                              color: Color(0xFF8C857B),
                              size: 20,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: TextFormField(
                                controller: _searchController,
                                style: const TextStyle(
                                  fontSize: 14,
                                  color: Color(0xFF1E293B),
                                  fontFamily: 'Plus Jakarta Sans',
                                ),
                                decoration: InputDecoration(
                                  hintText: _tabIndex == 0
                                      ? "Buscar transacciones..."
                                      : "Buscar metas de ahorro...",
                                  hintStyle: const TextStyle(
                                    fontSize: 14,
                                    color: Color(0xFFA09A8F),
                                    fontFamily: 'Plus Jakarta Sans',
                                  ),
                                  border: InputBorder.none,
                                  isDense: true,
                                  contentPadding:
                                      const EdgeInsets.symmetric(vertical: 12),
                                ),
                              ),
                            ),
                            if (_searchQuery.isNotEmpty)
                              GestureDetector(
                                onTap: () => _searchController.clear(),
                                child: const Padding(
                                  padding: EdgeInsets.only(left: 6),
                                  child: Icon(
                                    MingCuteIcons.mgc_close_circle_line,
                                    size: 18,
                                    color: Color(0xFF8C857B),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),

        // Centered Tabs Capsule (shadcn)
        Container(
          height: 48,
          margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
          child: Tabs(
            index: _tabIndex,
            onChanged: (i) => setState(() => _tabIndex = i),
            expand: true,
            children: const [
              TabItem(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(MingCuteIcons.mgc_transfer_3_line, size: 15),
                    SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        'Transacciones',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 12),
                      ),
                    ),
                  ],
                ),
              ),
              TabItem(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(MingCuteIcons.mgc_flag_3_line, size: 15),
                    SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        'Metas de Ahorro',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 12),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),

        // Tab Views
        Expanded(
          // Tab 0: Transacciones first, Tab 1: Metas de Ahorro second
          child: IndexedStack(
            index: _tabIndex,
            children: [
              // Tab 0: Transacciones
              RefreshIndicator(
                onRefresh: () => ref.read(financeVmProvider.notifier).refresh(),
                color: const Color(0xFF9C3F59),
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 10,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Total Balance Card
                      WaveBalanceCard(
                        total: total,
                        cash: cash,
                        card: card,
                        ratio: ratio,
                        stormLimit: limit,
                        incomeChange: incomeChange,
                        expenseChange: expenseChange,
                        incomeThisMonth: incomeThisMonth,
                        expenseThisMonth: expenseThisMonth,
                        transactions: state.transactions,
                        categories: state.categories,
                      ).animate().fade(duration: 350.ms).slideY(begin: 0.1),
                      const SizedBox(height: 20),

                      // Quick actions buttons
                      Row(
                        children: [
                          Expanded(
                            child: Button.primary(
                              onPressed: () => _showAddTransactionBottomSheet(
                                context,
                                state,
                              ),
                              leading: const Icon(
                                MingCuteIcons.mgc_add_line,
                                size: 14,
                              ),
                              child: const Text(
                                'Transacción',
                                style: TextStyle(fontSize: 11),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Button.outline(
                              onPressed: () =>
                                  _showAddCategoryBottomSheet(context),
                              leading: const Icon(
                                MingCuteIcons.mgc_palette_line,
                                size: 14,
                              ),
                              child: const Text(
                                'Categoría',
                                style: TextStyle(fontSize: 11),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: Button.outline(
                              onPressed: () =>
                                  _showTransferBottomSheet(context, state),
                              leading: const Icon(
                                MingCuteIcons.mgc_transfer_3_line,
                                size: 14,
                              ),
                              child: const Text(
                                'Transferir',
                                style: TextStyle(fontSize: 11),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Button.outline(
                              onPressed: () =>
                                  _showAdjustBalanceBottomSheet(context, state),
                              leading: const Icon(
                                MingCuteIcons.mgc_settings_3_line,
                                size: 14,
                              ),
                              child: const Text(
                                'Ajustar Saldo',
                                style: TextStyle(fontSize: 11),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),

                      // Transactions Bitácora Header
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Expanded(
                            child: Text(
                              'Bitácora de Transacciones',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF2A6767),
                                fontFamily: 'Plus Jakarta Sans',
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Button.ghost(
                            key: const Key('ver_bitacora_btn'),
                            onPressed: () {
                              Navigator.push(
                                context,
                                WaveCurtainPageRouteBuilder(
                                  child: const TransactionsBitacoraScreen(),
                                ),
                              );
                            },
                            child: const Text(
                              'Ver bitácora',
                              style: TextStyle(
                                color: Color(0xFF9C3F59),
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      if (sortedDates.isEmpty)
                        Center(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 40.0),
                            child: Column(
                              children: [
                                Icon(
                                  MingCuteIcons.mgc_history_line,
                                  color: Colors.grey[400],
                                  size: 40,
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  _searchQuery.isNotEmpty
                                      ? 'No se encontraron transacciones.'
                                      : 'Aún no hay transacciones.',
                                  style: TextStyle(color: Colors.grey[500]),
                                ),
                              ],
                            ),
                          ),
                        )
                      else
                        ListView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: sortedDates.length,
                          itemBuilder: (context, dateIdx) {
                            final date = sortedDates[dateIdx];
                            final txs = groupedTx[date]!;
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // Date header with daily totals
                                Padding(
                                  padding: const EdgeInsets.only(
                                    top: 16,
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
                                              .where((t) => t.type == 'income')
                                              .fold(
                                                0.0,
                                                (s, t) => s + t.amount,
                                              );
                                          if (dayIncome <= 0) {
                                            return const SizedBox.shrink();
                                          }
                                          return Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 7,
                                              vertical: 2,
                                            ),
                                            decoration: BoxDecoration(
                                              color: const Color(
                                                0xFF2A6767,
                                              ).withAlpha(20),
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                            ),
                                            child: Text(
                                              '+Bs. ${dayIncome.toStringAsFixed(0)}',
                                              style: const TextStyle(
                                                fontSize: 11,
                                                fontWeight: FontWeight.w700,
                                                color: Color(0xFF2A6767),
                                              ),
                                            ),
                                          );
                                        },
                                      ),
                                      const SizedBox(width: 6),
                                      Builder(
                                        builder: (_) {
                                          final dayExpense = txs
                                              .where((t) => t.type == 'expense')
                                              .fold(
                                                0.0,
                                                (s, t) => s + t.amount,
                                              );
                                          if (dayExpense <= 0) {
                                            return const SizedBox.shrink();
                                          }
                                          return Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 7,
                                              vertical: 2,
                                            ),
                                            decoration: BoxDecoration(
                                              color: const Color(
                                                0xFF9C3F59,
                                              ).withAlpha(20),
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                            ),
                                            child: Text(
                                              '-Bs. ${dayExpense.toStringAsFixed(0)}',
                                              style: const TextStyle(
                                                fontSize: 11,
                                                fontWeight: FontWeight.w700,
                                                color: Color(0xFF9C3F59),
                                              ),
                                            ),
                                          );
                                        },
                                      ),
                                    ],
                                  ),
                                ),
                                ...txs.asMap().entries.map((entry) {
                                  final txIdx = entry.key;
                                  final tx = entry.value;
                                  final cat = _findCategory(
                                    state.categories,
                                    tx.categoryId,
                                  );
                                  final isExpense = tx.type == 'expense';
                                  final catColor = Color(
                                    cat.color ?? 0xFF9C3F59,
                                  );
                                  final amountColor = isExpense
                                      ? const Color(0xFF9C3F59)
                                      : const Color(0xFF2A6767);
                                  final staggerDelay =
                                      dateIdx * 50 + txIdx * 30;
                                  return Animate(
                                    delay: staggerDelay.ms,
                                    effects: [
                                      SlideEffect(
                                        begin: const Offset(0, 0.12),
                                        duration: 400.ms,
                                        curve: Curves.easeOutCubic,
                                      ),
                                      FadeEffect(duration: 350.ms),
                                    ],
                                    child: Container(
                                      margin: const EdgeInsets.only(bottom: 8),
                                      decoration: BoxDecoration(
                                        color: Colors.white,
                                        borderRadius: BorderRadius.circular(16),
                                        border: Border.all(
                                          color: const Color(0xFFF0E9D3),
                                          width: 1.0,
                                        ),
                                        boxShadow: [
                                          BoxShadow(
                                            color: const Color(0xFF536164).withValues(alpha: 0.05),
                                            blurRadius: 10,
                                            offset: const Offset(0, 2),
                                          ),
                                        ],
                                      ),
                                      child: ClipRRect(
                                        borderRadius: BorderRadius.circular(16),
                                        child: Material(
                                          color: Colors.transparent,
                                          child: InkWell(
                                            borderRadius: BorderRadius.circular(
                                              16,
                                            ),
                                            onTap: () =>
                                                _showTransactionDetailModal(
                                                  context,
                                                  tx,
                                                  cat,
                                                ),
                                            child: Container(
                                              decoration: BoxDecoration(
                                                border: Border(
                                                  left: BorderSide(
                                                    color: catColor,
                                                    width: 3.5,
                                                  ),
                                                ),
                                              ),
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 14,
                                                    vertical: 12,
                                                  ),
                                              child: Row(
                                                children: [
                                                  Container(
                                                    width: 42,
                                                    height: 42,
                                                    decoration: BoxDecoration(
                                                      shape: BoxShape.circle,
                                                      color: catColor.withValues(alpha: 0.12),
                                                      border: Border.all(
                                                        color: catColor.withValues(alpha: 0.2),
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
                                                  const SizedBox(width: 12),
                                                  Expanded(
                                                    child: Column(
                                                      crossAxisAlignment:
                                                          CrossAxisAlignment
                                                              .start,
                                                      children: [
                                                        Text(
                                                          tx.description ??
                                                              cat.name,
                                                          style:
                                                              const TextStyle(
                                                                fontWeight:
                                                                    FontWeight
                                                                        .bold,
                                                                fontSize: 14,
                                                                color: Color(0xFF111827),
                                                                fontFamily: 'Plus Jakarta Sans',
                                                              ),
                                                          maxLines: 1,
                                                          overflow: TextOverflow
                                                              .ellipsis,
                                                        ),
                                                        const SizedBox(
                                                          height: 4,
                                                        ),
                                                        Row(
                                                          children: [
                                                            Container(
                                                              padding:
                                                                  const EdgeInsets.symmetric(
                                                                    horizontal:
                                                                        6,
                                                                    vertical: 2,
                                                                  ),
                                                              decoration: BoxDecoration(
                                                                color: catColor
                                                                    .withValues(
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
                                                                  fontSize: 10,
                                                                  color:
                                                                      catColor,
                                                                  fontWeight:
                                                                      FontWeight
                                                                          .w600,
                                                                  fontFamily: 'Plus Jakarta Sans',
                                                                ),
                                                              ),
                                                            ),
                                                            const SizedBox(
                                                              width: 6,
                                                            ),
                                                            Icon(
                                                              MingCuteIcons
                                                                  .mgc_time_line,
                                                              size: 11,
                                                              color: Colors
                                                                  .grey[400],
                                                            ),
                                                            const SizedBox(
                                                              width: 3,
                                                            ),
                                                            Text(
                                                              _formatTransactionTime(
                                                                tx.timestamp,
                                                              ),
                                                              style: TextStyle(
                                                                fontSize: 11,
                                                                color: Colors
                                                                    .grey[400],
                                                                fontFamily: 'Plus Jakarta Sans',
                                                              ),
                                                            ),
                                                          ],
                                                        ),
                                                      ],
                                                    ),
                                                  ),
                                                  const SizedBox(width: 10),
                                                  Container(
                                                    padding:
                                                        const EdgeInsets.symmetric(
                                                          horizontal: 10,
                                                          vertical: 8,
                                                        ),
                                                    decoration: BoxDecoration(
                                                      color: amountColor
                                                          .withValues(alpha: 0.08),
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                            12,
                                                          ),
                                                      border: Border.all(
                                                        color: amountColor
                                                            .withValues(alpha: 0.20),
                                                        width: 0.8,
                                                      ),
                                                    ),
                                                    child: Column(
                                                      crossAxisAlignment:
                                                          CrossAxisAlignment
                                                              .end,
                                                      mainAxisSize:
                                                          MainAxisSize.min,
                                                      children: [
                                                        Text(
                                                          '${isExpense ? '-' : '+'}Bs. ${tx.amount.toStringAsFixed(2)}',
                                                          style: TextStyle(
                                                            fontWeight:
                                                                FontWeight.bold,
                                                            fontSize: 14,
                                                            color: amountColor,
                                                            fontFamily: 'Plus Jakarta Sans',
                                                          ),
                                                        ),
                                                        const SizedBox(
                                                          height: 3,
                                                        ),
                                                        Row(
                                                          mainAxisSize:
                                                              MainAxisSize.min,
                                                          children: [
                                                            Icon(
                                                              tx.paymentMethod ==
                                                                      'cash'
                                                                  ? MingCuteIcons
                                                                      .mgc_coin_line
                                                                  : MingCuteIcons
                                                                      .mgc_bank_card_line,
                                                              size: 10,
                                                              color: amountColor
                                                                  .withValues(
                                                                    alpha: 0.7,
                                                                  ),
                                                            ),
                                                            const SizedBox(
                                                              width: 3,
                                                            ),
                                                            Text(
                                                              tx.paymentMethod ==
                                                                      'cash'
                                                                  ? 'Efectivo'
                                                                  : 'Tarjeta',
                                                              style: TextStyle(
                                                                fontSize: 9,
                                                                color: amountColor
                                                                    .withValues(
                                                                      alpha: 0.7,
                                                                    ),
                                                                fontWeight:
                                                                    FontWeight
                                                                        .w600,
                                                                fontFamily: 'Plus Jakarta Sans',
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
                                          ),
                                        ),
                                      ),
                                    )                                  );
                                }),
                              ],
                            );
                          },
                        ),
                      const SizedBox(height: 24),

                      // Captains Tips / El Faro del Capitán
                      Builder(
                        builder: (context) {
                          final totalIncome = state.transactions
                              .where((t) => t.type == 'income')
                              .fold(0.0, (s, t) => s + t.amount);
                          final totalExpense = state.transactions
                              .where((t) => t.type == 'expense')
                              .fold(0.0, (s, t) => s + t.amount);
                          final netSavings = totalIncome - totalExpense;
                          final isPositive = netSavings >= 0;
                          final situation = isPositive
                              ? 'dashboard-positive-net'
                              : 'dashboard-negative-net';

                          return Container(
                            clipBehavior: Clip.antiAlias,
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: isPositive
                                    ? [
                                        const Color(0xFFE0F2F1),
                                        const Color(0xFFE0F2FE),
                                      ]
                                    : [
                                        const Color(0xFFFFE4E6),
                                        const Color(0xFFFFEDD5),
                                      ],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              borderRadius: BorderRadius.circular(32),
                              border: Border.all(
                                color: const Color(
                                  0xFFDAC0C4,
                                ).withValues(alpha: 0.8),
                                width: 1.5,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: const Color(
                                    0xFFFF8EAA,
                                  ).withValues(alpha: 0.12),
                                  blurRadius: 20,
                                  offset: const Offset(0, 8),
                                ),
                              ],
                            ),
                            child: Stack(
                              children: [
                                Positioned(
                                  top: -10,
                                  left: -10,
                                  child: Icon(
                                    MingCuteIcons.mgc_quote_left_line,
                                    size: 70,
                                    color: const Color(
                                      0xFF9C3F59,
                                    ).withValues(alpha: 0.08),
                                  ),
                                ),
                                Padding(
                                  padding: const EdgeInsets.all(24),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          const Icon(
                                                MingCuteIcons
                                                    .mgc_lighthouse_line,
                                                color: Color(0xFF9C3F59),
                                                size: 24,
                                              )
                                              .animate(
                                                onPlay: (controller) =>
                                                    controller.repeat(
                                                      reverse: true,
                                                    ),
                                              )
                                              .fade(
                                                begin: 0.4,
                                                end: 1.0,
                                                duration: 1000.ms,
                                                curve: Curves.easeInOut,
                                              ),
                                          const SizedBox(width: 10),
                                          const Text(
                                            'El Faro del Capitán',
                                            style: TextStyle(
                                              fontSize: 16,
                                              fontWeight: FontWeight.bold,
                                              color: Color(0xFF9C3F59),
                                              fontFamily: 'Plus Jakarta Sans',
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 14),
                                      Text(
                                        getFinancialTip(
                                          situation,
                                          DateTime.now(),
                                        ),
                                        style: const TextStyle(
                                          fontSize: 16,
                                          fontStyle: FontStyle.italic,
                                          fontFamily: 'Plus Jakarta Sans',
                                          color: Color(0xFF544245),
                                          height: 1.5,
                                        ),
                                      ),
                                      const SizedBox(height: 20),
                                      _RedesignedCtaButton(
                                        label: isPositive
                                            ? 'Asegurar Ahorro'
                                            : 'Ajustar Velas',
                                        isPositive: isPositive,
                                        onTap: () {
                                          if (isPositive) {
                                            Navigator.push(
                                              context,
                                              WaveCurtainPageRouteBuilder(
                                                child:
                                                    const GoalsArchipelagoScreen(),
                                              ),
                                            );
                                          } else {
                                            Navigator.push(
                                              context,
                                              WaveCurtainPageRouteBuilder(
                                                child:
                                                    const TransactionsBitacoraScreen(),
                                              ),
                                            );
                                          }
                                        },
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ).animate().fade(duration: 400.ms),
                      const SizedBox(height: 24),
                    ],
                  ),
                ),
              ),

              // Tab 1: Metas de Ahorro
              RefreshIndicator(
                onRefresh: () => ref.read(financeVmProvider.notifier).refresh(),
                color: const Color(0xFF9C3F59),
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 10,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Quick actions for Goals
                      Row(
                        children: [
                          Expanded(
                            child: Button.primary(
                              onPressed: () => _showAddGoalBottomSheet(context),
                              leading: const Icon(
                                MingCuteIcons.mgc_flag_3_line,
                                size: 14,
                              ),
                              child: const Text(
                                'Nueva Meta',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Button.outline(
                            onPressed: () {
                              Navigator.push(
                                context,
                                WaveCurtainPageRouteBuilder(
                                  child: const GoalsArchipelagoScreen(),
                                ),
                              );
                            },
                            leading: const Icon(
                              MingCuteIcons.mgc_compass_2_line,
                              size: 14,
                            ),
                            child: const Text(
                              'Archipiélago',
                              style: TextStyle(fontSize: 12),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),

                      // Section Header
                      Row(
                        children: [
                          const Text(
                            'Metas de Ahorro',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF2A6767),
                              fontFamily: 'Plus Jakarta Sans',
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(
                                0xFF2A6767,
                              ).withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              '${filteredGoals.length}',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF2A6767),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      if (filteredGoals.isEmpty)
                        Center(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 40.0),
                            child: Column(
                              children: [
                                Icon(
                                  MingCuteIcons.mgc_flag_3_line,
                                  color: Colors.grey[400],
                                  size: 40,
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  _searchQuery.isNotEmpty
                                      ? 'No se encontraron metas de ahorro.'
                                      : 'No tienes metas de ahorro aún.',
                                  style: TextStyle(color: Colors.grey[500]),
                                ),
                              ],
                            ),
                          ),
                        )
                      else
                        ...filteredGoals.map((goal) {
                          final progress =
                              (goal.savedAmount / goal.targetAmount).clamp(
                                0.0,
                                1.0,
                              );
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: GestureDetector(
                              onLongPress: () =>
                                  _showWithdrawSavingsBottomSheet(context, goal),
                              child: NauticalSavingsProgress(
                                key: ValueKey(goal.id),
                                progress: progress,
                                goalName: goal.name,
                                savedAmount: goal.savedAmount,
                                targetAmount: goal.targetAmount,
                                targetDate: goal.targetDate,
                                onAllocatePressed: () =>
                                    _showAllocateFundsDialog(context, goal),
                                isNewGoal: _newlyCreatedGoalId == goal.id,
                                onLaunchAnimationComplete: () {
                                  if (_newlyCreatedGoalId == goal.id) {
                                    setState(() {
                                      _newlyCreatedGoalId = null;
                                    });
                                  }
                                },
                                onDeletePressed: () =>
                                    _confirmDeleteGoal(context, goal),
                              ),
                            ),
                          );
                        }),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildShimmerLoading() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Bone(
            width: double.infinity,
            height: 150,
            borderRadius: BorderRadius.all(Radius.circular(24)),
          ),
          const SizedBox(height: 20),
          Row(
            children: const [
              Expanded(
                child: Bone(
                  height: 40,
                  borderRadius: BorderRadius.all(Radius.circular(16)),
                ),
              ),
              SizedBox(width: 12),
              Expanded(
                child: Bone(
                  height: 40,
                  borderRadius: BorderRadius.all(Radius.circular(16)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 28),
          const Bone(width: 100, height: 20),
          const SizedBox(height: 16),
          const Bone(
            width: double.infinity,
            height: 80,
            borderRadius: BorderRadius.all(Radius.circular(16)),
          ),
        ],
      ).asSkeleton(),
    );
  }

  Category _findCategory(List<Category> list, int id) {
    return list.firstWhere(
      (c) => c.id == id,
      orElse: () => Category(id: id, name: 'Otro', type: 'expense'),
    );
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

      if (date == today) return 'Hoy';
      if (date == yesterday) return 'Ayer';

      final months = [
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

  String _formatTransactionTime(DateTime dt) {
    final hour = dt.hour.toString().padLeft(2, '0');
    final minute = dt.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }



  Future<void> _showTransactionDetailModal(
    BuildContext context,
    Transaction tx,
    Category cat,
  ) {
    return showTransactionDetailModal(context, tx, cat);
  }

  Future<void> _showAddCategoryBottomSheet(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useRootNavigator: true,
      backgroundColor: Colors.transparent,
      builder: (context) => const _AddCategoryBottomSheet(),
    );
  }

  void _showTransactionCelebrationOverlay(
    BuildContext context,
    double amount,
    String type,
  ) {
    late OverlayEntry entry;
    entry = OverlayEntry(
      builder: (context) {
        return NauticalTransactionOverlay(
          amount: amount,
          type: type,
          onFinished: () {
            entry.remove();
          },
        );
      },
    );
    Overlay.of(context).insert(entry);
  }
}

class _BautismoBubble {
  final double angle;
  final double speed;
  final double initialSize;
  double distance = 0.0;
  double opacity = 1.0;
  double size = 0.0;

  _BautismoBubble({
    required this.angle,
    required this.speed,
    required this.initialSize,
  });

  void update(double progress) {
    distance = progress * 65.0 * speed;
    opacity = (1.0 - progress).clamp(0.0, 1.0);
    size = initialSize * (1.0 - progress * 0.3);
  }
}

class _BautismoBubblePainter extends CustomPainter {
  final List<_BautismoBubble> bubbles;
  final Color color;

  _BautismoBubblePainter({required this.bubbles, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    if (bubbles.isEmpty) return;
    final center = Offset(size.width / 2, size.height / 2);

    for (var bubble in bubbles) {
      final paint = Paint()
        ..color = color.withValues(alpha: bubble.opacity * 0.7)
        ..style = PaintingStyle.fill;

      final dx = center.dx + bubble.distance * math.cos(bubble.angle);
      final dy = center.dy + bubble.distance * math.sin(bubble.angle);

      canvas.drawCircle(Offset(dx, dy), bubble.size, paint);

      final highlightPaint = Paint()
        ..color = Colors.white.withValues(alpha: bubble.opacity * 0.5)
        ..style = PaintingStyle.fill;
      canvas.drawCircle(
        Offset(dx - bubble.size * 0.3, dy - bubble.size * 0.3),
        bubble.size * 0.25,
        highlightPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _BautismoBubblePainter oldDelegate) => true;
}

class _AddCategoryBottomSheet extends ConsumerStatefulWidget {
  const _AddCategoryBottomSheet();

  @override
  ConsumerState<_AddCategoryBottomSheet> createState() =>
      _AddCategoryBottomSheetState();
}

class _AddCategoryBottomSheetState
    extends ConsumerState<_AddCategoryBottomSheet>
    with SingleTickerProviderStateMixin {
  final nameController = TextEditingController();
  String type = 'expense';
  Color selectedColor = const Color(0xFF2A6767);
  String selectedIconName = 'mgc_coin_line';
  String iconSearchQuery = '';
  String? nameError;
  bool _showAdvancedColorPicker = false;

  static const List<Color> _curatedColors = [
    Color(0xFF2A6767), // Nautical Teal
    Color(0xFF9C3F59), // Berry Wine
    Color(0xFFD94E34), // Sunset Coral
    Color(0xFFE5B869), // Doubloon Gold
    Color(0xFF3E8E7E), // Marine Mint
    Color(0xFF2D5570), // Ocean Navy
    Color(0xFFC06C84), // Dusk Rose
    Color(0xFF6C5B7B), // Twilight Purple
    Color(0xFF536164), // Slate Fog
    Color(0xFF1F6F54), // Forest Emerald
    Color(0xFFD97706), // Amber Flame
    Color(0xFF4F46E5), // Indigo Deep
  ];

  String? validateName(String? value) {
    if (value == null || value.trim().isEmpty) return 'El nombre es requerido';
    return null;
  }

  late AnimationController _bautismoController;
  final List<_BautismoBubble> _bautismoBubbles = [];
  bool _bautismoActive = false;

  @override
  void initState() {
    super.initState();
    _bautismoController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );

    _bautismoController.addListener(() {
      setState(() {
        for (var bubble in _bautismoBubbles) {
          bubble.update(_bautismoController.value);
        }
      });
    });
  }

  @override
  void dispose() {
    nameController.dispose();
    _bautismoController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final liveState = ref.watch(financeVmProvider).value;
    if (liveState == null) return const SizedBox.shrink();

    final filteredIcons = mingCuteIconsMap.keys
        .where((k) => k.toLowerCase().contains(iconSearchQuery))
        .toList();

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
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: const Color(0xFF2A6767).withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    MingCuteIcons.mgc_tag_line,
                    color: Color(0xFF2A6767),
                    size: 20,
                  ),
                ),
                const SizedBox(width: 10),
                const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Nueva Categoría',
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF2A6767),
                        fontFamily: 'Plus Jakarta Sans',
                      ),
                    ),
                    Text(
                      'Creá una nueva categoría náutica',
                      style: TextStyle(
                        fontSize: 12,
                        color: Color(0xFF536164),
                        fontFamily: 'Plus Jakarta Sans',
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 20),

            // Interactive Category Preview Badge
            Center(
              child: CustomPaint(
                foregroundPainter: _BautismoBubblePainter(
                  bubbles: _bautismoBubbles,
                  color: selectedColor,
                ),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  curve: Curves.easeOutBack,
                  width: 84,
                  height: 84,
                  decoration: BoxDecoration(
                    color: selectedColor.withValues(alpha: 0.14),
                    shape: BoxShape.circle,
                    border: Border.all(color: selectedColor, width: 3.0),
                    boxShadow: [
                      BoxShadow(
                        color: selectedColor.withValues(alpha: 0.25),
                        blurRadius: 16,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Center(
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 250),
                      transitionBuilder:
                          (Widget child, Animation<double> animation) {
                            return ScaleTransition(
                              scale: CurvedAnimation(
                                parent: animation,
                                curve: Curves.easeOutBack,
                              ),
                              child: FadeTransition(
                                opacity: animation,
                                child: child,
                              ),
                            );
                          },
                      child: Icon(
                        mingCuteIconsMap[selectedIconName] ??
                            MingCuteIcons.mgc_tag_line,
                        key: ValueKey<String>(selectedIconName),
                        color: selectedColor,
                        size: 38,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 20),

            // Type Segmented Capsule
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: const Color(0xFFF0E9D3).withValues(alpha: 0.6),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: const Color(0xFFF0E9D3),
                  width: 1.0,
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: GestureDetector(
                      onTap: () => setState(() => type = 'expense'),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        padding: const EdgeInsets.symmetric(vertical: 9),
                        decoration: BoxDecoration(
                          color: type == 'expense'
                              ? const Color(0xFF9C3F59)
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(12),
                          boxShadow: type == 'expense'
                              ? [
                                  BoxShadow(
                                    color: const Color(0xFF9C3F59).withValues(alpha: 0.35),
                                    blurRadius: 8,
                                    offset: const Offset(0, 2),
                                  ),
                                ]
                              : null,
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              MingCuteIcons.mgc_arrow_left_down_line,
                              size: 16,
                              color: type == 'expense'
                                  ? Colors.white
                                  : const Color(0xFF536164),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              'Gasto',
                              style: TextStyle(
                                fontFamily: 'Plus Jakarta Sans',
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                                color: type == 'expense'
                                    ? Colors.white
                                    : const Color(0xFF536164),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: GestureDetector(
                      onTap: () => setState(() => type = 'income'),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        padding: const EdgeInsets.symmetric(vertical: 9),
                        decoration: BoxDecoration(
                          color: type == 'income'
                              ? const Color(0xFF2A6767)
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(12),
                          boxShadow: type == 'income'
                              ? [
                                  BoxShadow(
                                    color: const Color(0xFF2A6767).withValues(alpha: 0.35),
                                    blurRadius: 8,
                                    offset: const Offset(0, 2),
                                  ),
                                ]
                              : null,
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              MingCuteIcons.mgc_arrow_right_up_line,
                              size: 16,
                              color: type == 'income'
                                  ? Colors.white
                                  : const Color(0xFF536164),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              'Ingreso',
                              style: TextStyle(
                                fontFamily: 'Plus Jakarta Sans',
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                                color: type == 'income'
                                    ? Colors.white
                                    : const Color(0xFF536164),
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
            const SizedBox(height: 16),

            // Name Field
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: const Color(0xFFF0E9D3),
                  width: 1.0,
                ),
              ),
              child: TextField(
                controller: nameController,
                placeholder: const Text('Nombre de la Categoría'),
                features: const [
                  InputFeature.leading(
                    Icon(
                      MingCuteIcons.mgc_tag_line,
                      color: Color(0xFF2A6767),
                    ),
                  ),
                ],
              ),
            ),
            if (nameError != null) ...[
              const SizedBox(height: 6),
              Text(
                nameError!,
                style: const TextStyle(
                  color: Colors.redAccent,
                  fontSize: 12,
                  fontFamily: 'Plus Jakarta Sans',
                ),
              ),
            ],
            const SizedBox(height: 18),

            // Curated Palette Selector
            Row(
              children: [
                const Text(
                  'Color de la Categoría',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                    color: Color(0xFF2A6767),
                    fontFamily: 'Plus Jakarta Sans',
                  ),
                ),
                const Spacer(),
                GestureDetector(
                  onTap: () {
                    setState(() {
                      _showAdvancedColorPicker = !_showAdvancedColorPicker;
                    });
                  },
                  child: Text(
                    _showAdvancedColorPicker ? 'Ocultar Paleta' : 'Más Colores',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF2A6767),
                      fontFamily: 'Plus Jakarta Sans',
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 44,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                itemCount: _curatedColors.length,
                separatorBuilder: (context, i) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final color = _curatedColors[index];
                  final isSelected = selectedColor.toARGB32() == color.toARGB32();
                  return GestureDetector(
                    onTap: () => setState(() => selectedColor = color),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: color,
                        shape: BoxShape.circle,
                        border: isSelected
                            ? Border.all(color: Colors.white, width: 3)
                            : Border.all(color: const Color(0xFFF0E9D3), width: 1),
                        boxShadow: isSelected
                            ? [
                                BoxShadow(
                                  color: color.withValues(alpha: 0.5),
                                  blurRadius: 8,
                                  offset: const Offset(0, 2),
                                ),
                              ]
                            : null,
                      ),
                      child: isSelected
                          ? const Icon(
                              MingCuteIcons.mgc_check_line,
                              color: Colors.white,
                              size: 20,
                            )
                          : null,
                    ),
                  );
                },
              ),
            ),
            if (_showAdvancedColorPicker) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFF0E9D3)),
                ),
                child: ColorPicker(
                  color: selectedColor,
                  onColorChanged: (Color color) {
                    setState(() {
                      selectedColor = color;
                    });
                  },
                  width: 32,
                  height: 32,
                  borderRadius: 16,
                  spacing: 8,
                  runSpacing: 8,
                  enableOpacity: false,
                  showColorCode: false,
                  enableShadesSelection: true,
                  enableTonalPalette: true,
                  includeIndex850: true,
                  heading: const Text(
                    'Color Base',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                      color: Colors.black54,
                    ),
                  ),
                  subheading: const Text(
                    'Variaciones de Tono',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                      color: Colors.black54,
                    ),
                  ),
                  tonalSubheading: const Text(
                    'Tonalidades Degradadas',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                      color: Colors.black54,
                    ),
                  ),
                  pickersEnabled: const <ColorPickerType, bool>{
                    ColorPickerType.primary: true,
                    ColorPickerType.accent: false,
                    ColorPickerType.bw: false,
                    ColorPickerType.both: false,
                    ColorPickerType.custom: false,
                    ColorPickerType.wheel: false,
                  },
                ),
              ),
            ],
            const SizedBox(height: 18),

            // Icon Picker Section
            const Text(
              'Icono de la Categoría',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 14,
                color: Color(0xFF2A6767),
                fontFamily: 'Plus Jakarta Sans',
              ),
            ),
            const SizedBox(height: 8),
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: const Color(0xFFF0E9D3),
                  width: 1.0,
                ),
              ),
              child: TextField(
                placeholder: const Text('Buscar Icono'),
                features: const [
                  InputFeature.leading(
                    Icon(
                      MingCuteIcons.mgc_search_line,
                      color: Color(0xFF2A6767),
                    ),
                  ),
                ],
                onChanged: (val) {
                  setState(() {
                    iconSearchQuery = val.toLowerCase();
                  });
                },
              ),
            ),
            const SizedBox(height: 12),
            Container(
              height: 150,
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFF0E9D3)),
              ),
              child: GridView.builder(
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 6,
                  crossAxisSpacing: 8,
                  mainAxisSpacing: 8,
                ),
                itemCount: filteredIcons.length,
                itemBuilder: (context, idx) {
                  final iconKey = filteredIcons[idx];
                  final isSelected = selectedIconName == iconKey;
                  return InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () {
                      setState(() {
                        selectedIconName = iconKey;
                      });
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      curve: Curves.easeOutCubic,
                      decoration: BoxDecoration(
                        color: isSelected ? selectedColor : const Color(0xFFFCFBF7),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: isSelected ? selectedColor : const Color(0xFFF0E9D3),
                          width: 1.0,
                        ),
                        boxShadow: isSelected
                            ? [
                                BoxShadow(
                                  color: selectedColor.withValues(alpha: 0.35),
                                  blurRadius: 6,
                                  offset: const Offset(0, 3),
                                ),
                              ]
                            : null,
                      ),
                      child: AnimatedScale(
                        duration: const Duration(milliseconds: 200),
                        scale: isSelected ? 1.15 : 1.0,
                        child: Icon(
                          mingCuteIconsMap[iconKey],
                          color: isSelected ? Colors.white : const Color(0xFF536164),
                          size: 22,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 24),

            Button.primary(
              onPressed: _bautismoActive
                  ? null
                  : () async {
                      final nameValidationError = validateName(
                        nameController.text,
                      );
                      if (nameValidationError != null) {
                        setState(() => nameError = nameValidationError);
                        return;
                      }
                      setState(() {
                        _bautismoActive = true;
                        _bautismoBubbles.clear();
                        final random = math.Random();
                        for (int i = 0; i < 30; i++) {
                          _bautismoBubbles.add(
                            _BautismoBubble(
                              angle: random.nextDouble() * 2 * math.pi,
                              speed: 0.6 + random.nextDouble() * 0.6,
                              initialSize: 3.0 + random.nextDouble() * 4.5,
                            ),
                          );
                        }
                      });

                      _bautismoController.forward().then((_) async {
                        final errorMessage = await ref
                            .read(financeVmProvider.notifier)
                            .addCategory(
                              name: nameController.text.trim(),
                              type: type,
                              icon: selectedIconName,
                              color: selectedColor.toARGB32(),
                            );
                        if (errorMessage == null) {
                          if (!context.mounted) return;
                          Navigator.pop(context);
                          showToast(
                            context: context,
                            location: ToastLocation.topCenter,
                            showDuration: const Duration(milliseconds: 3000),
                            builder: (context, overlay) => const Alert(
                              title: Text('¡Categoría guardada con éxito!'),
                            ),
                          );
                        } else {
                          if (!context.mounted) return;
                          setState(() {
                            _bautismoActive = false;
                          });
                          showToast(
                            context: context,
                            location: ToastLocation.topCenter,
                            showDuration: const Duration(milliseconds: 3000),
                            builder: (context, overlay) =>
                                Alert.destructive(title: Text(errorMessage)),
                          );
                        }
                      });
                    },
              child: _bautismoActive
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2,
                      ),
                    )
                  : const Text(
                      'Agregar Categoría',
                      style: TextStyle(
                        fontFamily: 'Plus Jakarta Sans',
                        fontWeight: FontWeight.bold,
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class NauticalTransactionOverlay extends StatefulWidget {
  final double amount;
  final String type;
  final VoidCallback onFinished;

  const NauticalTransactionOverlay({
    super.key,
    required this.amount,
    required this.type,
    required this.onFinished,
  });

  @override
  State<NauticalTransactionOverlay> createState() =>
      _NauticalTransactionOverlayState();
}

class _NauticalTransactionOverlayState extends State<NauticalTransactionOverlay>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  final List<OverlayBubbleOrParticle> _particles = [];

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    );

    _controller.addListener(() {
      setState(() {
        for (var p in _particles) {
          p.update(_controller.value);
        }
      });
    });

    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        widget.onFinished();
      }
    });

    final random = math.Random();
    if (widget.type == 'income') {
      for (int i = 0; i < 30; i++) {
        _particles.add(
          OverlayBubbleOrParticle(
            x: 0.5,
            y: 0.5,
            color: Colors.amberAccent,
            size: random.nextDouble() * 5 + 3,
            speedX: (random.nextDouble() - 0.5) * 8,
            speedY: -random.nextDouble() * 9 - 3,
            isBubble: false,
          ),
        );
      }
    } else {
      for (int i = 0; i < 24; i++) {
        _particles.add(
          OverlayBubbleOrParticle(
            x: 0.5,
            y: 0.5,
            color: const Color(0xFF7E2742).withValues(alpha: 0.7),
            size: random.nextDouble() * 5 + 3,
            speedX: (random.nextDouble() - 0.5) * 6,
            speedY: -random.nextDouble() * 7 - 2,
            isBubble: true,
          ),
        );
      }
    }

    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isIncome = widget.type == 'income';
    final amountText =
        '${isIncome ? '+' : '-'} Bs. ${widget.amount.toStringAsFixed(2)}';
    final accentColor = isIncome
        ? const Color(0xFF2E7D32)
        : const Color(0xFF7E2742);
    final bgColor = isIncome
        ? const Color(0xFFE8F5E9)
        : const Color(0xFFFDE8E8);

    return Material(
      color: Colors.transparent,
      child: Stack(
        children: [
          // Semi-transparent backdrop with dismiss on tap
          GestureDetector(
            onTap: widget.onFinished,
            child: Container(color: Colors.black.withValues(alpha: 0.5)),
          ),
          Center(
                child: Container(
                  width: 320,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 24,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFCFBF7),
                    borderRadius: BorderRadius.circular(32),
                    border: Border.all(
                      color: const Color(0xFFF0E9D3),
                      width: 1.5,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: accentColor.withValues(alpha: 0.15),
                        blurRadius: 30,
                        offset: const Offset(0, 12),
                      ),
                      const BoxShadow(
                        color: Colors.black26,
                        blurRadius: 16,
                        offset: Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Animated Pulsing Badge Icon
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: bgColor,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: accentColor.withValues(alpha: 0.3),
                            width: 2,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: accentColor.withValues(alpha: 0.2),
                              blurRadius: 16,
                              spreadRadius: 2,
                            ),
                          ],
                        ),
                        child: Icon(
                          isIncome
                              ? MingCuteIcons.mgc_check_circle_fill
                              : MingCuteIcons.mgc_wallet_4_line,
                          color: accentColor,
                          size: 32,
                        ),
                      ).animate().scale(
                        duration: 500.ms,
                        curve: Curves.elasticOut,
                      ),
                      const SizedBox(height: 14),

                      // Title & Subtitle
                      Text(
                        isIncome
                            ? '¡Ingreso Registrado!'
                            : '¡Gasto Registrado!',
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF111827),
                          fontFamily: 'Plus Jakarta Sans',
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            MingCuteIcons.mgc_sparkles_line,
                            size: 13,
                            color: Colors.grey[600],
                          ),
                          const SizedBox(width: 4),
                          Text(
                            'Bitácora financiera actualizada',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey[600],
                              fontFamily: 'Plus Jakarta Sans',
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      // Integrated Animated Canvas
                      Container(
                        height: 100,
                        width: double.infinity,
                        decoration: BoxDecoration(
                          color: accentColor.withValues(alpha: 0.05),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: const Color(0xFFF0E9D3)),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(20),
                          child: CustomPaint(
                            painter: NauticalOverlayPainter(
                              progress: _controller.value,
                              type: widget.type,
                              particles: _particles,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Amount Pill
                      Container(
                        padding: const EdgeInsets.symmetric(
                          vertical: 12,
                          horizontal: 20,
                        ),
                        decoration: BoxDecoration(
                          color: bgColor,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: accentColor.withValues(alpha: 0.3),
                            width: 1.5,
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              isIncome
                                  ? MingCuteIcons.mgc_coin_line
                                  : MingCuteIcons.mgc_card_pay_line,
                              color: accentColor,
                              size: 20,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              amountText,
                              style: TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.bold,
                                color: accentColor,
                                fontFamily: 'Plus Jakarta Sans',
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),

                      // Action Button
                      SizedBox(
                        width: double.infinity,
                        child: Button.primary(
                          onPressed: widget.onFinished,
                          child: const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(MingCuteIcons.mgc_check_line, size: 18),
                              SizedBox(width: 6),
                              Text(
                                'Entendido',
                                style: TextStyle(
                                  fontSize: 14,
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
                ),
              )
              .animate()
              .scale(
                begin: const Offset(0.85, 0.85),
                duration: 350.ms,
                curve: Curves.easeOutCubic,
              )
              .fadeIn(duration: 250.ms),
        ],
      ),
    );
  }
}

class OverlayBubbleOrParticle {
  double x;
  double y;
  final Color color;
  final double size;
  double speedX;
  double speedY;
  final bool isBubble;
  double opacity = 1.0;

  OverlayBubbleOrParticle({
    required this.x,
    required this.y,
    required this.color,
    required this.size,
    required this.speedX,
    required this.speedY,
    required this.isBubble,
  });

  void update(double progress) {
    if (progress > 0.4) {
      x += speedX * 0.006;
      y += speedY * 0.006;
      if (!isBubble) {
        speedY += 0.25;
      } else {
        speedY -= 0.05;
      }
      opacity = (1.0 - progress).clamp(0.0, 1.0);
    }
  }
}

class NauticalOverlayPainter extends CustomPainter {
  final double progress;
  final String type;
  final List<OverlayBubbleOrParticle> particles;

  NauticalOverlayPainter({
    required this.progress,
    required this.type,
    required this.particles,
  });

  void _drawAnchor(Canvas canvas, Offset position, double scale, double angle) {
    final anchorPaint = Paint()
      ..color = Colors.blueGrey[300]!
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0 * scale;

    final fillPaint = Paint()
      ..color = Colors.blueGrey[300]!
      ..style = PaintingStyle.fill;

    canvas.save();
    canvas.translate(position.dx, position.dy);
    canvas.rotate(angle);
    canvas.scale(scale);

    // Top ring
    canvas.drawCircle(const Offset(0, -14), 4, anchorPaint);

    // Vertical shank
    canvas.drawLine(const Offset(0, -10), const Offset(0, 10), anchorPaint);

    // Stock / Crossbar
    canvas.drawLine(const Offset(-8, -6), const Offset(8, -6), anchorPaint);

    // Curved arm
    final armPath = Path()
      ..moveTo(-12, 4)
      ..quadraticBezierTo(0, 16, 12, 4);
    canvas.drawPath(armPath, anchorPaint);

    // Flukes
    final leftFluke = Path()
      ..moveTo(-12, 4)
      ..lineTo(-15, 1)
      ..lineTo(-10, 7)
      ..close();
    canvas.drawPath(leftFluke, fillPaint);

    final rightFluke = Path()
      ..moveTo(12, 4)
      ..lineTo(15, 1)
      ..lineTo(10, 7)
      ..close();
    canvas.drawPath(rightFluke, fillPaint);

    canvas.restore();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final wavePaint = Paint()
      ..color = const Color(0xFF2A6767).withValues(alpha: 0.85)
      ..style = PaintingStyle.fill;

    final seaPath = Path();
    seaPath.moveTo(0, h * 0.6);
    final wavePhase = progress * 4 * math.pi;
    for (double x = 0; x <= w; x++) {
      final y = h * 0.6 + 6 * math.sin(x * 0.03 + wavePhase);
      seaPath.lineTo(x, y);
    }
    seaPath.lineTo(w, h);
    seaPath.lineTo(0, h);
    seaPath.close();
    canvas.drawPath(seaPath, wavePaint);

    final boatX = w * 0.5;
    final boatY = h * 0.6 + 6 * math.sin(boatX * 0.03 + wavePhase);
    final boatSlope = -6 * 0.03 * math.cos(boatX * 0.03 + wavePhase);
    final boatAngle = math.atan(boatSlope);

    canvas.save();
    canvas.translate(boatX, boatY - 10);
    canvas.rotate(boatAngle);

    final boatPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;
    final sailPaint = Paint()
      ..color = Colors.orangeAccent
      ..style = PaintingStyle.fill;

    final hull = Path()
      ..moveTo(-15, 0)
      ..lineTo(15, 0)
      ..lineTo(10, 8)
      ..lineTo(-10, 8)
      ..close();
    canvas.drawPath(hull, boatPaint);

    final sail = Path()
      ..moveTo(-2, 0)
      ..lineTo(-2, -18)
      ..lineTo(10, -8)
      ..close();
    canvas.drawPath(sail, sailPaint);

    canvas.restore();

    if (type == 'income') {
      final chestProgress = (progress / 0.45).clamp(0.0, 1.0);
      final chestY = h * 0.75 - (h * 0.2) * chestProgress;
      final chestX = w * 0.7;

      final linePaint = Paint()
        ..color = Colors.white54
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5;

      // Draw Fishing Net curved outlines instead of a single line (Propuesta A: Red de Pesca)
      final netPath = Path();
      netPath.moveTo(boatX, boatY - 10);
      netPath.quadraticBezierTo(
        (boatX + chestX) / 2 - 15,
        (boatY + chestY) / 2 - 10,
        chestX,
        chestY - 8,
      );
      netPath.quadraticBezierTo(
        (boatX + chestX) / 2 + 15,
        (boatY + chestY) / 2 + 10,
        chestX,
        chestY - 8,
      );
      canvas.drawPath(
        netPath,
        Paint()
          ..color = Colors.white.withValues(alpha: 0.35)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.0,
      );
      canvas.drawLine(
        Offset(boatX, boatY - 10),
        Offset(chestX, chestY - 8),
        linePaint,
      );

      final chestPaint = Paint()
        ..color = Colors.brown[400]!
        ..style = PaintingStyle.fill;
      final goldPaint = Paint()
        ..color = Colors.amber
        ..style = PaintingStyle.fill;

      if (progress < 0.35) {
        canvas.drawRect(
          Rect.fromCenter(
            center: Offset(chestX, chestY),
            width: 20,
            height: 16,
          ),
          chestPaint,
        );
        canvas.drawRect(
          Rect.fromCenter(center: Offset(chestX, chestY), width: 4, height: 4),
          Paint()..color = Colors.yellow,
        );
      } else {
        canvas.drawRect(
          Rect.fromCenter(
            center: Offset(chestX, chestY + 2),
            width: 22,
            height: 12,
          ),
          chestPaint,
        );

        canvas.save();
        canvas.translate(chestX - 11, chestY - 4);
        canvas.rotate(-math.pi / 4);
        canvas.drawRect(const Rect.fromLTWH(0, -6, 22, 6), chestPaint);
        canvas.restore();

        canvas.drawCircle(Offset(chestX, chestY - 2), 6, goldPaint);

        // Draw extra shiny gold coins popping on deck
        canvas.drawCircle(Offset(chestX - 6, chestY - 1), 3.0, goldPaint);
        canvas.drawCircle(Offset(chestX + 6, chestY - 2), 3.5, goldPaint);
      }

      for (var p in particles) {
        final particlePaint = Paint()
          ..color = p.color.withValues(alpha: p.opacity)
          ..style = PaintingStyle.fill;
        canvas.drawCircle(Offset(p.x * w, p.y * h), p.size, particlePaint);
      }
    } else {
      // Draw falling anchor (Propuesta A: Soltar Lastre)
      final anchorProgress = (progress / 0.85).clamp(0.0, 1.0);
      final anchorX = boatX;
      final anchorY = boatY + 5 + (h - boatY - 35) * anchorProgress;

      // Draw rope connecting boat to anchor
      final ropePaint = Paint()
        ..color = Colors.white60
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2;
      canvas.drawLine(
        Offset(boatX, boatY + 5),
        Offset(anchorX, anchorY - 12),
        ropePaint,
      );

      // Draw anchor
      final double anchorSwing = 0.15 * math.sin(progress * 4 * math.pi);
      _drawAnchor(canvas, Offset(anchorX, anchorY), 0.9, anchorSwing);

      for (var p in particles) {
        final bubblePaint = Paint()
          ..color = p.color.withValues(alpha: p.opacity)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.0;
        canvas.drawCircle(Offset(p.x * w, p.y * h), p.size, bubblePaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant NauticalOverlayPainter oldDelegate) => true;
}

class WaveBalanceCard extends ConsumerStatefulWidget {
  final double total;
  final double cash;
  final double card;
  final double ratio;
  final double stormLimit;
  // Month-over-month deltas; null means previous month had no data
  final double? incomeChange;
  final double? expenseChange;
  // Current month absolutes (used as fallback when prev month is empty)
  final double incomeThisMonth;
  final double expenseThisMonth;
  // Full transaction and category lists for the detail sheet
  final List<Transaction> transactions;
  final List<Category> categories;

  const WaveBalanceCard({
    super.key,
    required this.total,
    required this.cash,
    required this.card,
    required this.ratio,
    required this.stormLimit,
    this.incomeChange,
    this.expenseChange,
    this.incomeThisMonth = 0,
    this.expenseThisMonth = 0,
    this.transactions = const [],
    this.categories = const [],
  });

  @override
  ConsumerState<WaveBalanceCard> createState() => _WaveBalanceCardState();
}

class _WaveBalanceCardState extends ConsumerState<WaveBalanceCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        // Luxury deep obsidian teal physical card palette
        final startColor = Color.lerp(
          const Color(0xFF0F2626),
          const Color(0xFF1E3838),
          widget.ratio,
        )!;
        final endColor = Color.lerp(
          const Color(0xFF163233),
          const Color(0xFF2A5252),
          widget.ratio,
        )!;

        return Container(
          width: double.infinity,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [startColor, const Color(0xFF132A2B), endColor],
              stops: const [0.0, 0.48, 1.0],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: const Color(0xFFF0E9D3).withValues(alpha: 0.35),
              width: 1.2,
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF0F2626).withValues(alpha: 0.38),
                blurRadius: 24,
                offset: const Offset(0, 10),
              ),
              BoxShadow(
                color: const Color(0xFF9C3F59).withValues(alpha: 0.08 * widget.ratio),
                blurRadius: 32,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: Stack(
              children: [
                Positioned.fill(
                  child: CustomPaint(
                    painter: BalanceWavePainter(
                      animationValue: _controller.value,
                      ratio: widget.ratio,
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(22, 18, 22, 18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // ── Row 1: Brand & Contactless / Alert ─────────────────
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 22,
                                height: 22,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  gradient: const LinearGradient(
                                    colors: [
                                      Color(0xFFE5C07B),
                                      Color(0xFFC59B27),
                                    ],
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withValues(alpha: 0.25),
                                      blurRadius: 4,
                                      offset: const Offset(0, 1),
                                    ),
                                  ],
                                ),
                                child: const Center(
                                  child: Icon(
                                    MingCuteIcons.mgc_diamond_2_fill,
                                    size: 12,
                                    color: Color(0xFF1A3838),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              const Text(
                                'SAM PRIVATE WEALTH',
                                style: TextStyle(
                                  color: Color(0xFFF0E9D3),
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 2.2,
                                  fontFamily: 'Plus Jakarta Sans',
                                ),
                              ),
                            ],
                          ),
                          Row(
                            children: [
                              // Contactless symbol
                              _buildContactlessSymbol(),
                              const SizedBox(width: 8),
                              GestureDetector(
                                onTap: () => _showStormLimitDialog(context),
                                child: MouseRegion(
                                  cursor: SystemMouseCursors.click,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.white.withValues(alpha: 0.10),
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(
                                        color: const Color(0xFFF0E9D3).withValues(alpha: 0.28),
                                        width: 0.8,
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const Icon(
                                          MingCuteIcons.mgc_alert_line,
                                          color: Color(0xFFF0E9D3),
                                          size: 11,
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          'Alerta: Bs. ${widget.stormLimit.toStringAsFixed(0)}',
                                          style: const TextStyle(
                                            color: Color(0xFFF0E9D3),
                                            fontSize: 10,
                                            fontWeight: FontWeight.w600,
                                            letterSpacing: 0.3,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),

                      // ── Row 2: Gold EMV Chip & Total Balance ────────────────
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          _buildEmvGoldChip(),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'SALDO DISPONIBLE',
                                  style: TextStyle(
                                    color: Color(0xFFD6C8A5),
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 1.6,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Bs. ${widget.total.clamp(0.0, double.infinity).toStringAsFixed(2)}',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 27,
                                    fontWeight: FontWeight.bold,
                                    fontFamily: 'serif',
                                    letterSpacing: -0.4,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),

                      // ── Row 3: Sub-Balances Pills (Cash & Card) ────────────
                      Row(
                        children: [
                          Expanded(
                            child: _buildLuxuryPill(
                              icon: MingCuteIcons.mgc_coin_line,
                              iconColor: const Color(0xFFB1EEED),
                              iconBg: const Color(0xFF2A6767).withValues(alpha: 0.4),
                              title: 'Efectivo',
                              amount: widget.cash,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _buildLuxuryPill(
                              icon: Icons.credit_card,
                              iconColor: const Color(0xFFFFB1C2),
                              iconBg: const Color(0xFF9C3F59).withValues(alpha: 0.4),
                              title: 'Tarjeta',
                              amount: widget.card,
                            ),
                          ),
                        ],
                      ),

                      // ── Row 4: Month-over-Month Tides Trend Strip ──────────
                      if (widget.incomeThisMonth > 0 || widget.expenseThisMonth > 0) ...[
                        const SizedBox(height: 14),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.22),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: const Color(0xFFF0E9D3).withValues(alpha: 0.15),
                              width: 0.8,
                            ),
                          ),
                          child: Row(
                            children: [
                              if (widget.incomeThisMonth > 0)
                                Expanded(
                                  child: GestureDetector(
                                    onTap: () => _showTideDetailSheet(
                                      context,
                                      isIncome: true,
                                    ),
                                    child: _buildStripBadge(
                                      icon: MingCuteIcons.mgc_trending_up_line,
                                      label: 'Ingresos',
                                      amount: widget.incomeThisMonth,
                                      change: widget.incomeChange,
                                      isGood: true,
                                      iconColor: const Color(0xFF95D1D1),
                                      textColor: const Color(0xFF95D1D1),
                                    ),
                                  ),
                                ),
                              if (widget.incomeThisMonth > 0 &&
                                  widget.expenseThisMonth > 0)
                                Container(
                                  width: 1,
                                  height: 24,
                                  color: Colors.white12,
                                  margin: const EdgeInsets.symmetric(horizontal: 10),
                                ),
                              if (widget.expenseThisMonth > 0)
                                Expanded(
                                  child: GestureDetector(
                                    onTap: () => _showTideDetailSheet(
                                      context,
                                      isIncome: false,
                                    ),
                                    child: _buildStripBadge(
                                      icon: MingCuteIcons.mgc_trending_down_line,
                                      label: 'Gastos',
                                      amount: widget.expenseThisMonth,
                                      change: widget.expenseChange,
                                      isGood: false,
                                      iconColor: const Color(0xFFFF8EAA),
                                      textColor: const Color(0xFFFF8EAA),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildContactlessSymbol() {
    return SizedBox(
      width: 18,
      height: 18,
      child: CustomPaint(
        painter: _ContactlessWavePainter(),
      ),
    );
  }

  Widget _buildEmvGoldChip() {
    return Container(
      width: 36,
      height: 27,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            Color(0xFFF3D59B),
            Color(0xFFD4AF37),
            Color(0xFFAA8220),
            Color(0xFFE5C88A),
          ],
          stops: [0.0, 0.42, 0.75, 1.0],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(5.5),
        border: Border.all(
          color: const Color(0xFF9E7818),
          width: 0.6,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.32),
            blurRadius: 4,
            offset: const Offset(0, 1.5),
          ),
        ],
      ),
      child: Stack(
        children: [
          Center(
            child: Container(
              width: 16,
              height: 13,
              decoration: BoxDecoration(
                border: Border.all(
                  color: const Color(0xFF5E4205).withValues(alpha: 0.45),
                  width: 0.6,
                ),
                borderRadius: BorderRadius.circular(2.5),
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            top: 13,
            child: Container(
              height: 0.7,
              color: const Color(0xFF5E4205).withValues(alpha: 0.45),
            ),
          ),
          Positioned(
            top: 0,
            bottom: 0,
            left: 17.5,
            child: Container(
              width: 0.7,
              color: const Color(0xFF5E4205).withValues(alpha: 0.45),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLuxuryPill({
    required IconData icon,
    required Color iconColor,
    required Color iconBg,
    required String title,
    required double amount,
  }) {
    final displayAmount = amount.clamp(0.0, double.infinity);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: const Color(0xFFF0E9D3).withValues(alpha: 0.20),
          width: 0.8,
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(5),
            decoration: BoxDecoration(
              color: iconBg,
              shape: BoxShape.circle,
            ),
            child: Icon(
              icon,
              color: iconColor,
              size: 13,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: Color(0xFFD6C8A5),
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  'Bs. ${displayAmount.toStringAsFixed(2)}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    fontFamily: 'Plus Jakarta Sans',
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStripBadge({
    required IconData icon,
    required String label,
    required double amount,
    required double? change,
    required bool isGood,
    required Color iconColor,
    required Color textColor,
  }) {
    final isNew = change == null;
    final changeText = isNew
        ? 'Primer mes'
        : '${change >= 0 ? '+' : ''}${change.toStringAsFixed(1)}% vs ant.';

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Icon(icon, color: iconColor, size: 14),
        const SizedBox(width: 6),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: TextStyle(
                  color: textColor,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.8,
                ),
              ),
              const SizedBox(height: 1),
              Row(
                children: [
                  Text(
                    'Bs. ${amount.toStringAsFixed(0)}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(width: 5),
                  Text(
                    changeText,
                    style: TextStyle(
                      color: textColor.withAlpha(180),
                      fontSize: 10,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }



  Future<void> _showTideDetailSheet(
    BuildContext context, {
    required bool isIncome,
  }) {
    final now = DateTime.now();
    final firstDayThisMonth = DateTime(now.year, now.month, 1);
    final firstDayPrevMonth = DateTime(now.year, now.month - 1, 1);
    final type = isIncome ? 'income' : 'expense';

    final prevMonthAmount = widget.transactions
        .where(
          (t) =>
              t.type == type &&
              t.timestamp.isAfter(
                firstDayPrevMonth.subtract(const Duration(seconds: 1)),
              ) &&
              t.timestamp.isBefore(firstDayThisMonth),
        )
        .fold(0.0, (sum, t) => sum + t.amount);

    const monthNames = [
      'Enero',
      'Febrero',
      'Marzo',
      'Abril',
      'Mayo',
      'Junio',
      'Julio',
      'Agosto',
      'Septiembre',
      'Octubre',
      'Noviembre',
      'Diciembre',
    ];
    final monthLabel = '${monthNames[now.month - 1]} ${now.year}';

    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useRootNavigator: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _TideDetailSheet(
        isIncome: isIncome,
        thisMonth: isIncome ? widget.incomeThisMonth : widget.expenseThisMonth,
        prevMonth: prevMonthAmount,
        change: isIncome ? widget.incomeChange : widget.expenseChange,
        transactions: widget.transactions,
        categories: widget.categories,
        monthLabel: monthLabel,
      ),
    );
  }

  void _showStormLimitDialog(BuildContext context) {
    final controller = TextEditingController(
      text: widget.stormLimit.toStringAsFixed(0),
    );
    String? limitError;

    String? validateLimit(String? value) {
      if (value == null || value.trim().isEmpty) return 'El monto es requerido';
      final val = double.tryParse(value);
      if (val == null || val < 0) return 'Debe ser un número válido >= 0';
      return null;
    }

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useRootNavigator: true,
      backgroundColor: Colors.transparent,
      builder: (dialogContext) {
        return Consumer(
          builder: (context, ref, child) {
            return StatefulBuilder(
              builder: (context, setModalState) {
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

                        // Nautical Storm Gauge / Helm Icon Emblem
                        Center(
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              Container(
                                width: 80,
                                height: 80,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: const Color(0xFF2A6767).withValues(alpha: 0.25),
                                    width: 2,
                                  ),
                                ),
                              ),
                              Container(
                                width: 64,
                                height: 64,
                                decoration: BoxDecoration(
                                  color: const Color(0xFF2A6767).withValues(alpha: 0.12),
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: const Color(0xFF2A6767).withValues(alpha: 0.35),
                                    width: 1.5,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: const Color(0xFF2A6767).withValues(alpha: 0.15),
                                      blurRadius: 12,
                                      offset: const Offset(0, 4),
                                    ),
                                  ],
                                ),
                                child: const Icon(
                                  MingCuteIcons.mgc_steering_wheel_line,
                                  color: Color(0xFF2A6767),
                                  size: 30,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),

                        // Editorial Title
                        const Text(
                          'Límite de la Tormenta',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontFamily: 'Plus Jakarta Sans',
                            fontWeight: FontWeight.bold,
                            fontSize: 20,
                            color: Color(0xFF2A6767),
                          ),
                        ),
                        const SizedBox(height: 6),

                        // Editorial Subtitle
                        const Text(
                          'Definí tu reserva de seguridad en aguas turbulentas.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 13,
                            color: Color(0xFF536164),
                            fontFamily: 'Plus Jakarta Sans',
                          ),
                        ),
                        const SizedBox(height: 18),

                        // Nautical Info Card
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: const Color(0xFFF0E9D3)),
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0xFF536164).withValues(alpha: 0.04),
                                blurRadius: 8,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: const Row(
                            children: [
                              Icon(
                                MingCuteIcons.mgc_ship_line,
                                color: Color(0xFF2A6767),
                                size: 22,
                              ),
                              SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  'Si tu saldo total cae por debajo de este monto de alerta, el barco entrará en modo de tormenta.',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Color(0xFF1E293B),
                                    fontFamily: 'Plus Jakarta Sans',
                                    height: 1.35,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 18),

                        // Input field
                        Container(
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: const Color(0xFFF0E9D3),
                              width: 1.0,
                            ),
                          ),
                          child: TextField(
                            controller: controller,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            placeholder: const Text('Monto de Alerta (Bs.)'),
                            features: const [
                              InputFeature.leading(
                                Icon(
                                  MingCuteIcons.mgc_coin_line,
                                  color: Color(0xFF2A6767),
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (limitError != null) ...[
                          const SizedBox(height: 6),
                          Text(
                            limitError!,
                            style: const TextStyle(
                              color: Colors.redAccent,
                              fontSize: 12,
                              fontFamily: 'Plus Jakarta Sans',
                            ),
                          ),
                        ],
                        const SizedBox(height: 24),

                        Row(
                          children: [
                            Expanded(
                              child: Button.ghost(
                                onPressed: () => Navigator.pop(dialogContext),
                                child: const Text('Cancelar'),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Button.primary(
                                onPressed: () async {
                                  final validationError = validateLimit(controller.text);
                                  if (validationError != null) {
                                    setModalState(() => limitError = validationError);
                                    return;
                                  }
                                  final limit = double.parse(controller.text);
                                  final errorMessage = await ref
                                      .read(financeVmProvider.notifier)
                                      .updateStormLimit(limit);
                                  if (errorMessage == null && dialogContext.mounted) {
                                    Navigator.pop(dialogContext);
                                    showToast(
                                      context: dialogContext,
                                      location: ToastLocation.topCenter,
                                      showDuration: const Duration(milliseconds: 3000),
                                      builder: (context, overlay) => const Alert(
                                        title: Text('Límite de alerta actualizado'),
                                      ),
                                    );
                                  } else if (dialogContext.mounted) {
                                    showToast(
                                      context: dialogContext,
                                      location: ToastLocation.topCenter,
                                      showDuration: const Duration(milliseconds: 3000),
                                      builder: (context, overlay) => Alert.destructive(
                                        title: Text(
                                          errorMessage ?? 'Error al actualizar el límite',
                                        ),
                                      ),
                                    );
                                  }
                                },
                                child: const Text(
                                  'Guardar Límite',
                                  style: TextStyle(
                                    fontFamily: 'Plus Jakarta Sans',
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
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
      },
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// _TideChipWidget — animated trend chip with pulse icon and entrance animation
// ─────────────────────────────────────────────────────────────────────────────
class _TideChipWidget extends StatefulWidget {
  final String label;
  final double? change;
  final bool positiveIsGood;
  final double absoluteAmount;
  final bool isIncome;
  final VoidCallback onTap;

  const _TideChipWidget({
    required this.label,
    required this.change,
    required this.positiveIsGood,
    required this.absoluteAmount,
    required this.isIncome,
    required this.onTap,
  });

  @override
  State<_TideChipWidget> createState() => _TideChipWidgetState();
}

class _TideChipWidgetState extends State<_TideChipWidget>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulseController;
  late Animation<double> _pulseAnim;
  double _scale = 0.85;
  double _opacity = 0.0;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);
    _pulseAnim = Tween<double>(begin: 1.0, end: 1.12).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        setState(() {
          _scale = 1.0;
          _opacity = 1.0;
        });
      }
    });
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isNew = widget.change == null;
    final isUp = !isNew && widget.change! >= 0;
    final isGood = isNew ? true : (widget.positiveIsGood ? isUp : !isUp);
    // Soft Tock palette: tertiary (#2A6767 teal) for good, primary (#9C3F59 pink) for bad
    const tealColor = Color(0xFF2A6767);
    const pinkColor = Color(0xFF9C3F59);
    final chipColor = isGood
        ? tealColor.withAlpha(56)
        : pinkColor.withAlpha(56);
    final textColor = isGood
        ? const Color(0xFFB1EEED)
        : const Color(0xFFFF8EAA);
    final borderColor = isGood
        ? tealColor.withAlpha(120)
        : pinkColor.withAlpha(120);
    final arrowIcon = isNew
        ? MingCuteIcons.mgc_star_line
        : (isUp
              ? MingCuteIcons.mgc_trending_up_line
              : MingCuteIcons.mgc_trending_down_line);

    final subtitleText = widget.change != null
        ? '${widget.change! >= 0 ? '+' : ''}${widget.change!.toStringAsFixed(1)}% vs mes ant.'
        : 'Primer mes · Bs. ${widget.absoluteAmount.toStringAsFixed(0)}';

    return GestureDetector(
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _scale,
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeOut,
        child: AnimatedOpacity(
          opacity: _opacity,
          duration: const Duration(milliseconds: 400),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
            decoration: BoxDecoration(
              color: chipColor,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: borderColor, width: 0.8),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ScaleTransition(
                      scale: _pulseAnim,
                      child: Icon(arrowIcon, color: textColor, size: 11),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      widget.label,
                      style: TextStyle(
                        color: textColor,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.3,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  subtitleText,
                  style: TextStyle(
                    color: textColor.withAlpha(178),
                    fontSize: 9,
                    fontWeight: FontWeight.w500,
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

// ─────────────────────────────────────────────────────────────────────────────
// _TideDetailSheet — premium nautical bottom-sheet with bar chart + categories
// ─────────────────────────────────────────────────────────────────────────────
class _TideDetailSheet extends StatefulWidget {
  final bool isIncome;
  final double thisMonth;
  final double prevMonth;
  final double? change;
  final List<Transaction> transactions;
  final List<Category> categories;
  final String monthLabel;

  const _TideDetailSheet({
    required this.isIncome,
    required this.thisMonth,
    required this.prevMonth,
    required this.change,
    required this.transactions,
    required this.categories,
    required this.monthLabel,
  });

  @override
  State<_TideDetailSheet> createState() => _TideDetailSheetState();
}

class _TideDetailSheetState extends State<_TideDetailSheet>
    with TickerProviderStateMixin {
  late TabController _tabController;
  late AnimationController _animController;
  late Animation<double> _fadeAnim;
  int _selectedTab = 0; // 0 = 3 months, 1 = 6 months

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
    _fadeAnim = CurvedAnimation(parent: _animController, curve: Curves.easeOut);
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _animController.forward(),
    );
    _tabController.addListener(() {
      if (!_tabController.indexIsChanging) return;
      setState(() => _selectedTab = _tabController.index);
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    _animController.dispose();
    super.dispose();
  }

  // Returns Map<String monthKey, double total> for last N months
  Map<String, double> _getMonthlyTotals(int months) {
    final now = DateTime.now();
    final type = widget.isIncome ? 'income' : 'expense';
    final result = <String, double>{};
    for (int i = months - 1; i >= 0; i--) {
      final dt = DateTime(now.year, now.month - i, 1);
      final key = _monthName(dt.month);
      result[key] = widget.transactions
          .where(
            (t) =>
                t.type == type &&
                t.timestamp.year == dt.year &&
                t.timestamp.month == dt.month,
          )
          .fold(0.0, (s, t) => s + t.amount);
    }
    return result;
  }

  // Returns top 5 categories by amount this month
  List<MapEntry<String, double>> _getTopCategories() {
    final now = DateTime.now();
    final type = widget.isIncome ? 'income' : 'expense';
    final map = <int, double>{};
    for (final t in widget.transactions) {
      if (t.type == type &&
          t.timestamp.year == now.year &&
          t.timestamp.month == now.month) {
        map[t.categoryId] = (map[t.categoryId] ?? 0) + t.amount;
      }
    }
    final sorted = map.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return sorted.take(5).map((e) {
      final cat = widget.categories.where((c) => c.id == e.key).firstOrNull;
      return MapEntry(cat?.name ?? 'Otros', e.value);
    }).toList();
  }

  static String _monthName(int month) {
    const names = [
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
    return names[month - 1];
  }

  @override
  Widget build(BuildContext context) {
    const accentColor = Color(0xFF2A6767); // tertiary teal
    const pinkColor = Color(0xFF9C3F59); // primary pink
    // On-dark readable tones from Soft Tock palette
    final headerColor = widget.isIncome
        ? const Color(0xFF95D1D1) // tertiary-fixed-dim
        : const Color(0xFFFF8EAA); // primary-container
    final barGradient = widget.isIncome
        ? const LinearGradient(
            colors: [Color(0xFF2A6767), Color(0xFF95D1D1)],
            begin: Alignment.bottomCenter,
            end: Alignment.topCenter,
          )
        : const LinearGradient(
            colors: [Color(0xFF9C3F59), Color(0xFFFF8EAA)],
            begin: Alignment.bottomCenter,
            end: Alignment.topCenter,
          );

    final diff = widget.thisMonth - widget.prevMonth;
    final diffPct = widget.prevMonth > 0
        ? ((diff / widget.prevMonth) * 100).toStringAsFixed(1)
        : null;
    // income: up=teal good, down=pink bad — expense: down=teal good, up=pink bad
    final diffColor = widget.isIncome
        ? (diff >= 0 ? const Color(0xFF95D1D1) : const Color(0xFFFF8EAA))
        : (diff <= 0 ? const Color(0xFF95D1D1) : const Color(0xFFFF8EAA));

    return Container(
      height: MediaQuery.of(context).size.height * 0.7,
      decoration: const BoxDecoration(
        color: Color(0xFF1A252B),
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: FadeTransition(
        opacity: _fadeAnim,
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            // Handle bar
            Center(
              child: Container(
                margin: const EdgeInsets.only(top: 12, bottom: 8),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white30,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),

            // Header row
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
              child: Row(
                children: [
                  Icon(
                    widget.isIncome
                        ? MingCuteIcons.mgc_trending_up_line
                        : MingCuteIcons.mgc_trending_down_line,
                    color: headerColor,
                    size: 28,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.isIncome ? 'Ingresos' : 'Gastos',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            fontFamily: 'Plus Jakarta Sans',
                          ),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    widget.monthLabel,
                    style: const TextStyle(color: Colors.white54, fontSize: 12),
                  ),
                ],
              ),
            ),

            const Divider(color: Colors.white12),

            // Summary cards row
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              child: AnimatedBuilder(
                animation: _animController,
                builder: (context, _) {
                  Widget summaryCard({
                    required String label,
                    required String value,
                    required Color valueColor,
                    required double startInterval,
                  }) {
                    final t =
                        (_animController.value - startInterval).clamp(
                          0.0,
                          1.0,
                        ) /
                        (1.0 - startInterval).clamp(0.01, 1.0);
                    return Expanded(
                      child: Opacity(
                        opacity: t.clamp(0.0, 1.0),
                        child: Transform.translate(
                          offset: Offset(0, 12 * (1 - t)),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withAlpha(13),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  label,
                                  style: const TextStyle(
                                    color: Colors.white54,
                                    fontSize: 10,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  value,
                                  style: TextStyle(
                                    color: valueColor,
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  }

                  final diffStr = diff >= 0
                      ? '+Bs. ${diff.toStringAsFixed(0)}${diffPct != null ? ' (+$diffPct%)' : ''}'
                      : '-Bs. ${diff.abs().toStringAsFixed(0)}${diffPct != null ? ' (-$diffPct%)' : ''}';

                  return Row(
                    children: [
                      summaryCard(
                        label: 'Este mes',
                        value: 'Bs. ${widget.thisMonth.toStringAsFixed(0)}',
                        valueColor: Colors.white,
                        startInterval: 0.0,
                      ),
                      const SizedBox(width: 8),
                      summaryCard(
                        label: 'Mes anterior',
                        value: 'Bs. ${widget.prevMonth.toStringAsFixed(0)}',
                        valueColor: Colors.white70,
                        startInterval: 0.15,
                      ),
                      const SizedBox(width: 8),
                      summaryCard(
                        label: 'Diferencia',
                        value: diffStr,
                        valueColor: diffColor,
                        startInterval: 0.30,
                      ),
                    ],
                  );
                },
              ),
            ),

            const SizedBox(height: 20),

            // Custom tab row
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Row(
                children: [
                  _buildTabPill('3 meses', 0, accentColor),
                  const SizedBox(width: 8),
                  _buildTabPill('6 meses', 1, accentColor),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // Bar chart
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: AnimatedBuilder(
                animation: _animController,
                builder: (context, _) {
                  final monthCount = _selectedTab == 0 ? 3 : 6;
                  final totals = _getMonthlyTotals(monthCount);
                  final maxVal = totals.values.fold(
                    0.0,
                    (prev, v) => v > prev ? v : prev,
                  );
                  const maxBarHeight = 110.0;

                  return SizedBox(
                    height: maxBarHeight + 24,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: totals.entries.map((entry) {
                        final ratio = maxVal > 0 ? entry.value / maxVal : 0.0;
                        final barH =
                            maxBarHeight * ratio * _animController.value;
                        return Expanded(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              Container(
                                height: barH.clamp(2.0, maxBarHeight),
                                margin: const EdgeInsets.symmetric(
                                  horizontal: 4,
                                ),
                                decoration: BoxDecoration(
                                  gradient: barGradient,
                                  borderRadius: const BorderRadius.only(
                                    topLeft: Radius.circular(6),
                                    topRight: Radius.circular(6),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                entry.key,
                                style: const TextStyle(
                                  color: Colors.white54,
                                  fontSize: 10,
                                ),
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                    ),
                  );
                },
              ),
            ),

            const SizedBox(height: 24),

            // Top categories header
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 24),
              child: Text(
                'Top categorías',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 1.2,
                ),
              ),
            ),

            const SizedBox(height: 12),

            // Top categories list
            ..._buildTopCategoriesList(
              widget.isIncome ? accentColor : pinkColor,
            ),

            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  Widget _buildTabPill(String label, int index, Color activeColor) {
    final isSelected = _selectedTab == index;
    return GestureDetector(
      onTap: () => setState(() => _selectedTab = index),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? activeColor : Colors.white.withAlpha(20),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? Colors.white : Colors.white54,
            fontSize: 12,
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
          ),
        ),
      ),
    );
  }

  List<Widget> _buildTopCategoriesList(Color barColor) {
    final cats = _getTopCategories();
    if (cats.isEmpty) {
      return [
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 24),
          child: Text(
            'Sin movimientos este mes',
            style: TextStyle(color: Colors.white38, fontSize: 13),
          ),
        ),
      ];
    }
    final maxAmt = cats.first.value;
    return cats.map((entry) {
      final ratio = maxAmt > 0 ? entry.value / maxAmt : 0.0;
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  entry.key,
                  style: const TextStyle(color: Colors.white, fontSize: 13),
                ),
                Text(
                  'Bs. ${entry.value.toStringAsFixed(0)}',
                  style: const TextStyle(color: Colors.white70, fontSize: 12),
                ),
              ],
            ),
            const SizedBox(height: 4),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: ratio,
                backgroundColor: Colors.white.withAlpha(25),
                valueColor: AlwaysStoppedAnimation<Color>(barColor),
                minHeight: 5,
              ),
            ),
            const SizedBox(height: 12),
          ],
        ),
      );
    }).toList();
  }
}

class _ContactlessWavePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFFF0E9D3).withValues(alpha: 0.85)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.3
      ..strokeCap = StrokeCap.round;

    final center = Offset(size.width * 0.1, size.height * 0.5);
    final radii = [5.0, 9.0, 13.0, 17.0];
    const sweepAngle = math.pi / 2.8;
    const startAngle = -sweepAngle / 2;

    for (final r in radii) {
      final rect = Rect.fromCircle(center: center, radius: r);
      canvas.drawArc(rect, startAngle, sweepAngle, false, paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class BalanceWavePainter extends CustomPainter {
  final double animationValue;
  final double ratio; // financial health ratio [0.0, 1.0]

  BalanceWavePainter({required this.animationValue, required this.ratio});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // ── 1. Luxury Guilloche / Metallic Micro-Geometry ─────────────────────────
    final guillochePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.6
      ..color = const Color(0xFFF0E9D3).withValues(alpha: 0.05)
      ..isAntiAlias = true;

    // Top-right expanding fine concentric circles
    final trCenter = Offset(w * 0.95, -h * 0.2);
    for (double r = 40; r < w * 1.2; r += 16) {
      canvas.drawCircle(trCenter, r, guillochePaint);
    }

    // Bottom-left expanding fine concentric circles
    final blCenter = Offset(w * 0.05, h * 1.3);
    for (double r = 30; r < w * 0.9; r += 18) {
      canvas.drawCircle(blCenter, r, guillochePaint);
    }

    // Light reflection sheen streak across the card surface
    final sheenX = (animationValue * w * 1.6) - (w * 0.3);
    final sheenPaint = Paint()
      ..shader = ui.Gradient.linear(
        Offset(sheenX, 0),
        Offset(sheenX + 60, h),
        [
          Colors.white.withValues(alpha: 0.0),
          Colors.white.withValues(alpha: 0.035),
          Colors.white.withValues(alpha: 0.0),
        ],
        [0.0, 0.5, 1.0],
      )
      ..style = PaintingStyle.fill;
    canvas.drawRect(Rect.fromLTWH(0, 0, w, h), sheenPaint);

    // ── 2. Atmospheric Dynamic Waves ─────────────────────────────────────────
    final speedFactor = (1.0 + (1.0 - ratio) * 2.0).roundToDouble();
    final theta1 = animationValue * 2 * math.pi * speedFactor;
    final theta2 = -animationValue * 2 * math.pi * speedFactor + math.pi;

    final yBase = h * 0.68;
    final backAmp = 4.0 + (1.0 - ratio) * 6.0;
    final frontAmp = 5.0 + (1.0 - ratio) * 7.0;

    final wavePath1 = Path();
    final wavePath2 = Path();

    wavePath1.moveTo(0, h);
    wavePath2.moveTo(0, h);

    const backCycles = 1.2;
    const frontCycles = 0.9;
    final k1 = backCycles * 2 * math.pi / w;
    final k2 = frontCycles * 2 * math.pi / w;

    for (double x = 0; x <= w; x += 1.0) {
      final y = yBase + backAmp * math.sin(x * k1 + theta1);
      if (x == 0) {
        wavePath1.moveTo(0, y);
      } else {
        wavePath1.lineTo(x, y);
      }
    }
    wavePath1.lineTo(w, h);
    wavePath1.close();

    for (double x = 0; x <= w; x += 1.0) {
      final y = yBase + 4 + frontAmp * math.sin(x * k2 + theta2);
      if (x == 0) {
        wavePath2.moveTo(0, y);
      } else {
        wavePath2.lineTo(x, y);
      }
    }
    wavePath2.lineTo(w, h);
    wavePath2.close();

    final paint1 = Paint()
      ..color = const Color(0xFFF0E9D3).withValues(alpha: 0.04)
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;

    final paint2 = Paint()
      ..color = const Color(0xFFF0E9D3).withValues(alpha: 0.07)
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;

    canvas.drawPath(wavePath1, paint1);
    canvas.drawPath(wavePath2, paint2);

    // --- Draw Safe Harbor Lighthouse (Puerto/Faro) ---
    // Island Base (Solid color to block the waves behind it)
    // Smooth ratio transition using ease-in-out curve
    final smoothRatio = Curves.easeInOut.transform(ratio.clamp(0.0, 1.0));
    final islandColor = Color.lerp(
      const Color(0xFF35444D), // Solid stormy island gray
      const Color(0xFFD45E7A), // Solid healthy island pink
      smoothRatio,
    )!;

    final islandPath = Path()
      ..moveTo(w * 0.78, h)
      ..quadraticBezierTo(w * 0.84, yBase + 12, w * 0.89, yBase - 6)
      ..quadraticBezierTo(w * 0.93, yBase - 8, w * 0.97, yBase + 2)
      ..quadraticBezierTo(w + 8, yBase + 10, w + 8, h)
      ..close();
    final islandPaint = Paint()
      ..color = islandColor
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;
    canvas.drawPath(islandPath, islandPaint);

    // Island Top Outline (Shore Highlight)
    final shoreHighlightPath = Path()
      ..moveTo(w * 0.78, h)
      ..quadraticBezierTo(w * 0.84, yBase + 12, w * 0.89, yBase - 6)
      ..quadraticBezierTo(w * 0.93, yBase - 8, w * 0.97, yBase + 2)
      ..quadraticBezierTo(w + 8, yBase + 10, w + 8, h);
    canvas.drawPath(
      shoreHighlightPath,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.3)
        ..strokeWidth = 1.5
        ..style = PaintingStyle.stroke
        ..isAntiAlias = true,
    );

    // Lighthouse Tower
    final towerPath = Path()
      ..moveTo(w * 0.93 - 7, yBase - 5)
      ..lineTo(w * 0.93 + 7, yBase - 5)
      ..lineTo(w * 0.93 + 4, yBase - 38)
      ..lineTo(w * 0.93 - 4, yBase - 38)
      ..close();
    final towerPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.85)
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;
    canvas.drawPath(towerPath, towerPaint);

    // Balcony Railing
    canvas.drawLine(
      Offset(w * 0.93 - 7, yBase - 38),
      Offset(w * 0.93 + 7, yBase - 38),
      Paint()
        ..color = Colors.white
        ..strokeWidth = 1.2
        ..style = PaintingStyle.stroke
        ..isAntiAlias = true,
    );

    // Glow behind the lighthouse
    final lighthouseGlow = Paint()
      ..color = Colors.white.withValues(alpha: 0.06 + 0.12 * smoothRatio)
      ..maskFilter = ui.MaskFilter.blur(BlurStyle.normal, 12.0)
      ..isAntiAlias = true;
    canvas.drawCircle(Offset(w * 0.93, yBase - 40), 22, lighthouseGlow);

    // Light Room (Linterna) — with gentle pulse
    final lightPulse = 0.85 + 0.15 * math.sin(animationValue * 4 * math.pi);
    final lightRoom = Rect.fromLTWH(w * 0.93 - 3, yBase - 45, 6, 7);
    canvas.drawRect(
      lightRoom,
      Paint()
        ..color = Colors.white.withValues(alpha: lightPulse * smoothRatio)
        ..style = PaintingStyle.fill
        ..isAntiAlias = true,
    );

    // Dome (Cúpula)
    final domePath = Path()
      ..moveTo(w * 0.93 - 4, yBase - 45)
      ..lineTo(w * 0.93 + 4, yBase - 45)
      ..lineTo(w * 0.93, yBase - 50)
      ..close();
    final domePaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.95)
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;
    canvas.drawPath(domePath, domePaint);

    // Rotating Light Beam (Haz de luz animado) — smooth atmospheric cone
    final double beamCurve = (1 - math.cos(animationValue * 2 * math.pi)) * 0.5;
    final double beamSwing = 10.0 * math.sin(beamCurve * math.pi);
    final double beamEndX = -w * 0.1;
    final double beamEndYTop = yBase - 80 + beamSwing;
    final double beamEndYBottom = yBase + 15 + beamSwing;

    final beamPath = Path()
      ..moveTo(w * 0.93, yBase - 42)
      ..lineTo(beamEndX, beamEndYTop)
      ..lineTo(beamEndX, beamEndYBottom)
      ..close();

    final beamPaint = Paint()
      ..shader = ui.Gradient.linear(
        Offset(w * 0.93, yBase - 42),
        Offset(w * 0.1, yBase - 35 + beamSwing),
        [
          Colors.white.withValues(alpha: 0.04 + 0.14 * smoothRatio),
          Colors.white.withValues(alpha: 0.01 * smoothRatio),
          Colors.white.withValues(alpha: 0.0),
        ],
        [0.0, 0.65, 1.0],
      )
      ..maskFilter = const ui.MaskFilter.blur(BlurStyle.normal, 5.0)
      ..style = PaintingStyle.fill;
    canvas.drawPath(beamPath, beamPaint);
    // --------------------------------------------------

    // Calculate boat position: center moves horizontally with the ratio
    // Low ratio (poor finances) = boat on left side (storm zone)
    // High ratio (good finances) = boat on right side (harbor zone)
    final double targetX = w * (0.18 + 0.60 * ratio);

    // Add continuous sailing horizontal movement (gentle patrol)
    final double horizontalCruise =
        15.0 * math.sin(animationValue * 2 * math.pi);
    final boatX = targetX + horizontalCruise;

    final boatY = yBase + 4 + frontAmp * math.sin(boatX * k2 + theta2);

    // Calculate wave slope for rotation
    final slope = frontAmp * k2 * math.cos(boatX * k2 + theta2);
    double boatAngle = math.atan(slope);

    // If stormy (low ratio), add high frequency jitter/roll (violent wobbling)
    if (ratio < 0.35) {
      final stormSeverity = (0.35 - ratio) / 0.35;
      final rollJitter =
          stormSeverity * 0.12 * math.sin(animationValue * 18 * math.pi);
      boatAngle += rollJitter;
    }

    // Draw the boat
    canvas.save();
    canvas.translate(boatX, boatY);
    canvas.rotate(boatAngle);

    // Draw Hull (Casco)
    final hull = Path()
      ..moveTo(-14, -3)
      ..lineTo(14, -3)
      ..lineTo(9, 2)
      ..lineTo(-9, 2)
      ..close();
    final hullPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.9)
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;
    canvas.drawPath(hull, hullPaint);

    // Draw Mast (Mástil)
    final mastPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.9)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..isAntiAlias = true;
    canvas.drawLine(const Offset(0, -3), const Offset(0, -18), mastPaint);

    // Draw Main Sail (Vela mayor - derecha)
    final mainSail = Path()
      ..moveTo(1, -5)
      ..lineTo(1, -16)
      ..lineTo(9, -5)
      ..close();
    final mainSailPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.9)
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;
    canvas.drawPath(mainSail, mainSailPaint);

    // Draw Jib Sail (Foque - izquierda)
    final jibSail = Path()
      ..moveTo(-1, -5)
      ..lineTo(-1, -13)
      ..lineTo(-7, -5)
      ..close();
    final jibSailPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.9)
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;
    canvas.drawPath(jibSail, jibSailPaint);

    canvas.restore();

    // Draw Rain overlay in storm zone (low ratio)
    if (ratio < 0.45) {
      final rainSeverity = (0.45 - ratio) / 0.45;

      // Draw 30 natural rain lines with varied lengths, opacities, and speeds
      for (int i = 0; i < 30; i++) {
        // Individual speed multipliers (must be integers for seamless wrap on any width/height)
        final int multiplierY =
            2 + (i % 2); // 2x or 3x screen heights per cycle
        final int multiplierX =
            -1 - (i % 2); // -1x or -2x screen widths per cycle

        // Initial offsets
        final double startX = (i * 17.3) % w;
        final double startY = (i * 29.7) % h;

        // Continuous positions wrapping seamlessly on any canvas dimension
        final double rx = startX + animationValue * multiplierX * w;
        final double ry = (startY + animationValue * multiplierY * h) % h;

        // Organic variations
        final double length = 6.0 + (i % 4) * 4.0; // Lengths between 6 and 18
        final double stroke =
            0.8 + (i % 3) * 0.4; // Thickness between 0.8 and 1.6
        final double opacity = (0.12 + (i % 4) * 0.06) * rainSeverity;

        final rainPaint = Paint()
          ..color = Colors.white.withValues(alpha: opacity.clamp(0.0, 1.0))
          ..strokeWidth = stroke
          ..style = PaintingStyle.stroke
          ..isAntiAlias = true;

        // Calculate dynamic line angle pointing exactly in the direction of velocity vector
        final double vx = multiplierX * w;
        final double vy = multiplierY * h;
        final double speedLen = math.sqrt(vx * vx + vy * vy);
        final double dx = (vx / speedLen) * length;
        final double dy = (vy / speedLen) * length;

        canvas.drawLine(Offset(rx, ry), Offset(rx + dx, ry + dy), rainPaint);
      }
    }

    // Draw Lightning flashes in catastrophic storm (low ratio)
    if (ratio < 0.25) {
      // Occasional triggers based on sine wave values
      final double flashTrigger = math.sin(animationValue * 5 * math.pi);
      if (flashTrigger > 0.95) {
        // Overlay screen flash
        final flashPaint = Paint()
          ..color = Colors.white.withValues(alpha: 0.09);
        canvas.drawRect(Rect.fromLTWH(0, 0, w, h), flashPaint);

        // Draw lightning bolt path
        final boltPath = Path();
        boltPath.moveTo(w * 0.20, 0);
        boltPath.lineTo(w * 0.16, h * 0.25);
        boltPath.lineTo(w * 0.19, h * 0.23);
        boltPath.lineTo(w * 0.12, h * 0.50);
        boltPath.lineTo(w * 0.15, h * 0.48);
        boltPath.lineTo(w * 0.08, h * 0.70);

        final boltPaint = Paint()
          ..color = Colors.white.withValues(alpha: 0.35)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.8;

        final glowPaint = Paint()
          ..color = Colors.white.withValues(alpha: 0.12)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4.5;

        canvas.drawPath(boltPath, glowPaint);
        canvas.drawPath(boltPath, boltPaint);
      }
    }
  }

  @override
  bool shouldRepaint(BalanceWavePainter oldDelegate) {
    // Use epsilon comparison to avoid unnecessary repaints
    return (oldDelegate.animationValue - animationValue).abs() > 0.001 ||
        (oldDelegate.ratio - ratio).abs() > 0.001;
  }
}



class _RedesignedCtaButton extends StatefulWidget {
  final String label;
  final VoidCallback onTap;
  final bool isPositive;

  const _RedesignedCtaButton({
    required this.label,
    required this.onTap,
    required this.isPositive,
  });

  @override
  State<_RedesignedCtaButton> createState() => _RedesignedCtaButtonState();
}

class _RedesignedCtaButtonState extends State<_RedesignedCtaButton> {
  bool _isHovered = false;
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    final bool active = _isHovered || _isPressed;
    final primaryColor = widget.isPositive
        ? const Color(0xFF2A6767)
        : const Color(0xFF9C3F59);

    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: GestureDetector(
        onTapDown: (_) => setState(() => _isPressed = true),
        onTapUp: (_) => setState(() => _isPressed = false),
        onTapCancel: () => setState(() => _isPressed = false),
        onTap: widget.onTap,
        child:
            AnimatedContainer(
                  duration: 150.ms,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: active
                        ? primaryColor
                        : Colors.white.withValues(alpha: 0.9),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: primaryColor, width: 1.5),
                    boxShadow: [
                      BoxShadow(
                        color: primaryColor.withValues(
                          alpha: active ? 0.25 : 0.1,
                        ),
                        blurRadius: active ? 10 : 6,
                        offset: Offset(0, active ? 4 : 2),
                      ),
                    ],
                  ),
                  child: Text(
                    widget.label,
                    style: TextStyle(
                      color: active ? Colors.white : primaryColor,
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                      fontFamily: 'Plus Jakarta Sans',
                    ),
                  ),
                )
                .animate(target: active ? 1.0 : 0.0)
                .scaleXY(
                  begin: 1.0,
                  end: 1.05,
                  duration: 150.ms,
                  curve: Curves.easeOutBack,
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
