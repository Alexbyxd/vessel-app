import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:vessel_app/features/rewards/models/reward_event.dart';
import 'package:vessel_app/features/rewards/rewards_providers.dart';
import 'package:vessel_app/features/shared/widgets/salomon_shell.dart';

void main() {
  Future<GoRouter> pumpShell(WidgetTester tester) async {
    final router = GoRouter(
      initialLocation: '/home',
      routes: [
        ShellRoute(
          builder: (context, state, child) => SalomonShell(child: child),
          routes: [
            GoRoute(
              path: '/home',
              builder: (context, state) =>
                  const Scaffold(body: Center(child: Text('Home'))),
            ),
          ],
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();
    return router;
  }

  testWidgets(
      'shows the credit toast on a RewardEvent and ignores null emissions',
      (tester) async {
    final handle = tester.ensureSemantics();
    await pumpShell(tester);

    final container = ProviderScope.containerOf(
      tester.element(find.byType(SalomonShell)),
    );

    // Initial null and explicit null emissions show nothing.
    expect(find.textContaining('créditos'), findsNothing);
    container.read(rewardFeedProvider.notifier).state = null;
    await tester.pump();
    expect(find.textContaining('créditos'), findsNothing);

    container.read(rewardFeedProvider.notifier).state = const RewardEvent(
      amount: 2,
      reason: 'Diario',
      balance: 2,
    );
    await tester.pump();

    expect(find.text('+2 créditos · Diario'), findsOneWidget);
    final semantics = tester.getSemantics(
      find.bySemanticsLabel('+2 créditos · Diario'),
    );
    expect(semantics.flagsCollection.isLiveRegion, isTrue);

    // Auto-dismisses after the 2600 ms duration.
    await tester.pump(const Duration(milliseconds: 2700));
    expect(find.text('+2 créditos · Diario'), findsNothing);
    handle.dispose();
  });
}
