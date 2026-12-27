import 'package:flutter/material.dart';
import 'package:flutter/services.dart'
    show Clipboard, ClipboardData, SystemUiOverlayStyle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:ming_cute_icons/ming_cute_icons.dart';
import 'package:vessel_app/shared/avatar/avatar_catalog.dart';
import 'package:vessel_app/shared/avatar/avatar_composer.dart';
import 'package:vessel_app/shared/avatar/avatar_providers.dart';
import 'package:vessel_app/shared/ui/app_system_ui.dart';
import 'package:vessel_app/shared/ui/faro_tokens.dart';
import '../models/settings_state.dart';
import '../viewmodel/settings_vm.dart';
import 'widgets/faro_settings_primitives.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  final TextEditingController _budgetController = TextEditingController();
  bool _budgetError = false;
  int _budgetErrorTrigger = 0;

  final List<String> _availableCurrencies = const <String>[
    'Bs.',
    '\$',
    'USD',
    'EUR',
    '€',
    'S/.',
  ];

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (!mounted) return;
      ref.read(settingsVmProvider.notifier).loadSettings();
    });
  }

  @override
  void dispose() {
    _budgetController.dispose();
    super.dispose();
  }

  void _handleBack() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/home');
    }
  }

  void _handleSaveBudget() {
    final amount = double.tryParse(_budgetController.text.trim());
    if (amount == null || amount <= 0) {
      setState(() {
        _budgetError = true;
        _budgetErrorTrigger++;
      });
      return;
    }
    setState(() => _budgetError = false);
    ref.read(settingsVmProvider.notifier).updateMonthlyBudget(amount);
  }

  void _handleNoLimit() {
    setState(() {
      _budgetController.clear();
      _budgetError = false;
    });
  }

  String _formatBirthday(DateTime? birthday) {
    if (birthday == null) return 'No especificada';
    return '${birthday.day.toString().padLeft(2, '0')}/'
        '${birthday.month.toString().padLeft(2, '0')}/'
        '${birthday.year}';
  }

  String _formatLimit(double amount) {
    if (amount == amount.roundToDouble()) return amount.round().toString();
    return amount.toStringAsFixed(2);
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(settingsVmProvider);
    final outfit =
        ref.watch(avatarOutfitProvider).value ?? defaultOutfit('body_fem');
    final brightness = Theme.of(context).brightness;
    final padding = MediaQuery.paddingOf(context);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppSystemUi.of(brightness),
      child: Scaffold(
        backgroundColor: FaroColors.surface,
        extendBody: true,
        body: Stack(
          children: <Widget>[
            const Positioned.fill(child: FaroSettingsBackdrop()),
            Positioned.fill(
              child: RefreshIndicator(
                onRefresh: () =>
                    ref.read(settingsVmProvider.notifier).loadSettings(),
                color: FaroColors.lavenderDeep,
                backgroundColor: FaroColors.paper,
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: EdgeInsets.fromLTRB(
                    16,
                    padding.top + 14 + 78 + 11,
                    16,
                    padding.bottom + 24,
                  ),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 480),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          FaroSettingsReveal(
                            index: 1,
                            child: _buildAlertArea(state),
                          ),
                          FaroSettingsReveal(
                            index: 2,
                            child: Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: FaroSettingsSpringPop(
                                trigger:
                                    '${state.userProfile?.fullName ?? 'Capitán'}|'
                                    '${state.userProfile?.age ?? 0}|'
                                    '${_formatBirthday(state.userProfile?.birthday)}',
                                child: _buildProfileCard(context, state, outfit),
                              ),
                            ),
                          ),
                          FaroSettingsReveal(
                            index: 3,
                            child: Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: _buildFinanceCard(context, state),
                            ),
                          ),
                          FaroSettingsReveal(
                            index: 4,
                            child: Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: _buildDataSection(context, state),
                            ),
                          ),
                          FaroSettingsReveal(
                            index: 5,
                            child: Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: _buildDangerZone(context, state),
                            ),
                          ),
                          FaroSettingsReveal(
                            index: 6,
                            child: _buildAboutSection(),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              top: padding.top + 14,
              left: 16,
              right: 16,
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 480),
                  child: FaroSettingsReveal(
                    index: 0,
                    child: _buildHeader(context),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return FaroSettingsGlass(
      key: const ValueKey<String>('settings_glass_header'),
      borderRadius: BorderRadius.circular(FaroRadii.card),
      tint: FaroColors.paper.withValues(alpha: 0.58),
      borderColor: FaroColors.ink.withValues(alpha: 0.08),
      blur: FaroGlass.blurSmall,
      boxShadow: <BoxShadow>[
        BoxShadow(
          color: FaroColors.ink.withValues(alpha: 0.55),
          offset: const Offset(0, 16),
          blurRadius: 30,
          spreadRadius: -24,
        ),
        BoxShadow(
          color: FaroColors.purpleDeep.withValues(alpha: 0.22),
          offset: const Offset(0, 18),
          blurRadius: 34,
          spreadRadius: -26,
        ),
      ],
      child: Stack(
        children: <Widget>[
          const Positioned.fill(child: FaroSettingsSheen()),
          Padding(
            padding: const EdgeInsets.fromLTRB(11, 12, 12, 12),
            child: Row(
              children: <Widget>[
                FaroSettingsIconButton(
                  icon: MingCuteIcons.mgc_arrow_left_line,
                  semanticLabel: 'Volver a Inicio',
                  onTap: _handleBack,
                  size: 44,
                  radius: 14,
                  gradient: <Color>[
                    FaroColors.paper.withValues(alpha: 0.88),
                    FaroColors.surfaceContainer.withValues(alpha: 0.78),
                  ],
                  borderColor: FaroColors.paper.withValues(alpha: 0.92),
                  iconColor: FaroColors.ink,
                  boxShadow: <BoxShadow>[
                    BoxShadow(
                      color: FaroColors.ink.withValues(alpha: 0.40),
                      offset: const Offset(0, 8),
                      blurRadius: 14,
                      spreadRadius: -12,
                    ),
                  ],
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Semantics(
                        header: true,
                        child: Text(
                          'Ajustes',
                          style: FaroText.titleScreen.copyWith(
                            fontSize: 21,
                            height: 22 / 21,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -0.735,
                            color: FaroColors.ink,
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Configuración y gestión de bitácora.',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: FaroText.bodySm.copyWith(
                          fontSize: 11,
                          height: 14 / 11,
                          fontWeight: FontWeight.w700,
                          color: FaroColors.ink.withValues(alpha: 0.68),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                const _LocalPill(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAlertArea(SettingsState state) {
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final hasSuccess = state.successMessage != null;
    final hasError = state.errorMessage != null;
    final hasAny = hasSuccess || hasError;

    return Padding(
      padding: EdgeInsets.only(bottom: hasAny ? 10 : 0),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          _buildAlertSlot(
            message: state.successMessage,
            tone: FaroSettingsTone.success,
            closeSemanticLabel: 'Cerrar aviso de éxito',
            reduce: reduce,
          ),
          if (hasSuccess && hasError) const SizedBox(height: 7),
          _buildAlertSlot(
            message: state.errorMessage,
            tone: FaroSettingsTone.error,
            closeSemanticLabel: 'Cerrar aviso de error',
            reduce: reduce,
          ),
        ],
      ),
    );
  }

  Widget _buildAlertSlot({
    required String? message,
    required FaroSettingsTone tone,
    required String closeSemanticLabel,
    required bool reduce,
  }) {
    final Widget child = message == null
        ? const SizedBox.shrink(key: ValueKey<String>('settings_alert_empty'))
        : FaroSettingsAlert(
            key: ValueKey<String>('settings_alert_$tone-$message'),
            message: message,
            tone: tone,
            closeSemanticLabel: closeSemanticLabel,
            onClose: () => ref.read(settingsVmProvider.notifier).clearMessages(),
          );
    return AnimatedSwitcher(
      duration: reduce ? Duration.zero : FaroMotion.sheet,
      reverseDuration: reduce ? Duration.zero : FaroMotion.sheetClose,
      switchInCurve: FaroMotion.sheetCurve,
      switchOutCurve: FaroMotion.ease,
      transitionBuilder: (child, animation) {
        final offset = Tween<Offset>(
          begin: const Offset(0, -0.08),
          end: Offset.zero,
        ).animate(animation);
        return SlideTransition(position: offset, child: child);
      },
      child: child,
    );
  }

  Widget _buildProfileCard(
    BuildContext context,
    SettingsState state,
    AvatarOutfit outfit,
  ) {
    final user = state.userProfile;
    final name = user?.fullName ?? 'Capitán';
    final age = user?.age ?? 0;
    final birthdayStr = _formatBirthday(user?.birthday);

    return FaroSettingsCard(
      key: const ValueKey<String>('settings_profile_card'),
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 13),
      gradientColors: <Color>[
        FaroColors.paper,
        FaroColors.lavender.withValues(alpha: 0.40),
        FaroColors.apricot.withValues(alpha: 0.34),
        FaroColors.mint.withValues(alpha: 0.46),
      ],
      borderColor: FaroColors.paper.withValues(alpha: 0.94),
      child: Row(
        children: <Widget>[
          Semantics(
            button: true,
            label: 'Personalizar avatar',
            child: GestureDetector(
              key: const ValueKey<String>('settings_avatar_tap'),
              behavior: HitTestBehavior.opaque,
              onTap: () => context.push('/settings/avatar'),
              child: FaroSettingsAvatar(size: 68, outfit: outfit),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: FaroText.titleTile.copyWith(
                    fontSize: 23,
                    height: 24 / 23,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.92,
                    color: FaroColors.ink,
                    fontFeatures: const <FontFeature>[
                      FontFeature.tabularFigures(),
                    ],
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  children: <Widget>[
                    const FaroSettingsSquircleIcon(
                      icon: MingCuteIcons.mgc_calendar_line,
                      size: 18,
                      radius: 6,
                      gradient: <Color>[
                        FaroColors.lavender,
                        FaroColors.paper,
                      ],
                      foreground: FaroColors.purpleInk,
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        '$age años • Cumpleaños: $birthdayStr',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: FaroText.bodyMd.copyWith(
                          fontSize: 10.5,
                          height: 14 / 10.5,
                          fontWeight: FontWeight.w700,
                          color: FaroColors.ink.withValues(alpha: 0.68),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          FaroSettingsIconButton(
            icon: MingCuteIcons.mgc_edit_line,
            semanticLabel: 'Editar perfil del capitán',
            onTap: () => _showEditProfileModal(context, state),
            size: 50,
            radius: 16,
            gradient: const <Color>[
              FaroColors.purpleDeep,
              FaroColors.purpleInk,
            ],
            borderColor: FaroColors.paper.withValues(alpha: 0.72),
            iconColor: FaroColors.paper,
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: FaroColors.lavender.withValues(alpha: 0.56),
                blurRadius: 0,
                spreadRadius: 3,
              ),
              BoxShadow(
                color: FaroColors.purpleDeep.withValues(alpha: 0.72),
                offset: const Offset(0, 12),
                blurRadius: 20,
                spreadRadius: -12,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildFinanceCard(BuildContext context, SettingsState state) {
    final budget = state.monthlyBudget;
    return FaroSettingsCard(
      key: const ValueKey<String>('settings_finance_card'),
      gradientColors: <Color>[
        FaroColors.paper,
        FaroColors.lavender.withValues(alpha: 0.34),
        FaroColors.mint.withValues(alpha: 0.18),
      ],
      borderColor: FaroColors.paper.withValues(alpha: 0.94),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              FaroSettingsSquircleIcon(
                icon: Icons.account_balance_wallet_rounded,
                size: 34,
                radius: 12,
                gradient: <Color>[
                  FaroColors.butter,
                  FaroColors.paper,
                  FaroColors.lavender,
                ],
                foreground: FaroColors.faceInk,
                boxShadow: <BoxShadow>[
                  BoxShadow(
                    color: FaroColors.lavenderDeep.withValues(alpha: 0.75),
                    offset: Offset(0, 8),
                    blurRadius: 14,
                    spreadRadius: -12,
                  ),
                ],
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(
                    'Finanzas',
                    style: FaroText.titleSection.copyWith(
                      fontSize: 17,
                      height: 20 / 17,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -0.425,
                      color: FaroColors.ink,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              _NoLimitChip(onTap: _handleNoLimit),
            ],
          ),
          const SizedBox(height: 10),
          FaroSettingsFieldLabel(
            label: 'Límite mensual (Paz Mental)',
            icon: Icons.account_balance_wallet_rounded,
            iconGradient: const <Color>[
              FaroColors.butter,
              FaroColors.apricot,
            ],
            iconForeground: FaroColors.faceInk,
            trailing: budget == null
                ? null
                : Container(
                    height: 22,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: FaroColors.paper.withValues(alpha: 0.72),
                      borderRadius: BorderRadius.circular(FaroRadii.full),
                      border: Border.all(
                        color: FaroColors.lavenderDeep.withValues(alpha: 0.20),
                      ),
                    ),
                    child: Text(
                      '${state.currencySymbol} ${_formatLimit(budget.limitAmount)}',
                      style: FaroText.labelXs.copyWith(
                        fontSize: 9.5,
                        height: 12 / 9.5,
                        fontWeight: FontWeight.w800,
                        color: FaroColors.purpleInk,
                        fontFeatures: const <FontFeature>[
                          FontFeature.tabularFigures(),
                        ],
                      ),
                    ),
                  ),
          ),
          const SizedBox(height: 7),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: <Widget>[
              Expanded(
                child: FaroSettingsTextField(
                  key: const ValueKey<String>('settings_budget_field'),
                  controller: _budgetController,
                  hint: '1000',
                  prefixText: state.currencySymbol,
                  prefixIcon: Icons.paid_outlined,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  semanticLabel: 'Límite mensual (Paz Mental)',
                  invalid: _budgetError,
                  onChanged: (value) {
                    if (_budgetError) {
                      setState(() => _budgetError = false);
                    }
                  },
                ),
              ),
              const SizedBox(width: 8),
              FaroSettingsButton(
                label: 'Guardar',
                variant: FaroSettingsButtonVariant.solid,
                icon: MingCuteIcons.mgc_check_circle_line,
                expand: false,
                height: 48,
                onPressed: _handleSaveBudget,
              ),
            ],
          ),
          if (_budgetError) ...<Widget>[
            const SizedBox(height: 8),
            FaroSettingsErrorShake(
              trigger: _budgetErrorTrigger,
              shakeKey: const ValueKey<String>('settings_budget_error_shake'),
              child: const FaroSettingsAlert(
                message: 'Ingresá un monto de presupuesto válido.',
                tone: FaroSettingsTone.error,
              ),
            ),
          ],
          const SizedBox(height: 12),
          const FaroSettingsFieldLabel(
            label: 'Símbolo de moneda',
            icon: Icons.paid_outlined,
            iconGradient: <Color>[FaroColors.lavender, FaroColors.paper],
            iconForeground: FaroColors.purpleInk,
          ),
          const SizedBox(height: 7),
          Wrap(
            spacing: 6,
            runSpacing: 4,
            children: _availableCurrencies.map((symbol) {
              final isSelected = state.currencySymbol == symbol;
              return FaroSettingsCurrencyChip(
                symbol: symbol,
                selected: isSelected,
                onTap: () => ref
                    .read(settingsVmProvider.notifier)
                    .updateCurrencySymbol(symbol),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildDataSection(BuildContext context, SettingsState state) {
    final showDbSkeleton = state.isLoading && state.dbSizeBytes == 0;
    return FaroSettingsCard(
      key: const ValueKey<String>('settings_data_card'),
      padding: const EdgeInsets.fromLTRB(13, 13, 13, 13),
      gradientColors: <Color>[
        FaroColors.paper,
        FaroColors.lavender.withValues(alpha: 0.40),
        FaroColors.mint.withValues(alpha: 0.46),
      ],
      borderColor: FaroColors.paper.withValues(alpha: 0.94),
      boxShadow: <BoxShadow>[
        ...FaroShadows.card,
        BoxShadow(
          color: FaroColors.mintDeep.withValues(alpha: 0.42),
          offset: const Offset(0, 18),
          blurRadius: 34,
          spreadRadius: -26,
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              FaroSettingsSquircleIcon(
                icon: MingCuteIcons.mgc_storage_line,
                size: 34,
                radius: 12,
                gradient: <Color>[
                  FaroColors.lavender,
                  FaroColors.paper,
                  FaroColors.butter,
                ],
                foreground: FaroColors.purpleInk,
                boxShadow: <BoxShadow>[
                  BoxShadow(
                    color: FaroColors.lavenderDeep.withValues(alpha: 0.75),
                    offset: Offset(0, 8),
                    blurRadius: 14,
                    spreadRadius: -12,
                  ),
                ],
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(
                    'Datos y respaldo',
                    style: FaroText.titleSection.copyWith(
                      fontSize: 17,
                      height: 20 / 17,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -0.425,
                      color: FaroColors.ink,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                height: 30,
                padding: const EdgeInsets.only(left: 6, right: 11),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: <Color>[
                      FaroColors.paper.withValues(alpha: 0.92),
                      FaroColors.mint.withValues(alpha: 0.70),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(FaroRadii.full),
                  border: Border.all(
                    color: FaroColors.mintDeep.withValues(alpha: 0.24),
                  ),
                  boxShadow: <BoxShadow>[
                    BoxShadow(
                      color: FaroColors.mintDeep.withValues(alpha: 0.5),
                      offset: const Offset(0, 8),
                      blurRadius: 14,
                      spreadRadius: -12,
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Container(
                      width: 20,
                      height: 20,
                      decoration: BoxDecoration(
                        color: FaroColors.paper,
                        borderRadius: BorderRadius.circular(7),
                        border: Border.all(
                          color: FaroColors.mintDeep.withValues(alpha: 0.18),
                        ),
                      ),
                      child: const Center(
                        child: Icon(
                          MingCuteIcons.mgc_check_circle_line,
                          size: 12,
                          color: FaroColors.mintInk,
                        ),
                      ),
                    ),
                    const SizedBox(width: 5),
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: FaroColors.butter,
                        border: Border.all(
                          color: FaroColors.orangeDeep.withValues(alpha: 0.55),
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      '100% Local-First',
                      style: FaroText.microLabel.copyWith(
                        fontSize: 9.5,
                        height: 12 / 9.5,
                        letterSpacing: 0.14,
                        fontWeight: FontWeight.w800,
                        color: FaroColors.mintInk,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          FaroSettingsActionTile(
            title: 'Exportar copia de seguridad',
            subtitle: 'Guarda todas las tablas en JSON o CSV',
            icon: MingCuteIcons.mgc_download_2_line,
            iconGradient: const <Color>[
              FaroColors.lavender,
              FaroColors.paper,
              FaroColors.lavenderDeep,
            ],
            iconForeground: FaroColors.purpleInk,
            backgroundGradient: <Color>[
              FaroColors.paper,
              FaroColors.lavender.withValues(alpha: 0.52),
              FaroColors.purpleTint.withValues(alpha: 0.44),
            ],
            shadowColor: FaroColors.lavenderDeep,
            onTap: () => _handleExportBackupJson(context),
          ),
          const SizedBox(height: 8),
          FaroSettingsActionTile(
            title: 'Exportar transacciones (CSV)',
            subtitle:
                'Genera un archivo tabular para Excel o bitácoras externas',
            icon: MingCuteIcons.mgc_file_export_line,
            iconGradient: const <Color>[
              FaroColors.butter,
              FaroColors.peach,
            ],
            iconForeground: FaroColors.faceInk,
            backgroundGradient: <Color>[
              FaroColors.paper,
              FaroColors.butter.withValues(alpha: 0.54),
              FaroColors.peach.withValues(alpha: 0.46),
            ],
            shadowColor: FaroColors.orangeDeep,
            onTap: () => _handleExportTransactionsCsv(context),
          ),
          const SizedBox(height: 8),
          FaroSettingsActionTile(
            title: 'Restaurar copia de seguridad',
            subtitle: 'Restaura un respaldo JSON con validación',
            icon: MingCuteIcons.mgc_upload_2_line,
            iconGradient: const <Color>[
              FaroColors.mint,
              FaroColors.paper,
              FaroColors.mintDeep,
            ],
            iconForeground: FaroColors.mintInk,
            backgroundGradient: <Color>[
              FaroColors.paper,
              FaroColors.mint.withValues(alpha: 0.56),
              FaroColors.surfaceContainerHigh.withValues(alpha: 0.50),
            ],
            shadowColor: FaroColors.mintDeep,
            onTap: () => _showRestoreJsonModal(context),
          ),
          const SizedBox(height: 10),
          Semantics(
            container: true,
            label: 'Tamaño en disco SQLite',
            child: Container(
              padding: const EdgeInsets.fromLTRB(11, 11, 12, 11),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: <Color>[
                    FaroColors.surfaceContainer.withValues(alpha: 0.92),
                    FaroColors.paper.withValues(alpha: 0.86),
                  ],
                ),
                borderRadius: BorderRadius.circular(FaroRadii.lg),
                border: Border.all(
                  color: FaroColors.paper.withValues(alpha: 0.95),
                ),
                boxShadow: <BoxShadow>[
                  BoxShadow(
                    color: FaroColors.purpleDeep.withValues(alpha: 0.55),
                    offset: const Offset(0, 12),
                    blurRadius: 22,
                    spreadRadius: -20,
                  ),
                ],
              ),
              child: Row(
                children: <Widget>[
                  const FaroSettingsSquircleIcon(
                    icon: MingCuteIcons.mgc_storage_line,
                    size: 42,
                    radius: 14,
                    gradient: <Color>[
                      FaroColors.mint,
                      FaroColors.paper,
                      FaroColors.mintDeep,
                    ],
                    foreground: FaroColors.mintInk,
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Text(
                          'Tamaño en disco (SQLite)',
                          style: FaroText.bodyMd.copyWith(
                            fontSize: 12.5,
                            height: 16 / 12.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.1,
                            color: FaroColors.ink,
                          ),
                        ),
                        if (showDbSkeleton) ...<Widget>[
                          const SizedBox(height: 6),
                          const FaroSettingsShimmer(
                            width: 96,
                            height: 9,
                            radius: 6,
                            semanticLabel: 'Cargando tamaño de base de datos',
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  if (showDbSkeleton)
                    Text(
                      'Calculando…',
                      style: FaroText.bodyMd.copyWith(
                        fontSize: 10.5,
                        height: 14 / 10.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.4,
                        color: FaroColors.muted,
                      ),
                    )
                  else
                    Container(
                      height: 34,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: FaroColors.paper,
                        borderRadius: BorderRadius.circular(FaroRadii.full),
                        border: Border.all(
                          color: FaroColors.lavenderDeep.withValues(alpha: 0.28),
                        ),
                        boxShadow: <BoxShadow>[
                          BoxShadow(
                            color: FaroColors.lavender.withValues(alpha: 0.40),
                            blurRadius: 0,
                            spreadRadius: 3,
                          ),
                          BoxShadow(
                            color: FaroColors.lavenderDeep.withValues(
                              alpha: 0.45,
                            ),
                            offset: const Offset(0, 8),
                            blurRadius: 14,
                            spreadRadius: -12,
                          ),
                        ],
                      ),
                      child: Text(
                        state.formattedDbSize,
                        style: FaroText.bodyMd.copyWith(
                          fontSize: 15,
                          height: 18 / 15,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -0.3,
                          color: FaroColors.ink,
                          fontFeatures: const <FontFeature>[
                            FontFeature.tabularFigures(),
                          ],
                        ),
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

  Widget _buildDangerZone(BuildContext context, SettingsState state) {
    return FaroSettingsDangerCard(
      key: const ValueKey<String>('settings_danger_zone'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              FaroSettingsSquircleIcon(
                icon: MingCuteIcons.mgc_alert_line,
                size: 32,
                radius: 12,
                gradient: <Color>[
                  FaroColors.paper,
                  FaroColors.pinkSoft,
                ],
                foreground: FaroColors.rose,
                boxShadow: <BoxShadow>[
                  BoxShadow(
                    color: FaroColors.pinkInk.withValues(alpha: 0.5),
                    offset: Offset(0, 8),
                    blurRadius: 14,
                    spreadRadius: -12,
                  ),
                ],
              ),
              const SizedBox(width: 8),
              Semantics(
                header: true,
                child: Text(
                  'Zona de peligro',
                  style: FaroText.titleSection.copyWith(
                    fontSize: 13,
                    height: 16 / 13,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.13,
                    color: FaroColors.pinkInk,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'El reinicio de fábrica borrará permanentemente todas tus transacciones, sesiones de enfoque, diario y metas.',
            style: FaroText.bodyMd.copyWith(
              fontSize: 11.5,
              height: 15.5 / 11.5,
              fontWeight: FontWeight.w700,
              color: FaroColors.pinkInk,
            ),
          ),
          const SizedBox(height: 11),
          FaroSettingsButton(
            label: 'Restablecer de Fábrica',
            variant: FaroSettingsButtonVariant.danger,
            icon: MingCuteIcons.mgc_delete_2_line,
            onPressed: () => _showFactoryResetConfirmation(context, state),
          ),
        ],
      ),
    );
  }

  Widget _buildAboutSection() {
    return FaroSettingsCard(
      key: const ValueKey<String>('settings_about_card'),
      gradientColors: <Color>[
        FaroColors.paper,
        FaroColors.lavender.withValues(alpha: 0.24),
        FaroColors.mint.withValues(alpha: 0.20),
      ],
      borderColor: FaroColors.paper.withValues(alpha: 0.94),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              FaroSettingsSquircleIcon(
                icon: MingCuteIcons.mgc_sailboat_line,
                size: 34,
                radius: 12,
                gradient: <Color>[
                  FaroColors.mint,
                  FaroColors.paper,
                  FaroColors.lavender,
                ],
                foreground: FaroColors.mintInk,
                boxShadow: <BoxShadow>[
                  BoxShadow(
                    color: FaroColors.mintDeep.withValues(alpha: 0.65),
                    offset: Offset(0, 8),
                    blurRadius: 14,
                    spreadRadius: -12,
                  ),
                ],
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(
                    'Acerca de la Bitácora',
                    style: FaroText.titleSection.copyWith(
                      fontSize: 17,
                      height: 20 / 17,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -0.425,
                      color: FaroColors.ink,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                height: 28,
                padding: const EdgeInsets.only(left: 6, right: 10),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: <Color>[
                      FaroColors.paper,
                      FaroColors.lavender.withValues(alpha: 0.78),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(FaroRadii.full),
                  border: Border.all(
                    color: FaroColors.lavenderDeep.withValues(alpha: 0.24),
                  ),
                  boxShadow: <BoxShadow>[
                    BoxShadow(
                      color: FaroColors.lavenderDeep.withValues(alpha: 0.55),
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
                      width: 18,
                      height: 18,
                      decoration: BoxDecoration(
                        color: FaroColors.lavender,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: const Center(
                        child: Icon(
                          MingCuteIcons.mgc_check_circle_line,
                          size: 11,
                          color: FaroColors.purpleInk,
                        ),
                      ),
                    ),
                    const SizedBox(width: 5),
                    Text(
                      'v1.0.0',
                      style: FaroText.microLabel.copyWith(
                        fontSize: 10,
                        height: 13 / 10,
                        letterSpacing: 0,
                        fontWeight: FontWeight.w800,
                        color: FaroColors.purpleInk,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.fromLTRB(10, 11, 11, 11),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: <Color>[
                  FaroColors.surfaceContainer.withValues(alpha: 0.86),
                  FaroColors.paper.withValues(alpha: 0.80),
                ],
              ),
              borderRadius: BorderRadius.circular(FaroRadii.squircle),
              border: Border.all(
                color: FaroColors.ink.withValues(alpha: 0.06),
              ),
              boxShadow: <BoxShadow>[
                BoxShadow(
                  color: FaroColors.ink.withValues(alpha: 0.42),
                  offset: const Offset(0, 10),
                  blurRadius: 16,
                  spreadRadius: -16,
                ),
              ],
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                FaroSettingsSquircleIcon(
                  icon: MingCuteIcons.mgc_quill_pen_line,
                  size: 34,
                  radius: 12,
                  gradient: <Color>[
                    FaroColors.mint,
                    FaroColors.paper,
                    FaroColors.lavender,
                  ],
                  foreground: FaroColors.mintInk,
                  boxShadow: <BoxShadow>[
                    BoxShadow(
                      color: FaroColors.mintDeep.withValues(alpha: 0.65),
                      offset: Offset(0, 8),
                      blurRadius: 14,
                      spreadRadius: -12,
                    ),
                  ],
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Vessel opera de manera 100% autónoma en tu dispositivo. Tu tesorería, diario, metas y agenda nunca abandonan tu puerto sin tu consentimiento explícito.',
                    style: FaroText.bodyMd.copyWith(
                      fontSize: 11.5,
                      height: 17 / 11.5,
                      fontWeight: FontWeight.w700,
                      color: FaroColors.ink.withValues(alpha: 0.72),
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

  Future<void> _handleExportBackupJson(BuildContext context) async {
    final result =
        await ref.read(settingsVmProvider.notifier).exportBackupJson();
    if (result == null || !context.mounted) return;
    final jsonStr = result.$1;
    final filePath = result.$2;

    await FaroSettingsSheet.show<void>(
      context,
      title: 'Copia de seguridad generada',
      leadingIcon: MingCuteIcons.mgc_check_circle_line,
      leadingBackground: FaroColors.mint,
      leadingForeground: FaroColors.mintInk,
      builder: (sheetContext) {
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Container(
              padding: const EdgeInsets.all(11),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: <Color>[
                    FaroColors.paper,
                    FaroColors.paper.withValues(alpha: 0.98),
                  ],
                ),
                borderRadius: BorderRadius.circular(FaroRadii.lg),
                border: Border.all(
                  color: FaroColors.paper.withValues(alpha: 0.95),
                ),
                boxShadow: <BoxShadow>[
                  BoxShadow(
                    color: FaroColors.lavender.withValues(alpha: 0.18),
                    blurRadius: 0,
                    spreadRadius: 4,
                  ),
                  BoxShadow(
                    color: FaroColors.ink.withValues(alpha: 0.42),
                    offset: const Offset(0, 14),
                    blurRadius: 26,
                    spreadRadius: -22,
                  ),
                ],
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  const FaroSettingsSquircleIcon(
                    icon: MingCuteIcons.mgc_storage_line,
                    size: 30,
                    radius: 10,
                    gradient: <Color>[
                      FaroColors.lavender,
                      FaroColors.paper,
                    ],
                    foreground: FaroColors.purpleInk,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'El archivo de respaldo fue guardado localmente en:\n$filePath',
                      style: FaroText.bodyMd.copyWith(
                        fontSize: 11.5,
                        height: 17 / 11.5,
                        fontWeight: FontWeight.w700,
                        color: FaroColors.ink,
                        fontFeatures: const <FontFeature>[
                          FontFeature.tabularFigures(),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: <Color>[
                    FaroColors.paper.withValues(alpha: 0.96),
                    FaroColors.paper,
                  ],
                ),
                borderRadius: BorderRadius.circular(FaroRadii.xl),
                border: Border.all(
                  color: FaroColors.paper.withValues(alpha: 0.95),
                ),
                boxShadow: <BoxShadow>[
                  BoxShadow(
                    color: FaroColors.lavender.withValues(alpha: 0.18),
                    blurRadius: 0,
                    spreadRadius: 4,
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      const FaroSettingsSquircleIcon(
                        icon: MingCuteIcons.mgc_file_export_line,
                        size: 22,
                        radius: 8,
                        background: FaroColors.lavender,
                        foreground: FaroColors.purpleInk,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Contenido JSON',
                        style: FaroText.microLabel.copyWith(
                          fontSize: 10,
                          height: 13 / 10,
                          letterSpacing: 1.4,
                          color: FaroColors.ink.withValues(alpha: 0.72),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 9),
                  Container(
                    padding: const EdgeInsets.fromLTRB(11, 10, 11, 10),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: <Color>[
                          FaroColors.surfaceContainer.withValues(alpha: 0.85),
                          FaroColors.paper.withValues(alpha: 0.92),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(FaroRadii.md),
                      border: Border.all(
                        color: FaroColors.ink.withValues(alpha: 0.06),
                      ),
                    ),
                    child: Text(
                      jsonStr,
                      maxLines: 8,
                      overflow: TextOverflow.ellipsis,
                      style: FaroText.bodySm.copyWith(
                        fontSize: 10,
                        height: 1.5,
                        fontWeight: FontWeight.w700,
                        color: FaroColors.ink,
                        fontFeatures: const <FontFeature>[
                          FontFeature.tabularFigures(),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            FaroSettingsButton(
              label: 'Copiar contenido JSON',
              variant: FaroSettingsButtonVariant.primary,
              icon: MingCuteIcons.mgc_copy_line,
              height: 50,
              onPressed: () {
                Clipboard.setData(ClipboardData(text: jsonStr));
                Navigator.of(sheetContext).pop();
                FaroSettingsSnackBar.show(
                  context,
                  message: 'JSON copiado al portapapeles.',
                  tone: FaroSettingsTone.success,
                );
              },
            ),
          ],
        );
      },
    );
  }

  Future<void> _handleExportTransactionsCsv(BuildContext context) async {
    final result =
        await ref.read(settingsVmProvider.notifier).exportTransactionsCsv();
    if (result == null || !context.mounted) return;
    FaroSettingsSnackBar.show(
      context,
      message: 'CSV guardado en: ${result.$2}',
      tone: FaroSettingsTone.success,
    );
  }

  Future<void> _showEditProfileModal(
    BuildContext context,
    SettingsState state,
  ) async {
    final nameController = TextEditingController(
      text: state.userProfile?.fullName ?? '',
    );
    final ageController = TextEditingController(
      text: state.userProfile != null ? '${state.userProfile!.age}' : '',
    );
    DateTime selectedDate = state.userProfile?.birthday ??
        DateTime.now().subtract(const Duration(days: 365 * 20));
    String? sheetError;
    String? errorField;
    int errorTrigger = 0;

    final outfit =
        ref.read(avatarOutfitProvider).value ?? defaultOutfit('body_fem');
    await FaroSettingsSheet.show<void>(
      context,
      title: 'Editar perfil del capitán',
      leading: FaroSettingsSheetAvatar(outfit: outfit),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (modalContext, setModalState) {
            final reduce =
                MediaQuery.maybeOf(modalContext)?.disableAnimations ?? false;
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                FaroSettingsFieldCard(
                  label: 'Nombre completo',
                  icon: MingCuteIcons.mgc_edit_line,
                  iconGradient: const <Color>[
                    FaroColors.lavender,
                    FaroColors.paper,
                  ],
                  iconForeground: FaroColors.purpleInk,
                  invalid: errorField == 'name',
                  child: FaroSettingsTextField(
                    controller: nameController,
                    hint: 'Capitán',
                    semanticLabel: 'Nombre completo',
                    invalid: errorField == 'name',
                    onChanged: (_) {
                      if (sheetError != null) {
                        setModalState(() {
                          sheetError = null;
                          errorField = null;
                        });
                      }
                    },
                  ),
                ),
                const SizedBox(height: 8),
                FaroSettingsFieldCard(
                  label: 'Edad',
                  icon: MingCuteIcons.mgc_sailboat_line,
                  iconGradient: const <Color>[
                    FaroColors.butter,
                    FaroColors.apricot,
                  ],
                  iconForeground: FaroColors.faceInk,
                  invalid: errorField == 'age',
                  child: FaroSettingsTextField(
                    controller: ageController,
                    hint: '32',
                    keyboardType: TextInputType.number,
                    semanticLabel: 'Edad',
                    invalid: errorField == 'age',
                    onChanged: (_) {
                      if (sheetError != null) {
                        setModalState(() {
                          sheetError = null;
                          errorField = null;
                        });
                      }
                    },
                  ),
                ),
                const SizedBox(height: 8),
                FaroSettingsPressable(
                  onTap: () async {
                    final picked = await showFaroSettingsDatePicker(
                      modalContext,
                      initialDate: selectedDate,
                      firstDate: DateTime(1900),
                      lastDate: DateTime.now(),
                    );
                    if (picked != null && modalContext.mounted) {
                      setModalState(() => selectedDate = picked);
                    }
                  },
                  scale: 0.985,
                  semanticLabel: 'Seleccionar fecha de nacimiento',
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 60),
                    padding: const EdgeInsets.fromLTRB(10, 9, 12, 9),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: <Color>[
                          FaroColors.lavender.withValues(alpha: 0.34),
                          FaroColors.paper.withValues(alpha: 0.94),
                          FaroColors.paper,
                        ],
                        stops: const <double>[0, 0.62, 1],
                      ),
                      borderRadius: BorderRadius.circular(FaroRadii.lg),
                      border: Border.all(
                        color: FaroColors.ink.withValues(alpha: 0.10),
                      ),
                      boxShadow: <BoxShadow>[
                        BoxShadow(
                          color: FaroColors.ink.withValues(alpha: 0.42),
                          offset: const Offset(0, 14),
                          blurRadius: 26,
                          spreadRadius: -24,
                        ),
                      ],
                    ),
                    child: Row(
                      children: <Widget>[
                        const FaroSettingsSquircleIcon(
                          icon: MingCuteIcons.mgc_calendar_line,
                          size: 28,
                          radius: 10,
                          background: FaroColors.mint,
                          foreground: FaroColors.mintInk,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              Text(
                                'Fecha de nacimiento',
                                style: FaroText.bodyMd.copyWith(
                                  fontSize: 10,
                                  height: 13 / 10,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.8,
                                  color: FaroColors.ink.withValues(alpha: 0.74),
                                ),
                              ),
                              const SizedBox(height: 4),
                              AnimatedContainer(
                                duration: reduce
                                    ? Duration.zero
                                    : FaroMotion.state,
                                curve: FaroMotion.ease,
                                height: 26,
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 10),
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: FaroColors.paper,
                                  borderRadius:
                                      BorderRadius.circular(FaroRadii.full),
                                  border: Border.all(
                                    color: FaroColors.lavenderDeep.withValues(
                                      alpha: 0.22,
                                    ),
                                  ),
                                  boxShadow: <BoxShadow>[
                                    BoxShadow(
                                      color: FaroColors.ink.withValues(
                                        alpha: 0.4,
                                      ),
                                      offset: const Offset(0, 8),
                                      blurRadius: 14,
                                      spreadRadius: -12,
                                    ),
                                  ],
                                ),
                                child: Text(
                                  '${selectedDate.day.toString().padLeft(2, '0')}/'
                                  '${selectedDate.month.toString().padLeft(2, '0')}/'
                                  '${selectedDate.year}',
                                  style: FaroText.bodyMd.copyWith(
                                    fontSize: 13,
                                    height: 1,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 0.26,
                                    color: FaroColors.purpleInk,
                                    fontFeatures: const <FontFeature>[
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          width: 30,
                          height: 30,
                          decoration: BoxDecoration(
                            color: FaroColors.paper.withValues(alpha: 0.78),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: FaroColors.lavenderDeep.withValues(
                                alpha: 0.18,
                              ),
                            ),
                          ),
                          child: const Center(
                            child: Icon(
                              MingCuteIcons.mgc_arrow_right_line,
                              size: 16,
                              color: FaroColors.purpleInk,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (sheetError != null) ...<Widget>[
                  const SizedBox(height: 10),
                  FaroSettingsErrorShake(
                    trigger: errorTrigger,
                    shakeKey: const ValueKey<String>(
                      'settings_profile_error_shake',
                    ),
                    child: FaroSettingsAlert(
                      message: sheetError!,
                      tone: FaroSettingsTone.error,
                    ),
                  ),
                ],
                const SizedBox(height: 18),
                FaroSettingsButton(
                  label: 'Actualizar Perfil',
                  variant: FaroSettingsButtonVariant.primary,
                  icon: MingCuteIcons.mgc_check_circle_line,
                  height: 54,
                  onPressed: () async {
                    final name = nameController.text.trim();
                    final age = int.tryParse(ageController.text.trim());
                    if (name.isEmpty) {
                      setModalState(() {
                        sheetError = 'El nombre no puede estar vacío.';
                        errorField = 'name';
                        errorTrigger++;
                      });
                      return;
                    }
                    if (age == null || age < 0) {
                      setModalState(() {
                        sheetError = 'Ingresa una edad válida.';
                        errorField = 'age';
                        errorTrigger++;
                      });
                      return;
                    }
                    final success = await ref
                        .read(settingsVmProvider.notifier)
                        .updateProfile(
                          name: name,
                          birthday: selectedDate,
                          age: age,
                        );
                    if (success && modalContext.mounted) {
                      Navigator.of(modalContext).pop();
                    }
                  },
                ),
              ],
            );
          },
        );
      },
    );
    nameController.dispose();
    ageController.dispose();
  }

  Future<void> _showRestoreJsonModal(BuildContext context) async {
    final jsonController = TextEditingController();
    String? sheetError;
    int errorTrigger = 0;

    await FaroSettingsSheet.show<void>(
      context,
      title: 'Restaurar copia de seguridad',
      leadingIcon: MingCuteIcons.mgc_upload_2_line,
      leadingBackground: FaroColors.lavender,
      leadingForeground: FaroColors.purpleInk,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (modalContext, setModalState) {
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                const FaroSettingsNotice(
                  message:
                      'Pega el contenido JSON de tu respaldo. Advertencia: todos los registros actuales se sobrescribirán de forma atómica.',
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(11),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: <Color>[
                        FaroColors.paper.withValues(alpha: 0.96),
                        FaroColors.paper,
                      ],
                    ),
                    borderRadius: BorderRadius.circular(FaroRadii.xl),
                    border: Border.all(
                      color: sheetError != null
                          ? FaroColors.pinkInk.withValues(alpha: 0.38)
                          : FaroColors.paper.withValues(alpha: 0.95),
                    ),
                    boxShadow: <BoxShadow>[
                      BoxShadow(
                        color: sheetError != null
                            ? FaroColors.pinkInk.withValues(alpha: 0.16)
                            : FaroColors.lavender.withValues(alpha: 0.20),
                        blurRadius: 0,
                        spreadRadius: 4,
                      ),
                      BoxShadow(
                        color: FaroColors.ink.withValues(alpha: 0.45),
                        offset: const Offset(0, 16),
                        blurRadius: 30,
                        spreadRadius: -24,
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          FaroSettingsSquircleIcon(
                            icon: MingCuteIcons.mgc_file_export_line,
                            size: 28,
                            radius: 10,
                            background: sheetError != null
                                ? FaroColors.pinkSoft
                                : FaroColors.lavender,
                            foreground: sheetError != null
                                ? FaroColors.pinkInk
                                : FaroColors.purpleInk,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: ExcludeSemantics(
                              child: Text(
                                'Contenido JSON del respaldo',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: FaroText.bodyMd.copyWith(
                                  fontSize: 10,
                                  height: 13 / 10,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 1.4,
                                  color: FaroColors.ink.withValues(alpha: 0.72),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      FaroSettingsTextField(
                        controller: jsonController,
                        maxLines: 6,
                        hint: 'Pega aquí el JSON del respaldo...',
                        semanticLabel: 'Contenido JSON del respaldo',
                        invalid: sheetError != null,
                        onChanged: (_) {
                          setModalState(() {
                            if (sheetError != null) sheetError = null;
                          });
                        },
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: <Widget>[
                          Container(
                            height: 26,
                            padding: const EdgeInsets.only(left: 5, right: 9),
                            decoration: BoxDecoration(
                              color: FaroColors.paper.withValues(alpha: 0.82),
                              borderRadius:
                                  BorderRadius.circular(FaroRadii.full),
                              border: Border.all(
                                color: FaroColors.lavenderDeep.withValues(
                                  alpha: 0.22,
                                ),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: <Widget>[
                                Container(
                                  width: 18,
                                  height: 18,
                                  decoration: BoxDecoration(
                                    color: sheetError != null
                                        ? FaroColors.pinkSoft
                                        : FaroColors.lavender,
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Center(
                                    child: Icon(
                                      MingCuteIcons.mgc_file_export_line,
                                      size: 11,
                                      color: sheetError != null
                                          ? FaroColors.pinkInk
                                          : FaroColors.purpleInk,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 5),
                                Text(
                                  'JSON',
                                  style: FaroText.microLabel.copyWith(
                                    fontSize: 9.5,
                                    height: 12 / 9.5,
                                    letterSpacing: 0.76,
                                    color: sheetError != null
                                        ? FaroColors.pinkInk
                                        : FaroColors.purpleInk,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Spacer(),
                          Text(
                            '${jsonController.text.length} caracteres',
                            style: FaroText.labelXs.copyWith(
                              fontSize: 9.5,
                              height: 12 / 9.5,
                              fontWeight: FontWeight.w800,
                              color: FaroColors.muted,
                              fontFeatures: const <FontFeature>[
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                if (sheetError != null) ...<Widget>[
                  const SizedBox(height: 10),
                  FaroSettingsErrorShake(
                    trigger: errorTrigger,
                    shakeKey: const ValueKey<String>(
                      'settings_restore_error_shake',
                    ),
                    child: FaroSettingsAlert(
                      message: sheetError!,
                      tone: FaroSettingsTone.error,
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: FaroSettingsButton(
                        label: 'Pegar Portapapeles',
                        variant: FaroSettingsButtonVariant.glass,
                        icon: MingCuteIcons.mgc_copy_line,
                        height: 50,
                        onPressed: () async {
                          final data = await Clipboard.getData(
                            Clipboard.kTextPlain,
                          );
                          if (data?.text != null) {
                            jsonController.text = data!.text!;
                            setModalState(() => sheetError = null);
                          }
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: FaroSettingsButton(
                        label: 'Restaurar Datos',
                        variant: FaroSettingsButtonVariant.primary,
                        icon: MingCuteIcons.mgc_upload_2_line,
                        height: 50,
                        onPressed: () async {
                          final jsonText = jsonController.text.trim();
                          if (jsonText.isEmpty) {
                            setModalState(() {
                              sheetError = 'El contenido JSON está vacío.';
                              errorTrigger++;
                            });
                            return;
                          }
                          final success = await ref
                              .read(settingsVmProvider.notifier)
                              .importBackupJson(jsonText);
                          if (success && modalContext.mounted) {
                            Navigator.of(modalContext).pop();
                          }
                        },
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
    jsonController.dispose();
  }

  Future<void> _showFactoryResetConfirmation(
    BuildContext context,
    SettingsState state,
  ) async {
    await FaroSettingsSheet.show<void>(
      context,
      title: '¿Restablecer de Fábrica?',
      leading: FaroSettingsSquircleIcon(
        icon: MingCuteIcons.mgc_alert_line,
        size: 54,
        radius: 18,
        gradient: <Color>[FaroColors.pink, FaroColors.rose],
        foreground: FaroColors.paper,
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: FaroColors.pink.withValues(alpha: 0.45),
            blurRadius: 0,
            spreadRadius: 5,
          ),
          BoxShadow(
            color: FaroColors.rose.withValues(alpha: 0.72),
            offset: Offset(0, 18),
            blurRadius: 30,
            spreadRadius: -14,
          ),
        ],
      ),
      builder: (sheetContext) {
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text(
              'Esta acción es irreversible y eliminará todos tus registros, transacciones, metas y diario local.\n\n¿Deseas continuar con el reinicio?',
              style: FaroText.bodyMd.copyWith(
                fontSize: 12.5,
                height: 18.75 / 12.5,
                fontWeight: FontWeight.w700,
                color: FaroColors.ink.withValues(alpha: 0.80),
              ),
            ),
            const SizedBox(height: 12),
            Center(
              child: Container(
                padding: const EdgeInsets.fromLTRB(6, 6, 12, 6),
                decoration: BoxDecoration(
                  color: FaroColors.paper.withValues(alpha: 0.86),
                  borderRadius: BorderRadius.circular(FaroRadii.full),
                  border: Border.all(
                    color: FaroColors.pinkInk.withValues(alpha: 0.14),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    const FaroSettingsSquircleIcon(
                      icon: MingCuteIcons.mgc_storage_line,
                      size: 30,
                      radius: 10,
                      background: FaroColors.butter,
                      foreground: FaroColors.faceInk,
                    ),
                    const SizedBox(width: 8),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Text(
                          'app.db · 11 tablas',
                          style: FaroText.bodyMd.copyWith(
                            fontSize: 11.5,
                            height: 14 / 11.5,
                            fontWeight: FontWeight.w800,
                            color: FaroColors.ink,
                          ),
                        ),
                        Text(
                          '${state.formattedDbSize} en disco',
                          style: FaroText.bodySm.copyWith(
                            fontSize: 10,
                            height: 12 / 10,
                            fontWeight: FontWeight.w700,
                            color: FaroColors.muted,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),
            Row(
              children: <Widget>[
                Expanded(
                  child: FaroSettingsButton(
                    label: 'Cancelar',
                    variant: FaroSettingsButtonVariant.tonal,
                    icon: MingCuteIcons.mgc_close_line,
                    height: 50,
                    onPressed: () => Navigator.of(sheetContext).pop(),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FaroSettingsSpringPop(
                    animateOnMount: true,
                    child: FaroSettingsButton(
                      label: 'Sí, borrar todo',
                      variant: FaroSettingsButtonVariant.danger,
                      icon: MingCuteIcons.mgc_delete_2_line,
                      height: 50,
                      onPressed: () async {
                        Navigator.of(sheetContext).pop();
                        final success = await ref
                            .read(settingsVmProvider.notifier)
                            .factoryReset();
                        if (success && context.mounted) {
                          context.go('/onboarding');
                        }
                      },
                    ),
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}

class _LocalPill extends StatelessWidget {
  const _LocalPill();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 30,
      padding: const EdgeInsets.only(left: 7, right: 10),
      decoration: BoxDecoration(
        color: FaroColors.paper.withValues(alpha: 0.66),
        borderRadius: BorderRadius.circular(FaroRadii.full),
        border: Border.all(color: FaroColors.paper.withValues(alpha: 0.94)),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: FaroColors.ink.withValues(alpha: 0.35),
            offset: const Offset(0, 8),
            blurRadius: 14,
            spreadRadius: -12,
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Container(
            width: 18,
            height: 18,
            decoration: BoxDecoration(
              color: FaroColors.mint,
              borderRadius: BorderRadius.circular(7),
            ),
            child: const Center(
              child: FaroSettingsLiveDot(
                color: FaroColors.mintDeep,
                size: 6,
              ),
            ),
          ),
          const SizedBox(width: 6),
          Text(
            'LOCAL',
            style: FaroText.microLabel.copyWith(
              fontSize: 9,
              height: 12 / 9,
              letterSpacing: 0.72,
              fontWeight: FontWeight.w800,
              color: FaroColors.mintInk,
            ),
          ),
        ],
      ),
    );
  }
}

class _NoLimitChip extends StatelessWidget {
  const _NoLimitChip({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    return FaroSettingsPressable(
      onTap: onTap,
      scale: 0.96,
      semanticLabel: 'Dejar el límite mensual sin límite',
      child: Container(
        height: 44,
        alignment: Alignment.center,
        child: AnimatedContainer(
          duration: reduce ? Duration.zero : FaroMotion.state,
          curve: FaroMotion.ease,
          height: 34,
          padding: const EdgeInsets.only(left: 6, right: 11),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: <Color>[
                FaroColors.paper,
                FaroColors.surfaceContainer,
              ],
            ),
            borderRadius: BorderRadius.circular(FaroRadii.full),
            border: Border.all(
              color: FaroColors.lavenderDeep.withValues(alpha: 0.24),
            ),
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: FaroColors.lavenderDeep.withValues(alpha: 0.55),
                offset: const Offset(0, 8),
                blurRadius: 14,
                spreadRadius: -12,
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              const FaroSettingsSquircleIcon(
                icon: MingCuteIcons.mgc_forbid_circle_line,
                size: 22,
                radius: 8,
                background: FaroColors.lavender,
                foreground: FaroColors.purpleInk,
              ),
              const SizedBox(width: 6),
              Text(
                'Sin límite',
                style: FaroText.bodyMd.copyWith(
                  fontSize: 10.5,
                  height: 14 / 10.5,
                  fontWeight: FontWeight.w800,
                  color: FaroColors.purpleInk,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
