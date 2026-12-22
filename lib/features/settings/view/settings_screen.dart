import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:ming_cute_icons/ming_cute_icons.dart';
import 'package:vessel_app/shared/ui/app_alert.dart';
import 'package:vessel_app/shared/ui/app_button.dart';
import 'package:vessel_app/shared/ui/app_sheet.dart';
import 'package:vessel_app/shared/ui/app_snack_bar.dart';
import 'package:vessel_app/shared/ui/app_system_ui.dart';
import 'package:vessel_app/shared/ui/app_text_field.dart';
import 'package:vessel_app/shared/ui/glass_surface.dart';
import 'package:vessel_app/shared/ui/press_scale.dart';
import 'package:vessel_app/shared/ui/shimmer_skeleton.dart';
import 'package:vessel_app/shared/ui/tokens.dart';
import '../models/settings_state.dart';
import '../viewmodel/settings_vm.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  final TextEditingController _budgetController = TextEditingController();
  bool _budgetError = false;
  int _budgetErrorTrigger = 0;

  final List<String> _availableCurrencies = const [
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

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(settingsVmProvider);
    final brightness = Theme.of(context).brightness;
    final padding = MediaQuery.paddingOf(context);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppSystemUi.of(brightness),
      child: Scaffold(
        backgroundColor: AppColors.surface,
        extendBody: true,
        body: Stack(
          children: <Widget>[
            const Positioned.fill(child: _SettingsWashes()),
            Positioned.fill(
              child: RefreshIndicator(
                onRefresh: () =>
                    ref.read(settingsVmProvider.notifier).loadSettings(),
                color: AppColors.primary,
                backgroundColor: AppColors.surfaceContainerLowest,
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: EdgeInsets.fromLTRB(
                    16,
                    padding.top + 12 + 52 + 12,
                    16,
                    padding.bottom + 96,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      if (state.errorMessage != null) ...<Widget>[
                        AppAlert(
                          message: state.errorMessage!,
                          tone: AppAlertTone.error,
                          action: PressScale(
                            onTap: () => ref
                                .read(settingsVmProvider.notifier)
                                .clearMessages(),
                            semanticLabel: 'Cerrar aviso de error',
                            child: const Icon(
                              MingCuteIcons.mgc_close_line,
                              size: 16,
                              color: AppColors.onErrorContainer,
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                      ],
                      if (state.successMessage != null) ...<Widget>[
                        AppAlert(
                          message: state.successMessage!,
                          tone: AppAlertTone.success,
                          action: PressScale(
                            onTap: () => ref
                                .read(settingsVmProvider.notifier)
                                .clearMessages(),
                            semanticLabel: 'Cerrar aviso de éxito',
                            child: const Icon(
                              MingCuteIcons.mgc_close_line,
                              size: 16,
                              color: AppColors.onTertiaryContainer,
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                      ],
                      _SettingsFadeInUp(
                        index: 0,
                        child: _buildProfileCard(context, state),
                      ),
                      const SizedBox(height: 10),
                      _SettingsFadeInUp(
                        index: 1,
                        child: _buildFinanceCard(context, state),
                      ),
                      const SizedBox(height: 10),
                      _SettingsFadeInUp(
                        index: 2,
                        child: _buildDataSection(context, state),
                      ),
                      const SizedBox(height: 10),
                      _SettingsFadeInUp(
                        index: 3,
                        child: _buildDangerZone(context),
                      ),
                      const SizedBox(height: 10),
                      _SettingsFadeInUp(
                        index: 4,
                        child: _buildAboutSection(),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Positioned(
              top: padding.top + 12,
              left: 16,
              right: 16,
              child: _SettingsHeader(onBack: _handleBack),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProfileCard(BuildContext context, SettingsState state) {
    final user = state.userProfile;
    final name = user?.fullName ?? 'Capitán';
    final age = user?.age ?? 0;
    final birthday = user?.birthday;
    final birthdayStr = birthday != null
        ? '${birthday.day.toString().padLeft(2, '0')}/${birthday.month.toString().padLeft(2, '0')}/${birthday.year}'
        : 'No especificada';

    return Container(
      key: const ValueKey('settings_profile_card'),
      padding: const EdgeInsets.fromLTRB(11, 10, 11, 10),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(AppRadii.standard.card),
        border: Border.all(
          color: AppColors.surfaceContainerLowest.withValues(alpha: 0.9),
        ),
        boxShadow: AppShadows.standard.card,
      ),
      child: Row(
        children: <Widget>[
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: <Color>[AppColors.primaryFixed, AppColors.primaryFixedDim],
              ),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: AppColors.surfaceContainerLowest.withValues(alpha: 0.85),
              ),
            ),
            child: const Center(
              child: Icon(
                MingCuteIcons.mgc_sailboat_line,
                size: 23,
                color: AppColors.onPrimaryContainer,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.bodyLg.copyWith(
                    fontSize: 15.5,
                    height: 18 / 15.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.02 * 15.5,
                    color: AppColors.onSurface,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '$age años • Cumpleaños: $birthdayStr',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.bodyMd.copyWith(
                    fontSize: 11,
                    height: 14 / 11,
                    color: AppColors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          _IconButton(
            icon: MingCuteIcons.mgc_edit_line,
            semanticLabel: 'Editar perfil del capitán',
            size: 34,
            radius: 12,
            background: AppColors.surfaceContainerLow,
            borderColor: AppColors.onSurface.withValues(alpha: 0.05),
            iconColor: AppColors.onSurface,
            onTap: () => _showEditProfileModal(context, state),
          ),
        ],
      ),
    );
  }

  Widget _buildFinanceCard(BuildContext context, SettingsState state) {
    final radii = AppRadii.standard;
    return Container(
      key: const ValueKey('settings_finance_card'),
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(radii.tile),
        border: Border.all(
          color: AppColors.surfaceContainerLowest.withValues(alpha: 0.9),
        ),
        boxShadow: AppShadows.standard.card,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(
                    'Finanzas',
                    style: AppTypography.headlineSm.copyWith(
                      fontSize: 17,
                      height: 20 / 17,
                      color: AppColors.onSurface,
                    ),
                  ),
                ),
              ),
              _ActionChip(
                icon: MingCuteIcons.mgc_forbid_circle_line,
                label: 'Sin límite',
                semanticLabel: 'Dejar el límite mensual sin límite',
                onTap: _handleNoLimit,
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Límite mensual (Paz Mental)',
            style: AppTypography.microLabel.copyWith(
              letterSpacing: 0.14 * 10,
              color: AppColors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                child: AppTextField(
                  key: const ValueKey('settings_budget_field'),
                  controller: _budgetController,
                  hint: '1000',
                  prefixText: state.currencySymbol,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  semanticLabel: 'Límite mensual (Paz Mental)',
                  onChanged: (value) {
                    if (_budgetError) {
                      setState(() => _budgetError = false);
                    }
                  },
                ),
              ),
              const SizedBox(width: 8),
              AppButton(
                label: 'Guardar',
                expand: false,
                onPressed: _handleSaveBudget,
              ),
            ],
          ),
          if (_budgetError) ...<Widget>[
            const SizedBox(height: 8),
            _ErrorShake(
              trigger: _budgetErrorTrigger,
              child: const AppAlert(
                message: 'Ingresá un monto de presupuesto válido.',
                tone: AppAlertTone.error,
              ),
            ),
          ],
          const SizedBox(height: 12),
          Text(
            'Símbolo de moneda',
            style: AppTypography.microLabel.copyWith(
              letterSpacing: 0.14 * 10,
              color: AppColors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: _availableCurrencies.map((symbol) {
              final isSelected = state.currencySymbol == symbol;
              return _CurrencyChip(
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
    return Container(
      key: const ValueKey('settings_data_card'),
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(AppRadii.standard.tile),
        border: Border.all(
          color: AppColors.surfaceContainerLowest.withValues(alpha: 0.9),
        ),
        boxShadow: AppShadows.standard.card,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(
                    'Datos y respaldo',
                    style: AppTypography.headlineSm.copyWith(
                      fontSize: 17,
                      height: 20 / 17,
                      color: AppColors.onSurface,
                    ),
                  ),
                ),
              ),
              Container(
                height: 22,
                padding: const EdgeInsets.symmetric(horizontal: 9),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.tertiaryFixed,
                  borderRadius: BorderRadius.circular(AppRadii.standard.full),
                ),
                child: Text(
                  '100% Local-First',
                  style: AppTypography.microLabel.copyWith(
                    fontSize: 9.5,
                    height: 11 / 9.5,
                    letterSpacing: 0.08 * 9.5,
                    color: AppColors.onTertiaryContainer,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          _ActionRow(
            icon: MingCuteIcons.mgc_download_2_line,
            iconBackground: AppColors.primaryFixed,
            iconColor: AppColors.onPrimaryContainer,
            title: 'Exportar copia de seguridad',
            subtitle: 'Guarda todas las tablas en JSON o CSV',
            onTap: () => _handleExportBackupJson(context),
          ),
          const SizedBox(height: 4),
          _ActionRow(
            icon: MingCuteIcons.mgc_file_export_line,
            iconBackground: AppColors.secondaryContainer,
            iconColor: AppColors.onSecondaryFixedVariant,
            title: 'Exportar transacciones (CSV)',
            subtitle: 'Genera un archivo tabular para Excel o bitácoras externas',
            onTap: () => _handleExportTransactionsCsv(context),
          ),
          const SizedBox(height: 4),
          _ActionRow(
            icon: MingCuteIcons.mgc_upload_2_line,
            iconBackground: AppColors.tertiaryFixed,
            iconColor: AppColors.onTertiaryContainer,
            title: 'Restaurar copia de seguridad',
            subtitle: 'Restaura un respaldo JSON con validación',
            onTap: () => _showRestoreJsonModal(context),
          ),
          const SizedBox(height: 4),
          Semantics(
            container: true,
            label: 'Tamaño en disco SQLite',
            child: Container(
              padding: const EdgeInsets.fromLTRB(8, 8, 10, 8),
              decoration: BoxDecoration(
                color: AppColors.surfaceContainerLow,
                borderRadius: BorderRadius.circular(AppRadii.standard.lg),
                border: Border.all(
                  color: AppColors.onSurface.withValues(alpha: 0.05),
                ),
              ),
              child: Row(
                children: <Widget>[
                  _RowIcon(
                    icon: MingCuteIcons.mgc_storage_line,
                    background: AppColors.secondaryContainer,
                    color: AppColors.onSecondaryFixedVariant,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          'Tamaño en disco (SQLite)',
                          style: AppTypography.labelSm.copyWith(
                            fontSize: 12.5,
                            height: 15 / 12.5,
                            letterSpacing: 0,
                            color: AppColors.onSurface,
                          ),
                        ),
                        const SizedBox(height: 4),
                        if (showDbSkeleton)
                          const ShimmerSkeleton(
                            width: 96,
                            height: 9,
                            radius: 6,
                            semanticLabel: 'Cargando tamaño de base de datos',
                          ),
                      ],
                    ),
                  ),
                  if (showDbSkeleton)
                    Text(
                      'Calculando…',
                      style: AppTypography.labelSm.copyWith(
                        fontSize: 10,
                        letterSpacing: 0.4,
                        color: AppColors.onSurfaceVariant,
                      ),
                    )
                  else
                    Text(
                      state.formattedDbSize,
                      style: AppTypography.labelSm.copyWith(
                        fontSize: 12,
                        letterSpacing: 0,
                        color: AppColors.onSurface,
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

  Widget _buildDangerZone(BuildContext context) {
    return Container(
      key: const ValueKey('settings_danger_zone'),
      padding: const EdgeInsets.fromLTRB(13, 12, 13, 12),
      decoration: BoxDecoration(
        color: AppColors.errorContainer,
        borderRadius: BorderRadius.circular(AppRadii.standard.tile),
        border: Border.all(
          color: AppColors.error.withValues(alpha: 0.22),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              const Icon(
                MingCuteIcons.mgc_alert_line,
                size: 17,
                color: AppColors.error,
              ),
              const SizedBox(width: 7),
              Semantics(
                header: true,
                child: Text(
                  'Zona de peligro',
                  style: AppTypography.microLabel.copyWith(
                    fontSize: 12,
                    height: 15 / 12,
                    letterSpacing: 0.12 * 12,
                    color: AppColors.onErrorContainer,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          Text(
            'El reinicio de fábrica borrará permanentemente todas tus transacciones, sesiones de enfoque, diario y metas.',
            style: AppTypography.bodyMd.copyWith(
              fontSize: 11.5,
              height: 15.5 / 11.5,
              color: AppColors.onErrorContainer,
            ),
          ),
          const SizedBox(height: 8),
          AppButton(
            label: 'Restablecer de Fábrica',
            variant: AppButtonVariant.danger,
            icon: MingCuteIcons.mgc_delete_2_line,
            onPressed: () => _showFactoryResetConfirmation(context),
          ),
        ],
      ),
    );
  }

  Widget _buildAboutSection() {
    return Container(
      key: const ValueKey('settings_about_card'),
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(AppRadii.standard.tile),
        border: Border.all(
          color: AppColors.surfaceContainerLowest.withValues(alpha: 0.9),
        ),
        boxShadow: AppShadows.standard.card,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              const Icon(
                MingCuteIcons.mgc_sailboat_line,
                size: 18,
                color: AppColors.tertiary,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(
                    'Acerca de la Bitácora',
                    style: AppTypography.headlineSm.copyWith(
                      fontSize: 17,
                      height: 20 / 17,
                      color: AppColors.onSurface,
                    ),
                  ),
                ),
              ),
              Text(
                'v1.0.0',
                style: AppTypography.labelSm.copyWith(
                  fontSize: 12,
                  letterSpacing: 0,
                  color: AppColors.onSurfaceVariant,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.surfaceContainerLow,
              borderRadius: BorderRadius.circular(AppRadii.standard.lg),
              border: Border.all(
                color: AppColors.onSurface.withValues(alpha: 0.05),
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const Icon(
                  MingCuteIcons.mgc_quill_pen_line,
                  size: 19,
                  color: AppColors.tertiary,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Vessel opera de manera 100% autónoma en tu dispositivo. Tu tesorería, diario, metas y agenda nunca abandonan tu puerto sin tu consentimiento explícito.',
                    style: AppTypography.bodyMd.copyWith(
                      fontSize: 12,
                      height: 1.4,
                      color: AppColors.onSurfaceVariant,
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

    await AppSheet.show<void>(
      context,
      title: 'Copia de seguridad generada',
      leadingIcon: MingCuteIcons.mgc_check_circle_line,
      builder: (sheetContext) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Text(
                'El archivo de respaldo fue guardado localmente en:\n$filePath',
                style: AppTypography.bodyMd.copyWith(
                  color: AppColors.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 14),
              AppButton(
                label: 'Copiar contenido JSON',
                icon: MingCuteIcons.mgc_copy_line,
                variant: AppButtonVariant.outlined,
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: jsonStr));
                  Navigator.of(sheetContext).pop();
                  AppSnackBar.show(
                    context,
                    message: 'JSON copiado al portapapeles.',
                    tone: AppAlertTone.success,
                  );
                },
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _handleExportTransactionsCsv(BuildContext context) async {
    final result =
        await ref.read(settingsVmProvider.notifier).exportTransactionsCsv();
    if (result == null || !context.mounted) return;
    AppSnackBar.show(
      context,
      message: 'CSV guardado en: ${result.$2}',
      tone: AppAlertTone.success,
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

    await AppSheet.show<void>(
      context,
      title: 'Editar perfil del capitán',
      leadingIcon: MingCuteIcons.mgc_edit_line,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (modalContext, setModalState) {
            return Padding(
              padding: EdgeInsets.fromLTRB(
                16,
                12,
                16,
                MediaQuery.of(modalContext).viewInsets.bottom + 16,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    AppTextField(
                      label: 'Nombre completo',
                      controller: nameController,
                      semanticLabel: 'Nombre completo',
                    ),
                    const SizedBox(height: 12),
                    AppTextField(
                      label: 'Edad',
                      controller: ageController,
                      keyboardType: TextInputType.number,
                      semanticLabel: 'Edad',
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Fecha de nacimiento',
                      style: AppTypography.labelSm.copyWith(
                        fontSize: 11.5,
                        height: 16 / 11.5,
                        color: AppColors.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 6),
                    PressScale(
                      onTap: () async {
                        final picked = await showDatePicker(
                          context: modalContext,
                          initialDate: selectedDate,
                          firstDate: DateTime(1900),
                          lastDate: DateTime.now(),
                          builder: (context, child) {
                            return Theme(
                              data: Theme.of(context).copyWith(
                                colorScheme: Theme.of(context)
                                    .colorScheme
                                    .copyWith(
                                      primary: AppColors.primary,
                                      onPrimary: AppColors.onPrimary,
                                      surface: AppColors.surface,
                                    ),
                              ),
                              child: child!,
                            );
                          },
                        );
                        if (picked != null) {
                          setModalState(() => selectedDate = picked);
                        }
                      },
                      semanticLabel: 'Seleccionar fecha de nacimiento',
                      child: Container(
                        height: 46,
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceContainerLow,
                          borderRadius:
                              BorderRadius.circular(AppRadii.standard.lg),
                          border: Border.all(color: AppColors.outlineVariant),
                        ),
                        child: Row(
                          children: <Widget>[
                            const Icon(
                              MingCuteIcons.mgc_calendar_line,
                              size: 18,
                              color: AppColors.onSurfaceVariant,
                            ),
                            const SizedBox(width: 10),
                            Text(
                              '${selectedDate.day.toString().padLeft(2, '0')}/${selectedDate.month.toString().padLeft(2, '0')}/${selectedDate.year}',
                              style: AppTypography.bodyLg.copyWith(
                                fontWeight: FontWeight.w600,
                                color: AppColors.onSurface,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (sheetError != null) ...<Widget>[
                      const SizedBox(height: 10),
                      AppAlert(
                        message: sheetError!,
                        tone: AppAlertTone.error,
                      ),
                    ],
                    const SizedBox(height: 18),
                    AppButton(
                      label: 'Actualizar Perfil',
                      onPressed: () async {
                        final name = nameController.text.trim();
                        final age = int.tryParse(ageController.text.trim());
                        if (name.isEmpty) {
                          setModalState(
                            () => sheetError = 'El nombre no puede estar vacío.',
                          );
                          return;
                        }
                        if (age == null || age < 0) {
                          setModalState(
                            () => sheetError = 'Ingresa una edad válida.',
                          );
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
                ),
              ),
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

    await AppSheet.show<void>(
      context,
      title: 'Restaurar copia de seguridad',
      leadingIcon: MingCuteIcons.mgc_upload_2_line,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (modalContext, setModalState) {
            return Padding(
              padding: EdgeInsets.fromLTRB(
                16,
                12,
                16,
                MediaQuery.of(modalContext).viewInsets.bottom + 16,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Text(
                    'Pega el contenido JSON de tu respaldo. Advertencia: todos los registros actuales se sobrescribirán de forma atómica.',
                    style: AppTypography.bodyMd.copyWith(
                      fontSize: 12.5,
                      height: 1.35,
                      color: AppColors.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 12),
                  AppTextField(
                    controller: jsonController,
                    maxLines: 6,
                    hint: 'Pega aquí el JSON del respaldo...',
                    semanticLabel: 'Contenido JSON del respaldo',
                  ),
                  if (sheetError != null) ...<Widget>[
                    const SizedBox(height: 10),
                    AppAlert(
                      message: sheetError!,
                      tone: AppAlertTone.error,
                    ),
                  ],
                  const SizedBox(height: 14),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: AppButton(
                          label: 'Pegar Portapapeles',
                          variant: AppButtonVariant.outlined,
                          onPressed: () async {
                            final data =
                                await Clipboard.getData(Clipboard.kTextPlain);
                            if (data?.text != null) {
                              jsonController.text = data!.text!;
                            }
                          },
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: AppButton(
                          label: 'Restaurar Datos',
                          icon: MingCuteIcons.mgc_upload_2_line,
                          onPressed: () async {
                            final jsonText = jsonController.text.trim();
                            if (jsonText.isEmpty) {
                              setModalState(
                                () => sheetError =
                                    'El contenido JSON está vacío.',
                              );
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
              ),
            );
          },
        );
      },
    );
    jsonController.dispose();
  }

  Future<void> _showFactoryResetConfirmation(BuildContext context) async {
    await AppSheet.show<void>(
      context,
      title: '¿Restablecer de Fábrica?',
      leadingIcon: MingCuteIcons.mgc_alert_line,
      builder: (sheetContext) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Text(
                'Esta acción es irreversible y eliminará todos tus registros, transacciones, metas y diario local.\n\n¿Deseas continuar con el reinicio?',
                style: AppTypography.bodyMd.copyWith(
                  fontSize: 12.5,
                  height: 1.35,
                  color: AppColors.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 16),
              AppButton(
                label: 'Cancelar',
                variant: AppButtonVariant.outlined,
                onPressed: () => Navigator.of(sheetContext).pop(),
              ),
              const SizedBox(height: 8),
              AppButton(
                label: 'Sí, borrar todo',
                variant: AppButtonVariant.danger,
                icon: MingCuteIcons.mgc_delete_2_line,
                onPressed: () async {
                  Navigator.of(sheetContext).pop();
                  final success =
                      await ref.read(settingsVmProvider.notifier).factoryReset();
                  if (success && context.mounted) {
                    context.go('/onboarding');
                  }
                },
              ),
            ],
          ),
        );
      },
    );
  }
}

// -----------------------------------------------------------------------------
// Layout widgets
// -----------------------------------------------------------------------------

class _SettingsHeader extends StatelessWidget {
  const _SettingsHeader({required this.onBack});

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadii.standard.xl),
        boxShadow: AppShadows.standard.dock,
      ),
      child: GlassSurface(
        key: const ValueKey('settings_glass_header'),
        borderRadius: AppRadii.standard.xl,
        padding: const EdgeInsets.fromLTRB(8, 6, 12, 6),
        child: Row(
          children: <Widget>[
            _IconButton(
              icon: MingCuteIcons.mgc_arrow_left_line,
              semanticLabel: 'Volver a Inicio',
              size: 40,
              radius: 14,
              background: AppColors.onSurface.withValues(alpha: 0.06),
              borderColor: AppGlass.standard.border.withValues(
                alpha: 0.85,
              ),
              iconColor: AppColors.onSurface,
              onTap: onBack,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Semantics(
                    header: true,
                    child: Text(
                      'Ajustes',
                      style: AppTypography.headlineSm.copyWith(
                        fontSize: 18,
                        height: 1.05,
                        letterSpacing: -0.03 * 18,
                        color: AppColors.onSurface,
                      ),
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    'Configuración y gestión de bitácora.',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.bodyMd.copyWith(
                      fontSize: 10.5,
                      height: 12 / 10.5,
                      color: AppColors.onSurfaceVariant,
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
    );
  }
}

class _LocalPill extends StatelessWidget {
  const _LocalPill();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 26,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest.withValues(alpha: 0.66),
        borderRadius: BorderRadius.circular(AppRadii.standard.full),
        border: Border.all(
          color: AppColors.surfaceContainerLowest.withValues(alpha: 0.92),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Container(
            width: 6,
            height: 6,
            decoration: const BoxDecoration(
              color: AppColors.tertiary,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 5),
          Text(
            'LOCAL',
            style: AppTypography.microLabel.copyWith(
              fontSize: 9.5,
              height: 11 / 9.5,
              letterSpacing: 0.08 * 9.5,
              color: AppColors.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionChip extends StatelessWidget {
  const _ActionChip({
    required this.icon,
    required this.label,
    required this.semanticLabel,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String semanticLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    return Semantics(
      label: semanticLabel,
      button: true,
      excludeSemantics: true,
      onTap: onTap,
      child: PressScale(
        onTap: onTap,
        scale: 0.96,
        child: AnimatedContainer(
          duration: reduceMotion ? Duration.zero : AppMotion.standard.state,
          curve: AppMotion.standard.stateCurve,
          height: 28,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            color: AppColors.surfaceContainerLow,
            borderRadius: BorderRadius.circular(AppRadii.standard.full),
            border: Border.all(color: AppColors.outlineVariant),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(icon, size: 14, color: AppColors.onSurfaceVariant),
              const SizedBox(width: 5),
              Text(
                label,
                style: AppTypography.labelSm.copyWith(
                  fontSize: 10.5,
                  height: 14 / 10.5,
                  letterSpacing: 0,
                  color: AppColors.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CurrencyChip extends StatelessWidget {
  const _CurrencyChip({
    required this.symbol,
    required this.selected,
    required this.onTap,
  });

  final String symbol;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    return Semantics(
      label: 'Símbolo $symbol',
      button: true,
      selected: selected,
      excludeSemantics: true,
      onTap: onTap,
      child: PressScale(
        onTap: onTap,
        scale: 0.96,
        child: AnimatedContainer(
          duration: reduceMotion ? Duration.zero : AppMotion.standard.state,
          curve: AppMotion.standard.stateCurve,
          height: 30,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? AppColors.primary : AppColors.surfaceContainerLow,
            borderRadius: BorderRadius.circular(AppRadii.standard.md),
            border: Border.all(
              color: selected ? AppColors.primary : AppColors.outlineVariant,
            ),
          ),
          child: Text(
            symbol,
            style: AppTypography.labelSm.copyWith(
              fontSize: 12.5,
              height: 16 / 12.5,
              letterSpacing: 0,
              color: selected ? AppColors.onPrimary : AppColors.onSurface,
            ),
          ),
        ),
      ),
    );
  }
}

class _ActionRow extends StatelessWidget {
  const _ActionRow({
    required this.icon,
    required this.iconBackground,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final Color iconBackground;
  final Color iconColor;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: title,
      button: true,
      excludeSemantics: true,
      onTap: onTap,
      child: PressScale(
        onTap: onTap,
        scale: 0.985,
        child: Container(
          padding: const EdgeInsets.fromLTRB(8, 8, 8, 8),
          decoration: BoxDecoration(
            color: AppColors.surfaceContainerLow,
            borderRadius: BorderRadius.circular(AppRadii.standard.lg),
            border: Border.all(
              color: AppColors.onSurface.withValues(alpha: 0.05),
            ),
          ),
          child: Row(
            children: <Widget>[
              _RowIcon(icon: icon, background: iconBackground, color: iconColor),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      title,
                      style: AppTypography.labelSm.copyWith(
                        fontSize: 12.5,
                        height: 15 / 12.5,
                        letterSpacing: 0,
                        color: AppColors.onSurface,
                      ),
                    ),
                    const SizedBox(height: 1),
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
              const SizedBox(width: 8),
              const Icon(
                MingCuteIcons.mgc_arrow_right_line,
                size: 16,
                color: AppColors.outlineVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RowIcon extends StatelessWidget {
  const _RowIcon({
    required this.icon,
    required this.background,
    required this.color,
  });

  final IconData icon;
  final Color background;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 28,
      height: 28,
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Center(child: Icon(icon, size: 17, color: color)),
    );
  }
}

class _IconButton extends StatelessWidget {
  const _IconButton({
    required this.icon,
    required this.semanticLabel,
    required this.onTap,
    required this.size,
    required this.radius,
    required this.background,
    required this.borderColor,
    required this.iconColor,
  });

  final IconData icon;
  final String semanticLabel;
  final VoidCallback onTap;
  final double size;
  final double radius;
  final Color background;
  final Color borderColor;
  final Color iconColor;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: semanticLabel,
      button: true,
      excludeSemantics: true,
      onTap: onTap,
      child: PressScale(
        onTap: onTap,
        scale: 0.94,
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: background,
            borderRadius: BorderRadius.circular(radius),
            border: Border.all(color: borderColor),
          ),
          child: Center(
            child: Icon(icon, size: 18, color: iconColor),
          ),
        ),
      ),
    );
  }
}

/// Decorative pastel washes reaching every edge behind the settings content.
class _SettingsWashes extends StatelessWidget {
  const _SettingsWashes();

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: ExcludeSemantics(
        child: Stack(
          fit: StackFit.expand,
          children: <Widget>[
            Align(
              alignment: Alignment.topLeft,
              child: FractionallySizedBox(
                widthFactor: 0.62,
                heightFactor: 0.25,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      center: const Alignment(-0.85, -0.95),
                      radius: 1.1,
                      colors: <Color>[
                        AppColors.primaryFixed.withValues(alpha: 0.95),
                        AppColors.primaryFixed.withValues(alpha: 0),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            Align(
              alignment: Alignment.topRight,
              child: FractionallySizedBox(
                widthFactor: 0.64,
                heightFactor: 0.26,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      center: const Alignment(0.9, -0.95),
                      radius: 1.1,
                      colors: <Color>[
                        AppColors.secondaryContainer.withValues(alpha: 0.90),
                        AppColors.secondaryContainer.withValues(alpha: 0),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            Align(
              alignment: Alignment.bottomRight,
              child: FractionallySizedBox(
                widthFactor: 0.74,
                heightFactor: 0.30,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      center: const Alignment(0.85, 0.9),
                      radius: 1.05,
                      colors: <Color>[
                        AppColors.tertiaryFixed.withValues(alpha: 0.60),
                        AppColors.tertiaryFixed.withValues(alpha: 0),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            Align(
              alignment: Alignment.bottomLeft,
              child: FractionallySizedBox(
                widthFactor: 0.70,
                heightFactor: 0.29,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      center: const Alignment(-0.85, 0.88),
                      radius: 1.05,
                      colors: <Color>[
                        AppColors.primaryFixedDim.withValues(alpha: 0.55),
                        AppColors.primaryFixedDim.withValues(alpha: 0),
                      ],
                    ),
                  ),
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
// Motion helpers
// -----------------------------------------------------------------------------

class _SettingsFadeInUp extends StatefulWidget {
  const _SettingsFadeInUp({
    required this.index,
    required this.child,
  });

  final int index;
  final Widget child;

  @override
  State<_SettingsFadeInUp> createState() => _SettingsFadeInUpState();
}

class _SettingsFadeInUpState extends State<_SettingsFadeInUp>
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
    final start = total.inMilliseconds == 0
        ? 0.0
        : delay.inMilliseconds / total.inMilliseconds;
    final curved = CurvedAnimation(
      parent: _controller,
      curve: Interval(start.clamp(0.0, 0.99), 1.0, curve: motion.pageCurve),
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
      key: ValueKey<String>('settings_section_fade_${widget.index}'),
      opacity: _opacity,
      child: SlideTransition(position: _offset, child: widget.child),
    );
  }
}

class _ErrorShake extends StatefulWidget {
  const _ErrorShake({required this.trigger, required this.child});

  final int trigger;
  final Widget child;

  @override
  State<_ErrorShake> createState() => _ErrorShakeState();
}

class _ErrorShakeState extends State<_ErrorShake>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _dx;

  @override
  void initState() {
    super.initState();
    final motion = AppMotion.standard;
    _controller = AnimationController(vsync: this, duration: motion.shake);
    _dx = TweenSequence<double>(<TweenSequenceItem<double>>[
      TweenSequenceItem(tween: Tween(begin: 0, end: -8), weight: 14),
      TweenSequenceItem(tween: Tween(begin: -8, end: 7), weight: 16),
      TweenSequenceItem(tween: Tween(begin: 7, end: -5), weight: 16),
      TweenSequenceItem(tween: Tween(begin: -5, end: 3), weight: 16),
      TweenSequenceItem(tween: Tween(begin: 3, end: -1), weight: 16),
      TweenSequenceItem(tween: Tween(begin: -1, end: 0), weight: 22),
    ]).animate(CurvedAnimation(parent: _controller, curve: motion.shakeCurve));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (reduceMotion) {
      _controller.value = 1;
    } else if (!_controller.isAnimating && _controller.value == 0) {
      _controller.forward();
    }
  }

  @override
  void didUpdateWidget(covariant _ErrorShake oldWidget) {
    super.didUpdateWidget(oldWidget);
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (widget.trigger != oldWidget.trigger && !reduceMotion) {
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
    return AnimatedBuilder(
      animation: _dx,
      child: widget.child,
      builder: (context, child) {
        return Transform.translate(
          key: const ValueKey('settings_budget_error_shake'),
          offset: Offset(_dx.value, 0),
          child: child,
        );
      },
    );
  }
}
