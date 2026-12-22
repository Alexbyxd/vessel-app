import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vessel_app/shared/ui/app_system_ui.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final messages = <MethodCall>[];
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  setUp(() {
    messages.clear();
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      messages.add(call);
      return null;
    });
  });

  tearDown(() {
    messenger.setMockMethodCallHandler(SystemChannels.platform, null);
  });

  group('configureEdgeToEdge', () {
    test('enables edge-to-edge with transparent system bars', () async {
      await configureEdgeToEdge();
      // Flush the microtask that SystemChrome uses to dispatch the style.
      await Future<void>.delayed(Duration.zero);

      final modeCall = messages.firstWhere(
        (call) => call.method == 'SystemChrome.setEnabledSystemUIMode',
      );
      expect(modeCall.arguments, 'SystemUiMode.edgeToEdge');

      final styleCall = messages.firstWhere(
        (call) => call.method == 'SystemChrome.setSystemUIOverlayStyle',
      );
      final args = Map<String, dynamic>.from(styleCall.arguments as Map);

      expect(args['statusBarColor'], Colors.transparent.toARGB32());
      expect(
        args['systemNavigationBarColor'],
        Colors.transparent.toARGB32(),
      );
      expect(
        args['systemNavigationBarDividerColor'],
        Colors.transparent.toARGB32(),
      );
      expect(args['systemNavigationBarContrastEnforced'], isFalse);
    });
  });

  group('AppSystemUi', () {
    test('light style uses transparent bars and dark icons', () {
      final style = AppSystemUi.of(Brightness.light);

      expect(style, same(appSystemUiLight));
      expect(style.statusBarColor, Colors.transparent);
      expect(style.systemNavigationBarColor, Colors.transparent);
      expect(style.systemNavigationBarDividerColor, Colors.transparent);
      expect(style.systemNavigationBarContrastEnforced, isFalse);
      expect(style.statusBarIconBrightness, Brightness.dark);
      expect(style.systemNavigationBarIconBrightness, Brightness.dark);
    });

    test('dark style uses transparent bars and light icons', () {
      final style = AppSystemUi.of(Brightness.dark);

      expect(style, same(appSystemUiDark));
      expect(style.statusBarColor, Colors.transparent);
      expect(style.systemNavigationBarColor, Colors.transparent);
      expect(style.systemNavigationBarDividerColor, Colors.transparent);
      expect(style.systemNavigationBarContrastEnforced, isFalse);
      expect(style.statusBarIconBrightness, Brightness.light);
      expect(style.systemNavigationBarIconBrightness, Brightness.light);
    });
  });
}
