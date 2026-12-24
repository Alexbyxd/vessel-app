import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ming_cute_icons/ming_cute_icons.dart';
import 'package:vessel_app/features/diary/view/views/diary_shared.dart';
import 'package:vessel_app/shared/ui/faro_tokens.dart';

import '../../helpers/pump_app.dart';

void main() {
  group('Faro diary mood palette', () {
    test('each mood has its Faro color and background and all six differ', () {
      const expected = <String, (Color color, Color background)>{
        'happy': (FaroColors.orange, FaroColors.butter),
        'sad': (FaroColors.purple, FaroColors.lavender),
        'neutral': (FaroColors.surfaceContainerHigh, FaroColors.paperPill),
        'stressed': (FaroColors.pink, FaroColors.pinkSoft),
        'anxious': (FaroColors.apricot, FaroColors.peach),
        'calm': (FaroColors.mint, FaroColors.mintDeep),
      };

      expect(kDiaryMoodKeys, hasLength(6));
      for (final mood in kDiaryMoodKeys) {
        final details = getMoodDetails(mood);
        expect(details.color, expected[mood]!.$1, reason: '$mood color');
        expect(
          details.background,
          expected[mood]!.$2,
          reason: '$mood background',
        );
      }

      final colors = kDiaryMoodKeys
          .map((mood) => getMoodDetails(mood).color)
          .toSet();
      expect(colors, hasLength(6));

      final backgrounds = kDiaryMoodKeys
          .map((mood) => getMoodDetails(mood).background)
          .toSet();
      expect(backgrounds, hasLength(6));
    });

    test('getMoodDetails keeps literal labels, emotions and MingCute icons', () {
      const expected = <String, (String label, String emotion, IconData icon)>{
        'happy': (
          'Mar Calmo y Soleado',
          'Feliz',
          MingCuteIcons.mgc_sun_line,
        ),
        'sad': (
          'Lluvia Purificadora',
          'Triste',
          MingCuteIcons.mgc_rain_line,
        ),
        'neutral': (
          'Brisa Ligera',
          'Neutral',
          MingCuteIcons.mgc_clouds_line,
        ),
        'stressed': (
          'Ajustando Velas',
          'Estresado',
          MingCuteIcons.mgc_wave_line,
        ),
        'anxious': (
          'Niebla Protectora',
          'Ansioso',
          MingCuteIcons.mgc_fog_line,
        ),
        'calm': (
          'Viento en Popa',
          'Calmado',
          MingCuteIcons.mgc_sailboat_line,
        ),
      };

      for (final mood in kDiaryMoodKeys) {
        final details = getMoodDetails(mood);
        expect(details.label, expected[mood]!.$1, reason: '$mood label');
        expect(details.baseEmotion, expected[mood]!.$2, reason: '$mood emotion');
        expect(details.icon, expected[mood]!.$3, reason: '$mood icon');
      }

      final fallback = getMoodDetails('unknown');
      expect(fallback.label, 'Brisa Ligera');
      expect(fallback.baseEmotion, 'Neutral');
      expect(fallback.color, FaroColors.muted);
      expect(fallback.background, FaroColors.paperPill);
    });

    test('getGradientColors returns a distinct Faro gradient per mood', () {
      final gradients = <List<Color>>[];
      for (final mood in kDiaryMoodKeys) {
        final details = getMoodDetails(mood);
        final colors = getGradientColors(mood);
        expect(colors, hasLength(2), reason: '$mood gradient length');
        expect(colors.first, details.color, reason: '$mood gradient start');
        expect(colors.last, details.background, reason: '$mood gradient end');
        gradients.add(colors);
      }
      final signatures = gradients
          .map((colors) => '${colors.first.toARGB32()}'
              '-${colors.last.toARGB32()}')
          .toSet();
      expect(signatures, hasLength(6));
    });

    testWidgets('DiaryFadeInUp with disableAnimations stays in final state',
        (tester) async {
      await pumpSamApp(
        tester,
        const DiaryFadeInUp(
          index: 3,
          child: Text('Contenido visible'),
        ),
        disableAnimations: true,
      );
      await tester.pump();

      expect(find.text('Contenido visible'), findsOneWidget);
      final fade = tester.widget<FadeTransition>(
        find.descendant(
          of: find.byType(DiaryFadeInUp),
          matching: find.byType(FadeTransition),
        ),
      );
      expect(fade.opacity.value, 1.0);

      final slide = tester.widget<SlideTransition>(
        find.descendant(
          of: find.byType(DiaryFadeInUp),
          matching: find.byType(SlideTransition),
        ),
      );
      expect(slide.position.value, Offset.zero);

      await tester.pump(const Duration(milliseconds: 600));
      expect(fade.opacity.value, 1.0);
      expect(tester.binding.transientCallbackCount, 0);
    });
  });
}
