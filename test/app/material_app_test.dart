import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:vessel_app/app/router.dart';
import 'package:vessel_app/app/theme.dart';
import 'package:vessel_app/main.dart';
import 'package:vessel_app/shared/ui/tokens.dart';

void main() {
  testWidgets('MyApp root is a MaterialApp.router configured with AppTheme',
      (tester) async {
    final router = GoRouter(
      initialLocation: '/',
      routes: [
        GoRoute(
          path: '/',
          builder: (context, state) => const Scaffold(
            body: Text('root'),
          ),
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          routerProvider.overrideWithValue(router),
        ],
        child: const MyApp(),
      ),
    );
    await tester.pump();
    await tester.pump();

    expect(find.text('root'), findsOneWidget);

    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(app.title, 'Vessel');
    expect(app.debugShowCheckedModeBanner, isFalse);
    expect(app.themeMode, ThemeMode.system);
    expect(app.locale, const Locale('es', 'ES'));
    expect(app.supportedLocales, const [Locale('es', 'ES')]);
    expect(app.localizationsDelegates, isNotNull);

    expect(app.theme?.useMaterial3, isTrue);
    expect(app.theme?.colorScheme.primary, AppColors.primary);
    expect(app.theme?.colorScheme.primary, AppTheme.light.colorScheme.primary);
    expect(app.theme?.extension<AppThemeExtension>(), isNotNull);

    expect(app.darkTheme?.useMaterial3, isTrue);
    expect(app.darkTheme?.colorScheme.primary, AppColors.inversePrimary);
    expect(
      app.darkTheme?.colorScheme.primary,
      AppTheme.dark.colorScheme.primary,
    );
  });
}
