import 'package:flutter/material.dart';
import 'package:ming_cute_icons/ming_cute_icons.dart';

/// Nautical theme color constants for the Diary feature.
class NauticalColors {
  // Burgundy / Rose
  static const Color burgundy = Color(0xFF7E2742);
  static const Color rose = Color(0xFF9C3F59);
  static const Color roseLight = Color(0xFFFFF5F7);
  static const Color roseAccent = Color(0xFFFF8EAA);

  // Nautical Teal
  static const Color tealDark = Color(0xFF095050);
  static const Color tealMedium = Color(0xFF1A5C5F);
  static const Color tealLight = Color(0xFF2A6767);
  static const Color tealSurface = Color(0xFFE6F3F3);

  // Parchment & Creams
  static const Color parchment = Color(0xFFFCFBF7);
  static const Color parchmentCard = Color(0xFFFAF6F2);
  static const Color background = Color(0xFFFCF9F8);
  static const Color borderGold = Color(0xFFF0E9D3);
  static const Color borderLight = Color(0xFFE6E1E1);

  // Text
  static const Color textDark = Color(0xFF1C1B1B);
  static const Color textMedium = Color(0xFF544245);
  static const Color textMuted = Color(0xFF877275);
}

class MoodDesign {
  final String label;
  final String baseEmotion;
  final IconData icon;
  final Color color;

  const MoodDesign({
    required this.label,
    required this.baseEmotion,
    required this.icon,
    required this.color,
  });
}

MoodDesign getMoodDetails(String mood) {
  switch (mood) {
    case 'happy':
      return const MoodDesign(
        label: 'Mar Calmo y Soleado',
        baseEmotion: 'Feliz',
        icon: MingCuteIcons.mgc_sun_line,
        color: Color(0xFFD97706),
      );
    case 'sad':
      return const MoodDesign(
        label: 'Lluvia Purificadora',
        baseEmotion: 'Triste',
        icon: MingCuteIcons.mgc_rain_line,
        color: Color(0xFF2563EB),
      );
    case 'neutral':
      return const MoodDesign(
        label: 'Brisa Ligera',
        baseEmotion: 'Neutral',
        icon: MingCuteIcons.mgc_clouds_line,
        color: Color(0xFF536164),
      );
    case 'stressed':
      return const MoodDesign(
        label: 'Ajustando Velas',
        baseEmotion: 'Estresado',
        icon: MingCuteIcons.mgc_wave_line,
        color: Color(0xFFC2410C),
      );
    case 'anxious':
      return const MoodDesign(
        label: 'Niebla Protectora',
        baseEmotion: 'Ansioso',
        icon: MingCuteIcons.mgc_fog_line,
        color: Color(0xFF7C3AED),
      );
    case 'calm':
      return const MoodDesign(
        label: 'Viento en Popa',
        baseEmotion: 'Calmado',
        icon: MingCuteIcons.mgc_sailboat_line,
        color: NauticalColors.tealDark,
      );
    default:
      return const MoodDesign(
        label: 'Brisa Ligera',
        baseEmotion: 'Neutral',
        icon: MingCuteIcons.mgc_clouds_line,
        color: Color(0xFF64748B),
      );
  }
}

List<Color> getGradientColors(String mood) {
  switch (mood) {
    case 'happy':
      return const [Color(0xFFD97706), Color(0xFFFBBF24)];
    case 'sad':
      return const [Color(0xFF1E3A8A), Color(0xFF3B82F6)];
    case 'neutral':
      return const [Color(0xFF475569), Color(0xFF64748B)];
    case 'stressed':
      return const [NauticalColors.burgundy, Color(0xFFC2410C)];
    case 'anxious':
      return const [Color(0xFF581C87), Color(0xFF8B5CF6)];
    case 'calm':
      return const [NauticalColors.tealDark, NauticalColors.tealMedium];
    default:
      return const [NauticalColors.tealMedium, NauticalColors.tealLight];
  }
}

String getMonthName(int month) {
  const list = [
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
  return list[month - 1];
}
