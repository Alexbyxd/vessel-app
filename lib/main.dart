import 'package:flutter/foundation.dart' show kIsWeb, defaultTargetPlatform, TargetPlatform;
import 'package:flutter/material.dart' as material;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:alarm/alarm.dart' as alarm_pkg;
import 'package:vessel_app/app/router.dart';
import 'package:vessel_app/app/theme.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

void main() async {
  material.WidgetsFlutterBinding.ensureInitialized();
  // Alarm plugin only supports Android/iOS. On Linux/Windows/macOS/Web
  // skipping init lets the app reach the first frame (Linux shows the
  // window only after the first frame).
  final isMobile = !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);
  if (isMobile) {
    try {
      await alarm_pkg.Alarm.init();
    } catch (_) {
      // Alarm unavailable here; app continues without alarms.
    }
  }

  runApp(
    const ProviderScope(
      child: MyApp(),
    ),
  );
}

class MyApp extends ConsumerWidget {
  const MyApp({super.key});

  @override
  Widget build(material.BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);

    return ShadcnApp.router(
      title: 'Vessel',
      routerConfig: router,
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [
        Locale('es', 'ES'),
      ],
      locale: const Locale('es', 'ES'),
      theme: ThemeData(
        colorScheme: AppTheme.shadcnLight,
        radius: 0.7,
      ),
      darkTheme: ThemeData(
        colorScheme: AppTheme.shadcnDark,
        radius: 0.7,
      ),
      themeMode: ThemeMode.system,
    );
  }
}
