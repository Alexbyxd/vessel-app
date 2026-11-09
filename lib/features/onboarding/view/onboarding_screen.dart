import 'dart:math' as math;
import 'package:flutter/material.dart' hide AlertDialog, Divider, TextField, showDialog;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart'
    show
        Alert,
        Divider,
        InputFeature,
        TextField,
        ToastLocation,
        showToast;
import 'package:ming_cute_icons/ming_cute_icons.dart';
import '../viewmodel/onboarding_vm.dart';
import 'package:go_router/go_router.dart';

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final _nameController = TextEditingController();
  final _ageController = TextEditingController();
  final _cashController = TextEditingController();
  final _cardController = TextEditingController();
  DateTime? _selectedDate;

  // Design Tokens - Soft Tock & Luxury Editorial
  static const canvasBg = Color(0xFFFCFBF7);
  static const canvasGradientEnd = Color(0xFFF8F4ED);
  static const cardBg = Color(0xFFFFFFFF);
  static const containerLowBg = Color(0xFFF6F3F2);
  static const hairlineBorder = Color(0xFFF0E9D3);
  static const deepTeal = Color(0xFF2A6767);
  static const berryWine = Color(0xFF9C3F59);
  static const headlineColor = Color(0xFF111827);
  static const subtitleColor = Color(0xFF544245);
  static const mutedColor = Color(0xFF877275);

  @override
  void dispose() {
    _nameController.dispose();
    _ageController.dispose();
    _cashController.dispose();
    _cardController.dispose();
    super.dispose();
  }

  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now().subtract(const Duration(days: 365 * 18)),
      firstDate: DateTime(1900),
      lastDate: DateTime.now(),
      builder: (pickerContext, child) {
        return Theme(
          data: Theme.of(pickerContext).copyWith(
            colorScheme: const ColorScheme.light(
              primary: deepTeal,
              onPrimary: Colors.white,
              onSurface: headlineColor,
              surface: canvasBg,
            ),
            datePickerTheme: DatePickerThemeData(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24),
                side: const BorderSide(color: hairlineBorder, width: 1),
              ),
              backgroundColor: canvasBg,
              headerBackgroundColor: deepTeal,
              headerForegroundColor: Colors.white,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null && picked != _selectedDate) {
      setState(() {
        _selectedDate = picked;
      });
      ref.read(onboardingVmProvider.notifier).updateBirthday(picked);
    }
  }

  String? _translateError(String? error) {
    if (error == null) {
      return null;
    }
    if (error.contains('Name cannot be empty')) {
      return 'El nombre no puede estar vacío.';
    }
    if (error.contains('Age is required')) {
      return 'La edad es obligatoria.';
    }
    if (error.contains('Age cannot be negative')) {
      return 'La edad no puede ser negativa.';
    }
    if (error.contains('Birthday is required')) {
      return 'La fecha de nacimiento es obligatoria.';
    }
    return error;
  }

  String _getStepTitle(int step) {
    switch (step) {
      case 0:
        return 'Perfil del Capitán';
      case 1:
        return 'Tesorería Inicial';
      case 2:
        return 'Bitácora de Registro';
      default:
        return 'Bienvenido';
    }
  }

  String _getStepSubtitle(int step) {
    switch (step) {
      case 0:
        return 'Comencemos configurando tus credenciales de navegación.';
      case 1:
        return 'Ingresá tus saldos iniciales para calibrar la tesorería.';
      case 2:
        return 'Confirmá tus datos antes de zarpar en tu viaje.';
      default:
        return '';
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(onboardingVmProvider);
    final vm = ref.read(onboardingVmProvider.notifier);

    return Scaffold(
      backgroundColor: canvasBg,
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              canvasBg,
              canvasGradientEnd,
            ],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 24.0),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: Container(
                  decoration: BoxDecoration(
                    color: cardBg,
                    borderRadius: BorderRadius.circular(28.0),
                    border: Border.all(
                      color: hairlineBorder,
                      width: 1.0,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: deepTeal.withValues(alpha: 0.07),
                        offset: const Offset(0, 10),
                        blurRadius: 28,
                        spreadRadius: 0,
                      ),
                      BoxShadow(
                        color: berryWine.withValues(alpha: 0.03),
                        offset: const Offset(0, 2),
                        blurRadius: 10,
                        spreadRadius: 0,
                      ),
                    ],
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 28.0,
                      vertical: 36.0,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Vessel Brand Seal & Luxury Header
                        _buildBrandHeader(state.step),
                        const SizedBox(height: 24),

                        // Stepper Progress
                        NauticalOnboardingProgress(
                          currentStep: state.step,
                        ),
                        const SizedBox(height: 32),

                        // Animated Step Content
                        AnimatedSwitcher(
                          duration: const Duration(milliseconds: 350),
                          transitionBuilder: (child, animation) {
                            return FadeTransition(
                              opacity: animation,
                              child: SlideTransition(
                                position: Tween<Offset>(
                                  begin: const Offset(0.04, 0.0),
                                  end: Offset.zero,
                                ).animate(
                                  CurvedAnimation(
                                    parent: animation,
                                    curve: Curves.easeOutCubic,
                                  ),
                                ),
                                child: child,
                              ),
                            );
                          },
                          child: _buildStepContent(state, vm),
                        ),

                        const SizedBox(height: 36),

                        // Bottom Actions Row
                        _buildActionButtons(state, vm),
                      ],
                    ),
                  ),
                ),
              ),
            )
                .animate()
                .fadeIn(duration: 800.ms, curve: Curves.easeOutCubic)
                .slideY(
                  begin: 0.06,
                  end: 0,
                  duration: 800.ms,
                  curve: Curves.easeOutCubic,
                ),
          ),
        ),
      ),
    );
  }

  Widget _buildBrandHeader(int step) {
    return Column(
      children: [
        // Circular luxury seal emblem
        Container(
          width: 58,
          height: 58,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                deepTeal.withValues(alpha: 0.12),
                berryWine.withValues(alpha: 0.06),
              ],
            ),
            border: Border.all(
              color: hairlineBorder,
              width: 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: deepTeal.withValues(alpha: 0.08),
                blurRadius: 16,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: const Center(
            child: Icon(
              MingCuteIcons.mgc_sailboat_fill,
              size: 28,
              color: deepTeal,
            ),
          ),
        ),
        const SizedBox(height: 14),
        // App Wordmark
        const Text(
          'Vessel',
          style: TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.w800,
            color: headlineColor,
            fontFamily: 'Plus Jakarta Sans',
            letterSpacing: -0.6,
          ),
        ),
        const SizedBox(height: 4),
        // Step category badge
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
          decoration: BoxDecoration(
            color: containerLowBg,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: hairlineBorder, width: 0.8),
          ),
          child: Text(
            _getStepTitle(step).toUpperCase(),
            style: const TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              color: berryWine,
              fontFamily: 'Plus Jakarta Sans',
              letterSpacing: 0.8,
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          _getStepSubtitle(step),
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w500,
            color: subtitleColor,
            fontFamily: 'Plus Jakarta Sans',
            height: 1.35,
          ),
        ),
      ],
    );
  }

  Widget _buildStepContent(OnboardingState state, OnboardingVm vm) {
    switch (state.step) {
      case 0:
        return _buildPersonalInfoStep();
      case 1:
        return _buildInitialBalancesStep();
      case 2:
        return _buildReviewStep(state);
      default:
        return const SizedBox.shrink();
    }
  }

  Widget _buildPersonalInfoStep() {
    return Column(
      key: const ValueKey(0),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionHeader(
          title: 'Tus Datos Personales',
          subtitle: 'Ingresá tu nombre y fecha de nacimiento para configurar tu bitácora.',
          icon: MingCuteIcons.mgc_user_3_line,
        ),
        const SizedBox(height: 20),

        // Nombre Completo
        _buildInputLabel('NOMBRE COMPLETO'),
        const SizedBox(height: 6),
        Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: hairlineBorder, width: 1),
            color: containerLowBg,
          ),
          child: TextField(
            controller: _nameController,
            style: const TextStyle(
              fontFamily: 'Plus Jakarta Sans',
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: headlineColor,
            ),
            placeholder: const Text(
              'Ej. Alejandro Valdés',
              style: TextStyle(
                fontFamily: 'Plus Jakarta Sans',
                color: mutedColor,
                fontSize: 14,
              ),
            ),
            features: [
              InputFeature.leading(
                Container(
                  margin: const EdgeInsets.only(left: 4, right: 8),
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: deepTeal.withValues(alpha: 0.10),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    MingCuteIcons.mgc_user_3_line,
                    color: deepTeal,
                    size: 18,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),

        // Edad
        _buildInputLabel('EDAD (AÑOS)'),
        const SizedBox(height: 6),
        Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: hairlineBorder, width: 1),
            color: containerLowBg,
          ),
          child: TextField(
            controller: _ageController,
            keyboardType: TextInputType.number,
            style: const TextStyle(
              fontFamily: 'Plus Jakarta Sans',
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: headlineColor,
            ),
            placeholder: const Text(
              'Ej. 26',
              style: TextStyle(
                fontFamily: 'Plus Jakarta Sans',
                color: mutedColor,
                fontSize: 14,
              ),
            ),
            features: [
              InputFeature.leading(
                Container(
                  margin: const EdgeInsets.only(left: 4, right: 8),
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: deepTeal.withValues(alpha: 0.10),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    MingCuteIcons.mgc_time_line,
                    color: deepTeal,
                    size: 18,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),

        // Fecha de Nacimiento
        _buildInputLabel('FECHA DE NACIMIENTO'),
        const SizedBox(height: 6),
        InkWell(
          onTap: () => _selectDate(context),
          borderRadius: BorderRadius.circular(16),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            decoration: BoxDecoration(
              color: containerLowBg,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: hairlineBorder, width: 1),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: berryWine.withValues(alpha: 0.10),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    MingCuteIcons.mgc_cake_line,
                    color: berryWine,
                    size: 18,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        _selectedDate == null
                            ? 'Seleccionar fecha'
                            : '${_selectedDate!.day.toString().padLeft(2, '0')}/${_selectedDate!.month.toString().padLeft(2, '0')}/${_selectedDate!.year}',
                        style: TextStyle(
                          fontFamily: 'Plus Jakarta Sans',
                          fontSize: 15,
                          fontWeight: _selectedDate == null ? FontWeight.w500 : FontWeight.w600,
                          color: _selectedDate == null ? mutedColor : headlineColor,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  MingCuteIcons.mgc_calendar_line,
                  size: 20,
                  color: _selectedDate != null ? deepTeal : mutedColor,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildInitialBalancesStep() {
    return Column(
      key: const ValueKey(1),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionHeader(
          title: 'Fondos de Apertura',
          subtitle: 'Definí los saldos iniciales de tesorería para tus registros diarios.',
          icon: MingCuteIcons.mgc_wallet_line,
        ),
        const SizedBox(height: 20),

        // Cash Balance Card
        _buildBalanceInputCard(
          title: 'Efectivo en Mano',
          subtitle: 'Billetes y monedas físicas',
          controller: _cashController,
          icon: MingCuteIcons.mgc_coin_line,
          accentColor: deepTeal,
        ),
        const SizedBox(height: 16),

        // Card Balance Card
        _buildBalanceInputCard(
          title: 'Cuentas y Tarjetas',
          subtitle: 'Bancos, débito y billeteras',
          controller: _cardController,
          icon: MingCuteIcons.mgc_bank_card_line,
          accentColor: berryWine,
        ),
        const SizedBox(height: 14),

        // Security hint note
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: containerLowBg,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: hairlineBorder, width: 0.8),
          ),
          child: const Row(
            children: [
              Icon(
                MingCuteIcons.mgc_shield_line,
                size: 16,
                color: deepTeal,
              ),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Podrás actualizar tus saldos y registrar movimientos en cualquier momento desde la Bitácora.',
                  style: TextStyle(
                    fontFamily: 'Plus Jakarta Sans',
                    fontSize: 11.5,
                    fontWeight: FontWeight.w500,
                    color: subtitleColor,
                    height: 1.3,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildBalanceInputCard({
    required String title,
    required String subtitle,
    required TextEditingController controller,
    required IconData icon,
    required Color accentColor,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: containerLowBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: hairlineBorder, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: accentColor.withValues(alpha: 0.10),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  icon,
                  color: accentColor,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontFamily: 'Plus Jakarta Sans',
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        color: headlineColor,
                      ),
                    ),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontFamily: 'Plus Jakarta Sans',
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: subtitleColor,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: accentColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  'Bs.',
                  style: TextStyle(
                    fontFamily: 'Plus Jakarta Sans',
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: accentColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: hairlineBorder, width: 0.8),
            ),
            child: TextField(
              controller: controller,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              style: const TextStyle(
                fontFamily: 'Plus Jakarta Sans',
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: headlineColor,
              ),
              placeholder: const Text(
                '0.00',
                style: TextStyle(
                  fontFamily: 'Plus Jakarta Sans',
                  color: mutedColor,
                  fontSize: 15,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReviewStep(OnboardingState state) {
    final birthdayStr = state.birthday != null
        ? '${state.birthday!.day.toString().padLeft(2, '0')}/${state.birthday!.month.toString().padLeft(2, '0')}/${state.birthday!.year}'
        : 'No especificada';
    final totalBalance = state.cashBalance + state.cardBalance;

    return Column(
      key: const ValueKey(2),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionHeader(
          title: 'Credenciales de a Bordo',
          subtitle: 'Revisá la información antes de guardar tu perfil definitivo.',
          icon: MingCuteIcons.mgc_certificate_line,
        ),
        const SizedBox(height: 18),

        // Luxury Passport / Credential Container
        Container(
          decoration: BoxDecoration(
            color: containerLowBg,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: hairlineBorder, width: 1.2),
          ),
          child: Padding(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              children: [
                // Top Stamp Header
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: deepTeal.withValues(alpha: 0.12),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            MingCuteIcons.mgc_seal_line,
                            size: 16,
                            color: deepTeal,
                          ),
                        ),
                        const SizedBox(width: 8),
                        const Text(
                          'BITÁCORA OFICIAL',
                          style: TextStyle(
                            fontFamily: 'Plus Jakarta Sans',
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: deepTeal,
                            letterSpacing: 0.8,
                          ),
                        ),
                      ],
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: berryWine.withValues(alpha: 0.10),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: const Text(
                        'LISTO',
                        style: TextStyle(
                          fontFamily: 'Plus Jakarta Sans',
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: berryWine,
                          letterSpacing: 0.6,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                const Divider(),
                const SizedBox(height: 14),

                // Personal Info Details
                _buildReviewRow(
                  icon: MingCuteIcons.mgc_user_3_line,
                  iconColor: berryWine,
                  label: 'NOMBRE',
                  value: state.name.isNotEmpty ? state.name : 'Sin nombre',
                ),
                const SizedBox(height: 12),
                _buildReviewRow(
                  icon: MingCuteIcons.mgc_time_line,
                  iconColor: berryWine,
                  label: 'EDAD',
                  value: state.age != null ? '${state.age} años' : 'No especificada',
                ),
                const SizedBox(height: 12),
                _buildReviewRow(
                  icon: MingCuteIcons.mgc_cake_line,
                  iconColor: berryWine,
                  label: 'CUMPLEAÑOS',
                  value: birthdayStr,
                ),

                const SizedBox(height: 14),
                const Divider(),
                const SizedBox(height: 14),

                // Financial Balances Details
                _buildReviewRow(
                  icon: MingCuteIcons.mgc_coin_line,
                  iconColor: deepTeal,
                  label: 'SALDO EFECTIVO',
                  value: '${state.cashBalance.toStringAsFixed(2)} Bs.',
                ),
                const SizedBox(height: 12),
                _buildReviewRow(
                  icon: MingCuteIcons.mgc_bank_card_line,
                  iconColor: deepTeal,
                  label: 'SALDO TARJETA',
                  value: '${state.cardBalance.toStringAsFixed(2)} Bs.',
                ),
                const SizedBox(height: 12),
                _buildReviewRow(
                  icon: MingCuteIcons.mgc_wallet_line,
                  iconColor: deepTeal,
                  label: 'TOTAL INICIAL',
                  value: '${totalBalance.toStringAsFixed(2)} Bs.',
                  isHighlighted: true,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildReviewRow({
    required IconData icon,
    required Color iconColor,
    required String label,
    required String value,
    bool isHighlighted = false,
  }) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(7),
          decoration: BoxDecoration(
            color: iconColor.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(
            icon,
            color: iconColor,
            size: 16,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontFamily: 'Plus Jakarta Sans',
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  color: subtitleColor,
                  letterSpacing: 0.5,
                ),
              ),
              const SizedBox(height: 1),
              Text(
                value,
                style: TextStyle(
                  fontFamily: 'Plus Jakarta Sans',
                  fontSize: isHighlighted ? 15 : 13.5,
                  fontWeight: isHighlighted ? FontWeight.w800 : FontWeight.w600,
                  color: isHighlighted ? deepTeal : headlineColor,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSectionHeader({
    required String title,
    required String subtitle,
    required IconData icon,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: deepTeal.withValues(alpha: 0.10),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(
            icon,
            color: deepTeal,
            size: 20,
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: headlineColor,
                  fontFamily: 'Plus Jakarta Sans',
                  letterSpacing: -0.3,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w500,
                  color: subtitleColor,
                  fontFamily: 'Plus Jakarta Sans',
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildInputLabel(String label) {
    return Text(
      label,
      style: const TextStyle(
        fontFamily: 'Plus Jakarta Sans',
        fontSize: 11,
        fontWeight: FontWeight.w700,
        color: subtitleColor,
        letterSpacing: 0.6,
      ),
    );
  }

  Widget _buildActionButtons(OnboardingState state, OnboardingVm vm) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        if (state.step > 0)
          _TactileGhostButton(
            onPressed: state.isSaving ? null : vm.previousStep,
            icon: MingCuteIcons.mgc_arrow_left_line,
            label: 'Atrás',
          )
        else
          const SizedBox.shrink(),
        _TactilePrimaryButton(
          isLoading: state.isSaving,
          onPressed: state.isSaving
              ? null
              : () async {
                  if (state.step < 2) {
                    if (state.step == 0) {
                      vm.updateName(_nameController.text);
                      final age = int.tryParse(_ageController.text);
                      vm.updateAge(age);
                    } else if (state.step == 1) {
                      final cash = double.tryParse(_cashController.text) ?? 0.0;
                      final card = double.tryParse(_cardController.text) ?? 0.0;
                      vm.updateCashBalance(cash);
                      vm.updateCardBalance(card);
                    }

                    final success = vm.nextStep();
                    if (!success &&
                        ref.read(onboardingVmProvider).errorMessage != null) {
                      if (!mounted) {
                        return;
                      }
                      showToast(
                        context: context,
                        location: ToastLocation.topCenter,
                        showDuration: const Duration(milliseconds: 3000),
                        builder: (toastContext, overlay) => Alert.destructive(
                          title: Text(
                            _translateError(
                                  ref.read(onboardingVmProvider).errorMessage,
                                ) ??
                                'Ocurrió un error',
                          ),
                        ),
                      );
                    }
                  } else {
                    final success = await vm.completeOnboarding();
                    if (!mounted) {
                      return;
                    }
                    if (success) {
                      showToast(
                        context: context,
                        location: ToastLocation.topCenter,
                        showDuration: const Duration(milliseconds: 3000),
                        builder: (toastContext, overlay) => Alert(
                          title: Text('¡Bienvenido a bordo, ${state.name}! ⛵'),
                        ),
                      );
                      context.go('/home');
                    } else {
                      showToast(
                        context: context,
                        location: ToastLocation.topCenter,
                        showDuration: const Duration(milliseconds: 3000),
                        builder: (toastContext, overlay) => Alert.destructive(
                          title: Text(
                            _translateError(
                                  ref.read(onboardingVmProvider).errorMessage,
                                ) ??
                                'Error al guardar el perfil',
                          ),
                        ),
                      );
                    }
                  }
                },
          label: state.step == 2
              ? (state.isSaving ? 'Guardando...' : 'Finalizar Registro')
              : 'Continuar',
          trailingIcon: state.step < 2
              ? MingCuteIcons.mgc_arrow_right_line
              : MingCuteIcons.mgc_check_circle_fill,
        ),
      ],
    );
  }
}

class _TactilePrimaryButton extends StatefulWidget {
  final VoidCallback? onPressed;
  final String label;
  final IconData? trailingIcon;
  final bool isLoading;

  const _TactilePrimaryButton({
    required this.onPressed,
    required this.label,
    this.trailingIcon,
    this.isLoading = false,
  });

  @override
  State<_TactilePrimaryButton> createState() => _TactilePrimaryButtonState();
}

class _TactilePrimaryButtonState extends State<_TactilePrimaryButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;

  static const deepTeal = Color(0xFF2A6767);

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 90),
    );
    _scaleAnimation = Tween<double>(
      begin: 1.0,
      end: 0.97,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isEnabled = widget.onPressed != null && !widget.isLoading;

    return GestureDetector(
      onTapDown: isEnabled ? (_) => _controller.forward() : null,
      onTapUp: isEnabled
          ? (_) {
              _controller.reverse();
              widget.onPressed?.call();
            }
          : null,
      onTapCancel: isEnabled ? () => _controller.reverse() : null,
      child: ScaleTransition(
        scale: _scaleAnimation,
        child: Container(
          height: 52,
          padding: const EdgeInsets.symmetric(horizontal: 24),
          decoration: BoxDecoration(
            color: isEnabled ? deepTeal : deepTeal.withValues(alpha: 0.5),
            borderRadius: BorderRadius.circular(16),
            boxShadow: isEnabled
                ? [
                    BoxShadow(
                      color: deepTeal.withValues(alpha: 0.25),
                      offset: const Offset(0, 4),
                      blurRadius: 14,
                    ),
                  ]
                : null,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                widget.label,
                style: const TextStyle(
                  fontFamily: 'Plus Jakarta Sans',
                  fontWeight: FontWeight.w700,
                  fontSize: 15,
                  color: Colors.white,
                  letterSpacing: -0.2,
                ),
              ),
              if (widget.trailingIcon != null && !widget.isLoading) ...[
                const SizedBox(width: 8),
                Icon(
                  widget.trailingIcon,
                  size: 18,
                  color: Colors.white,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _TactileGhostButton extends StatefulWidget {
  final VoidCallback? onPressed;
  final IconData icon;
  final String label;

  const _TactileGhostButton({
    required this.onPressed,
    required this.icon,
    required this.label,
  });

  @override
  State<_TactileGhostButton> createState() => _TactileGhostButtonState();
}

class _TactileGhostButtonState extends State<_TactileGhostButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 90),
    );
    _scaleAnimation = Tween<double>(
      begin: 1.0,
      end: 0.97,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isEnabled = widget.onPressed != null;

    return GestureDetector(
      onTapDown: isEnabled ? (_) => _controller.forward() : null,
      onTapUp: isEnabled
          ? (_) {
              _controller.reverse();
              widget.onPressed?.call();
            }
          : null,
      onTapCancel: isEnabled ? () => _controller.reverse() : null,
      child: ScaleTransition(
        scale: _scaleAnimation,
        child: Container(
          height: 52,
          padding: const EdgeInsets.symmetric(horizontal: 18),
          decoration: BoxDecoration(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: const Color(0xFFF0E9D3),
              width: 1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                widget.icon,
                size: 18,
                color: const Color(0xFF544245),
              ),
              const SizedBox(width: 6),
              Text(
                widget.label,
                style: const TextStyle(
                  fontFamily: 'Plus Jakarta Sans',
                  fontWeight: FontWeight.w700,
                  fontSize: 14.5,
                  color: Color(0xFF544245),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class NauticalOnboardingProgress extends StatelessWidget {
  final int currentStep;

  const NauticalOnboardingProgress({super.key, required this.currentStep});

  static const deepTeal = Color(0xFF2A6767);
  static const berryWine = Color(0xFF9C3F59);
  static const hairlineBorder = Color(0xFFF0E9D3);

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0.0, end: currentStep.toDouble()),
      duration: const Duration(milliseconds: 600),
      curve: Curves.easeInOutCubic,
      builder: (context, progress, child) {
        return LayoutBuilder(
          builder: (context, constraints) {
            final double w = constraints.maxWidth;
            const double xStart = 32.0;
            final double xEnd = w - 32.0;
            final double xMid = (xStart + xEnd) / 2.0;
            const double yBase = 26.0;
            const double amplitude = 10.0;

            final double dx = xEnd - xStart;
            final double xBoat = xStart + (progress / 2.0) * dx;

            final double sineInput = 2.0 * math.pi * (xBoat - xStart) / dx;
            final double yBoat = yBase - amplitude * math.sin(sineInput) - 16.0;

            final double cosineInput = 2.0 * math.pi * (xBoat - xStart) / dx;
            final double slope =
                -amplitude * (2.0 * math.pi / dx) * math.cos(cosineInput);
            final double rotationAngle = math.atan(slope);

            return Container(
              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
              decoration: BoxDecoration(
                color: const Color(0xFFF6F3F2),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: hairlineBorder, width: 1),
              ),
              child: SizedBox(
                height: 64,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    // Wave Painter
                    Positioned.fill(
                      child: CustomPaint(
                        painter: NauticalWavePainter(
                          progress: progress,
                          xStart: xStart,
                          xEnd: xEnd,
                          yBase: yBase,
                          amplitude: amplitude,
                        ),
                      ),
                    ),

                    // Milestone 0: Perfil
                    _buildMilestone(
                      0,
                      xStart,
                      currentStep,
                      MingCuteIcons.mgc_user_3_line,
                      'Perfil',
                    ),

                    // Milestone 1: Tesorería
                    _buildMilestone(
                      1,
                      xMid,
                      currentStep,
                      MingCuteIcons.mgc_coin_line,
                      'Tesorería',
                    ),

                    // Milestone 2: Bitácora
                    _buildMilestone(
                      2,
                      xEnd,
                      currentStep,
                      MingCuteIcons.mgc_flag_3_line,
                      'Bitácora',
                    ),

                    // Animated Boat
                    Positioned(
                      left: xBoat - 14.0,
                      top: yBoat,
                      child: Transform.rotate(
                        angle: rotationAngle,
                        child: Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                            border: Border.all(color: deepTeal, width: 1.5),
                            boxShadow: [
                              BoxShadow(
                                color: deepTeal.withValues(alpha: 0.20),
                                blurRadius: 6,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: const Icon(
                            MingCuteIcons.mgc_sailboat_fill,
                            size: 16,
                            color: deepTeal,
                          ),
                        ),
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
  }

  Widget _buildMilestone(
    int index,
    double x,
    int currentStep,
    IconData icon,
    String label,
  ) {
    final bool isCompleted = index < currentStep;
    final bool isCurrent = index == currentStep;
    final bool isReached = index <= currentStep;

    return Positioned(
      left: x - 28.0,
      top: 10.0,
      child: SizedBox(
        width: 56,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: isCurrent
                    ? deepTeal
                    : (isCompleted ? const Color(0xFFE5F0F0) : Colors.white),
                shape: BoxShape.circle,
                border: Border.all(
                  color: isReached ? deepTeal : const Color(0xFFDAC0C4),
                  width: 1.5,
                ),
                boxShadow: isCurrent
                    ? [
                        BoxShadow(
                          color: deepTeal.withValues(alpha: 0.25),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ]
                    : null,
              ),
              child: Center(
                child: Icon(
                  isCompleted ? MingCuteIcons.mgc_check_line : icon,
                  size: 15,
                  color: isCurrent
                      ? Colors.white
                      : (isCompleted ? deepTeal : const Color(0xFF877275)),
                ),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Plus Jakarta Sans',
                fontSize: 10,
                fontWeight: isReached ? FontWeight.w700 : FontWeight.w500,
                color: isReached ? deepTeal : const Color(0xFF877275),
                letterSpacing: 0.2,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class NauticalWavePainter extends CustomPainter {
  final double progress;
  final double xStart;
  final double xEnd;
  final double yBase;
  final double amplitude;

  NauticalWavePainter({
    required this.progress,
    required this.xStart,
    required this.xEnd,
    required this.yBase,
    required this.amplitude,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final double dx = xEnd - xStart;
    final double xBoat = xStart + (progress / 2.0) * dx;

    final Paint solidPaint = Paint()
      ..color = const Color(0xFF2A6767)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;

    final Paint dashedPaint = Paint()
      ..color = const Color(0xFF2A6767).withValues(alpha: 0.18)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;

    if (xBoat > xStart) {
      final Path solidPath = Path();
      double yAt(double x) {
        final double input = 2.0 * math.pi * (x - xStart) / dx;
        return yBase - amplitude * math.sin(input);
      }

      solidPath.moveTo(xStart, yAt(xStart));
      for (double x = xStart + 1.0; x <= xBoat; x += 1.0) {
        solidPath.lineTo(x, yAt(x));
      }
      solidPath.lineTo(xBoat, yAt(xBoat));
      canvas.drawPath(solidPath, solidPaint);
    }

    if (xBoat < xEnd) {
      const double dashLength = 4.0;
      const double gapLength = 4.0;
      double yAt(double x) {
        final double input = 2.0 * math.pi * (x - xStart) / dx;
        return yBase - amplitude * math.sin(input);
      }

      double currentX = xBoat;
      bool drawing = true;
      while (currentX < xEnd) {
        final double nextX = math.min(
          currentX + (drawing ? dashLength : gapLength),
          xEnd,
        );
        if (drawing) {
          final Path dashPath = Path();
          dashPath.moveTo(currentX, yAt(currentX));
          for (double x = currentX + 0.5; x <= nextX; x += 0.5) {
            dashPath.lineTo(x, yAt(x));
          }
          dashPath.lineTo(nextX, yAt(nextX));
          canvas.drawPath(dashPath, dashedPaint);
        }
        currentX = nextX;
        drawing = !drawing;
      }
    }
  }

  @override
  bool shouldRepaint(covariant NauticalWavePainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.xStart != xStart ||
        oldDelegate.xEnd != xEnd ||
        oldDelegate.yBase != yBase ||
        oldDelegate.amplitude != amplitude;
  }
}
