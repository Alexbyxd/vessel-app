import 'dart:convert';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vessel_app/core/providers.dart';
import 'package:vessel_app/database/database.dart';
import 'package:vessel_app/features/avatar/view/avatar_screen.dart';
import 'package:vessel_app/shared/avatar/avatar_animator.dart';

import '../../helpers/pump_app.dart';

void main() {
  group('AvatarScreen', () {
    late AppDatabase db;

    setUp(() async {
      db = AppDatabase(NativeDatabase.memory());
      await db.userProfileDao.upsertUserProfile(
        UserProfilesCompanion.insert(
          id: const Value(1),
          fullName: 'Capitana',
          age: 30,
          birthday: DateTime.utc(1995, 1, 1),
        ),
      );
    });

    tearDown(() async {
      await db.close();
    });

    Future<void> seedCredits(int amount, {String reason = 'Saldo inicial'}) {
      return db.creditEntryDao.insertEntry(
        CreditEntriesCompanion.insert(
          amount: amount,
          reason: reason,
          sourceKey: 'seed:$amount:$reason',
          createdAt: DateTime(2026, 3, 10, 10),
        ),
      );
    }

    Future<void> pumpAvatar(WidgetTester tester) async {
      await pumpSamApp(
        tester,
        ProviderScope(
          key: UniqueKey(),
          overrides: [dbProvider.overrideWithValue(db)],
          child: const AvatarScreen(),
        ),
        disableAnimations: true,
      );
      await tester.pumpAndSettle();
    }

    Future<void> tapPiece(WidgetTester tester, String id) async {
      final finder = find.byKey(ValueKey<String>('avatar_piece_$id'));
      expect(finder, findsOneWidget);
      await tester.ensureVisible(finder);
      await tester.pumpAndSettle();
      await tester.tap(finder);
      await tester.pumpAndSettle();
    }

    testWidgets('renderiza masthead, preview, tabs, grilla y movimientos',
        (tester) async {
      await seedCredits(128);
      await pumpAvatar(tester);

      expect(find.text('Vestidor'), findsOneWidget);
      expect(find.text('Armá tu look de cubierta'), findsOneWidget);
      expect(find.textContaining('128 créditos'), findsWidgets);

      expect(find.text('Traje de Cubierta'), findsOneWidget);
      expect(find.text('Capitana'), findsOneWidget);
      expect(find.text('Capitán'), findsOneWidget);

      final animator = tester.widget<AvatarAnimator>(find.byType(AvatarAnimator));
      expect(animator.size, 96);
      expect(animator.animation, AvatarAnimation.idle);

      expect(find.text('Pelo'), findsOneWidget);
      expect(find.text('Ropa'), findsWidgets);
      expect(find.text('Pantalón'), findsOneWidget);
      expect(find.text('Zapatos'), findsOneWidget);

      expect(find.text('Hoodie Negro'), findsOneWidget);
      expect(find.text('Equipado'), findsOneWidget);
      expect(find.text('Buzo Lavanda'), findsOneWidget);
      expect(find.text('25'), findsOneWidget);
      expect(find.text('Desbloquear'), findsWidgets);

      final lockedPreview = tester.widget<Opacity>(
        find.byKey(
          const ValueKey<String>('avatar_piece_preview_top_buzo_lavanda'),
        ),
      );
      expect(lockedPreview.opacity, 0.42);
      final lockedName = tester.widget<Opacity>(
        find.byKey(
          const ValueKey<String>('avatar_piece_name_top_buzo_lavanda'),
        ),
      );
      expect(lockedName.opacity, 0.74);

      expect(find.text('Movimientos'), findsOneWidget);
      expect(find.text('Saldo inicial'), findsOneWidget);
      expect(find.text('+128'), findsOneWidget);
      expect(find.text('10 mar'), findsOneWidget);
    });

    testWidgets('tocar una pieza dueña la equipa y persiste el outfit',
        (tester) async {
      await seedCredits(20);
      await db.ownedAvatarDao.own('top_remera_blanca');
      await pumpAvatar(tester);

      await tapPiece(tester, 'top_remera_blanca');

      final animator = tester.widget<AvatarAnimator>(find.byType(AvatarAnimator));
      expect(animator.outfit.topId, 'top_remera_blanca');

      final raw = (await db.userProfileDao.getUserProfile())?.avatarJson;
      final decoded = jsonDecode(raw!) as Map<String, dynamic>;
      expect(decoded['top'], 'top_remera_blanca');

      final remeraCard = find.byKey(
        const ValueKey<String>('avatar_piece_top_remera_blanca'),
      );
      expect(
        find.descendant(of: remeraCard, matching: find.text('Equipado')),
        findsOneWidget,
      );
    });

    testWidgets('tocar una pieza bloqueada abre la ficha de compra y desbloquea',
        (tester) async {
      await seedCredits(40);
      await pumpAvatar(tester);

      await tapPiece(tester, 'top_buzo_lavanda');

      expect(find.text('Ficha de compra'), findsOneWidget);
      expect(find.text('Raro'), findsOneWidget);
      expect(find.text('Saldo antes'), findsOneWidget);
      expect(find.text('Saldo después'), findsOneWidget);
      expect(find.text('40'), findsOneWidget);
      expect(find.text('15'), findsOneWidget);
      expect(find.text('Cancelar'), findsOneWidget);
      expect(
        tester.widget<FilledButton>(
          find.byKey(const ValueKey<String>('avatar_purchase_unlock')),
        ).onPressed,
        isNotNull,
      );

      await tester.tap(
        find.byKey(const ValueKey<String>('avatar_purchase_unlock')),
      );
      await tester.pumpAndSettle();

      expect(find.text('Ficha de compra'), findsNothing);
      expect(await db.ownedAvatarDao.isOwned('top_buzo_lavanda'), isTrue);
      expect(await db.creditEntryDao.balance(), 15);

      final raw = (await db.userProfileDao.getUserProfile())?.avatarJson;
      final decoded = jsonDecode(raw!) as Map<String, dynamic>;
      expect(decoded['top'], 'top_buzo_lavanda');
      expect(find.textContaining('15 créditos'), findsWidgets);
    });

    testWidgets('sin saldo suficiente deshabilita Desbloquear y muestra faltante',
        (tester) async {
      await seedCredits(12);
      await pumpAvatar(tester);

      await tapPiece(tester, 'top_buzo_marea');

      expect(find.text('Ficha de compra'), findsOneWidget);
      expect(find.text('Te faltan 23 créditos'), findsOneWidget);
      // Sin saldo no hay compra: el «Saldo después» queda igual, nunca negativo.
      expect(find.text('-11'), findsNothing);
      expect(find.text('12'), findsWidgets);
      expect(
        tester.widget<FilledButton>(
          find.byKey(const ValueKey<String>('avatar_purchase_unlock')),
        ).onPressed,
        isNull,
      );

      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();
      expect(find.text('Ficha de compra'), findsNothing);
      expect(await db.creditEntryDao.balance(), 12);
      expect(await db.ownedAvatarDao.isOwned('top_buzo_marea'), isFalse);
    });

    testWidgets('muestra un texto claro cuando no hay movimientos',
        (tester) async {
      await pumpAvatar(tester);

      expect(
        find.textContaining('Todavía no hay movimientos'),
        findsOneWidget,
      );
    });
  });
}
