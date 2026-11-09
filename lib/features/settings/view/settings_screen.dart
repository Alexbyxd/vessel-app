import 'dart:math' as math;
import 'package:flutter/material.dart'
    hide AlertDialog, Divider, TextField, showDialog;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:ming_cute_icons/ming_cute_icons.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart'
    show
        Alert,
        AlertDialog,
        Button,
        InputFeature,
        TextField,
        ToastLocation,
        showDialog,
        showToast;
import '../models/settings_state.dart';
import '../viewmodel/settings_vm.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen>
    with TickerProviderStateMixin {
  late AnimationController _waveController;
  final TextEditingController _budgetController = TextEditingController();

  static const canvasBg = Color(0xFFFCFBF7);
  static const cardBg = Color(0xFFFFFFFF);
  static const containerLowBg = Color(0xFFFAF6F2);
  static const hairlineBorder = Color(0xFFF0E9D3);
  static const deepTeal = Color(0xFF2A6767);
  static const deepTealDark = Color(0xFF095050);
  static const berryWine = Color(0xFF7E2742);
  static const berryWineLight = Color(0xFF9C3F59);
  static const headlineColor = Color(0xFF111827);
  static const subtitleColor = Color(0xFF536164);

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
    _waveController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat();
    Future.microtask(() {
      ref.read(settingsVmProvider.notifier).loadSettings();
    });
  }

  @override
  void dispose() {
    _waveController.dispose();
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

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(settingsVmProvider);

    return Scaffold(
      backgroundColor: canvasBg,
      body: Column(
        children: [
          // Wave Header with Back Button
          _buildHeader(context),

          // Scrollable Settings Sections
          Expanded(
            child: RefreshIndicator(
              onRefresh: () =>
                  ref.read(settingsVmProvider.notifier).loadSettings(),
              color: deepTeal,
              backgroundColor: cardBg,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.symmetric(
                  horizontal: 20.0,
                  vertical: 20.0,
                ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (state.errorMessage != null) ...[
                            _buildErrorBanner(state.errorMessage!),
                            const SizedBox(height: 16),
                          ],
                          if (state.successMessage != null) ...[
                            _buildSuccessBanner(state.successMessage!),
                            const SizedBox(height: 16),
                          ],

                          // Section 1: Perfil y Preferencias
                          _buildProfileAndPrefsSection(context, state),
                          const SizedBox(height: 24),

                          // Section 2: Gestión de Datos
                          _buildDataManagementSection(context, state),
                          const SizedBox(height: 24),

                          // Section 3: Acerca de la Bitácora
                          _buildAboutSection(state),
                          const SizedBox(height: 40),
                        ],
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: canvasBg,
        border: Border(
          bottom: BorderSide(color: hairlineBorder, width: 1),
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
                painter: _SettingsWavePainter(
                  wavePhase: _waveController.value * 2 * math.pi,
                  waveColor1: const Color(0xFFD9C693).withValues(alpha: 0.12),
                  waveColor2: deepTeal.withValues(alpha: 0.05),
                ),
              ),
            ),
          ),
          SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 20, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      // Back Button
                      IconButton(
                        onPressed: _handleBack,
                        icon: const Icon(
                          MingCuteIcons.mgc_arrow_left_line,
                          color: deepTeal,
                          size: 22,
                        ),
                        style: IconButton.styleFrom(
                          backgroundColor: deepTeal.withValues(alpha: 0.08),
                          padding: const EdgeInsets.all(10),
                          shape: const CircleBorder(
                            side: BorderSide(color: hairlineBorder),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: deepTeal.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: hairlineBorder),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              MingCuteIcons.mgc_settings_3_line,
                              size: 14,
                              color: deepTeal,
                            ),
                            SizedBox(width: 6),
                            Text(
                              'Ajustes del Faro',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: deepTeal,
                                fontFamily: 'Plus Jakarta Sans',
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 4.0),
                    child: Text(
                      'Configuración y\nGestión de Bitácora.',
                      style: TextStyle(
                        fontSize: 26,
                        height: 1.2,
                        fontWeight: FontWeight.bold,
                        color: headlineColor,
                        fontFamily: 'serif',
                        letterSpacing: -0.4,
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

  Widget _buildErrorBanner(String message) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: berryWineLight.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: berryWineLight.withValues(alpha: 0.3),
        ),
      ),
      child: Row(
        children: [
          const Icon(
            MingCuteIcons.mgc_alert_line,
            color: berryWine,
            size: 20,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                color: berryWine,
                fontSize: 13,
                fontWeight: FontWeight.w600,
                fontFamily: 'Plus Jakarta Sans',
              ),
            ),
          ),
          IconButton(
            onPressed: () =>
                ref.read(settingsVmProvider.notifier).clearMessages(),
            icon: const Icon(
              MingCuteIcons.mgc_close_line,
              size: 16,
              color: berryWine,
            ),
            constraints: const BoxConstraints(),
            padding: EdgeInsets.zero,
          ),
        ],
      ),
    );
  }

  Widget _buildSuccessBanner(String message) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: deepTeal.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: deepTeal.withValues(alpha: 0.3),
        ),
      ),
      child: Row(
        children: [
          const Icon(
            MingCuteIcons.mgc_check_circle_line,
            color: deepTeal,
            size: 20,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                color: deepTeal,
                fontSize: 13,
                fontWeight: FontWeight.w600,
                fontFamily: 'Plus Jakarta Sans',
              ),
            ),
          ),
          IconButton(
            onPressed: () =>
                ref.read(settingsVmProvider.notifier).clearMessages(),
            icon: const Icon(
              MingCuteIcons.mgc_close_line,
              size: 16,
              color: deepTeal,
            ),
            constraints: const BoxConstraints(),
            padding: EdgeInsets.zero,
          ),
        ],
      ),
    );
  }

  // ==================== SECTION 1: PERFIL Y PREFERENCIAS ====================

  Widget _buildProfileAndPrefsSection(BuildContext context, SettingsState state) {
    final user = state.userProfile;
    final name = user?.fullName ?? 'Capitán';
    final age = user?.age ?? 0;
    final birthday = user?.birthday;
    final birthdayStr = birthday != null
        ? '${birthday.day.toString().padLeft(2, '0')}/${birthday.month.toString().padLeft(2, '0')}/${birthday.year}'
        : 'No especificada';

    return Container(
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: hairlineBorder, width: 1.2),
        boxShadow: [
          BoxShadow(
            color: deepTeal.withValues(alpha: 0.04),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Section Title
          _buildSectionTitle(
            icon: MingCuteIcons.mgc_user_3_line,
            title: 'Perfil y Preferencias',
            subtitle: 'Credenciales del navegante y calibración económica',
            color: deepTeal,
          ),
          const SizedBox(height: 18),

          // User Profile Card
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: containerLowBg,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: hairlineBorder),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: deepTeal.withValues(alpha: 0.12),
                        shape: BoxShape.circle,
                        border: Border.all(color: hairlineBorder),
                      ),
                      child: const Center(
                        child: Icon(
                          MingCuteIcons.mgc_compass_3_line,
                          color: deepTeal,
                          size: 24,
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            name,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: headlineColor,
                              fontFamily: 'Plus Jakarta Sans',
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '$age años • Cumpleaños: $birthdayStr',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              color: subtitleColor,
                              fontFamily: 'Plus Jakarta Sans',
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => _showEditProfileModal(context, state),
                      icon: const Icon(
                        MingCuteIcons.mgc_edit_line,
                        color: deepTeal,
                        size: 18,
                      ),
                      style: IconButton.styleFrom(
                        backgroundColor: cardBg,
                        padding: const EdgeInsets.all(8),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                          side: const BorderSide(color: hairlineBorder),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Presupuesto Mensual / Límite de Alerta de Tormenta
          const Text(
            'PRESUPUESTO MENSUAL (PAZ MENTAL)',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: subtitleColor,
              letterSpacing: 1.0,
              fontFamily: 'Plus Jakarta Sans',
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Establece el tope de gastos del mes para calibrar el Faro de Paz Mental.',
            style: TextStyle(
              fontSize: 12,
              color: subtitleColor,
              fontFamily: 'Plus Jakarta Sans',
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Container(
                  decoration: BoxDecoration(
                    color: containerLowBg,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: hairlineBorder),
                  ),
                  child: TextField(
                    controller: _budgetController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    style: const TextStyle(
                      fontFamily: 'Plus Jakarta Sans',
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: headlineColor,
                    ),
                    placeholder: const Text(
                      '1000',
                      style: TextStyle(
                        fontFamily: 'Plus Jakarta Sans',
                        color: subtitleColor,
                      ),
                    ),
                    features: [
                      InputFeature.leading(
                        Padding(
                          padding: const EdgeInsets.only(left: 12, right: 8),
                          child: Text(
                            state.currencySymbol,
                            style: const TextStyle(
                              fontFamily: 'Plus Jakarta Sans',
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: deepTeal,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 10),
              ElevatedButton(
                onPressed: () {
                  final amount = double.tryParse(_budgetController.text.trim());
                  if (amount != null && amount > 0) {
                    ref
                        .read(settingsVmProvider.notifier)
                        .updateMonthlyBudget(amount);
                  } else {
                    showToast(
                      context: context,
                      location: ToastLocation.topCenter,
                      builder: (ctx, overlay) => const Alert.destructive(
                        title: Text('Ingresa un monto de presupuesto válido.'),
                      ),
                    );
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: deepTeal,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 14,
                  ),
                  elevation: 0,
                ),
                child: const Text(
                  'Guardar',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontFamily: 'Plus Jakarta Sans',
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),

          // Selector de Símbolo de Moneda
          const Text(
            'SÍMBOLO DE MONEDA',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: subtitleColor,
              letterSpacing: 1.0,
              fontFamily: 'Plus Jakarta Sans',
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Elige la divisa visual para tus balances y transacciones.',
            style: TextStyle(
              fontSize: 12,
              color: subtitleColor,
              fontFamily: 'Plus Jakarta Sans',
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _availableCurrencies.map((symbol) {
              final isSelected = state.currencySymbol == symbol;
              return InkWell(
                onTap: () {
                  ref
                      .read(settingsVmProvider.notifier)
                      .updateCurrencySymbol(symbol);
                },
                borderRadius: BorderRadius.circular(12),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 9,
                  ),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? deepTeal
                        : containerLowBg,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isSelected ? deepTeal : hairlineBorder,
                      width: isSelected ? 1.5 : 1.0,
                    ),
                    boxShadow: isSelected
                        ? [
                            BoxShadow(
                              color: deepTeal.withValues(alpha: 0.2),
                              blurRadius: 8,
                              offset: const Offset(0, 3),
                            ),
                          ]
                        : null,
                  ),
                  child: Text(
                    symbol,
                    style: TextStyle(
                      fontFamily: 'Plus Jakarta Sans',
                      fontSize: 13.5,
                      fontWeight:
                          isSelected ? FontWeight.bold : FontWeight.w600,
                      color: isSelected ? Colors.white : headlineColor,
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  // ==================== SECTION 2: GESTIÓN DE DATOS ====================

  Widget _buildDataManagementSection(
    BuildContext context,
    SettingsState state,
  ) {
    return Container(
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: hairlineBorder, width: 1.2),
        boxShadow: [
          BoxShadow(
            color: deepTeal.withValues(alpha: 0.04),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionTitle(
            icon: MingCuteIcons.mgc_storage_line,
            title: 'Gestión de Datos',
            subtitle: 'Exportación, respaldos locales e integridad de la base',
            color: berryWine,
          ),
          const SizedBox(height: 18),

          // Exportar Copia de Seguridad JSON
          _buildActionTile(
            icon: MingCuteIcons.mgc_download_2_line,
            title: 'Exportar Copia de Seguridad',
            subtitle: 'Guarda todas las tablas y configuraciones en formato JSON.',
            iconColor: deepTeal,
            onTap: () => _handleExportBackupJson(context),
          ),
          const SizedBox(height: 12),

          // Exportar Transacciones CSV
          _buildActionTile(
            icon: MingCuteIcons.mgc_file_export_line,
            title: 'Exportar Transacciones (CSV)',
            subtitle: 'Genera un archivo tabular para Excel o Bitácoras externas.',
            iconColor: deepTeal,
            onTap: () => _handleExportTransactionsCsv(context),
          ),
          const SizedBox(height: 12),

          // Restaurar Copia JSON
          _buildActionTile(
            icon: MingCuteIcons.mgc_upload_2_line,
            title: 'Restaurar Copia de Seguridad',
            subtitle: 'Restaura una copia previa desde texto JSON con validación.',
            iconColor: const Color(0xFFD97706),
            onTap: () => _showRestoreJsonModal(context),
          ),
          const SizedBox(height: 20),

          // ZONA DE PELIGRO: Factory Reset
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: berryWineLight.withValues(alpha: 0.06),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: berryWineLight.withValues(alpha: 0.25),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(
                      MingCuteIcons.mgc_alert_line,
                      color: berryWine,
                      size: 20,
                    ),
                    SizedBox(width: 8),
                    Text(
                      'ZONA DE PELIGRO',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: berryWine,
                        letterSpacing: 1.0,
                        fontFamily: 'Plus Jakarta Sans',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                const Text(
                  'El reinicio de fábrica borrará permanentemente todas las transacciones, sesiones de enfoque, diario, metas y devolverá la app a su estado inicial.',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: subtitleColor,
                    fontFamily: 'Plus Jakarta Sans',
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () => _showFactoryResetConfirmation(context),
                    icon: const Icon(
                      MingCuteIcons.mgc_delete_2_line,
                      size: 16,
                      color: Colors.white,
                    ),
                    label: const Text(
                      'Restablecer de Fábrica',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontFamily: 'Plus Jakarta Sans',
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: berryWine,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      elevation: 0,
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

  // ==================== SECTION 3: ACERCA DE LA BITÁCORA ====================

  Widget _buildAboutSection(SettingsState state) {
    return Container(
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: hairlineBorder, width: 1.2),
        boxShadow: [
          BoxShadow(
            color: deepTeal.withValues(alpha: 0.04),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionTitle(
            icon: MingCuteIcons.mgc_sailboat_line,
            title: 'Acerca de la Bitácora',
            subtitle: 'Especificaciones del navío y arquitectura privada',
            color: deepTealDark,
          ),
          const SizedBox(height: 18),

          _buildInfoRow(
            icon: MingCuteIcons.mgc_information_line,
            label: 'Versión de la Aplicación',
            value: 'v1.0.0',
          ),
          const SizedBox(height: 12),
          _buildInfoRow(
            icon: MingCuteIcons.mgc_storage_line,
            label: 'Tamaño en Disco (SQLite)',
            value: state.formattedDbSize,
          ),
          const SizedBox(height: 12),
          _buildInfoRow(
            icon: MingCuteIcons.mgc_shield_line,
            label: 'Privacidad y Almacenamiento',
            value: '100% Local-First',
          ),
          const SizedBox(height: 18),

          // Nautical Manifesto Card
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: containerLowBg,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: hairlineBorder),
            ),
            child: const Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  MingCuteIcons.mgc_quill_pen_line,
                  size: 20,
                  color: deepTeal,
                ),
                SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Vessel opera de manera 100% autónoma en tu dispositivo. Tu tesorería, diario, metas y agenda nunca abandonan tu puerto sin tu consentimiento explícito.',
                    style: TextStyle(
                      fontSize: 12,
                      height: 1.4,
                      fontWeight: FontWeight.w500,
                      color: subtitleColor,
                      fontFamily: 'Plus Jakarta Sans',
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

  // ==================== HELPER WIDGETS & MODALS ====================

  Widget _buildSectionTitle({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: color, size: 20),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: headlineColor,
                  fontFamily: 'Plus Jakarta Sans',
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: const TextStyle(
                  fontSize: 12,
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

  Widget _buildActionTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color iconColor,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: containerLowBg,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: hairlineBorder),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: iconColor.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: iconColor, size: 18),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: headlineColor,
                      fontFamily: 'Plus Jakarta Sans',
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: subtitleColor,
                      fontFamily: 'Plus Jakarta Sans',
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              MingCuteIcons.mgc_arrow_right_line,
              size: 18,
              color: subtitleColor,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Row(
      children: [
        Icon(icon, size: 16, color: deepTeal),
        const SizedBox(width: 8),
        Text(
          label,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w500,
            color: subtitleColor,
            fontFamily: 'Plus Jakarta Sans',
          ),
        ),
        const Spacer(),
        Text(
          value,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.bold,
            color: headlineColor,
            fontFamily: 'Plus Jakarta Sans',
          ),
        ),
      ],
    );
  }

  // --- Handlers & Modals ---

  Future<void> _handleExportBackupJson(BuildContext context) async {
    final result =
        await ref.read(settingsVmProvider.notifier).exportBackupJson();
    if (result != null && context.mounted) {
      final jsonStr = result.$1;
      final filePath = result.$2;

      showModalBottomSheet<void>(
        context: context,
        backgroundColor: Colors.transparent,
        isScrollControlled: true,
        builder: (ctx) {
          return Container(
            padding: const EdgeInsets.all(24),
            decoration: const BoxDecoration(
              color: cardBg,
              borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: hairlineBorder,
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                const Row(
                  children: [
                    Icon(
                      MingCuteIcons.mgc_check_circle_line,
                      color: deepTeal,
                      size: 22,
                    ),
                    SizedBox(width: 10),
                    Text(
                      'Copia de Seguridad Generada',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: headlineColor,
                        fontFamily: 'Plus Jakarta Sans',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  'El archivo de respaldo fue guardado localmente en:\n$filePath',
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: subtitleColor,
                    fontFamily: 'Plus Jakarta Sans',
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: jsonStr));
                      Navigator.pop(ctx);
                      showToast(
                        context: context,
                        location: ToastLocation.topCenter,
                        builder: (c, o) => const Alert(
                          title: Text('JSON copiado al portapapeles.'),
                        ),
                      );
                    },
                    icon: const Icon(
                      MingCuteIcons.mgc_copy_line,
                      size: 18,
                      color: deepTeal,
                    ),
                    label: const Text(
                      'Copiar Contenido JSON',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: deepTeal,
                        fontFamily: 'Plus Jakarta Sans',
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      side: const BorderSide(color: deepTeal),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      );
    }
  }

  Future<void> _handleExportTransactionsCsv(BuildContext context) async {
    final result =
        await ref.read(settingsVmProvider.notifier).exportTransactionsCsv();
    if (result != null && context.mounted) {
      final filePath = result.$2;
      showToast(
        context: context,
        location: ToastLocation.topCenter,
        showDuration: const Duration(seconds: 4),
        builder: (ctx, overlay) => Alert(
          title: Text('CSV guardado en: $filePath'),
        ),
      );
    }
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

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (modalCtx, setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(modalCtx).viewInsets.bottom,
              ),
              child: Container(
                padding: const EdgeInsets.all(24),
                decoration: const BoxDecoration(
                  color: cardBg,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: hairlineBorder,
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    const Text(
                      'Editar Perfil del Capitán',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: headlineColor,
                        fontFamily: 'Plus Jakarta Sans',
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Nombre
                    const Text(
                      'NOMBRE COMPLETO',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: subtitleColor,
                        fontFamily: 'Plus Jakarta Sans',
                      ),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      decoration: BoxDecoration(
                        color: containerLowBg,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: hairlineBorder),
                      ),
                      child: TextField(
                        controller: nameController,
                        style: const TextStyle(
                          fontFamily: 'Plus Jakarta Sans',
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: headlineColor,
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Edad
                    const Text(
                      'EDAD',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: subtitleColor,
                        fontFamily: 'Plus Jakarta Sans',
                      ),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      decoration: BoxDecoration(
                        color: containerLowBg,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: hairlineBorder),
                      ),
                      child: TextField(
                        controller: ageController,
                        keyboardType: TextInputType.number,
                        style: const TextStyle(
                          fontFamily: 'Plus Jakarta Sans',
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: headlineColor,
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Fecha de Nacimiento
                    const Text(
                      'FECHA DE NACIMIENTO',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: subtitleColor,
                        fontFamily: 'Plus Jakarta Sans',
                      ),
                    ),
                    const SizedBox(height: 6),
                    InkWell(
                      onTap: () async {
                        final picked = await showDatePicker(
                          context: modalCtx,
                          initialDate: selectedDate,
                          firstDate: DateTime(1900),
                          lastDate: DateTime.now(),
                          builder: (c, child) {
                            return Theme(
                              data: Theme.of(c).copyWith(
                                colorScheme: const ColorScheme.light(
                                  primary: deepTeal,
                                  onPrimary: Colors.white,
                                  surface: canvasBg,
                                ),
                              ),
                              child: child!,
                            );
                          },
                        );
                        if (picked != null) {
                          setModalState(() {
                            selectedDate = picked;
                          });
                        }
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: containerLowBg,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: hairlineBorder),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              MingCuteIcons.mgc_calendar_line,
                              size: 18,
                              color: deepTeal,
                            ),
                            const SizedBox(width: 10),
                            Text(
                              '${selectedDate.day.toString().padLeft(2, '0')}/${selectedDate.month.toString().padLeft(2, '0')}/${selectedDate.year}',
                              style: const TextStyle(
                                fontFamily: 'Plus Jakarta Sans',
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: headlineColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 22),

                    // Botón Guardar
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () async {
                          final name = nameController.text.trim();
                          final age = int.tryParse(ageController.text.trim());

                          if (name.isEmpty) {
                            showToast(
                              context: context,
                              location: ToastLocation.topCenter,
                              builder: (c, o) => const Alert.destructive(
                                title: Text('El nombre no puede estar vacío.'),
                              ),
                            );
                            return;
                          }
                          if (age == null || age < 0) {
                            showToast(
                              context: context,
                              location: ToastLocation.topCenter,
                              builder: (c, o) => const Alert.destructive(
                                title: Text('Ingresa una edad válida.'),
                              ),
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

                          if (success && modalCtx.mounted) {
                            Navigator.pop(modalCtx);
                          }
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: deepTeal,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          elevation: 0,
                        ),
                        child: const Text(
                          'Actualizar Perfil',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontFamily: 'Plus Jakarta Sans',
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

  Future<void> _showRestoreJsonModal(BuildContext context) async {
    final jsonController = TextEditingController();

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(ctx).viewInsets.bottom,
          ),
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: const BoxDecoration(
              color: cardBg,
              borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: hairlineBorder,
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                const Text(
                  'Restaurar Copia de Seguridad',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: headlineColor,
                    fontFamily: 'Plus Jakarta Sans',
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Pega el contenido JSON de tu respaldo. Advertencia: todos los registros actuales se sobrescribirán de forma atómica.',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: subtitleColor,
                    fontFamily: 'Plus Jakarta Sans',
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 14),
                Container(
                  height: 140,
                  decoration: BoxDecoration(
                    color: containerLowBg,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: hairlineBorder),
                  ),
                  child: TextField(
                    controller: jsonController,
                    maxLines: null,
                    expands: true,
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 12,
                      color: headlineColor,
                    ),
                    placeholder: const Text(
                      'Pega aquí el JSON del respaldo...',
                      style: TextStyle(
                        fontFamily: 'Plus Jakarta Sans',
                        fontSize: 12,
                        color: subtitleColor,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () async {
                          final data = await Clipboard.getData(
                            Clipboard.kTextPlain,
                          );
                          if (data?.text != null) {
                            jsonController.text = data!.text!;
                          }
                        },
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          side: const BorderSide(color: hairlineBorder),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: const Text(
                          'Pegar Portapapeles',
                          style: TextStyle(
                            fontFamily: 'Plus Jakarta Sans',
                            fontWeight: FontWeight.bold,
                            color: deepTeal,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () async {
                          final jsonText = jsonController.text.trim();
                          if (jsonText.isEmpty) {
                            showToast(
                              context: context,
                              location: ToastLocation.topCenter,
                              builder: (c, o) => const Alert.destructive(
                                title: Text('El contenido JSON está vacío.'),
                              ),
                            );
                            return;
                          }

                          final success = await ref
                              .read(settingsVmProvider.notifier)
                              .importBackupJson(jsonText);

                          if (success && ctx.mounted) {
                            Navigator.pop(ctx);
                          }
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFD97706),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          elevation: 0,
                        ),
                        child: const Text(
                          'Restaurar Datos',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontFamily: 'Plus Jakarta Sans',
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
  }

  Future<void> _showFactoryResetConfirmation(BuildContext context) async {
    await showDialog<void>(
      context: context,
      builder: (dialogCtx) {
        return AlertDialog(
          title: const Text('¿Restablecer de Fábrica?'),
          content: const Text(
            'Esta acción es irreversible y eliminará todos tus registros, transacciones, metas y diario local.\n\n¿Deseas continuar con el reinicio?',
          ),
          actions: [
            Button.ghost(
              onPressed: () => Navigator.pop(dialogCtx),
              child: const Text('Cancelar'),
            ),
            Button.destructive(
              onPressed: () async {
                Navigator.pop(dialogCtx);
                final success = await ref
                    .read(settingsVmProvider.notifier)
                    .factoryReset();
                if (success && context.mounted) {
                  context.go('/onboarding');
                }
              },
              child: const Text('Sí, borrar todo'),
            ),
          ],
        );
      },
    );
  }
}

class _SettingsWavePainter extends CustomPainter {
  final double wavePhase;
  final Color waveColor1;
  final Color waveColor2;

  _SettingsWavePainter({
    required this.wavePhase,
    required this.waveColor1,
    required this.waveColor2,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint1 = Paint()
      ..color = waveColor1
      ..style = PaintingStyle.fill;

    final paint2 = Paint()
      ..color = waveColor2
      ..style = PaintingStyle.fill;

    final path1 = Path();
    path1.moveTo(0, size.height);
    for (double x = 0; x <= size.width; x += 1) {
      final y = math.sin((x / size.width * 2 * math.pi) + wavePhase) * 6 +
          (size.height * 0.5);
      path1.lineTo(x, y);
    }
    path1.lineTo(size.width, size.height);
    path1.close();
    canvas.drawPath(path1, paint1);

    final path2 = Path();
    path2.moveTo(0, size.height);
    for (double x = 0; x <= size.width; x += 1) {
      final y =
          math.sin((x / size.width * 2 * math.pi) + wavePhase + math.pi / 2) *
                  5 +
              (size.height * 0.6);
      path2.lineTo(x, y);
    }
    path2.lineTo(size.width, size.height);
    path2.close();
    canvas.drawPath(path2, paint2);
  }

  @override
  bool shouldRepaint(covariant _SettingsWavePainter oldDelegate) {
    return oldDelegate.wavePhase != wavePhase;
  }
}
