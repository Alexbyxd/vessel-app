import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vessel_app/features/focus/viewmodel/focus_vm.dart';
import 'package:vessel_app/features/focus/widgets/vessel_travel_widget.dart';

Future<void> _pumpVessel(
  WidgetTester tester, {
  required FocusPhase phase,
  bool isPaused = false,
  bool isSinking = false,
  double sinkingProgress = 0.0,
  bool disableAnimations = true,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(disableAnimations: disableAnimations),
        child: Scaffold(
          body: Center(
            child: SizedBox(
              width: 360,
              height: 132,
              child: VesselTravelWidget(
                phase: phase,
                isPaused: isPaused,
                isSinking: isSinking,
                sinkingProgress: sinkingProgress,
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pump();
}

VesselTravelPainter _painterOf(WidgetTester tester) {
  final customPaint = tester.widget<CustomPaint>(
    find.descendant(
      of: find.byType(VesselTravelWidget),
      matching: find.byType(CustomPaint),
    ),
  );
  return customPaint.painter! as VesselTravelPainter;
}

void main() {
  testWidgets('renderiza sin excepciones en cada fase y estado de hundimiento',
      (tester) async {
    final cases = <({String name, FocusPhase phase, bool isPaused, bool isSinking, double sinkingProgress})>[
      (name: 'idle', phase: FocusPhase.idle, isPaused: false, isSinking: false, sinkingProgress: 0.0),
      (name: 'study', phase: FocusPhase.study, isPaused: false, isSinking: false, sinkingProgress: 0.0),
      (name: 'paused', phase: FocusPhase.study, isPaused: true, isSinking: false, sinkingProgress: 0.0),
      (name: 'rest', phase: FocusPhase.rest, isPaused: false, isSinking: false, sinkingProgress: 0.0),
      (name: 'sinking-0', phase: FocusPhase.study, isPaused: false, isSinking: true, sinkingProgress: 0.0),
      (name: 'sinking-0.5', phase: FocusPhase.study, isPaused: false, isSinking: true, sinkingProgress: 0.5),
      (name: 'sinking-1', phase: FocusPhase.study, isPaused: false, isSinking: true, sinkingProgress: 1.0),
    ];

    for (final entry in cases) {
      await _pumpVessel(
        tester,
        phase: entry.phase,
        isPaused: entry.isPaused,
        isSinking: entry.isSinking,
        sinkingProgress: entry.sinkingProgress,
      );
      expect(tester.takeException(), isNull, reason: entry.name);
      final painter = _painterOf(tester);
      expect(painter.phase, entry.phase, reason: entry.name);
      expect(painter.isPaused, entry.isPaused, reason: entry.name);
      expect(painter.isSinking, entry.isSinking, reason: entry.name);
      expect(painter.sinkingProgress, entry.sinkingProgress, reason: entry.name);
      expect(
        find.descendant(
          of: find.byType(VesselTravelWidget),
          matching: find.byType(CustomPaint),
        ),
        findsOneWidget,
        reason: entry.name,
      );
    }
  });

  testWidgets('el painter cambia y pide repintar entre estados distintos',
      (tester) async {
    await _pumpVessel(tester, phase: FocusPhase.idle);
    final idle = _painterOf(tester);

    await _pumpVessel(tester, phase: FocusPhase.study);
    final study = _painterOf(tester);
    expect(study.shouldRepaint(idle), isTrue);
    expect(idle.shouldRepaint(idle), isFalse);

    await _pumpVessel(tester, phase: FocusPhase.study, isPaused: true);
    final paused = _painterOf(tester);
    expect(paused.shouldRepaint(study), isTrue);
    expect(paused.isPaused, isTrue);

    await _pumpVessel(tester, phase: FocusPhase.rest);
    final rest = _painterOf(tester);
    expect(rest.shouldRepaint(study), isTrue);
    expect(rest.phase, FocusPhase.rest);

    await _pumpVessel(
      tester,
      phase: FocusPhase.study,
      isSinking: true,
      sinkingProgress: 0.25,
    );
    final sinkingEarly = _painterOf(tester);
    expect(sinkingEarly.shouldRepaint(study), isTrue);
    expect(sinkingEarly.isSinking, isTrue);

    await _pumpVessel(
      tester,
      phase: FocusPhase.study,
      isSinking: true,
      sinkingProgress: 0.85,
    );
    final sinkingLate = _painterOf(tester);
    expect(sinkingLate.shouldRepaint(sinkingEarly), isTrue);
    expect(sinkingLate.sinkingProgress, 0.85);
  });

  testWidgets('con MediaQuery.disableAnimations queda en frame estático',
      (tester) async {
    await _pumpVessel(
      tester,
      phase: FocusPhase.study,
      disableAnimations: true,
    );
    final initial = _painterOf(tester).animationValue;
    expect(initial, 0.0);

    await tester.pump(const Duration(seconds: 2));
    final afterWait = _painterOf(tester);
    expect(afterWait.animationValue, 0.0);
    expect(tester.takeException(), isNull);
  });

  testWidgets('con animaciones habilitadas el ticker avanza el frame',
      (tester) async {
    await _pumpVessel(
      tester,
      phase: FocusPhase.study,
      disableAnimations: false,
    );
    await tester.pump(const Duration(milliseconds: 500));
    final painter = _painterOf(tester);
    expect(painter.animationValue, greaterThan(0.0));
    expect(tester.takeException(), isNull);
  });
}
