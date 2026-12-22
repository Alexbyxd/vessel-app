import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show SystemUiOverlayStyle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:ming_cute_icons/ming_cute_icons.dart';
import 'package:vessel_app/shared/ui/app_alert.dart';
import 'package:vessel_app/shared/ui/app_button.dart';
import 'package:vessel_app/shared/ui/app_snack_bar.dart';
import 'package:vessel_app/shared/ui/app_system_ui.dart';
import 'package:vessel_app/shared/ui/app_text_field.dart';
import 'package:vessel_app/shared/ui/glass_surface.dart';
import 'package:vessel_app/shared/ui/press_scale.dart';
import 'package:vessel_app/shared/ui/tokens.dart';
import '../viewmodel/onboarding_vm.dart';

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
      initialDate:
          _selectedDate ?? DateTime.now().subtract(const Duration(days: 365 * 18)),
      firstDate: DateTime(1900),
      lastDate: DateTime.now(),
      builder: (pickerContext, child) {
        return Theme(
          data: Theme.of(pickerContext).copyWith(
            colorScheme: const ColorScheme.light(
              primary: AppColors.tertiary,
              onPrimary: AppColors.onTertiary,
              onSurface: AppColors.onSurface,
              surface: AppColors.surface,
            ),
            datePickerTheme: DatePickerThemeData(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadii.standard.xl),
                side: const BorderSide(color: AppColors.outlineVariant),
              ),
              backgroundColor: AppColors.surface,
              headerBackgroundColor: AppColors.tertiary,
              headerForegroundColor: AppColors.onTertiary,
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
      return;
    }

    final success = await vm.completeOnboarding();
    if (!mounted) return;
    if (success) {
      final name = ref.read(onboardingVmProvider).name;
      AppSnackBar.show(
        context,
        message: '¡Bienvenido a bordo, $name! ⛵',
        tone: AppAlertTone.success,
      );
      context.go('/home');
    } else {
      final message = _translateError(
            ref.read(onboardingVmProvider).errorMessage,
          ) ??
          'Error al guardar el perfil';
      AppSnackBar.show(
        context,
        message: message,
        tone: AppAlertTone.error,
      );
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

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppSystemUi.of(brightness),
      child: Scaffold(
        extendBody: true,
        backgroundColor: AppColors.surface,
        body: Stack(
          children: <Widget>[
            const Positioned.fill(child: _OnboardingWashes()),
            Positioned.fill(
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(
                  AppSpacing.standard.containerPadding,
                  padding.top + 16,
                  AppSpacing.standard.containerPadding,
                  padding.bottom + 150,
                ),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 460),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        _FadeInUp(
                          index: 0,
                          child: _buildMasthead(state),
                        ),
                        const SizedBox(height: 16),
                        _FadeInUp(
                          index: 1,
                          child: OnboardingProgressPills(
                            currentStep: state.step,
                          ),
                        ),
                        const SizedBox(height: 16),
                        AnimatedSwitcher(
                          duration: reduceMotion
                              ? Duration.zero
                              : AppMotion.standard.page,
                          switchInCurve: AppMotion.standard.pageCurve,
                          switchOutCurve: AppMotion.standard.pageCurve,
                          transitionBuilder: (child, animation) {
                            if (reduceMotion) return child;
                            return FadeTransition(
                              opacity: animation,
                              child: SlideTransition(
                                position: Tween<Offset>(
                                  begin: const Offset(0.06, 0),
                                  end: Offset.zero,
                                ).animate(animation),
                                child: child,
                              ),
                            );
                          },
                          child: KeyedSubtree(
                            key: ValueKey<int>(state.step),
                            child: _buildStepContent(state, vm),
                          ),
                        ),
                        if (error != null) ...<Widget>[
                          const SizedBox(height: 16),
                          AppAlert(
                            message: error,
                            tone: AppAlertTone.error,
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
              child: _buildFooter(context, state, vm, reduceMotion, padding),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMasthead(OnboardingState state) {
    final radii = AppRadii.standard;
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radii.card),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[
            AppColors.primaryFixed.withValues(alpha: 0.65),
            AppColors.secondaryContainer.withValues(alpha: 0.55),
          ],
        ),
        border: Border.all(
          color: AppColors.surfaceContainerLowest.withValues(alpha: 0.85),
        ),
        boxShadow: AppShadows.standard.card,
      ),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(radii.md),
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: <Color>[
                      AppColors.primaryFixed,
                      AppColors.primaryFixedDim,
                    ],
                  ),
                ),
                child: const Icon(
                  MingCuteIcons.mgc_sailboat_fill,
                  size: 19,
                  color: AppColors.onPrimaryContainer,
                ),
              ),
              const SizedBox(width: 10),
              Text(
                'Vessel',
                style: AppTypography.headlineSm.copyWith(
                  fontSize: 17,
                  height: 22 / 17,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.03 * 17,
                  color: AppColors.onSurface,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Semantics(
            header: true,
            container: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'PASO ${state.step + 1} DE 3',
                  style: AppTypography.microLabel.copyWith(
                    color: AppColors.onPrimaryContainer,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  _getStepTitle(state.step),
                  style: AppTypography.headlineLg.copyWith(
                    fontSize: 31,
                    height: 1.05,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.03 * 31,
                    color: AppColors.onSurface,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  _getStepSubtitle(state.step),
                  style: AppTypography.bodyMd.copyWith(
                    fontSize: 13.5,
                    height: 19 / 13.5,
                    color: AppColors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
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
    final radii = AppRadii.standard;
    return _FadeInUp(
      index: 2,
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(radii.card),
          border: Border.all(
            color: AppColors.outlineVariant.withValues(alpha: 0.45),
          ),
          boxShadow: AppShadows.standard.card,
        ),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            const _CardHeader(
              icon: MingCuteIcons.mgc_user_3_line,
              title: 'Tus Datos Personales',
              subtitle:
                  'Ingresá tu nombre y fecha de nacimiento para configurar tu bitácora.',
            ),
            const SizedBox(height: 18),
            AppTextField(
              controller: _nameController,
              label: 'NOMBRE COMPLETO',
              hint: 'Ej. Alejandro Valdés',
              semanticLabel: 'Nombre completo',
            ),
            const SizedBox(height: 14),
            AppTextField(
              controller: _ageController,
              label: 'EDAD (AÑOS)',
              hint: 'Ej. 26',
              keyboardType: TextInputType.number,
              semanticLabel: 'Edad en años',
            ),
            const SizedBox(height: 14),
            _BirthdayField(
              selectedDate: _selectedDate,
              onTap: () => _selectDate(context),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInitialBalancesStep() {
    final radii = AppRadii.standard;
    return _FadeInUp(
      index: 2,
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(radii.card),
          border: Border.all(
            color: AppColors.outlineVariant.withValues(alpha: 0.45),
          ),
          boxShadow: AppShadows.standard.card,
        ),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            const _CardHeader(
              icon: MingCuteIcons.mgc_wallet_line,
              title: 'Fondos de Apertura',
              subtitle:
                  'Definí los saldos iniciales de tesorería para tus registros diarios.',
            ),
            const SizedBox(height: 16),
            _BalanceField(
              title: 'Efectivo en Mano',
              subtitle: 'Billetes y monedas físicas',
              icon: MingCuteIcons.mgc_coin_line,
              background: AppColors.tertiaryFixed,
              foreground: AppColors.onTertiaryContainer,
              controller: _cashController,
              semanticLabel: 'Efectivo en mano en bolívares',
            ),
            const SizedBox(height: 12),
            _BalanceField(
              title: 'Cuentas y Tarjetas',
              subtitle: 'Bancos, débito y billeteras',
              icon: MingCuteIcons.mgc_bank_card_line,
              background: AppColors.primaryFixed,
              foreground: AppColors.onPrimaryContainer,
              controller: _cardController,
              semanticLabel: 'Cuentas y tarjetas en bolívares',
            ),
            const SizedBox(height: 12),
            const AppAlert(
              message:
                  'Podrás actualizar tus saldos y registrar movimientos en cualquier momento desde la Bitácora.',
              tone: AppAlertTone.info,
              icon: MingCuteIcons.mgc_shield_line,
            ),
            const SizedBox(height: 14),
            Text(
              'SE CREAN TUS CATEGORÍAS BASE',
              style: AppTypography.microLabel.copyWith(
                color: AppColors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 8),
            const _CategoryChips(),
          ],
        ),
      ),
    );
  }

  Widget _buildReviewStep(OnboardingState state) {
    final radii = AppRadii.standard;
    final birthdayStr = state.birthday != null
        ? '${state.birthday!.day.toString().padLeft(2, '0')}/${state.birthday!.month.toString().padLeft(2, '0')}/${state.birthday!.year}'
        : 'No especificada';
    final totalBalance = state.cashBalance + state.cardBalance;

    return _FadeInUp(
      index: 2,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(radii.card),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: <Color>[
              AppColors.primaryFixed,
              AppColors.primaryFixedDim,
              AppColors.secondaryContainer,
            ],
            stops: <double>[0, 0.56, 1],
          ),
          border: Border.all(
            color: AppColors.surfaceContainerLowest.withValues(alpha: 0.9),
          ),
          boxShadow: AppShadows.standard.card,
        ),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(radii.md),
                    color: AppColors.surfaceContainerLowest.withValues(
                      alpha: 0.6,
                    ),
                  ),
                  child: const Icon(
                    MingCuteIcons.mgc_certificate_line,
                    size: 19,
                    color: AppColors.onPrimaryContainer,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        'CREDENCIALES DE A BORDO',
                        style: AppTypography.microLabel.copyWith(
                          color: AppColors.onPrimaryContainer,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Revisá la información antes de guardar tu perfil definitivo.',
                        style: AppTypography.bodyMd.copyWith(
                          fontSize: 11.5,
                          height: 15 / 11.5,
                          color: AppColors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(radii.full),
                  ),
                  child: Text(
                    'LISTO',
                    style: AppTypography.microLabel.copyWith(
                      color: AppColors.onPrimary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            const Divider(color: AppColors.outlineVariant, height: 1),
            const SizedBox(height: 14),
            _ReviewRow(
              icon: MingCuteIcons.mgc_user_3_line,
              label: 'NOMBRE',
              value: state.name.isNotEmpty ? state.name : 'Sin nombre',
            ),
            const SizedBox(height: 12),
            _ReviewRow(
              icon: MingCuteIcons.mgc_time_line,
              label: 'EDAD',
              value: state.age != null ? '${state.age} años' : 'No especificada',
            ),
            const SizedBox(height: 12),
            _ReviewRow(
              icon: MingCuteIcons.mgc_cake_line,
              label: 'CUMPLEAÑOS',
              value: birthdayStr,
            ),
            const SizedBox(height: 14),
            const Divider(color: AppColors.outlineVariant, height: 1),
            const SizedBox(height: 14),
            _ReviewRow(
              icon: MingCuteIcons.mgc_coin_line,
              label: 'SALDO EFECTIVO',
              value: '${state.cashBalance.toStringAsFixed(2)} Bs.',
            ),
            const SizedBox(height: 12),
            _ReviewRow(
              icon: MingCuteIcons.mgc_bank_card_line,
              label: 'SALDO TARJETA',
              value: '${state.cardBalance.toStringAsFixed(2)} Bs.',
            ),
            const SizedBox(height: 12),
            _ReviewRow(
              icon: MingCuteIcons.mgc_wallet_line,
              label: 'TOTAL INICIAL',
              value: '${totalBalance.toStringAsFixed(2)} Bs.',
              isHighlighted: true,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFooter(
    BuildContext context,
    OnboardingState state,
    OnboardingVm vm,
    bool reduceMotion,
    EdgeInsets padding,
  ) {
    final actions = Row(
      children: <Widget>[
        if (state.step > 0) ...<Widget>[
          AppButton(
            label: 'Atrás',
            variant: AppButtonVariant.text,
            icon: MingCuteIcons.mgc_arrow_left_line,
            expand: false,
            onPressed: state.isSaving ? null : vm.previousStep,
          ),
          const SizedBox(width: 8),
        ],
        Expanded(
          child: AppButton(
            label: state.step == 2
                ? (state.isSaving ? 'Guardando...' : 'Finalizar')
                : 'Continuar',
            variant: AppButtonVariant.filled,
            icon: state.step == 2
                ? MingCuteIcons.mgc_check_circle_fill
                : MingCuteIcons.mgc_arrow_right_line,
            onPressed: state.isSaving
                ? null
                : () => _handleContinue(state, vm),
          ),
        ),
      ],
    );

    final bottomInset = padding.bottom + 16;
    if (reduceMotion) {
      return Padding(
        padding: EdgeInsets.fromLTRB(16, 12, 16, bottomInset),
        child: actions,
      );
    }

    return Padding(
      padding: EdgeInsets.fromLTRB(16, 0, 16, bottomInset),
      child: GlassSurface(
        borderRadius: AppRadii.standard.card,
        padding: const EdgeInsets.all(12),
        child: actions,
      ),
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
    final reduceMotion = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    return Row(
      children: <Widget>[
        for (var i = 0; i < labels.length; i++) ...<Widget>[
          if (i > 0) const SizedBox(width: 8),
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
    final radii = AppRadii.standard;
    final isDone = index < currentStep;
    final isCurrent = index == currentStep;

    final Color background;
    final Color foreground;
    final Color border;
    if (isCurrent) {
      background = AppColors.primary;
      foreground = AppColors.onPrimary;
      border = AppColors.primary;
    } else if (isDone) {
      background = AppColors.tertiaryFixed;
      foreground = AppColors.onTertiaryContainer;
      border = AppColors.tertiary;
    } else {
      background = AppColors.surfaceContainerLowest;
      foreground = AppColors.outline;
      border = AppColors.outlineVariant;
    }

    return Semantics(
      container: true,
      label: 'Paso ${index + 1} de 3: $label',
      selected: isCurrent,
      child: AnimatedContainer(
        key: OnboardingProgressPills.stepKey(index),
        duration:
            reduceMotion ? Duration.zero : AppMotion.standard.state,
        curve: AppMotion.standard.stateCurve,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(radii.full),
          border: Border.all(color: border, width: 1.2),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            Icon(
              isDone || isCurrent
                  ? Icons.circle
                  : Icons.circle_outlined,
              size: isCurrent ? 10 : 8,
              color: foreground,
            ),
            const SizedBox(width: 5),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.labelSm.copyWith(
                  fontSize: 11.5,
                  fontWeight: isCurrent ? FontWeight.w800 : FontWeight.w700,
                  letterSpacing: 0.02 * 11.5,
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

class _OnboardingWashes extends StatelessWidget {
  const _OnboardingWashes();

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          const ColoredBox(color: AppColors.surface),
          _Wash(
            alignment: const Alignment(1.2, -1.0),
            color: AppColors.primaryFixed,
            size: 290,
          ),
          _Wash(
            alignment: const Alignment(-1.2, -0.85),
            color: AppColors.secondaryContainer,
            size: 270,
          ),
          _Wash(
            alignment: const Alignment(0.9, 1.0),
            color: AppColors.tertiaryFixed,
            size: 330,
          ),
          _Wash(
            alignment: const Alignment(-1.0, 0.95),
            color: AppColors.primaryFixedDim,
            size: 330,
          ),
        ],
      ),
    );
  }
}

class _Wash extends StatelessWidget {
  const _Wash({
    required this.alignment,
    required this.color,
    required this.size,
  });

  final Alignment alignment;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: alignment,
      child: SizedBox(
        width: size,
        height: size,
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              colors: <Color>[
                color.withValues(alpha: 0.75),
                color.withValues(alpha: 0),
              ],
              stops: const <double>[0, 0.72],
            ),
          ),
        ),
      ),
    );
  }
}

class _FadeInUp extends StatefulWidget {
  const _FadeInUp({required this.child, this.index = 0});

  final Widget child;
  final int index;

  @override
  State<_FadeInUp> createState() => _FadeInUpState();
}

class _FadeInUpState extends State<_FadeInUp>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _opacity;
  late final Animation<Offset> _offset;
  bool _started = false;

  @override
  void initState() {
    super.initState();
    final motion = AppMotion.standard;
    final delay = motion.stagger * widget.index;
    final total = motion.page + delay;
    _controller = AnimationController(vsync: this, duration: total);
    final start = delay.inMilliseconds / total.inMilliseconds;
    final curved = CurvedAnimation(
      parent: _controller,
      curve: Interval(
        start.clamp(0.0, 0.99),
        1.0,
        curve: motion.pageCurve,
      ),
    );
    _opacity = curved.drive(Tween<double>(begin: 0, end: 1));
    _offset = curved.drive(
      Tween<Offset>(begin: const Offset(0, 0.06), end: Offset.zero),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (reduceMotion) {
      _controller.value = 1;
    } else if (!_started) {
      _started = true;
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _opacity,
      child: SlideTransition(position: _offset, child: widget.child),
    );
  }
}

class _CardHeader extends StatelessWidget {
  const _CardHeader({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final radii = AppRadii.standard;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(radii.md),
            color: AppColors.primaryFixed,
          ),
          child: Icon(
            icon,
            size: 19,
            color: AppColors.onPrimaryContainer,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                title,
                style: AppTypography.headlineSm.copyWith(
                  fontSize: 16,
                  height: 19 / 16,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.025 * 16,
                  color: AppColors.onSurface,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: AppTypography.bodyMd.copyWith(
                  fontSize: 11.5,
                  height: 15 / 11.5,
                  color: AppColors.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _BirthdayField extends StatelessWidget {
  const _BirthdayField({
    required this.selectedDate,
    required this.onTap,
  });

  final DateTime? selectedDate;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final radii = AppRadii.standard;
    final hasDate = selectedDate != null;
    final text = hasDate
        ? '${selectedDate!.day.toString().padLeft(2, '0')}/${selectedDate!.month.toString().padLeft(2, '0')}/${selectedDate!.year}'
        : 'Seleccionar fecha';

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Text(
            'FECHA DE NACIMIENTO',
            style: AppTypography.labelSm.copyWith(
              fontSize: 11.5,
              height: 16 / 11.5,
              fontWeight: FontWeight.w700,
              color: AppColors.onSurfaceVariant,
            ),
          ),
        ),
        PressScale(
          semanticLabel: 'Seleccionar fecha de nacimiento',
          onTap: onTap,
          child: Container(
            height: 46,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              color: AppColors.surfaceContainerLowest,
              borderRadius: BorderRadius.circular(radii.lg),
              border: Border.all(color: AppColors.outlineVariant),
            ),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    text,
                    style: AppTypography.bodyLg.copyWith(
                      fontWeight:
                          hasDate ? FontWeight.w600 : FontWeight.w500,
                      color: hasDate
                          ? AppColors.onSurface
                          : AppColors.outline,
                    ),
                  ),
                ),
                const Icon(
                  MingCuteIcons.mgc_calendar_line,
                  size: 18,
                  color: AppColors.onSurfaceVariant,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _BalanceField extends StatelessWidget {
  const _BalanceField({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.background,
    required this.foreground,
    required this.controller,
    required this.semanticLabel,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Color background;
  final Color foreground;
  final TextEditingController controller;
  final String semanticLabel;

  @override
  Widget build(BuildContext context) {
    final radii = AppRadii.standard;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(radii.lg),
        border: Border.all(
          color: AppColors.outlineVariant.withValues(alpha: 0.5),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(10),
                  color: background,
                ),
                child: Icon(icon, size: 17, color: foreground),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      title,
                      style: AppTypography.bodyLg.copyWith(
                        fontSize: 13,
                        height: 15 / 13,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.015 * 13,
                        color: AppColors.onSurface,
                      ),
                    ),
                    Text(
                      subtitle,
                      style: AppTypography.bodyMd.copyWith(
                        fontSize: 10.5,
                        height: 13 / 10.5,
                        color: AppColors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          AppTextField(
            controller: controller,
            hint: '0.00',
            prefixText: 'Bs.',
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            semanticLabel: semanticLabel,
          ),
        ],
      ),
    );
  }
}

class _CategoryChips extends StatelessWidget {
  const _CategoryChips();

  static const List<(String, bool)> _categories = <(String, bool)>[
    ('Comida', false),
    ('Transporte', false),
    ('Entretenimiento', false),
    ('Servicios', false),
    ('Salud', false),
    ('Salario', true),
    ('Freelance', true),
  ];

  @override
  Widget build(BuildContext context) {
    final radii = AppRadii.standard;
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: <Widget>[
        for (final (name, isIncome) in _categories)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: isIncome
                  ? AppColors.tertiaryFixed
                  : AppColors.secondaryContainer,
              borderRadius: BorderRadius.circular(radii.full),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Container(
                  width: 6,
                  height: 6,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: (isIncome
                            ? AppColors.onTertiaryContainer
                            : AppColors.onSecondaryFixedVariant)
                        .withValues(alpha: 0.55),
                  ),
                ),
                const SizedBox(width: 5),
                Text(
                  name,
                  style: AppTypography.labelSm.copyWith(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: isIncome
                        ? AppColors.onTertiaryContainer
                        : AppColors.onSecondaryFixedVariant,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _ReviewRow extends StatelessWidget {
  const _ReviewRow({
    required this.icon,
    required this.label,
    required this.value,
    this.isHighlighted = false,
  });

  final IconData icon;
  final String label;
  final String value;
  final bool isHighlighted;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Container(
          width: 30,
          height: 30,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            color: AppColors.surfaceContainerLowest.withValues(alpha: 0.6),
          ),
          child: Icon(
            icon,
            size: 16,
            color: AppColors.onPrimaryContainer,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                label,
                style: AppTypography.labelCard.copyWith(
                  fontSize: 9.5,
                  letterSpacing: 0.1 * 9.5,
                  color: AppColors.onPrimaryContainer,
                ),
              ),
              const SizedBox(height: 1),
              Text(
                value,
                style: AppTypography.bodyLg.copyWith(
                  fontSize: isHighlighted ? 17 : 13,
                  fontWeight:
                      isHighlighted ? FontWeight.w800 : FontWeight.w700,
                  letterSpacing: isHighlighted ? -0.02 * 17 : 0,
                  color: AppColors.onPrimaryFixed,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
