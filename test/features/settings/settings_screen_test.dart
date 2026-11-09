import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:drift/native.dart';
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;
import 'package:vessel_app/core/providers.dart';
import 'package:vessel_app/database/database.dart';
import 'package:vessel_app/features/settings/services/backup_service.dart';
import 'package:vessel_app/features/settings/services/preferences_service.dart';
import 'package:vessel_app/features/settings/view/settings_screen.dart';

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

    testWidgets('Renders all 3 sections and user data properly', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            dbProvider.overrideWithValue(db),
            preferencesServiceProvider.overrideWithValue(
              PreferencesService(documentsDirectoryProvider: () async => tempDir),
            ),
            backupServiceProvider.overrideWithValue(
              BackupService(documentsDirectoryProvider: () async => tempDir),
            ),
          ],
          child: const shadcn.ShadcnApp(
            home: SettingsScreen(),
          ),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));

      // Verify Header
      expect(find.text('Ajustes del Faro'), findsOneWidget);
      expect(find.text('Configuración y\nGestión de Bitácora.'), findsOneWidget);

      // Verify Section 1: Perfil y Preferencias
      expect(find.text('Perfil y Preferencias'), findsOneWidget);
      expect(find.text('PRESUPUESTO MENSUAL (PAZ MENTAL)'), findsOneWidget);
      expect(find.text('SÍMBOLO DE MONEDA'), findsOneWidget);

      // Verify Section 2: Gestión de Datos
      expect(find.text('Gestión de Datos'), findsOneWidget);
      expect(find.text('Exportar Copia de Seguridad'), findsOneWidget);
      expect(find.text('Exportar Transacciones (CSV)'), findsOneWidget);
      expect(find.text('Restaurar Copia de Seguridad'), findsOneWidget);
      expect(find.text('ZONA DE PELIGRO'), findsOneWidget);

      // Verify Section 3: Acerca de la Bitácora
      expect(find.text('Acerca de la Bitácora'), findsOneWidget);
      expect(find.text('v1.0.0'), findsOneWidget);
      expect(find.text('100% Local-First'), findsOneWidget);
    });
  });
}
