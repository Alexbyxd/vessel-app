import 'package:flutter/material.dart' show Brightness, Colors;
import 'package:flutter/services.dart';

/// Transparent system bars with dark icons for light surfaces.
const SystemUiOverlayStyle appSystemUiLight = SystemUiOverlayStyle(
  statusBarColor: Colors.transparent,
  statusBarBrightness: Brightness.light,
  statusBarIconBrightness: Brightness.dark,
  systemNavigationBarColor: Colors.transparent,
  systemNavigationBarDividerColor: Colors.transparent,
  systemNavigationBarContrastEnforced: false,
  systemNavigationBarIconBrightness: Brightness.dark,
);

/// Transparent system bars with light icons for dark surfaces.
const SystemUiOverlayStyle appSystemUiDark = SystemUiOverlayStyle(
  statusBarColor: Colors.transparent,
  statusBarBrightness: Brightness.dark,
  statusBarIconBrightness: Brightness.light,
  systemNavigationBarColor: Colors.transparent,
  systemNavigationBarDividerColor: Colors.transparent,
  systemNavigationBarContrastEnforced: false,
  systemNavigationBarIconBrightness: Brightness.light,
);

/// Resolves the overlay style that keeps system icons legible for [brightness].
class AppSystemUi {
  const AppSystemUi._();

  static SystemUiOverlayStyle of(Brightness brightness) {
    return brightness == Brightness.dark ? appSystemUiDark : appSystemUiLight;
  }
}

/// Puts the app edge-to-edge behind transparent system bars (S7).
Future<void> configureEdgeToEdge() async {
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(appSystemUiLight);
}
