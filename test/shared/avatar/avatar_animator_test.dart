import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vessel_app/shared/avatar/avatar_animator.dart';
import 'package:vessel_app/shared/avatar/avatar_catalog.dart';
import 'package:vessel_app/shared/avatar/avatar_types.dart';
import 'package:vessel_app/shared/avatar/faro_avatar.dart';

void main() {
  Widget wrap(Widget child, {bool reduceMotion = false}) {
    final content = Directionality(
      textDirection: TextDirection.ltr,
      child: Center(child: child),
    );
    if (!reduceMotion) return content;
    return MediaQuery(
      data: const MediaQueryData(disableAnimations: true),
      child: content,
    );
  }

  testWidgets('reduced motion queda en pose base, sin parpadeo y llama onFinished', (
    tester,
  ) async {
    var finished = 0;
    await tester.pumpWidget(
      wrap(
        AvatarAnimator(
          outfit: defaultOutfit('body_fem'),
          size: 96,
          animation: AvatarAnimation.idle,
          onFinished: () => finished++,
        ),
        reduceMotion: true,
      ),
    );
    await tester.pump();
    expect(finished, 1);
    var avatar = tester.widget<FaroAvatar>(find.byType(FaroAvatar));
    expect(avatar.face, AvatarFace.neutral);
    expect(avatar.armsUp, isFalse);

    await tester.pump(const Duration(seconds: 5));
    avatar = tester.widget<FaroAvatar>(find.byType(FaroAvatar));
    expect(avatar.face, AvatarFace.neutral);
    expect(avatar.armsUp, isFalse);
    expect(finished, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('reduced motion muestra las caras de estado fijas', (
    tester,
  ) async {
    var finished = 0;
    await tester.pumpWidget(
      wrap(
        AvatarAnimator(
          outfit: defaultOutfit('body_fem'),
          size: 96,
          animation: AvatarAnimation.celebrate,
          onFinished: () => finished++,
        ),
        reduceMotion: true,
      ),
    );
    await tester.pump();
    final avatar = tester.widget<FaroAvatar>(find.byType(FaroAvatar));
    expect(avatar.face, AvatarFace.happy);
    expect(avatar.armsUp, isTrue);
    expect(finished, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('animaciones finitas no lanzan y llaman onFinished', (
    tester,
  ) async {
    for (final entry in <AvatarAnimation, Duration>{
      AvatarAnimation.equip: const Duration(milliseconds: 520),
      AvatarAnimation.celebrate: const Duration(milliseconds: 520),
      AvatarAnimation.storm: const Duration(milliseconds: 420),
    }.entries) {
      var finished = 0;
      await tester.pumpWidget(
        wrap(
          AvatarAnimator(
            key: ValueKey<String>(entry.key.name),
            outfit: defaultOutfit('body_fem'),
            size: 96,
            animation: entry.key,
            onFinished: () => finished++,
          ),
        ),
      );
      await tester.pump(entry.value + const Duration(milliseconds: 100));
      await tester.pump();
      expect(finished, 1, reason: entry.key.name);
      expect(tester.takeException(), isNull, reason: entry.key.name);
      await tester.pumpWidget(const SizedBox.shrink());
    }
  });

  testWidgets('idle y sail hacen bucle y notifican su primer ciclo', (
    tester,
  ) async {
    for (final entry in <AvatarAnimation, Duration>{
      AvatarAnimation.idle: const Duration(milliseconds: 2400),
      AvatarAnimation.sail: const Duration(milliseconds: 1600),
    }.entries) {
      var finished = 0;
      await tester.pumpWidget(
        wrap(
          AvatarAnimator(
            key: ValueKey<String>(entry.key.name),
            outfit: defaultOutfit('body_fem'),
            size: 96,
            animation: entry.key,
            onFinished: () => finished++,
          ),
        ),
      );
      await tester.pump(entry.value + const Duration(milliseconds: 50));
      expect(finished, 1, reason: entry.key.name);
      expect(tester.takeException(), isNull, reason: entry.key.name);
      // La animación sigue viva; hay que desmontar para liberar tickers/timers.
      await tester.pumpWidget(const SizedBox.shrink());
    }
  });

  testWidgets('celebrate muestra cara feliz y brazos arriba', (tester) async {
    await tester.pumpWidget(
      wrap(
        AvatarAnimator(
          outfit: defaultOutfit('body_masc'),
          size: 96,
          animation: AvatarAnimation.celebrate,
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));
    final avatar = tester.widget<FaroAvatar>(find.byType(FaroAvatar));
    expect(avatar.face, AvatarFace.happy);
    expect(avatar.armsUp, isTrue);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
