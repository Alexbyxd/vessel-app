import 'dart:ui' show Tristate;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:ming_cute_icons/ming_cute_icons.dart';
import 'package:vessel_app/features/shared/widgets/salomon_shell.dart';
import 'package:vessel_app/shared/ui/faro_tokens.dart';

const _destinations = <({String label, String path, String screen, IconData icon})>[
  (
    label: 'Inicio',
    path: '/home',
    screen: 'Home',
    icon: MingCuteIcons.mgc_home_6_line,
  ),
  (
    label: 'Finanzas',
    path: '/finance',
    screen: 'Finance',
    icon: MingCuteIcons.mgc_wallet_4_line,
  ),
  (
    label: 'Enfoque',
    path: '/focus',
    screen: 'Focus',
    icon: MingCuteIcons.mgc_compass_2_line,
  ),
  (
    label: 'Diario',
    path: '/diary',
    screen: 'Diary',
    icon: MingCuteIcons.mgc_quill_pen_line,
  ),
  (
    label: 'Agenda',
    path: '/calendar',
    screen: 'Calendar',
    icon: MingCuteIcons.mgc_calendar_line,
  ),
];

Finder _dockPill() {
  final expected = FaroShadows.dock.single;
  return find.byWidgetPredicate((widget) {
    if (widget is! DecoratedBox) return false;
    final decoration = widget.decoration;
    if (decoration is! BoxDecoration) return false;
    final shadows = decoration.boxShadow;
    if (shadows == null || shadows.length != 1) return false;
    final actual = shadows.single;
    return actual.color == expected.color &&
        actual.offset == expected.offset &&
        actual.blurRadius == expected.blurRadius &&
        actual.spreadRadius == expected.spreadRadius;
  });
}

BoxDecoration _dockSurfaceDecoration(WidgetTester tester) {
  final decorations = tester
      .widgetList<DecoratedBox>(
        find.descendant(
          of: _dockPill(),
          matching: find.byType(DecoratedBox),
        ),
      )
      .map((box) => box.decoration)
      .whereType<BoxDecoration>()
      .where(
        (decoration) =>
            decoration.border != null &&
            (decoration.color == FaroGlass.dockTint ||
                decoration.color == FaroColors.ink),
      )
      .toList();
  expect(decorations, hasLength(1));
  return decorations.single;
}

Finder _indicatorCircle() {
  return find.byWidgetPredicate((widget) {
    if (widget is! DecoratedBox) return false;
    final decoration = widget.decoration;
    return decoration is BoxDecoration &&
        decoration.shape == BoxShape.circle &&
        decoration.color == FaroColors.lavenderDeep;
  });
}

AnimatedPositioned _indicatorPositioned(WidgetTester tester) {
  return tester.widget<AnimatedPositioned>(
    find.ancestor(
      of: _indicatorCircle(),
      matching: find.byType(AnimatedPositioned),
    ),
  );
}

AnimatedSlide _dockSlide(WidgetTester tester) {
  return tester.widget<AnimatedSlide>(find.byType(AnimatedSlide));
}

Color _iconColor(WidgetTester tester, IconData icon) {
  return tester.widget<Icon>(find.byIcon(icon)).color!;
}

int _inactiveIconArgb(WidgetTester tester, IconData icon) {
  return _iconColor(tester, icon).toARGB32();
}

void _expectActiveSlot(WidgetTester tester, int index) {
  final indicatorCenter = tester.getCenter(_indicatorCircle());
  final iconCenter = tester.getCenter(find.byIcon(_destinations[index].icon));
  expect(indicatorCenter.dx, closeTo(iconCenter.dx, 0.01));
  expect(indicatorCenter.dy, closeTo(iconCenter.dy, 0.01));
}

void main() {
  group('SalomonShell Faro Pastel glass dock', () {
    Widget buildTestWidget(
      GoRouter router, {
      bool disableAnimations = false,
      EdgeInsets? padding,
    }) {
      return ProviderScope(
        child: MaterialApp.router(
          routerConfig: router,
          builder: (context, child) {
            final data = MediaQuery.of(context).copyWith(
              disableAnimations: disableAnimations
                  ? true
                  : MediaQuery.of(context).disableAnimations,
              padding: padding ?? MediaQuery.of(context).padding,
            );
            return MediaQuery(data: data, child: child!);
          },
        ),
      );
    }

    GoRouter createTestRouter() {
      return GoRouter(
        initialLocation: '/home',
        routes: [
          ShellRoute(
            builder: (context, state, child) => SalomonShell(child: child),
            routes: [
              for (final destination in _destinations)
                GoRoute(
                  path: destination.path,
                  builder: (context, state) =>
                      _ScrollablePage(label: destination.screen),
                ),
            ],
          ),
        ],
      );
    }

    Future<GoRouter> pumpShell(
      WidgetTester tester, {
      bool disableAnimations = false,
      EdgeInsets? padding,
    }) async {
      final router = createTestRouter();
      await tester.pumpWidget(
        buildTestWidget(
          router,
          disableAnimations: disableAnimations,
          padding: padding,
        ),
      );
      await tester.pumpAndSettle();
      return router;
    }

    testWidgets('renders five icon-only destinations and navigates on tap',
        (tester) async {
      await pumpShell(tester);

      for (final destination in _destinations) {
        expect(find.byIcon(destination.icon), findsOneWidget);
        expect(
          find.text(destination.label),
          findsNothing,
          reason: 'Faro dock is icon only, no text labels',
        );
      }
      expect(find.text('Home'), findsOneWidget);

      for (final destination in _destinations.skip(1)) {
        await tester.tap(find.byIcon(destination.icon));
        await tester.pumpAndSettle();
        expect(
          find.text(destination.screen),
          findsOneWidget,
          reason: 'tapping ${destination.label} opens ${destination.path}',
        );
      }

      await tester.tap(find.byIcon(_destinations.first.icon));
      await tester.pumpAndSettle();
      expect(find.text('Home'), findsOneWidget);
    });

    testWidgets(
        'active destination gets lavenderDeep circle and white icon, inactives white 62 %',
        (tester) async {
      await pumpShell(tester);

      expect(_indicatorCircle(), findsOneWidget);
      final circle = tester.widget<DecoratedBox>(_indicatorCircle());
      final decoration = circle.decoration as BoxDecoration;
      expect(decoration.color, FaroColors.lavenderDeep);
      expect(decoration.shape, BoxShape.circle);
      expect(decoration.gradient, isNull);

      final indicatorRect = tester.getRect(_indicatorCircle());
      expect(indicatorRect.width, closeTo(42, 0.01));
      expect(indicatorRect.height, closeTo(42, 0.01));

      final highlight = tester
          .widgetList<DecoratedBox>(
            find.descendant(
              of: _indicatorCircle(),
              matching: find.byType(DecoratedBox),
            ),
          )
          .map((box) => box.decoration)
          .whereType<BoxDecoration>()
          .where((d) => d.gradient is LinearGradient)
          .toList();
      expect(highlight, hasLength(1));
      final highlightGradient =
          highlight.single.gradient! as LinearGradient;
      expect(highlightGradient.begin, Alignment.topCenter);
      expect(highlightGradient.colors.first.a, greaterThan(0));
      expect(highlightGradient.colors.last.a, 0);

      _expectActiveSlot(tester, 0);
      expect(_iconColor(tester, _destinations[0].icon), FaroColors.onPurple);
      for (final destination in _destinations.skip(1)) {
        expect(
          _inactiveIconArgb(tester, destination.icon),
          0x9EFFFFFF,
          reason: 'inactive ${destination.label} is white at 62 %',
        );
      }

      await tester.tap(find.byIcon(_destinations[1].icon));
      await tester.pumpAndSettle();

      expect(_iconColor(tester, _destinations[1].icon), FaroColors.onPurple);
      expect(_inactiveIconArgb(tester, _destinations[0].icon), 0x9EFFFFFF);
      _expectActiveSlot(tester, 1);
    });

    testWidgets('exposes button and selected semantics with accessible labels',
        (tester) async {
      final handle = tester.ensureSemantics();
      await pumpShell(tester);

      for (final destination in _destinations) {
        expect(find.bySemanticsLabel(destination.label), findsOneWidget);
      }

      final home = tester.getSemantics(find.bySemanticsLabel('Inicio'));
      expect(home.flagsCollection.isButton, isTrue);
      expect(home.flagsCollection.isSelected, Tristate.isTrue);

      final finance = tester.getSemantics(find.bySemanticsLabel('Finanzas'));
      expect(finance.flagsCollection.isButton, isTrue);
      expect(finance.flagsCollection.isSelected, Tristate.isFalse);

      await tester.tap(find.byIcon(_destinations[1].icon));
      await tester.pumpAndSettle();

      expect(
        tester
            .getSemantics(find.bySemanticsLabel('Finanzas'))
            .flagsCollection
            .isSelected,
        Tristate.isTrue,
      );
      expect(
        tester
            .getSemantics(find.bySemanticsLabel('Inicio'))
            .flagsCollection
            .isSelected,
        Tristate.isFalse,
      );
      handle.dispose();
    });

    testWidgets(
        'dock is a 64 px glass pill inset 16 px above the bottom safe area',
        (tester) async {
      await pumpShell(
        tester,
        padding: const EdgeInsets.only(bottom: 24),
      );

      expect(_dockPill(), findsOneWidget);
      expect(find.byType(BackdropFilter), findsOneWidget);

      final dockRect = tester.getRect(_dockPill());
      final screen = tester.getRect(find.byType(Scaffold).first);
      expect(dockRect.height, closeTo(64, 0.01));
      expect(dockRect.left, closeTo(16, 0.01));
      expect(dockRect.right, closeTo(screen.right - 16, 0.01));
      expect(
        dockRect.bottom,
        closeTo(screen.bottom - 24 - 16, 0.01),
      );

      final decoration = _dockSurfaceDecoration(tester);
      expect(decoration.color, FaroGlass.dockTint);
      expect(decoration.color!.toARGB32(), 0xDB2B2C31);
      expect(
        decoration.borderRadius,
        BorderRadius.circular(FaroRadii.full),
      );
      expect(decoration.gradient, isNull);
      final border = decoration.border! as Border;
      expect(border.top.color, FaroGlass.borderDark);
      expect(border.top.width, 1);

      expect(find.byType(BackdropFilter), findsOneWidget);
      final specular = find.descendant(
        of: _dockPill(),
        matching: find.byWidgetPredicate(
          (widget) => widget is Container && widget.color == FaroGlass.specularDark,
        ),
      );
      expect(specular, findsOneWidget);
      expect(
        tester.getRect(specular).height,
        closeTo(1, 0.01),
      );
    });

    testWidgets(
        'reduced motion removes blur and uses opaque ink with instant indicator',
        (tester) async {
      await pumpShell(
        tester,
        disableAnimations: true,
        padding: const EdgeInsets.only(bottom: 12),
      );

      expect(find.byType(BackdropFilter), findsNothing);
      final decoration = _dockSurfaceDecoration(tester);
      expect(decoration.color, FaroColors.ink);
      expect(decoration.color!.a, 1.0);
      expect(decoration.gradient, isNull);
      expect(decoration.borderRadius, BorderRadius.circular(FaroRadii.full));

      expect(_dockSlide(tester).duration, Duration.zero);
      expect(_indicatorPositioned(tester).duration, Duration.zero);
      expect(_indicatorPositioned(tester).curve, FaroMotion.ease);

      final indicatorBefore = tester.getCenter(_indicatorCircle());
      await tester.tap(find.byIcon(_destinations[2].icon));
      await tester.pumpAndSettle();
      expect(find.text('Focus'), findsOneWidget);

      final indicatorAfter = tester.getCenter(_indicatorCircle());
      expect(indicatorAfter.dx, greaterThan(indicatorBefore.dx));
      _expectActiveSlot(tester, 2);
    });

    testWidgets('indicator travels to the newly selected destination',
        (tester) async {
      await pumpShell(tester);

      final positionedBefore = _indicatorPositioned(tester);
      expect(positionedBefore.duration, FaroMotion.container);
      expect(positionedBefore.curve, FaroMotion.ease);
      final leftBefore = positionedBefore.left!;

      await tester.tap(find.byIcon(_destinations[1].icon));
      await tester.pumpAndSettle();

      final positionedAfter = _indicatorPositioned(tester);
      expect(positionedAfter.duration, FaroMotion.container);
      expect(positionedAfter.left, greaterThan(leftBefore));
      _expectActiveSlot(tester, 1);

      final width = tester.getRect(_dockPill()).width;
      final slotWidth = (width - 16) / 5;
      expect(
        positionedAfter.left,
        closeTo(8 + slotWidth + (slotWidth - 42) / 2, 0.01),
      );
      expect(positionedAfter.top, closeTo((64 - 42) / 2, 0.01));
    });

    testWidgets('pressing a dock item scales it to .96 with Faro press motion',
        (tester) async {
      await pumpShell(tester);

      final scaleFinder = find.ancestor(
        of: find.byIcon(_destinations.first.icon),
        matching: find.byType(AnimatedScale),
      );
      var scale = tester.widget<AnimatedScale>(scaleFinder);
      expect(scale.scale, 1.0);
      expect(scale.duration, FaroMotion.press);

      final gesture = await tester.startGesture(
        tester.getCenter(find.byIcon(_destinations.first.icon)),
      );
      await tester.pump();
      scale = tester.widget<AnimatedScale>(scaleFinder);
      expect(scale.scale, closeTo(0.96, 0.0001));

      await gesture.up();
      await tester.pumpAndSettle();
      scale = tester.widget<AnimatedScale>(scaleFinder);
      expect(scale.scale, 1.0);
    });

    testWidgets('items are keyboard focusable with a white focus ring',
        (tester) async {
      await pumpShell(tester);

      final financeIcon = find.byIcon(_destinations[1].icon);
      final focusNode = Focus.of(tester.element(financeIcon));
      focusNode.requestFocus();
      await tester.pumpAndSettle();

      final itemContainers = tester
          .widgetList<AnimatedContainer>(
            find.ancestor(
              of: financeIcon,
              matching: find.byType(AnimatedContainer),
            ),
          )
          .where((container) {
            final decoration = container.decoration;
            return decoration is BoxDecoration && decoration.border != null;
          })
          .toList();
      expect(itemContainers, hasLength(1));
      final border =
          (itemContainers.single.decoration! as BoxDecoration).border! as Border;
      expect(border.top.color, FaroColors.onPurple);
      expect(border.top.width, 2);

      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(find.text('Finance'), findsOneWidget);
    });

    testWidgets('auto-hides on scroll down and returns on scroll up',
        (tester) async {
      await pumpShell(tester);

      expect(_dockSlide(tester).offset, Offset.zero);
      expect(_dockSlide(tester).duration, const Duration(milliseconds: 320));

      await tester.drag(
        find.byType(ListView).first,
        const Offset(0, -300),
      );
      await tester.pumpAndSettle();

      expect(_dockSlide(tester).offset, isNot(Offset.zero));
      expect(_dockPill(), findsOneWidget);

      await tester.drag(
        find.byType(ListView).first,
        const Offset(0, 300),
      );
      await tester.pumpAndSettle();

      expect(_dockSlide(tester).offset, Offset.zero);
    });
  });
}

class _ScrollablePage extends StatelessWidget {
  const _ScrollablePage({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: ListView(
        children: <Widget>[
          SizedBox(
            height: 400,
            child: Center(child: Text(label)),
          ),
          for (var i = 0; i < 20; i++)
            SizedBox(
              height: 100,
              child: Center(child: Text('fila $i')),
            ),
        ],
      ),
    );
  }
}
