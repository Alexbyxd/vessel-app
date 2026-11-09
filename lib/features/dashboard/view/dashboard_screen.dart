import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart'
    show Bone, SkeletonExtension;
import 'package:ming_cute_icons/ming_cute_icons.dart';
import '../viewmodel/dashboard_vm.dart';

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen>
    with TickerProviderStateMixin {
  late AnimationController _waveController;

  @override
  void initState() {
    super.initState();
    _waveController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat();
    // Refresh dashboard data on mount
    Future.microtask(() {
      ref.read(dashboardVmProvider.notifier).refresh();
    });
  }

  @override
  void dispose() {
    _waveController.dispose();
    super.dispose();
  }

  String _getGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return '¡Buen día!';
    if (hour < 19) return '¡Buenas tardes!';
    return '¡Buenas noches!';
  }

  @override
  Widget build(BuildContext context) {
    final stateAsync = ref.watch(dashboardVmProvider);
    final userProfile = stateAsync.asData?.value.userProfile;
    final userName = (userProfile?.fullName.trim().isNotEmpty == true)
        ? userProfile!.fullName.trim()
        : 'Capitán';

    return Scaffold(
      backgroundColor: const Color(0xFFFCFBF7),
      body: Column(
        children: [
          // Luxury Header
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
                          0xFF2A6767,
                        ).withValues(alpha: 0.04),
                      ),
                    ),
                  ),
                ),
                SafeArea(
                  bottom: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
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
                                    MingCuteIcons.mgc_compass_3_line,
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
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: Color(0xFF536164),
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
                              ],
                            ),
                            IconButton(
                              key: const ValueKey('dashboard_settings_button'),
                              tooltip: 'Ajustes',
                              onPressed: () => context.push('/settings'),
                              icon: const Icon(
                                MingCuteIcons.mgc_settings_3_line,
                                color: Color(0xFF2A6767),
                                size: 20,
                              ),
                              style: IconButton.styleFrom(
                                backgroundColor: const Color(
                                  0xFF2A6767,
                                ).withValues(alpha: 0.08),
                                padding: const EdgeInsets.all(10),
                                shape: const CircleBorder(
                                  side: BorderSide(color: Color(0xFFF0E9D3)),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),
                        const Text(
                          'Puerto principal\ny faro de control.',
                          style: TextStyle(
                            fontSize: 28,
                            height: 1.2,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF111827),
                            fontFamily: 'serif',
                            letterSpacing: -0.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

          Expanded(
            child: stateAsync.when(
              data: (state) => _buildContent(context, state),
              loading: () => _buildShimmerLoading(),
              error: (err, stack) => Center(
                child: Padding(
                  padding: const EdgeInsets.all(24.0),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        MingCuteIcons.mgc_alert_line,
                        size: 48,
                        color: Color(0xFF9C3F59),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Error al cargar el panel: $err',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Color(0xFF536164),
                          fontFamily: 'Plus Jakarta Sans',
                        ),
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF2A6767),
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 24,
                            vertical: 12,
                          ),
                        ),
                        onPressed: () =>
                            ref.read(dashboardVmProvider.notifier).refresh(),
                        child: const Text('Reintentar'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContent(BuildContext context, DashboardState state) {
    final score = state.pazMentalScore;
    final moodDetails = _getMoodDetails(state.latestMood);

    return RefreshIndicator(
      onRefresh: () => ref.read(dashboardVmProvider.notifier).refresh(),
      color: const Color(0xFF2A6767),
      backgroundColor: Colors.white,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Section Title Badge
            Row(
              children: [
                const Icon(
                  MingCuteIcons.mgc_compass_2_line,
                  color: Color(0xFF2A6767),
                  size: 20,
                ),
                const SizedBox(width: 8),
                const Text(
                  'Faro de Paz Mental',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF111827),
                    fontFamily: 'Plus Jakarta Sans',
                  ),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFF2A6767).withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFF0E9D3)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 6,
                        height: 6,
                        decoration: const BoxDecoration(
                          color: Color(0xFF2A6767),
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 6),
                      const Text(
                        'En Tiempo Real',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF2A6767),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ).animate().fade(duration: 300.ms).slideX(begin: -0.05),
            const SizedBox(height: 14),

            // Paz Mental Gauge Widget Card
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: const Color(0xFFF0E9D3), width: 1.2),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF2A6767).withValues(alpha: 0.05),
                    blurRadius: 20,
                    offset: const Offset(0, 8),
                  ),
                  BoxShadow(
                    color: const Color(0xFF9C3F59).withValues(alpha: 0.02),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: const Color(
                                0xFF2A6767,
                              ).withValues(alpha: 0.08),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              MingCuteIcons.mgc_sparkles_line,
                              color: Color(0xFF2A6767),
                              size: 18,
                            ),
                          ),
                          const SizedBox(width: 10),
                          const Text(
                            'NIVEL DE ARMONÍA',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF536164),
                              letterSpacing: 1.2,
                              fontFamily: 'Plus Jakarta Sans',
                            ),
                          ),
                        ],
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: _getScoreColor(score).withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: _getScoreColor(score).withValues(alpha: 0.3),
                          ),
                        ),
                        child: Text(
                          _getScoreStatus(score),
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: _getScoreColor(score),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),

                  // Custom Animated Gauge
                  _CustomGauge(score: score)
                      .animate()
                      .fade(duration: 500.ms)
                      .scale(begin: const Offset(0.92, 0.92)),
                  const SizedBox(height: 16),

                  Text(
                    _getScoreDescription(score),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 13,
                      height: 1.4,
                      color: Color(0xFF536164),
                      fontFamily: 'Plus Jakarta Sans',
                    ),
                  ),
                  const SizedBox(height: 18),

                  // Status Indicator Badges Capsule
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFCFBF7),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFFF0E9D3)),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _buildGaugeStatChip(
                          icon: MingCuteIcons.mgc_coin_line,
                          label: 'Finanzas',
                          status: state.todaySpending == 0
                              ? 'Sin gastos'
                              : 'Bs. ${state.todaySpending.toStringAsFixed(0)}',
                          color: const Color(0xFF9C3F59),
                        ),
                        Container(
                          width: 1,
                          height: 20,
                          color: const Color(0xFFF0E9D3),
                        ),
                        _buildGaugeStatChip(
                          icon: MingCuteIcons.mgc_time_line,
                          label: 'Enfoque',
                          status: '${state.activeFocusSessionsCount} ses.',
                          color: const Color(0xFF2A6767),
                        ),
                        Container(
                          width: 1,
                          height: 20,
                          color: const Color(0xFFF0E9D3),
                        ),
                        _buildGaugeStatChip(
                          icon: MingCuteIcons.mgc_calendar_line,
                          label: 'Agenda',
                          status: '${state.todayActivitiesCount} act.',
                          color: const Color(0xFF8A5A44),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ).animate().fade(duration: 400.ms, delay: 100.ms).slideY(begin: 0.05),
            const SizedBox(height: 28),

            // Today's Summary Section Title
            Row(
              children: [
                const Icon(
                  MingCuteIcons.mgc_grid_2_line,
                  color: Color(0xFF9C3F59),
                  size: 20,
                ),
                const SizedBox(width: 8),
                const Text(
                  'Resumen de Navegación',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF111827),
                    fontFamily: 'Plus Jakarta Sans',
                  ),
                ),
              ],
            )
                .animate()
                .fade(duration: 300.ms, delay: 200.ms)
                .slideX(begin: -0.05),
            const SizedBox(height: 14),

            // Grid of 4 Cards
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 14,
              crossAxisSpacing: 14,
              childAspectRatio: 1.15,
              children: [
                _buildSummaryCard(
                  title: 'Gastos de Hoy',
                  value: 'Bs. ${state.todaySpending.toStringAsFixed(2)}',
                  subtitle: 'Bitácora financiera',
                  icon: MingCuteIcons.mgc_wallet_4_line,
                  bgWatermarkIcon: MingCuteIcons.mgc_coin_line,
                  subtitleIcon: MingCuteIcons.mgc_bill_line,
                  valueIcon: MingCuteIcons.mgc_cash_line,
                  iconColor: const Color(0xFF9C3F59),
                  bgColor: const Color(0xFF9C3F59).withValues(alpha: 0.08),
                  delayMs: 250,
                  onTap: () => _showSpendingModal(context, state),
                ),
                _buildSummaryCard(
                  title: 'Sesiones Enfoque',
                  value:
                      '${state.activeFocusSessionsCount} ${state.activeFocusSessionsCount == 1 ? 'sesión' : 'sesiones'}',
                  subtitle: 'Tiempo en faro',
                  icon: MingCuteIcons.mgc_time_line,
                  bgWatermarkIcon: MingCuteIcons.mgc_sparkles_2_line,
                  subtitleIcon: MingCuteIcons.mgc_fire_line,
                  valueIcon: MingCuteIcons.mgc_play_circle_line,
                  iconColor: const Color(0xFF2A6767),
                  bgColor: const Color(0xFF2A6767).withValues(alpha: 0.08),
                  delayMs: 300,
                  onTap: () => _showFocusModal(context, state),
                ),
                _buildSummaryCard(
                  title: 'Estado de Ánimo',
                  value: moodDetails.label,
                  subtitle: 'Registro de diario',
                  icon: moodDetails.icon,
                  bgWatermarkIcon: MingCuteIcons.mgc_emoji_line,
                  subtitleIcon: MingCuteIcons.mgc_notebook_line,
                  valueIcon: moodDetails.icon,
                  iconColor: moodDetails.color,
                  bgColor: moodDetails.bgColor,
                  delayMs: 350,
                  onTap: () => _showMoodModal(context, state, moodDetails),
                ),
                _buildSummaryCard(
                  title: 'Actividades',
                  value:
                      '${state.todayActivitiesCount} ${state.todayActivitiesCount == 1 ? 'actividad' : 'actividades'}',
                  subtitle: 'Agenda de hoy',
                  icon: MingCuteIcons.mgc_calendar_line,
                  bgWatermarkIcon: MingCuteIcons.mgc_calendar_day_line,
                  subtitleIcon: MingCuteIcons.mgc_task_line,
                  valueIcon: MingCuteIcons.mgc_check_circle_line,
                  iconColor: const Color(0xFF8A5A44),
                  bgColor: const Color(0xFF8A5A44).withValues(alpha: 0.08),
                  delayMs: 400,
                  onTap: () => _showActivitiesModal(context, state),
                ),
              ],
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildGaugeStatChip({
    required IconData icon,
    required String label,
    required String status,
    required Color color,
  }) {
    return Row(
      children: [
        Icon(icon, size: 14, color: color),
        const SizedBox(width: 6),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: const TextStyle(
                fontSize: 10,
                color: Color(0xFF536164),
                fontWeight: FontWeight.w500,
              ),
            ),
            Text(
              status,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                color: Color(0xFF111827),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Color _getScoreColor(double score) {
    if (score < 40) return const Color(0xFFD94E34);
    if (score < 70) return const Color(0xFFD97706);
    return const Color(0xFF2A6767);
  }

  Widget _buildSummaryCard({
    required String title,
    required String value,
    required String subtitle,
    required IconData icon,
    required IconData bgWatermarkIcon,
    required IconData subtitleIcon,
    IconData? valueIcon,
    required Color iconColor,
    required Color bgColor,
    required int delayMs,
    required VoidCallback onTap,
  }) {
    return _TactileCard(
      onTap: onTap,
      child: Container(
        clipBehavior: Clip.antiAlias,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFFF0E9D3), width: 1.2),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF2A6767).withValues(alpha: 0.04),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Stack(
          children: [
            // Subtle background watermark icon
            Positioned(
              right: -8,
              bottom: -8,
              child: Icon(
                bgWatermarkIcon,
                size: 60,
                color: iconColor.withValues(alpha: 0.05),
              ),
            ),
            // Main Card Contents
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // Top Row: Title + Main Icon Badge
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF536164),
                          fontFamily: 'Plus Jakarta Sans',
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: bgColor,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: iconColor.withValues(alpha: 0.15),
                        ),
                      ),
                      child: Icon(icon, color: iconColor, size: 15),
                    ),
                  ],
                ),

                // Middle Row: Value with Value Icon
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    if (valueIcon != null) ...[
                      Icon(valueIcon, size: 15, color: iconColor),
                      const SizedBox(width: 4),
                    ],
                    Expanded(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          value,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF111827),
                            fontFamily: 'Plus Jakarta Sans',
                          ),
                        ),
                      ),
                    ),
                  ],
                ),

                // Bottom Row: Subtitle Icon + Subtitle Text + Action Indicator Icon
                Row(
                  children: [
                    Icon(subtitleIcon, size: 12, color: iconColor),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w500,
                          color: Color(0xFF536164),
                          fontFamily: 'Plus Jakarta Sans',
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.all(3),
                      decoration: BoxDecoration(
                        color: iconColor.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Icon(
                        MingCuteIcons.mgc_arrow_right_up_line,
                        size: 11,
                        color: iconColor,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    ).animate().fade(duration: 400.ms, delay: delayMs.ms).slideY(begin: 0.08);
  }

  // --- Luxury Modal Bottom Sheets (Native showModalBottomSheet) ---

  Future<void> _showDetailModalSheet({
    required BuildContext context,
    required String title,
    required String subtitle,
    required IconData headerIcon,
    required Color headerColor,
    required Widget content,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useRootNavigator: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Container(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.85,
          ),
          decoration: const BoxDecoration(
            color: Color(0xFFFCFBF7),
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(28),
              topRight: Radius.circular(28),
            ),
            boxShadow: [
              BoxShadow(
                color: Color(0x1F111827),
                blurRadius: 24,
                offset: Offset(0, -6),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 12),
              Center(
                child: Container(
                  width: 44,
                  height: 5,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE5E2E1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24.0),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: headerColor.withValues(alpha: 0.12),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: headerColor.withValues(alpha: 0.2),
                          width: 1,
                        ),
                      ),
                      child: Icon(headerIcon, color: headerColor, size: 22),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF111827),
                              fontFamily: 'Plus Jakarta Sans',
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            subtitle,
                            style: const TextStyle(
                              fontSize: 12,
                              color: Color(0xFF536164),
                              fontFamily: 'Plus Jakarta Sans',
                            ),
                          ),
                        ],
                      ),
                    ),
                    Material(
                      color: Colors.transparent,
                      child: InkWell(
                        onTap: () => Navigator.of(context).pop(),
                        borderRadius: BorderRadius.circular(20),
                        child: Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color:
                                const Color(0xFF536164).withValues(alpha: 0.08),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            MingCuteIcons.mgc_close_line,
                            size: 20,
                            color: Color(0xFF536164),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              const Divider(height: 1, thickness: 1, color: Color(0xFFF0E9D3)),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
                  child: content,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildStatTile({
    required IconData icon,
    required String label,
    required String value,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFF0E9D3)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 18, color: color),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 11,
                    color: Color(0xFF536164),
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF111827),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showSpendingModal(BuildContext context, DashboardState state) {
    _showDetailModalSheet(
      context: context,
      title: 'Detalle de Finanzas',
      subtitle: 'Resumen de movimientos e ingresos/gastos',
      headerIcon: MingCuteIcons.mgc_wallet_4_line,
      headerColor: const Color(0xFF9C3F59),
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 2.2,
            children: [
              _buildStatTile(
                icon: MingCuteIcons.mgc_coin_line,
                label: 'Gastos de Hoy',
                value: 'Bs. ${state.todaySpending.toStringAsFixed(2)}',
                color: const Color(0xFF9C3F59),
              ),
              _buildStatTile(
                icon: MingCuteIcons.mgc_calendar_line,
                label: 'Gastos del Mes',
                value: 'Bs. ${state.monthlySpending.toStringAsFixed(2)}',
                color: const Color(0xFFD97706),
              ),
              _buildStatTile(
                icon: MingCuteIcons.mgc_safe_flash_line,
                label: 'Límite Mensual',
                value: state.monthlyBudgetLimit > 0
                    ? 'Bs. ${state.monthlyBudgetLimit.toStringAsFixed(2)}'
                    : 'Sin límite',
                color: const Color(0xFF2A6767),
              ),
              _buildStatTile(
                icon: MingCuteIcons.mgc_bill_line,
                label: 'Transacciones Hoy',
                value: '${state.todayTransactions.length}',
                color: const Color(0xFF536164),
              ),
            ],
          ),
          const SizedBox(height: 24),
          const Row(
            children: [
              Icon(
                MingCuteIcons.mgc_list_check_line,
                size: 18,
                color: Color(0xFF9C3F59),
              ),
              SizedBox(width: 8),
              Text(
                'Movimientos de hoy',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF111827),
                  fontFamily: 'Plus Jakarta Sans',
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (state.todayTransactions.isEmpty)
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFF0E9D3)),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFF9C3F59).withValues(alpha: 0.08),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      MingCuteIcons.mgc_safe_flash_line,
                      color: Color(0xFF9C3F59),
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 14),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Sin gastos registrados hoy',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF111827),
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Tus finanzas se mantienen en orden.',
                          style: TextStyle(
                            fontSize: 12,
                            color: Color(0xFF536164),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: state.todayTransactions.length,
              separatorBuilder: (context, index) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                final tx = state.todayTransactions[index];
                final isExpense = tx.type == 'expense';
                return Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFFF0E9D3)),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: isExpense
                              ? const Color(0xFF9C3F59).withValues(alpha: 0.1)
                              : const Color(0xFF2A6767).withValues(alpha: 0.1),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          isExpense
                              ? MingCuteIcons.mgc_card_pay_line
                              : MingCuteIcons.mgc_coin_line,
                          color: isExpense
                              ? const Color(0xFF9C3F59)
                              : const Color(0xFF2A6767),
                          size: 18,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              tx.description ??
                                  (isExpense ? 'Gasto' : 'Ingreso'),
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                                color: Color(0xFF111827),
                              ),
                            ),
                            Text(
                              'Método: ${tx.paymentMethod}',
                              style: const TextStyle(
                                fontSize: 11,
                                color: Color(0xFF536164),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        '${isExpense ? '-' : '+'} Bs. ${tx.amount.toStringAsFixed(2)}',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                          color: isExpense
                              ? const Color(0xFF9C3F59)
                              : const Color(0xFF2A6767),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
        ],
      ),
    );
  }

  void _showFocusModal(BuildContext context, DashboardState state) {
    final successRate = state.activeFocusSessionsCount > 0
        ? ((state.completedFocusSessionsCount /
                    state.activeFocusSessionsCount) *
                100)
            .toInt()
        : 100;

    _showDetailModalSheet(
      context: context,
      title: 'Faro de Concentración',
      subtitle: 'Estadísticas de tus sesiones de enfoque',
      headerIcon: MingCuteIcons.mgc_time_line,
      headerColor: const Color(0xFF2A6767),
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 2.2,
            children: [
              _buildStatTile(
                icon: MingCuteIcons.mgc_play_circle_line,
                label: 'Sesiones de Hoy',
                value: '${state.activeFocusSessionsCount}',
                color: const Color(0xFF2A6767),
              ),
              _buildStatTile(
                icon: MingCuteIcons.mgc_check_circle_line,
                label: 'Completadas',
                value: '${state.completedFocusSessionsCount}',
                color: const Color(0xFF2A6767),
              ),
              _buildStatTile(
                icon: MingCuteIcons.mgc_time_line,
                label: 'Tiempo Enfocado',
                value: '${state.totalFocusMinutesToday} min',
                color: const Color(0xFF536164),
              ),
              _buildStatTile(
                icon: MingCuteIcons.mgc_sparkles_line,
                label: 'Tasa de Éxito',
                value: '$successRate%',
                color: const Color(0xFFD97706),
              ),
            ],
          ),
          const SizedBox(height: 24),
          if (state.lastSession != null) ...[
            const Row(
              children: [
                Icon(
                  MingCuteIcons.mgc_history_line,
                  size: 18,
                  color: Color(0xFF2A6767),
                ),
                SizedBox(width: 8),
                Text(
                  'Última sesión registrada',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF111827),
                    fontFamily: 'Plus Jakarta Sans',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFF0E9D3)),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFF2A6767).withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      state.lastSession!.wasCompleted
                          ? MingCuteIcons.mgc_check_circle_fill
                          : MingCuteIcons.mgc_pause_circle_line,
                      color: const Color(0xFF2A6767),
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          state.lastSession!.wasCompleted
                              ? 'Sesión Completada'
                              : 'Sesión Interrumpida',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                            color: Color(0xFF111827),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Duración: ${state.lastSession!.actualDurationSecs ~/ 60} min (Plan: ${state.lastSession!.plannedDurationSecs ~/ 60} min)',
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFF536164),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ] else
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFF0E9D3)),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFF2A6767).withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      MingCuteIcons.mgc_fire_line,
                      color: Color(0xFF2A6767),
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 14),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '¡Momento de encender el faro!',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF111827),
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Iniciá un bloque de concentración para potenciar tu día.',
                          style: TextStyle(
                            fontSize: 12,
                            color: Color(0xFF536164),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  void _showMoodModal(
    BuildContext context,
    DashboardState state,
    _MoodDesign moodDetails,
  ) {
    final entry = state.latestDiaryEntry;

    _showDetailModalSheet(
      context: context,
      title: 'Diario de Ánimo',
      subtitle: 'Registro de bienestar y emociones',
      headerIcon: moodDetails.icon,
      headerColor: moodDetails.color,
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 2.2,
            children: [
              _buildStatTile(
                icon: moodDetails.icon,
                label: 'Ánimo Actual',
                value: moodDetails.label,
                color: moodDetails.color,
              ),
              _buildStatTile(
                icon: MingCuteIcons.mgc_book_2_line,
                label: 'Entradas del Mes',
                value: '${state.monthlyDiaryCount}',
                color: const Color(0xFF9C3F59),
              ),
              _buildStatTile(
                icon: MingCuteIcons.mgc_calendar_line,
                label: 'Registro de Hoy',
                value: entry != null ? 'Completado' : 'Pendiente',
                color: entry != null
                    ? const Color(0xFF2A6767)
                    : const Color(0xFFD97706),
              ),
              _buildStatTile(
                icon: MingCuteIcons.mgc_sparkles_2_line,
                label: 'Bienestar Faro',
                value: '${state.pazMentalScore.toInt()}%',
                color: const Color(0xFF2A6767),
              ),
            ],
          ),
          const SizedBox(height: 24),
          const Row(
            children: [
              Icon(
                MingCuteIcons.mgc_notebook_line,
                size: 18,
                color: Color(0xFF2A6767),
              ),
              SizedBox(width: 8),
              Text(
                'Última nota en la bitácora',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF111827),
                  fontFamily: 'Plus Jakarta Sans',
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (entry != null)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFF0E9D3)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          entry.title.isNotEmpty ? entry.title : 'Sin título',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                            color: Color(0xFF111827),
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: moodDetails.bgColor,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              moodDetails.icon,
                              size: 14,
                              color: moodDetails.color,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              moodDetails.label,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: moodDetails.color,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        MingCuteIcons.mgc_quote_left_line,
                        size: 16,
                        color: Color(0xFF536164),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          entry.content,
                          maxLines: 4,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 13,
                            color: Color(0xFF111827),
                            height: 1.4,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            )
          else
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFF0E9D3)),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFF9C3F59).withValues(alpha: 0.08),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      MingCuteIcons.mgc_notebook_line,
                      color: Color(0xFF9C3F59),
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 14),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Aún no registraste tu día',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF111827),
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Escribir en el diario aclara tus ideas y relaja la mente.',
                          style: TextStyle(
                            fontSize: 12,
                            color: Color(0xFF536164),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  void _showActivitiesModal(BuildContext context, DashboardState state) {
    final pendingCount =
        state.todayActivitiesCount - state.completedActivitiesCount;
    final progress = state.todayActivitiesCount > 0
        ? state.completedActivitiesCount / state.todayActivitiesCount
        : 1.0;

    _showDetailModalSheet(
      context: context,
      title: 'Agenda y Actividades',
      subtitle: 'Compromisos y tareas programadas hoy',
      headerIcon: MingCuteIcons.mgc_calendar_line,
      headerColor: const Color(0xFF8A5A44),
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Progress Bar Header
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFF0E9D3)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Progreso de Hoy',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF111827),
                      ),
                    ),
                    Text(
                      '${(progress * 100).toInt()}% completado',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF8A5A44),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 8,
                    backgroundColor: const Color(
                      0xFF8A5A44,
                    ).withValues(alpha: 0.12),
                    valueColor: const AlwaysStoppedAnimation<Color>(
                      Color(0xFF8A5A44),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          GridView.count(
            crossAxisCount: 3,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 1.6,
            children: [
              _buildStatTile(
                icon: MingCuteIcons.mgc_task_line,
                label: 'Agendadas',
                value: '${state.todayActivitiesCount}',
                color: const Color(0xFF8A5A44),
              ),
              _buildStatTile(
                icon: MingCuteIcons.mgc_check_circle_line,
                label: 'Completadas',
                value: '${state.completedActivitiesCount}',
                color: const Color(0xFF2A6767),
              ),
              _buildStatTile(
                icon: MingCuteIcons.mgc_time_line,
                label: 'Pendientes',
                value: '$pendingCount',
                color: const Color(0xFFD97706),
              ),
            ],
          ),
          const SizedBox(height: 24),
          const Row(
            children: [
              Icon(
                MingCuteIcons.mgc_calendar_day_line,
                size: 18,
                color: Color(0xFF8A5A44),
              ),
              SizedBox(width: 8),
              Text(
                'Lista de Actividades',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF111827),
                  fontFamily: 'Plus Jakarta Sans',
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (state.todayActivities.isEmpty)
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFF0E9D3)),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFF8A5A44).withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      MingCuteIcons.mgc_calendar_day_line,
                      color: Color(0xFF8A5A44),
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 14),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Sin actividades agendadas hoy',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF111827),
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Disfrutá de un día libre o planificá nuevas tareas.',
                          style: TextStyle(
                            fontSize: 12,
                            color: Color(0xFF536164),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: state.todayActivities.length,
              separatorBuilder: (context, index) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                final act = state.todayActivities[index];
                return Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFFF0E9D3)),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        act.isCompleted
                            ? MingCuteIcons.mgc_check_circle_fill
                            : MingCuteIcons.mgc_time_line,
                        color: act.isCompleted
                            ? const Color(0xFF2A6767)
                            : const Color(0xFFD97706),
                        size: 20,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              act.title,
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                                color: const Color(0xFF111827),
                                decoration: act.isCompleted
                                    ? TextDecoration.lineThrough
                                    : null,
                              ),
                            ),
                            if (act.location != null &&
                                act.location!.isNotEmpty)
                              Text(
                                'Lugar: ${act.location}',
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: Color(0xFF536164),
                                ),
                              ),
                          ],
                        ),
                      ),
                      Text(
                        '${act.activityTime.hour.toString().padLeft(2, '0')}:${act.activityTime.minute.toString().padLeft(2, '0')}',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF536164),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
        ],
      ),
    );
  }

  Widget _buildShimmerLoading() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Bone(width: 120, height: 24),
          const SizedBox(height: 8),
          const Bone(width: 200, height: 14),
          const SizedBox(height: 24),
          const Bone(
            width: double.infinity,
            height: 250,
            borderRadius: BorderRadius.all(Radius.circular(24)),
          ),
          const SizedBox(height: 24),
          const Bone(width: 150, height: 18),
          const SizedBox(height: 16),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 16,
            crossAxisSpacing: 16,
            childAspectRatio: 1.15,
            children: List.generate(4, (index) {
              return const Bone(
                width: double.infinity,
                height: double.infinity,
                borderRadius: BorderRadius.all(Radius.circular(20)),
              );
            }),
          ),
        ],
      ).asSkeleton(),
    );
  }

  String _getScoreStatus(double score) {
    if (score < 40) {
      return 'Con estrés';
    }
    if (score < 70) {
      return 'En equilibrio';
    }
    return 'Tranquilo y calmo';
  }

  String _getScoreDescription(double score) {
    if (score < 40) {
      return '¡Tómate un descanso! Proba hacer una sesión de enfoque o escribir cómo te sentís en el diario.';
    }
    if (score < 70) {
      return '¡Todo está bajo control! Sigue manteniendo tus rutinas.';
    }
    return '¡Excelente! Tu presupuesto, sesiones y agenda están en armonía.';
  }

  _MoodDesign _getMoodDetails(String mood) {
    switch (mood) {
      case 'happy':
        return _MoodDesign(
          label: 'Feliz',
          icon: MingCuteIcons.mgc_happy_line,
          color: const Color(0xFFD97706),
          bgColor: const Color(0xFFD97706).withValues(alpha: 0.1),
        );
      case 'sad':
        return _MoodDesign(
          label: 'Triste',
          icon: MingCuteIcons.mgc_sad_line,
          color: const Color(0xFF536164),
          bgColor: const Color(0xFF536164).withValues(alpha: 0.1),
        );
      case 'neutral':
        return _MoodDesign(
          label: 'Neutral',
          icon: MingCuteIcons.mgc_emoji_line,
          color: const Color(0xFF2A6767),
          bgColor: const Color(0xFF2A6767).withValues(alpha: 0.1),
        );
      case 'stressed':
        return _MoodDesign(
          label: 'Estresado',
          icon: MingCuteIcons.mgc_confused_line,
          color: const Color(0xFF9C3F59),
          bgColor: const Color(0xFF9C3F59).withValues(alpha: 0.1),
        );
      case 'anxious':
        return _MoodDesign(
          label: 'Ansioso',
          icon: MingCuteIcons.mgc_fog_line,
          color: const Color(0xFF7D2742),
          bgColor: const Color(0xFF7D2742).withValues(alpha: 0.1),
        );
      case 'calm':
        return _MoodDesign(
          label: 'Calmado',
          icon: MingCuteIcons.mgc_heart_line,
          color: const Color(0xFF2A6767),
          bgColor: const Color(0xFF2A6767).withValues(alpha: 0.1),
        );
      default:
        return _MoodDesign(
          label: 'Sin registros',
          icon: MingCuteIcons.mgc_notebook_line,
          color: const Color(0xFF536164),
          bgColor: const Color(0xFF536164).withValues(alpha: 0.1),
        );
    }
  }
}

class _TactileCard extends StatefulWidget {
  final Widget child;
  final VoidCallback onTap;

  const _TactileCard({
    required this.child,
    required this.onTap,
  });

  @override
  State<_TactileCard> createState() => _TactileCardState();
}

class _TactileCardState extends State<_TactileCard> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    return AnimatedScale(
      scale: _isPressed ? 0.98 : 1.0,
      duration: const Duration(milliseconds: 120),
      curve: Curves.easeOutCubic,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: widget.onTap,
          onHighlightChanged: (highlighted) {
            setState(() {
              _isPressed = highlighted;
            });
          },
          borderRadius: BorderRadius.circular(20),
          splashColor: const Color(0xFF2A6767).withValues(alpha: 0.08),
          highlightColor: Colors.transparent,
          child: widget.child,
        ),
      ),
    );
  }
}

class _MoodDesign {
  final String label;
  final IconData icon;
  final Color color;
  final Color bgColor;

  _MoodDesign({
    required this.label,
    required this.icon,
    required this.color,
    required this.bgColor,
  });
}

class _CustomGauge extends StatefulWidget {
  final double score;

  const _CustomGauge({required this.score});

  @override
  State<_CustomGauge> createState() => _CustomGaugeState();
}

class _CustomGaugeState extends State<_CustomGauge>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );

    _animation = Tween<double>(
      begin: 0.0,
      end: widget.score,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic));

    _controller.forward();
  }

  @override
  void didUpdateWidget(covariant _CustomGauge oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.score != widget.score) {
      _animation = Tween<double>(begin: _animation.value, end: widget.score)
          .animate(
            CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic),
          );
      _controller.forward(from: 0.0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Color _getScoreColor(double score) {
    if (score < 40) return const Color(0xFFD94E34);
    if (score < 70) return const Color(0xFFD97706);
    return const Color(0xFF2A6767);
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) {
        final currentScore = _animation.value;
        return CustomPaint(
          size: const Size(220, 130),
          painter: _GaugePainter(score: currentScore),
          child: SizedBox(
            width: 220,
            height: 130,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Text(
                  '${currentScore.toInt()}%',
                  style: TextStyle(
                    fontSize: 38,
                    fontWeight: FontWeight.w800,
                    color: _getScoreColor(currentScore),
                    fontFamily: 'Plus Jakarta Sans',
                    letterSpacing: -1,
                  ),
                ),
                const SizedBox(height: 10),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _GaugePainter extends CustomPainter {
  final double score;

  _GaugePainter({required this.score});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height - 12);
    final radius = size.width / 2 - 16;

    // Background track
    final bgPaint = Paint()
      ..color = const Color(0xFF9C3F59).withValues(alpha: 0.08)
      ..strokeWidth = 14
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      math.pi,
      math.pi,
      false,
      bgPaint,
    );

    // Dynamic gradient colors based on score
    List<Color> gradientColors;
    if (score < 40) {
      gradientColors = [
        const Color(0xFFD94E34),
        const Color(0xFFE27052),
      ];
    } else if (score < 70) {
      gradientColors = [
        const Color(0xFFD97706),
        const Color(0xFFF2A154),
      ];
    } else {
      gradientColors = [
        const Color(0xFF2A6767),
        const Color(0xFF4A9B9B),
      ];
    }

    final sweepAngle = math.pi * (score.clamp(0.0, 100.0) / 100.0);

    if (sweepAngle > 0.01) {
      final rect = Rect.fromCircle(center: center, radius: radius);
      final gradient = SweepGradient(
        center: FractionalOffset.bottomCenter,
        startAngle: math.pi,
        endAngle: 2 * math.pi,
        colors: gradientColors,
      );

      final activePaint = Paint()
        ..shader = gradient.createShader(rect)
        ..strokeWidth = 14
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round;

      canvas.drawArc(
        rect,
        math.pi,
        sweepAngle,
        false,
        activePaint,
      );

      // Glowing pointer at the end of the arc
      final pointerAngle = math.pi + sweepAngle;
      final pointerX = center.dx + radius * math.cos(pointerAngle);
      final pointerY = center.dy + radius * math.sin(pointerAngle);
      final pointerCenter = Offset(pointerX, pointerY);

      // Outer glow
      final glowPaint = Paint()
        ..color = gradientColors.last.withValues(alpha: 0.35)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6);
      canvas.drawCircle(pointerCenter, 9, glowPaint);

      // White ring
      final ringPaint = Paint()
        ..color = Colors.white
        ..style = PaintingStyle.fill;
      canvas.drawCircle(pointerCenter, 5.5, ringPaint);

      // Inner dot
      final dotPaint = Paint()
        ..color = gradientColors.last
        ..style = PaintingStyle.fill;
      canvas.drawCircle(pointerCenter, 3.5, dotPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _GaugePainter oldDelegate) {
    return oldDelegate.score != score;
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
