import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vessel_app/app/theme.dart';

/// Builds a MaterialApp using the Material 3 [AppTheme] tokens so widget tests
/// exercise the same theme foundation as the app.
Widget samAppWrapper(
  Widget child, {
  ThemeMode mode = ThemeMode.light,
  bool disableAnimations = false,
}) {
  return MaterialApp(
    theme: AppTheme.light,
    darkTheme: AppTheme.dark,
    themeMode: mode,
    locale: const Locale('es', 'ES'),
    supportedLocales: const [Locale('es', 'ES')],
    localizationsDelegates: const [
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    builder: disableAnimations
        ? (context, innerChild) => MediaQuery(
              data: MediaQuery.of(context).copyWith(disableAnimations: true),
              child: innerChild ?? const SizedBox.shrink(),
            )
        : null,
    home: child,
  );
}

/// Pumps [child] inside the Material 3 test app and returns [tester].
Future<WidgetTester> pumpSamApp(
  WidgetTester tester,
  Widget child, {
  ThemeMode mode = ThemeMode.light,
  bool disableAnimations = false,
}) async {
  await tester.pumpWidget(
    samAppWrapper(
      child,
      mode: mode,
      disableAnimations: disableAnimations,
    ),
  );
  return tester;
}
