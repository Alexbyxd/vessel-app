import 'dart:io';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:vessel_app/app/theme.dart';
import 'package:vessel_app/core/providers.dart';
import 'package:vessel_app/database/database.dart';
import 'package:vessel_app/features/settings/models/settings_state.dart';
import 'package:vessel_app/features/settings/services/backup_service.dart';
import 'package:vessel_app/features/settings/services/preferences_service.dart';
import 'package:vessel_app/features/settings/view/settings_screen.dart';
import 'package:vessel_app/features/settings/view/widgets/faro_settings_primitives.dart';
import 'package:vessel_app/features/settings/viewmodel/settings_vm.dart';
import 'package:vessel_app/shared/avatar/faro_avatar.dart';
import 'package:vessel_app/shared/ui/faro_tokens.dart';

import '../../helpers/pump_app.dart';

class _StateSettingsVm extends SettingsVm {
  _StateSettingsVm(this._state);

  final SettingsState _state;

  @override
  SettingsState build() => _state;

  @override
  Future<void> loadSettings() async {}
}

void main() {
  group('SettingsScreen Widget Tests', () {
    late AppDatabase db;
    late Directory tempDir;

    setUp(() async {
      db = AppDatabase(NativeDatabase.memory());
      tempDir = await Directory.systemTemp.createTemp('vessel_settings_widget_test_');

      await db.userProfileDao.upsertUserProfile(
        UserProfilesCompanion.insert(
          id: const Value(1),
          fullName: 'Capitán Barbosa',
          age: 50,
          birthday: DateTime.utc(1975, 4, 10),
        ),
      );
    });

    tearDown(() async {
      await db.close();
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    });

    Future<void> pumpSettings(
      WidgetTester tester, {
      bool disableAnimations = false,
      SettingsState? state,
      bool settle = true,
    }) async {
      final effectiveState = state ??
          SettingsState(
            userProfile: await db.userProfileDao.getUserProfile(),
            dbSizeBytes: 2048,
            isLoading: false,
          );
      await pumpSamApp(
        tester,
        ProviderScope(
          key: UniqueKey(),
          overrides: [
            dbProvider.overrideWithValue(db),
            preferencesServiceProvider.overrideWithValue(
              PreferencesService(documentsDirectoryProvider: () async => tempDir),
            ),
            backupServiceProvider.overrideWithValue(
              BackupService(documentsDirectoryProvider: () async => tempDir),
            ),
            settingsVmProvider.overrideWith(
              () => _StateSettingsVm(effectiveState),
            ),
          ],
          child: const SettingsScreen(),
        ),
        disableAnimations: disableAnimations,
      );
      await tester.pump();
      if (settle) {
        await tester.pump(const Duration(milliseconds: 600));
      }
    }

    testWidgets('renders glass header, profile and all sections with user data',
        (tester) async {
      await pumpSettings(tester);

      // Glass floating header.
      expect(find.byKey(const ValueKey('settings_glass_header')), findsOneWidget);
      expect(find.byType(FaroSettingsGlass), findsOneWidget);
      expect(find.text('Ajustes'), findsOneWidget);
      expect(find.text('Configuración y gestión de bitácora.'), findsOneWidget);

      // Profile card data with the shared FaroAvatar.
      expect(find.text('Capitán Barbosa'), findsOneWidget);
      final avatar = tester.widget<FaroAvatar>(find.byType(FaroAvatar));
      expect(avatar.size, 68);
      expect(avatar.outfit.bodyId, 'body_fem');
      expect(
        find.text('50 años • Cumpleaños: 10/04/1975'),
        findsOneWidget,
      );

      // Finanzas section.
      expect(find.text('Finanzas'), findsOneWidget);
      expect(find.text('Límite mensual (Paz Mental)'), findsOneWidget);
      expect(find.text('Guardar'), findsOneWidget);
      expect(find.text('Sin límite'), findsOneWidget);
      expect(find.text('Símbolo de moneda'), findsOneWidget);
      expect(find.text('Bs.'), findsWidgets);
      expect(find.text('\$'), findsOneWidget);

      // Datos y respaldo section.
      expect(find.text('Datos y respaldo'), findsOneWidget);
      expect(find.text('Exportar copia de seguridad'), findsOneWidget);
      expect(find.text('Exportar transacciones (CSV)'), findsOneWidget);
      expect(find.text('Restaurar copia de seguridad'), findsOneWidget);
      expect(find.text('Tamaño en disco (SQLite)'), findsOneWidget);
      expect(find.text('100% Local-First'), findsOneWidget);

      // Danger zone and about section.
      final danger = tester.widget<FaroSettingsDangerCard>(
        find.byKey(const ValueKey('settings_danger_zone')),
      );
      expect(danger.background, FaroColors.pinkSoft);
      expect(find.text('Zona de peligro'), findsOneWidget);
      expect(find.text('Restablecer de Fábrica'), findsOneWidget);
      expect(find.text('Acerca de la Bitácora'), findsOneWidget);
      expect(find.text('v1.0.0'), findsOneWidget);
    });


    testWidgets('tapping the profile avatar pushes /settings/avatar',
        (tester) async {
      final router = GoRouter(
        initialLocation: '/settings',
        routes: [
          GoRoute(
            path: '/settings',
            builder: (context, state) => const SettingsScreen(),
          ),
          GoRoute(
            path: '/settings/avatar',
            builder: (context, state) =>
                const Scaffold(body: Text('Vestidor')),
          ),
        ],
      );
      addTearDown(router.dispose);
      final effectiveState = SettingsState(
        userProfile: await db.userProfileDao.getUserProfile(),
        dbSizeBytes: 2048,
        isLoading: false,
      );
      await tester.pumpWidget(
        ProviderScope(
          key: UniqueKey(),
          overrides: [
            dbProvider.overrideWithValue(db),
            preferencesServiceProvider.overrideWithValue(
              PreferencesService(
                documentsDirectoryProvider: () async => tempDir,
              ),
            ),
            backupServiceProvider.overrideWithValue(
              BackupService(
                documentsDirectoryProvider: () async => tempDir,
              ),
            ),
            settingsVmProvider.overrideWith(
              () => _StateSettingsVm(effectiveState),
            ),
          ],
          child: MaterialApp.router(
            theme: AppTheme.light,
            routerConfig: router,
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));

      final tapTarget = find.byKey(
        const ValueKey<String>('settings_avatar_tap'),
      );
      expect(tapTarget, findsOneWidget);
      final size = tester.getSize(tapTarget);
      expect(size.width, greaterThanOrEqualTo(44));
      expect(size.height, greaterThanOrEqualTo(44));

      await tester.tap(tapTarget);
      await tester.pumpAndSettle();

      expect(find.text('Vestidor'), findsOneWidget);
      expect(
        GoRouterState.of(tester.element(find.text('Vestidor'))).uri.path,
        '/settings/avatar',
      );
    });

    testWidgets('shows budget validation error in a shaking AppAlert',
        (tester) async {
      final handle = tester.ensureSemantics();
      await pumpSettings(tester);

      await tester.tap(find.text('Guardar'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));

      expect(find.byType(FaroSettingsAlert), findsOneWidget);
      expect(
        find.text('Ingresá un monto de presupuesto válido.'),
        findsOneWidget,
      );

      final node = tester.getSemantics(
        find.byKey(FaroSettingsAlert.semanticsKey),
      );
      expect(node.flagsCollection.isLiveRegion, isTrue);

      final shake = tester.widget<Transform>(
        find.byKey(const ValueKey('settings_budget_error_shake')),
      );
      expect(shake.transform.getTranslation().x, isNot(0));

      await tester.pump(const Duration(milliseconds: 500));
      final settled = tester.widget<Transform>(
        find.byKey(const ValueKey('settings_budget_error_shake')),
      );
      expect(settled.transform.getTranslation().x, 0);
      handle.dispose();
    });

    testWidgets('Sin límite action clears the budget input',
        (tester) async {
      final handle = tester.ensureSemantics();
      await pumpSettings(tester);

      final field = find.byType(TextField).first;
      await tester.enterText(field, '500');
      await tester.pump();
      expect(tester.widget<TextField>(field).controller?.text, '500');

      expect(find.bySemanticsLabel('Dejar el límite mensual sin límite'),
          findsOneWidget);
      await tester.tap(find.text('Sin límite'));
      await tester.pump();

      expect(tester.widget<TextField>(field).controller?.text, isEmpty);
      expect(find.byType(FaroSettingsAlert), findsNothing);
      handle.dispose();
    });

    testWidgets('db size row shows a ShimmerSkeleton while loading',
        (tester) async {
      await pumpSettings(
        tester,
        disableAnimations: true,
        state: const SettingsState(isLoading: true, dbSizeBytes: 0),
      );

      expect(find.text('Tamaño en disco (SQLite)'), findsOneWidget);
      expect(find.byType(FaroSettingsShimmer), findsOneWidget);
      expect(find.text('Calculando…'), findsOneWidget);
    });

    testWidgets('db size row shows the formatted size once loaded',
        (tester) async {
      await pumpSettings(
        tester,
        disableAnimations: true,
        state: SettingsState(
          userProfile: await db.userProfileDao.getUserProfile(),
          isLoading: false,
          dbSizeBytes: 2048,
        ),
      );

      expect(find.byType(FaroSettingsShimmer), findsNothing);
      expect(find.text('2.0 KB'), findsOneWidget);
    });

    testWidgets('danger zone opens an AppSheet confirmation and cancels safely',
        (tester) async {
      await pumpSettings(tester);

      await tester.ensureVisible(find.text('Restablecer de Fábrica'));
      await tester.pump(const Duration(milliseconds: 250));
      await tester.tap(find.text('Restablecer de Fábrica'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 650));

      expect(find.byKey(FaroSettingsSheet.sheetKey), findsOneWidget);
      expect(find.text('¿Restablecer de Fábrica?'), findsOneWidget);
      expect(find.textContaining('irreversible'), findsOneWidget);

      final dangerButton = tester.widget<FaroSettingsButton>(
        find.widgetWithText(FaroSettingsButton, 'Sí, borrar todo'),
      );
      expect(dangerButton.variant, FaroSettingsButtonVariant.danger);

      await tester.tap(find.text('Cancelar'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump();

      expect(find.text('¿Restablecer de Fábrica?'), findsNothing);
      expect(find.text('Capitán Barbosa'), findsOneWidget);
    });

    testWidgets('reduced motion renders the final state immediately',
        (tester) async {
      await pumpSettings(tester, disableAnimations: true, settle: false);
      await tester.pumpAndSettle();

      expect(find.text('Ajustes'), findsOneWidget);
      expect(find.text('Finanzas'), findsOneWidget);
      expect(find.text('Datos y respaldo'), findsOneWidget);
      expect(find.text('Zona de peligro'), findsOneWidget);

      final fade = tester.widget<FadeTransition>(
        find.byKey(const ValueKey('settings_section_fade_0')),
      );
      expect(fade.opacity.value, 1.0);

      await tester.tap(find.text('Guardar'));
      await tester.pump();

      expect(find.byType(FaroSettingsAlert), findsOneWidget);
      final shake = tester.widget<Transform>(
        find.byKey(const ValueKey('settings_budget_error_shake')),
      );
      expect(shake.transform.getTranslation().x, 0);
    });
  });
}
