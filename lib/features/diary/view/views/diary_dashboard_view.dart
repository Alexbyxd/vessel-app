import 'package:flutter/material.dart' hide Card;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:ming_cute_icons/ming_cute_icons.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart'
    show Card;
import '../../viewmodel/diary_vm.dart';
import 'diary_shared.dart';

class DiaryDashboardView extends ConsumerWidget {
  const DiaryDashboardView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stateAsync = ref.watch(diaryVmProvider);

    return stateAsync.when(
      data: (state) {
        final entries = state.entries;

        final positiveCount =
            entries.where((e) => e.mood == 'happy' || e.mood == 'calm').length;
        final negativeCount = entries
            .where(
              (e) =>
                  e.mood == 'anxious' ||
                  e.mood == 'stressed' ||
                  e.mood == 'sad',
            )
            .length;
        final neutralCount = entries.where((e) => e.mood == 'neutral').length;

        final moodCounts = <String, int>{
          'happy': 0,
          'sad': 0,
          'neutral': 0,
          'stressed': 0,
          'anxious': 0,
          'calm': 0,
        };
        for (final entry in entries) {
          if (moodCounts.containsKey(entry.mood)) {
            moodCounts[entry.mood] = moodCounts[entry.mood]! + 1;
          }
        }

        final totalEntries = entries.length;

        final int positivePercentage = totalEntries > 0
            ? ((positiveCount / totalEntries) * 100).round()
            : 0;

        return SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Dashboard Section Title
              const Text(
                'Estado de Navegación',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: NauticalColors.burgundy,
                  fontFamily: 'Plus Jakarta Sans',
                ),
              ).animate().fade(duration: 300.ms).slideX(begin: -0.05),
              const SizedBox(height: 16),

              // Indicators Grid (Rounded Cards) - Responsive Row with Expanded
              Row(
                children: [
                  Expanded(
                    child: _buildIndicatorCard(
                      title: 'Positivo',
                      count: positiveCount,
                      icon: MingCuteIcons.mgc_sun_line,
                      iconColor: const Color(0xFF166534),
                      bgColor: const Color(0xFFF0FDF4),
                      borderColor: const Color(0xFFBBF7D0),
                      titleColor: const Color(0xFF15803D),
                      valueColor: const Color(0xFF14532D),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _buildIndicatorCard(
                      title: 'Neutral',
                      count: neutralCount,
                      icon: MingCuteIcons.mgc_clouds_line,
                      iconColor: NauticalColors.tealMedium,
                      bgColor: const Color(0xFFF0F9FF),
                      borderColor: const Color(0xFFBAE6FD),
                      titleColor: NauticalColors.tealDark,
                      valueColor: NauticalColors.tealDark,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _buildIndicatorCard(
                      title: 'Negativo',
                      count: negativeCount,
                      icon: MingCuteIcons.mgc_wind_line,
                      iconColor: NauticalColors.rose,
                      bgColor: NauticalColors.roseLight,
                      borderColor: const Color(0xFFFECDD3),
                      titleColor: NauticalColors.burgundy,
                      valueColor: NauticalColors.burgundy,
                    ),
                  ),
                ],
              ).animate().fade(duration: 400.ms, delay: 100.ms).scale(
                    begin: const Offset(0.95, 0.95),
                  ),

              const SizedBox(height: 28),

              // Frequency Chart Title
              const Text(
                'Climas Emocionales',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: NauticalColors.burgundy,
                  fontFamily: 'Plus Jakarta Sans',
                ),
              ).animate().fade(duration: 300.ms, delay: 200.ms).slideX(
                    begin: -0.05,
                  ),
              const SizedBox(height: 14),

              // Individual Mood Cards
              if (totalEntries == 0)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: 36.0,
                      horizontal: 20.0,
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          MingCuteIcons.mgc_compass_line,
                          color: NauticalColors.textMuted.withValues(
                            alpha: 0.4,
                          ),
                          size: 40,
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'Sin datos de navegación registrados aún.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: NauticalColors.textMuted,
                            fontSize: 14,
                            fontStyle: FontStyle.italic,
                            fontFamily: 'Plus Jakarta Sans',
                          ),
                        ),
                      ],
                    ),
                  ),
                ).animate().fade(duration: 400.ms, delay: 250.ms)
              else
                ...['happy', 'calm', 'neutral', 'anxious', 'stressed', 'sad']
                    .map((mood) {
                  final count = moodCounts[mood] ?? 0;
                  final percentage =
                      totalEntries > 0 ? (count / totalEntries) : 0.0;
                  return _buildMoodCard(mood, count, percentage)
                      .animate()
                      .fade(duration: 400.ms, delay: 250.ms)
                      .slideY(begin: 0.05);
                }),

              const SizedBox(height: 20),

              // Insights Bento Card (Flexible height to prevent text overflow)
              Container(
                constraints: const BoxConstraints(minHeight: 160),
                decoration: BoxDecoration(
                  color: NauticalColors.burgundy,
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(
                    color: NauticalColors.roseAccent.withValues(alpha: 0.2),
                    width: 1.0,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: NauticalColors.roseAccent.withValues(alpha: 0.15),
                      blurRadius: 24,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                clipBehavior: Clip.antiAlias,
                child: Stack(
                  children: [
                    Positioned(
                      top: -40,
                      right: -40,
                      width: 160,
                      height: 160,
                      child: Container(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: RadialGradient(
                            colors: [
                              NauticalColors.roseAccent.withValues(alpha: 0.25),
                              Colors.transparent,
                            ],
                          ),
                        ),
                      ),
                    ),
                    const Positioned(
                      top: 18,
                      right: 18,
                      child: Opacity(
                        opacity: 0.6,
                        child: Icon(
                          Icons.auto_awesome,
                          color: Colors.white,
                          size: 28,
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(22.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Row(
                            children: [
                              const Icon(
                                MingCuteIcons.mgc_sailboat_line,
                                color: Color(0xFFF0E9D3),
                                size: 16,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                'ANÁLISIS DE LA SEMANA',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: 1.2,
                                  color: Colors.white.withValues(alpha: 0.85),
                                  fontFamily: 'Plus Jakarta Sans',
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            '¡Tu energía está fluyendo de maravilla!',
                            style: TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                              fontFamily: 'Plus Jakarta Sans',
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            totalEntries > 0
                                ? 'Has mantenido una actitud positiva durante el $positivePercentage% de tus navegaciones diarias.'
                                : 'Comienza registrando tus emociones diarias en la bitácora para ver el resumen de tu travesía.',
                            style: TextStyle(
                              fontSize: 13,
                              height: 1.4,
                              color: Colors.white.withValues(alpha: 0.9),
                              fontFamily: 'Plus Jakarta Sans',
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ).animate().fade(duration: 400.ms, delay: 300.ms).slideY(
                    begin: 0.05,
                  ),
              const SizedBox(height: 24),
            ],
          ),
        );
      },
      loading: () => const Center(
        child: CircularProgressIndicator(
          valueColor: AlwaysStoppedAnimation<Color>(NauticalColors.burgundy),
        ),
      ),
      error: (err, stack) => Center(
        child: Text(
          'Error: $err',
          style: const TextStyle(color: NauticalColors.burgundy),
        ),
      ),
    );
  }

  Widget _buildIndicatorCard({
    required String title,
    required int count,
    required IconData icon,
    required Color iconColor,
    required Color bgColor,
    required Color borderColor,
    required Color titleColor,
    required Color valueColor,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: borderColor, width: 1.5),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 14),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.06),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Center(
              child: Icon(
                icon,
                color: iconColor,
                size: 22,
              ),
            ),
          ),
          const SizedBox(height: 10),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              title.toUpperCase(),
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                letterSpacing: 0.6,
                color: titleColor,
                fontFamily: 'Plus Jakarta Sans',
              ),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            '$count',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: valueColor,
              fontFamily: 'Plus Jakarta Sans',
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMoodCard(String mood, int count, double percentage) {
    final details = getMoodDetails(mood);
    final Color moodColor = details.color;
    final Color iconBgColor = moodColor.withValues(alpha: 0.12);

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: NauticalColors.borderLight,
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: NauticalColors.roseAccent.withValues(alpha: 0.08),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      margin: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Row(
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: iconBgColor,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        details.icon,
                        color: moodColor,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            details.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: NauticalColors.textDark,
                              fontFamily: 'Plus Jakarta Sans',
                            ),
                          ),
                          Text(
                            details.baseEmotion,
                            style: const TextStyle(
                              fontSize: 11,
                              color: NauticalColors.textMuted,
                              fontFamily: 'Plus Jakarta Sans',
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: moodColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '${(percentage * 100).toStringAsFixed(0)}% ($count)',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: moodColor,
                    fontFamily: 'Plus Jakarta Sans',
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: Container(
              height: 8,
              color: NauticalColors.borderLight.withValues(alpha: 0.6),
              child: Align(
                alignment: Alignment.centerLeft,
                child: FractionallySizedBox(
                  widthFactor: percentage.clamp(0.0, 1.0),
                  child: Container(
                    decoration: BoxDecoration(
                      color: moodColor,
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
