import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vessel_app/shared/ui/shimmer_skeleton.dart';
import 'package:vessel_app/shared/ui/tokens.dart';

import '../../helpers/pump_app.dart';

void main() {
  group('ShimmerSkeleton', () {
    testWidgets('renders a static block without an animated sweep when reduced',
        (tester) async {
      await pumpSamApp(
        tester,
        const Center(
          child: ShimmerSkeleton.box(width: 120, height: 16),
        ),
        disableAnimations: true,
      );

      expect(find.byType(ShaderMask), findsNothing);
      final block = find.byKey(ShimmerSkeleton.blockKey);
      expect(block, findsOneWidget);
      expect(tester.getSize(block), const Size(120, 16));

      final decoration =
          tester.widget<DecoratedBox>(block).decoration as BoxDecoration;
      expect(decoration.color, AppColors.surfaceContainerHighest);
      expect(
        decoration.borderRadius,
        BorderRadius.circular(AppRadii.standard.md),
      );
    });

    testWidgets('animates a repeating sweep when motion is enabled',
        (tester) async {
      await pumpSamApp(
        tester,
        const ShimmerSkeleton.box(width: 120, height: 16),
      );

      final maskFinder = find.byType(ShaderMask);
      expect(maskFinder, findsOneWidget);

      final first = tester.widget<ShaderMask>(maskFinder).shaderCallback;
      await tester.pump(const Duration(milliseconds: 700));
      final mid = tester.widget<ShaderMask>(maskFinder).shaderCallback;
      expect(identical(first, mid), isFalse);

      // Past one full 1.4 s period the sweep keeps rebuilding (repeat()).
      await tester.pump(const Duration(milliseconds: 1400));
      final later = tester.widget<ShaderMask>(maskFinder).shaderCallback;
      expect(identical(mid, later), isFalse);
    });

    testWidgets('exposes a non-live Cargando semantics label by default',
        (tester) async {
      final handle = tester.ensureSemantics();
      await pumpSamApp(
        tester,
        const ShimmerSkeleton.box(width: 100, height: 12),
        disableAnimations: true,
      );

      final node =
          tester.getSemantics(find.byKey(ShimmerSkeleton.semanticsKey));
      expect(node.label, 'Cargando');
      expect(node.flagsCollection.isLiveRegion, isFalse);

      await pumpSamApp(
        tester,
        const ShimmerSkeleton.box(
          width: 100,
          height: 12,
          semanticLabel: 'Cargando saldo',
        ),
        disableAnimations: true,
      );
      expect(find.bySemanticsLabel('Cargando saldo'), findsOneWidget);
      handle.dispose();
    });

    testWidgets('wraps custom child content with the same block layout',
        (tester) async {
      await pumpSamApp(
        tester,
        const Center(
          child: ShimmerSkeleton(
            width: 140,
            height: 24,
            child: SizedBox.expand(),
          ),
        ),
        disableAnimations: true,
      );

      expect(tester.getSize(find.byType(ShimmerSkeleton)), const Size(140, 24));
      expect(find.byKey(ShimmerSkeleton.blockKey), findsOneWidget);
    });
  });
}
