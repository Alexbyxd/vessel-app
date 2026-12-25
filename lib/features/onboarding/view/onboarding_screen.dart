import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show SystemUiOverlayStyle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:ming_cute_icons/ming_cute_icons.dart';
import 'package:vessel_app/shared/ui/app_system_ui.dart';
import 'package:vessel_app/shared/ui/faro_tokens.dart';
import '../viewmodel/onboarding_vm.dart';
import 'widgets/faro_onboarding_primitives.dart';

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  /// Clave de la card de revisión (`CREDENCIALES DE A BORDO`) del paso 3.
  static const Key reviewCardKey = ValueKey<String>(
    'OnboardingScreen.reviewCard',
  );

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final _nameController = TextEditingController();
  final _ageController = TextEditingController();
  final _cashController = TextEditingController();
  final _cardController = TextEditingController();
  DateTime? _selectedDate;
  int _errorTrigger = 0;
  double _swipeDx = 0;

  @override
  void dispose() {
    _nameController.dispose();
    _ageController.dispose();
    _cashController.dispose();
    _cardController.dispose();
    super.dispose();
  }

  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showFaroOnboardingDatePicker(
      context: context,
      initialDate:
          _selectedDate ?? DateTime.now().subtract(const Duration(days: 365 * 18)),
      firstDate: DateTime(1900),
      lastDate: DateTime.now(),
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

  Future<void> _handleContinue(
    OnboardingState state,
    OnboardingVm vm,
  ) async {
    if (state.isSaving) return;

    if (state.step < 2) {
      if (state.step == 0) {
        vm.updateName(_nameController.text);
        vm.updateAge(int.tryParse(_ageController.text.trim()));
      } else if (state.step == 1) {
        vm.updateCashBalance(double.tryParse(_cashController.text) ?? 0.0);
        vm.updateCardBalance(double.tryParse(_cardController.text) ?? 0.0);
      }
      vm.nextStep();
      if (ref.read(onboardingVmProvider).errorMessage != null) {
        setState(() => _errorTrigger++);
      }
      return;
    }

    final success = await vm.completeOnboarding();
    if (!mounted) return;
    if (success) {
      final name = ref.read(onboardingVmProvider).name;
      FaroOnboardingSnackBar.show(
        context,
        message: '¡Bienvenido a bordo, $name! ⛵',
        tone: FaroOnboardingSnackTone.success,
      );
      context.go('/home');
    } else {
      final message = _translateError(
            ref.read(onboardingVmProvider).errorMessage,
          ) ??
          'Error al guardar el perfil';
      FaroOnboardingSnackBar.show(
        context,
        message: message,
        tone: FaroOnboardingSnackTone.error,
      );
    }
  }

  void _handleSwipe(
    double velocity,
    OnboardingState state,
    OnboardingVm vm,
  ) {
    final dx = _swipeDx;
    _swipeDx = 0;
    if (state.isSaving) return;
    final width = MediaQuery.sizeOf(context).width;
    final triggered = dx.abs() > width * 0.25 || velocity.abs() > 600;
    if (!triggered) return;
    final forward = velocity < -600 || dx < 0;
    if (forward) {
      if (state.step < 2) {
        _handleContinue(state, vm);
      }
    } else if (state.step > 0) {
      vm.previousStep();
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(onboardingVmProvider);
    final vm = ref.read(onboardingVmProvider.notifier);
    final padding = MediaQuery.paddingOf(context);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final brightness = Theme.of(context).brightness;
    final error = _translateError(state.errorMessage);
    final nameInvalid = error == 'El nombre no puede estar vacío.';
    final ageInvalid = error == 'La edad es obligatoria.' ||
        error == 'La edad no puede ser negativa.';
    final birthdayInvalid = error == 'La fecha de nacimiento es obligatoria.';

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppSystemUi.of(brightness),
      child: Scaffold(
        extendBody: true,
        backgroundColor: FaroColors.surface,
        body: Stack(
          children: <Widget>[
            const Positioned.fill(child: FaroOnboardingBackdrop()),
            Positioned.fill(
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(
                  FaroSpacing.page,
                  padding.top + 12,
                  FaroSpacing.page,
                  padding.bottom + 150,
                ),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 460),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        FaroOnboardingReveal(
                          index: 0,
                          child: _buildMasthead(state),
                        ),
                        const SizedBox(height: FaroSpacing.stack),
                        GestureDetector(
                          behavior: HitTestBehavior.translucent,
                          onHorizontalDragStart: (_) => _swipeDx = 0,
                          onHorizontalDragUpdate: (details) =>
                              _swipeDx += details.delta.dx,
                          onHorizontalDragEnd: (details) => _handleSwipe(
                            details.primaryVelocity ?? 0,
                            state,
                            vm,
                          ),
                          child: FaroOnboardingStepSwitcher(
                            reduceMotion: reduceMotion,
                            child: KeyedSubtree(
                              key: ValueKey<int>(state.step),
                              child: _buildStepContent(
                                state,
                                reduceMotion,
                                nameInvalid: nameInvalid,
                                ageInvalid: ageInvalid,
                                birthdayInvalid: birthdayInvalid,
                              ),
                            ),
                          ),
                        ),
                        if (error != null) ...<Widget>[
                          const SizedBox(height: FaroSpacing.section),
                          FaroOnboardingAlert(
                            message: error,
                            reduceMotion: reduceMotion,
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: _buildFooter(
                context,
                state,
                vm,
                reduceMotion,
                padding,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMasthead(OnboardingState state) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          children: <Widget>[
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: <Color>[
                    FaroColors.purple,
                    FaroColors.lavenderDeep,
                  ],
                ),
                borderRadius: BorderRadius.circular(11),
                border: Border.all(
                  color: FaroColors.paper.withValues(alpha: 0.72),
                ),
                boxShadow: <BoxShadow>[
                  BoxShadow(
                    color: FaroColors.lavender.withValues(alpha: 0.50),
                    blurRadius: 0,
                    spreadRadius: 3,
                  ),
                  BoxShadow(
                    color: FaroColors.purpleDeepest.withValues(alpha: 0.95),
                    offset: const Offset(0, 10),
                    blurRadius: 16,
                    spreadRadius: -12,
                  ),
                ],
              ),
              child: const Center(
                child: Icon(
                  MingCuteIcons.mgc_sailboat_fill,
                  size: 19,
                  color: FaroColors.paper,
                ),
              ),
            ),
            const SizedBox(width: 7),
            Text(
              'Vessel',
              style: FaroText.titleTile.copyWith(
                fontSize: 17,
                height: 20 / 17,
                fontWeight: FontWeight.w900,
                letterSpacing: -0.51,
                color: FaroColors.ink,
              ),
            ),
            const Spacer(),
            _StepChip(step: state.step),
          ],
        ),
        const SizedBox(height: 6),
        OnboardingProgressPills(currentStep: state.step),
      ],
    );
  }

  Widget _buildStepContent(
    OnboardingState state,
    bool reduceMotion, {
    required bool nameInvalid,
    required bool ageInvalid,
    required bool birthdayInvalid,
  }) {
    switch (state.step) {
      case 0:
        return _buildPersonalInfoStep(
          reduceMotion,
          nameInvalid: nameInvalid,
          ageInvalid: ageInvalid,
          birthdayInvalid: birthdayInvalid,
        );
      case 1:
        return _buildInitialBalancesStep(state, reduceMotion);
      case 2:
        return _buildReviewStep(state, reduceMotion);
      default:
        return const SizedBox.shrink();
    }
  }

  Widget _buildPersonalInfoStep(
    bool reduceMotion, {
    required bool nameInvalid,
    required bool ageInvalid,
    required bool birthdayInvalid,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        FaroOnboardingReveal(
          index: 1,
          child: FaroOnboardingConstellation(reduceMotion: reduceMotion),
        ),
        const SizedBox(height: 4),
        FaroOnboardingReveal(
          index: 2,
          child: _StepTitle(
            title: _getStepTitle(0),
            subtitle: _getStepSubtitle(0),
          ),
        ),
        const SizedBox(height: 8),
        FaroOnboardingReveal(
          index: 3,
          child: FaroOnboardingCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                const FaroOnboardingCardHeader(
                  icon: MingCuteIcons.mgc_user_3_line,
                  title: 'Tus Datos Personales',
                  subtitle:
                      'Ingresá tu nombre y fecha de nacimiento para configurar tu bitácora.',
                  iconGradient: <Color>[
                    FaroColors.paper,
                    FaroColors.lavender,
                    FaroColors.mint,
                  ],
                ),
                const SizedBox(height: 10),
                FaroOnboardingErrorShake(
                  trigger: nameInvalid ? _errorTrigger : 0,
                  child: FaroOnboardingTextField(
                    controller: _nameController,
                    label: 'NOMBRE COMPLETO',
                    hint: 'Ej. Alejandro Valdés',
                    icon: MingCuteIcons.mgc_user_3_line,
                    semanticLabel: 'Nombre completo',
                    invalid: nameInvalid,
                  ),
                ),
                const SizedBox(height: 8),
                FaroOnboardingErrorShake(
                  trigger: ageInvalid ? _errorTrigger : 0,
                  child: FaroOnboardingTextField(
                    controller: _ageController,
                    label: 'EDAD (AÑOS)',
                    hint: 'Ej. 26',
                    icon: MingCuteIcons.mgc_cake_line,
                    iconBackground: FaroColors.butter,
                    iconForeground: FaroColors.faceInk,
                    keyboardType: TextInputType.number,
                    semanticLabel: 'Edad en años',
                    invalid: ageInvalid,
                  ),
                ),
                const SizedBox(height: 8),
                FaroOnboardingErrorShake(
                  trigger: birthdayInvalid ? _errorTrigger : 0,
                  child: FaroOnboardingBirthdayField(
                    selectedDate: _selectedDate,
                    onTap: () => _selectDate(context),
                    invalid: birthdayInvalid,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildInitialBalancesStep(OnboardingState state, bool reduceMotion) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        FaroOnboardingReveal(
          index: 1,
          child: FaroOnboardingHeroScene(
            reduceMotion: reduceMotion,
            cashBalance: state.cashBalance,
            cardBalance: state.cardBalance,
          ),
        ),
        const SizedBox(height: 8),
        FaroOnboardingReveal(
          index: 2,
          child: _StepTitle(
            title: _getStepTitle(1),
            subtitle: _getStepSubtitle(1),
          ),
        ),
        const SizedBox(height: 8),
        FaroOnboardingReveal(
          index: 3,
          child: FaroOnboardingCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                const FaroOnboardingCardHeader(
                  icon: MingCuteIcons.mgc_wallet_line,
                  title: 'Fondos de Apertura',
                  subtitle:
                      'Definí los saldos iniciales de tesorería para tus registros diarios.',
                  iconGradient: <Color>[
                    FaroColors.mint,
                    FaroColors.paper,
                    FaroColors.butter,
                  ],
                  iconBackground: FaroColors.mint,
                  iconForeground: FaroColors.mintInk,
                ),
                const SizedBox(height: 10),
                FaroOnboardingBalanceField(
                  title: 'Efectivo en Mano',
                  subtitle: 'Billetes y monedas físicas',
                  icon: MingCuteIcons.mgc_coin_line,
                  iconBackground: FaroColors.mint,
                  iconForeground: FaroColors.mintInk,
                  controller: _cashController,
                  semanticLabel: 'Efectivo en mano en bolívares',
                  prefixIcon: MingCuteIcons.mgc_wallet_line,
                ),
                const SizedBox(height: 9),
                FaroOnboardingBalanceField(
                  title: 'Cuentas y Tarjetas',
                  subtitle: 'Bancos, débito y billeteras',
                  icon: MingCuteIcons.mgc_bank_card_line,
                  iconBackground: FaroColors.butter,
                  iconForeground: FaroColors.faceInk,
                  controller: _cardController,
                  semanticLabel: 'Cuentas y tarjetas en bolívares',
                  prefixIcon: MingCuteIcons.mgc_bank_card_line,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
        const FaroOnboardingReveal(
          index: 4,
          child: FaroOnboardingNotice(
            message:
                'Podrás actualizar tus saldos y registrar movimientos en cualquier momento desde la Bitácora.',
          ),
        ),
        const SizedBox(height: 10),
        const FaroOnboardingReveal(index: 5, child: _BaseCategories()),
      ],
    );
  }

  Widget _buildReviewStep(OnboardingState state, bool reduceMotion) {
    final birthdayStr = state.birthday != null
        ? '${state.birthday!.day.toString().padLeft(2, '0')}/'
            '${state.birthday!.month.toString().padLeft(2, '0')}/'
            '${state.birthday!.year}'
        : 'No especificada';
    final totalBalance = state.cashBalance + state.cardBalance;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        FaroOnboardingReveal(
          index: 1,
          child: FaroOnboardingReviewScene(reduceMotion: reduceMotion),
        ),
        const SizedBox(height: 8),
        FaroOnboardingReveal(
          index: 2,
          child: _StepTitle(
            title: _getStepTitle(2),
            subtitle: _getStepSubtitle(2),
          ),
        ),
        const SizedBox(height: 10),
        FaroOnboardingReveal(
          index: 3,
          child: FaroOnboardingCard(
            key: OnboardingScreen.reviewCardKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    const FaroOnboardingSquircleIcon(
                      icon: MingCuteIcons.mgc_certificate_line,
                      size: 35,
                      radius: 12,
                      gradient: <Color>[
                        FaroColors.butter,
                        FaroColors.paper,
                        FaroColors.pinkSoft,
                      ],
                      foreground: FaroColors.pinkInk,
                    ),
                    const SizedBox(width: 9),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Text(
                            'CREDENCIALES DE A BORDO',
                            style: FaroText.labelXs.copyWith(
                              fontSize: 10,
                              height: 13 / 10,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.30,
                              color: FaroColors.pinkInk,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            'Revisá la información antes de guardar tu perfil definitivo.',
                            style: FaroText.bodyMd.copyWith(
                              fontSize: 10.5,
                              height: 14 / 10.5,
                              fontWeight: FontWeight.w700,
                              color: FaroColors.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    const _ReadyBadge(),
                  ],
                ),
                const _CardRule(),
                FaroOnboardingReviewRow(
                  icon: MingCuteIcons.mgc_user_3_line,
                  label: 'NOMBRE',
                  value: state.name.isNotEmpty ? state.name : 'Sin nombre',
                  iconBackground: FaroColors.lavender,
                  iconForeground: FaroColors.purpleInk,
                ),
                FaroOnboardingReviewRow(
                  icon: MingCuteIcons.mgc_time_line,
                  label: 'EDAD',
                  value: state.age != null
                      ? '${state.age} años'
                      : 'No especificada',
                  iconBackground: FaroColors.butter,
                  iconForeground: FaroColors.faceInk,
                ),
                FaroOnboardingReviewRow(
                  icon: MingCuteIcons.mgc_calendar_line,
                  label: 'CUMPLEAÑOS',
                  value: birthdayStr,
                  iconBackground: FaroColors.pinkSoft,
                  iconForeground: FaroColors.pinkInk,
                ),
                const _CardRule(),
                FaroOnboardingReviewRow(
                  icon: MingCuteIcons.mgc_coin_line,
                  label: 'SALDO EFECTIVO',
                  value: '${state.cashBalance.toStringAsFixed(2)} Bs.',
                  iconBackground: FaroColors.mint,
                  iconForeground: FaroColors.mintInk,
                ),
                FaroOnboardingReviewRow(
                  icon: MingCuteIcons.mgc_bank_card_line,
                  label: 'SALDO TARJETA',
                  value: '${state.cardBalance.toStringAsFixed(2)} Bs.',
                  iconBackground: FaroColors.peach,
                  iconForeground: FaroColors.faceInk,
                ),
                FaroOnboardingReviewRow(
                  icon: MingCuteIcons.mgc_wallet_line,
                  label: 'TOTAL INICIAL',
                  value: '${totalBalance.toStringAsFixed(2)} Bs.',
                  iconBackground: FaroColors.butter,
                  iconForeground: FaroColors.faceInk,
                  total: true,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildFooter(
    BuildContext context,
    OnboardingState state,
    OnboardingVm vm,
    bool reduceMotion,
    EdgeInsets padding,
  ) {
    final isLast = state.step == 2;
    final label = isLast
        ? (state.isSaving ? 'Guardando...' : 'Finalizar')
        : 'Continuar';
    final variant = switch (state.step) {
      0 => FaroOnboardingButtonVariant.primary,
      1 => FaroOnboardingButtonVariant.warm,
      _ => FaroOnboardingButtonVariant.ink,
    };

    final actions = Row(
      children: <Widget>[
        if (state.step > 0) ...<Widget>[
          FaroOnboardingButton(
            label: 'Atrás',
            variant: FaroOnboardingButtonVariant.ghost,
            icon: MingCuteIcons.mgc_arrow_left_line,
            expand: false,
            onPressed: state.isSaving ? null : vm.previousStep,
          ),
          const SizedBox(width: 8),
        ],
        Expanded(
          child: FaroOnboardingButton(
            label: label,
            variant: variant,
            icon: isLast
                ? MingCuteIcons.mgc_check_circle_fill
                : MingCuteIcons.mgc_arrow_right_line,
            onPressed: state.isSaving
                ? null
                : () => _handleContinue(state, vm),
            showDots: state.isSaving,
          ),
        ),
      ],
    );

    return FaroOnboardingFooter(
      reduceMotion: reduceMotion,
      padding: padding,
      actions: actions,
    );
  }
}

class OnboardingProgressPills extends StatelessWidget {
  const OnboardingProgressPills({super.key, required this.currentStep});

  final int currentStep;

  static const List<String> labels = <String>['Perfil', 'Tesorería', 'Bitácora'];

  static Key stepKey(int index) =>
      ValueKey<String>('OnboardingProgressPills.step.$index');

  @override
  Widget build(BuildContext context) {
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    return Row(
      children: <Widget>[
        for (var i = 0; i < labels.length; i++) ...<Widget>[
          if (i > 0) const SizedBox(width: 7),
          Expanded(
            child: _ProgressPill(
              index: i,
              label: labels[i],
              currentStep: currentStep,
              reduceMotion: reduceMotion,
            ),
          ),
        ],
      ],
    );
  }
}

class _ProgressPill extends StatelessWidget {
  const _ProgressPill({
    required this.index,
    required this.label,
    required this.currentStep,
    required this.reduceMotion,
  });

  final int index;
  final String label;
  final int currentStep;
  final bool reduceMotion;

  @override
  Widget build(BuildContext context) {
    final isDone = index < currentStep;
    final isCurrent = index == currentStep;

    final Color background;
    final Color foreground;
    final Color border;
    if (isCurrent) {
      background = FaroColors.purple;
      foreground = FaroColors.paper;
      border = FaroColors.purpleDeep;
    } else if (isDone) {
      background = FaroColors.mint;
      foreground = FaroColors.mintInk;
      border = FaroColors.mintDeep.withValues(alpha: 0.24);
    } else {
      background = FaroColors.paper;
      foreground = FaroColors.ink.withValues(alpha: 0.62);
      border = FaroColors.ink.withValues(alpha: 0.08);
    }

    return Semantics(
      container: true,
      label: 'Paso ${index + 1} de 3: $label',
      selected: isCurrent,
      child: AnimatedContainer(
        key: OnboardingProgressPills.stepKey(index),
        duration: reduceMotion ? Duration.zero : FaroMotion.state,
        curve: FaroMotion.ease,
        constraints: const BoxConstraints(minHeight: 44),
        padding: const EdgeInsets.symmetric(horizontal: 6),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(FaroRadii.full),
          border: Border.all(color: border, width: 1.2),
          boxShadow: <BoxShadow>[
            if (isCurrent)
              BoxShadow(
                color: FaroColors.lavender.withValues(alpha: 0.55),
                blurRadius: 0,
                spreadRadius: 3,
              ),
            BoxShadow(
              color: FaroColors.purpleDeepest.withValues(alpha: 0.85),
              offset: const Offset(0, 12),
              blurRadius: 20,
              spreadRadius: -12,
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            if (isDone)
              FaroOnboardingBounce(
                enabled: !reduceMotion,
                child: Icon(
                  MingCuteIcons.mgc_check_circle_fill,
                  size: 13,
                  color: foreground,
                ),
              )
            else if (isCurrent)
              Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(
                  color: foreground,
                  shape: BoxShape.circle,
                  boxShadow: <BoxShadow>[
                    BoxShadow(
                      color: FaroColors.paper.withValues(alpha: 0.22),
                      blurRadius: 0,
                      spreadRadius: 3,
                    ),
                  ],
                ),
              )
            else
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: FaroColors.ink.withValues(alpha: 0.38),
                    width: 1.5,
                  ),
                ),
              ),
            const SizedBox(width: 5),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: FaroText.bodySm.copyWith(
                  fontSize: 10.5,
                  height: 13 / 10.5,
                  fontWeight: isCurrent ? FontWeight.w800 : FontWeight.w700,
                  letterSpacing: 0.10,
                  color: foreground,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StepChip extends StatelessWidget {
  const _StepChip({required this.step});

  final int step;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 28,
      padding: const EdgeInsets.only(left: 8, right: 10),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: <Color>[
            FaroColors.paper.withValues(alpha: 0.92),
            FaroColors.lavender.withValues(alpha: 0.72),
          ],
        ),
        borderRadius: BorderRadius.circular(FaroRadii.full),
        border: Border.all(
          color: FaroColors.lavenderDeep.withValues(alpha: 0.26),
        ),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: FaroColors.lavenderDeep.withValues(alpha: 0.85),
            offset: const Offset(0, 7),
            blurRadius: 12,
            spreadRadius: -11,
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              color: FaroColors.lavenderDeep,
              shape: BoxShape.circle,
              boxShadow: <BoxShadow>[
                BoxShadow(
                  color: FaroColors.lavenderDeep.withValues(alpha: 0.20),
                  blurRadius: 0,
                  spreadRadius: 2,
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          Text(
            'PASO ${step + 1} DE 3',
            style: FaroText.labelXs.copyWith(
              fontSize: 9,
              height: 12 / 9,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.17,
              color: FaroColors.purpleInk,
            ),
          ),
        ],
      ),
    );
  }
}

class _StepTitle extends StatelessWidget {
  const _StepTitle({required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      header: true,
      container: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 3),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              title,
              style: FaroText.headlineXl.copyWith(
                height: 31 / 30,
                color: FaroColors.ink,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: FaroText.bodyMd.copyWith(
                fontSize: 12.5,
                height: 17 / 12.5,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.06,
                color: FaroColors.ink.withValues(alpha: 0.68),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ReadyBadge extends StatelessWidget {
  const _ReadyBadge();

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    return Container(
      height: 24,
      padding: const EdgeInsets.only(left: 6, right: 9),
      decoration: BoxDecoration(
        color: FaroColors.mint,
        borderRadius: BorderRadius.circular(FaroRadii.full),
        border: Border.all(
          color: FaroColors.mintDeep.withValues(alpha: 0.24),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          FaroOnboardingBounce(
            enabled: !reduce,
            child: const Icon(
              MingCuteIcons.mgc_check_circle_fill,
              size: 13,
              color: FaroColors.mintInk,
            ),
          ),
          const SizedBox(width: 3),
          Text(
            'LISTO',
            style: FaroText.labelXs.copyWith(
              fontSize: 8.5,
              height: 11 / 8.5,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.85,
              color: FaroColors.mintInk,
            ),
          ),
        ],
      ),
    );
  }
}

class _CardRule extends StatelessWidget {
  const _CardRule();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 1,
      margin: const EdgeInsets.symmetric(horizontal: 2, vertical: 8),
      color: FaroColors.surfaceContainerHighest,
    );
  }
}

class _BaseCategories extends StatelessWidget {
  const _BaseCategories();

  static const List<(String, IconData, Color, Color, Color)> _categories =
      <(String, IconData, Color, Color, Color)>[
    (
      'Comida',
      MingCuteIcons.mgc_shopping_bag_1_line,
      FaroColors.butter,
      FaroColors.faceInk,
      FaroColors.ink,
    ),
    (
      'Transporte',
      MingCuteIcons.mgc_car_line,
      FaroColors.peach,
      FaroColors.faceInk,
      FaroColors.ink,
    ),
    (
      'Entretenimiento',
      MingCuteIcons.mgc_game_2_line,
      FaroColors.lavender,
      FaroColors.purpleInk,
      FaroColors.purpleInk,
    ),
    (
      'Servicios',
      MingCuteIcons.mgc_tag_line,
      FaroColors.apricot,
      FaroColors.faceInk,
      FaroColors.ink,
    ),
    (
      'Salud',
      MingCuteIcons.mgc_heart_line,
      FaroColors.pinkSoft,
      FaroColors.pinkInk,
      FaroColors.ink,
    ),
    (
      'Salario',
      MingCuteIcons.mgc_coin_line,
      FaroColors.mint,
      FaroColors.mintInk,
      FaroColors.mintInk,
    ),
    (
      'Freelance',
      MingCuteIcons.mgc_computer_line,
      FaroColors.mint,
      FaroColors.mintInk,
      FaroColors.mintInk,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: Text(
            'SE CREAN TUS CATEGORÍAS BASE',
            style: FaroText.labelXs.copyWith(
              fontSize: 9.2,
              height: 12 / 9.2,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.47,
              color: FaroColors.ink.withValues(alpha: 0.62),
            ),
          ),
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 5,
          runSpacing: 5,
          children: <Widget>[
            for (final (label, icon, background, foreground, labelColor)
                in _categories)
              FaroOnboardingCategoryChip(
                label: label,
                icon: icon,
                background: background,
                foreground: foreground,
                labelColor: labelColor,
              ),
          ],
        ),
      ],
    );
  }
}
