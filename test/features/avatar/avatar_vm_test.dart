import 'dart:convert';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vessel_app/core/providers.dart';
import 'package:vessel_app/database/database.dart';
import 'package:vessel_app/features/avatar/viewmodel/avatar_vm.dart';
import 'package:vessel_app/shared/avatar/avatar_catalog.dart';
import 'package:vessel_app/shared/avatar/avatar_providers.dart';
import 'package:vessel_app/shared/avatar/avatar_types.dart';

void main() {
  group('AvatarVm', () {
    late AppDatabase db;
    late ProviderContainer container;

    setUp(() {
      db = AppDatabase(NativeDatabase.memory());
      container = ProviderContainer(
        overrides: [dbProvider.overrideWithValue(db)],
      );
    });

    tearDown(() async {
      container.dispose();
      await db.close();
    });

    Future<void> seedProfile({String? avatarJson}) {
      return db.userProfileDao.upsertUserProfile(
        UserProfilesCompanion.insert(
          id: const Value(1),
          fullName: 'Capitana',
          age: 30,
          birthday: DateTime.utc(1995, 1, 1),
          avatarJson: Value(avatarJson),
        ),
      );
    }

    Future<void> seedCredits(int amount, {String reason = 'Crédito'}) {
      return db.creditEntryDao.insertEntry(
        CreditEntriesCompanion.insert(
          amount: amount,
          reason: reason,
          sourceKey: 'seed:$amount:$reason',
          createdAt: DateTime(2020, 1, 1),
        ),
      );
    }

    test('load lee saldo, dueños, movimientos y outfit por defecto', () async {
      await seedProfile();
      await seedCredits(5, reason: 'Diario');
      await db.ownedAvatarDao.own('top_remera_blanca');

      final vm = container.read(avatarVmProvider.notifier);
      await vm.load();

      final state = container.read(avatarVmProvider);
      expect(state.isLoading, isFalse);
      expect(state.balance, 5);
      expect(state.ownedIds, contains('top_remera_blanca'));
      expect(state.outfit, defaultOutfit('body_fem'));
      expect(state.entries, hasLength(1));
      expect(state.entries.single.reason, 'Diario');
      expect(state.activeSlot, AvatarSlot.top);
    });

    test('load cae al outfit por defecto si avatarJson es inválido', () async {
      await seedProfile(avatarJson: '{no-es-json');

      final vm = container.read(avatarVmProvider.notifier);
      await vm.load();

      expect(container.read(avatarVmProvider).outfit, defaultOutfit('body_fem'));
    });

    test('equip persiste avatarJson e invalida avatarOutfitProvider', () async {
      await seedProfile();
      await seedCredits(20);
      await db.ownedAvatarDao.own('top_remera_blanca');
      container.listen(avatarOutfitProvider, (_, __) {});
      await container.read(avatarOutfitProvider.future);

      final vm = container.read(avatarVmProvider.notifier);
      await vm.load();

      final changed = await vm.equip(AvatarSlot.top, 'top_remera_blanca');
      expect(changed, isTrue);
      expect(
        container.read(avatarVmProvider).outfit.topId,
        'top_remera_blanca',
      );

      final raw = (await db.userProfileDao.getUserProfile())?.avatarJson;
      expect(raw, isNotNull);
      final decoded = jsonDecode(raw!) as Map<String, dynamic>;
      expect(decoded['top'], 'top_remera_blanca');

      final refreshed = await container.read(avatarOutfitProvider.future);
      expect(refreshed.topId, 'top_remera_blanca');

      final denied = await vm.equip(AvatarSlot.top, 'top_buzo_lavanda');
      expect(denied, isFalse);
    });

    test('setBody persiste el cuerpo elegido y mantiene el outfit', () async {
      await seedProfile();
      final vm = container.read(avatarVmProvider.notifier);
      await vm.load();

      final ok = await vm.setBody('body_masc');
      expect(ok, isTrue);
      expect(container.read(avatarVmProvider).outfit.bodyId, 'body_masc');

      final raw = (await db.userProfileDao.getUserProfile())?.avatarJson;
      final decoded = jsonDecode(raw!) as Map<String, dynamic>;
      expect(decoded['body'], 'body_masc');
    });

    test('unlock con saldo suficiente descuenta, crea pieza y equipa', () async {
      await seedProfile();
      await seedCredits(40);
      final vm = container.read(avatarVmProvider.notifier);
      await vm.load();

      final ok = await vm.unlock('top_buzo_lavanda');
      expect(ok, isTrue);

      final state = container.read(avatarVmProvider);
      expect(state.balance, 15);
      expect(state.ownedIds, contains('top_buzo_lavanda'));
      expect(state.outfit.topId, 'top_buzo_lavanda');
      expect(state.errorMessage, isNull);

      final entries = await db.creditEntryDao.allEntries();
      final purchase = entries.firstWhere(
        (entry) => entry.sourceKey == 'unlock:top_buzo_lavanda',
      );
      expect(purchase.amount, -25);
      expect(purchase.reason, 'Desbloqueo: Buzo Lavanda');
      expect(await db.creditEntryDao.balance(), 15);
      expect(await db.ownedAvatarDao.isOwned('top_buzo_lavanda'), isTrue);

      final raw = (await db.userProfileDao.getUserProfile())?.avatarJson;
      final decoded = jsonDecode(raw!) as Map<String, dynamic>;
      expect(decoded['top'], 'top_buzo_lavanda');
    });

    test('unlock sin saldo devuelve false y explica cuánto falta', () async {
      await seedProfile();
      await seedCredits(12);
      final vm = container.read(avatarVmProvider.notifier);
      await vm.load();

      final ok = await vm.unlock('top_buzo_marea');
      expect(ok, isFalse);

      final state = container.read(avatarVmProvider);
      expect(state.balance, 12);
      expect(state.errorMessage, 'Te faltan 23 créditos');
      expect(state.ownedIds, isNot(contains('top_buzo_marea')));
      expect(await db.ownedAvatarDao.isOwned('top_buzo_marea'), isFalse);
      expect(await db.creditEntryDao.allEntries(), hasLength(1));
    });

    test('unlock repetido no duplica movimientos ni piezas', () async {
      await seedProfile();
      await seedCredits(40);
      final vm = container.read(avatarVmProvider.notifier);
      await vm.load();

      expect(await vm.unlock('top_buzo_lavanda'), isTrue);
      expect(await vm.unlock('top_buzo_lavanda'), isFalse);

      final entries = await db.creditEntryDao.allEntries();
      expect(
        entries.where((entry) => entry.sourceKey == 'unlock:top_buzo_lavanda'),
        hasLength(1),
      );
      expect(entries, hasLength(2));
      expect(await db.ownedAvatarDao.ownedIds(), hasLength(1));
      expect(await db.creditEntryDao.balance(), 15);
    });

    test('unlock de pieza gratis no inserta movimiento de 0 créditos', () async {
      await seedProfile();
      final vm = container.read(avatarVmProvider.notifier);
      await vm.load();

      expect(await vm.unlock('top_remera_blanca'), isTrue);

      final state = container.read(avatarVmProvider);
      expect(state.ownedIds, contains('top_remera_blanca'));
      expect(state.outfit.topId, 'top_remera_blanca');
      expect(state.balance, 0);
      expect(await db.creditEntryDao.allEntries(), isEmpty);
    });
  });
}
